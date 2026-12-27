@tool
class_name LogicBrickObject
extends Node

const BrickImpl := preload("res://addons/logic_bricks/impl/logic_brick_impl.gd")

@export_enum("Parent", "Self", "Custom Node") var target_mode: String = "Parent"
@export var target_node: NodePath
@export var active_states: int = 1
@export var properties: Array[LogicBrickProperty] = []
@export var sensors: Array[LogicBrickSensor] = []
@export var controllers: Array[LogicBrickController] = []
@export var actuators: Array[LogicBrickActuator] = []

# Optional base directory for short module specs ("player.jump" -> "<dir>/player.gd")
@export var script_base_dir: String = "res://scripts"

# Runtime caches
var _prop_map: Dictionary = {}             # name -> LogicBrickProperty
var _sensor_map: Dictionary = {}           # id -> LogicBrickSensor
var _controller_map: Dictionary = {}       # id -> LogicBrickController
var _actuator_map: Dictionary = {}         # id -> LogicBrickActuator
var _ctrl_to_actuators: Dictionary = {}    # controller_id -> Array[LogicBrickActuator]
var _actuator_owners: Dictionary = {}      # actuator_id -> Dictionary[controller_id -> true]
var _runtime_state: Dictionary = {}        # brick_id -> Dictionary
var _module_loader := LogicBrickModuleLoader.new()
var _links: Dictionary = {}
var _sensor_controller_masks: Dictionary = {} # sensor_id -> OR of connected controller state masks
var _links_dirty := true
var _brick_lists: Array = []

# Per-tick transient input events captured in _input()
var _mouse_wheel_up: bool = false
var _mouse_wheel_down: bool = false
var _mouse_moved: bool = false
var _mouse_relative: Vector2 = Vector2.ZERO
var _pressed_keycodes: Dictionary = {}
var _key_events_this_tick: Array[Dictionary] = []

var _moving_bodies: Dictionary = {}
var _actuator_host: Node
var _last_debug: Array = []
var _debug_time := 0.0

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_module_loader.base_dir = script_base_dir
	get_tree().node_added.connect(_on_scene_node_changed)
	get_tree().node_removed.connect(_on_scene_node_changed)
	get_tree().node_renamed.connect(_on_node_renamed)
	_refresh_links()


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	var tree := get_tree()
	if tree.node_added.is_connected(_on_scene_node_changed):
		tree.node_added.disconnect(_on_scene_node_changed)
		tree.node_removed.disconnect(_on_scene_node_changed)
		tree.node_renamed.disconnect(_on_node_renamed)
	for c in controllers:
		if c:
			c.active = false
	_links_dirty = true
	request_ready()


func _on_scene_node_changed(node: Node) -> void:
	if node is LogicBrickObject:
		_check_cached_sources(node)


func _on_node_renamed(node: Node) -> void:
	_check_cached_sources(node)


func _check_cached_sources(node: Node) -> void:
	if _links_dirty or not is_inside_tree():
		return
	for entry in _links.values():
		for i in entry.paths.size():
			if entry.paths[i].is_empty():
				continue
			var source: LogicBrickObject = entry.sources[i]
			if source == node or not is_instance_valid(source) or node.is_ancestor_of(source) or node.is_ancestor_of(self):
				if source == node or _resolve_connection_owner(entry.paths, i) != source:
					_links_dirty = true
					return


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.keycode != KEY_NONE:
			_key_events_this_tick.append({"keycode": int(key_event.keycode), "pressed": key_event.pressed, "echo": key_event.echo, "unicode": key_event.unicode})
		if key_event.pressed and not key_event.echo:
			for sensor in sensors:
				if sensor == null or sensor.type != "keyboard":
					continue
				var params: Dictionary = sensor.params
				var toggle_name := str(params.get("log_toggle_property", "")).strip_edges()
				var target_name := str(params.get("log_target_property", "")).strip_edges()
				if toggle_name.is_empty() or target_name.is_empty() or not bool(get_prop(toggle_name, false)) or not has_prop(target_name):
					continue
				if key_event.keycode == KEY_BACKSPACE:
					var current := str(get_prop(target_name, ""))
					if not current.is_empty():
						set_prop(target_name, current.left(current.length() - 1))
				elif key_event.unicode >= 32:
					set_prop(target_name, str(get_prop(target_name, "")) + String.chr(key_event.unicode))
		if key_event.keycode != KEY_NONE:
			if key_event.pressed:
				_pressed_keycodes[int(key_event.keycode)] = true
			else:
				_pressed_keycodes.erase(int(key_event.keycode))
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_mouse_wheel_up = true
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_mouse_wheel_down = true
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.relative.length_squared() > 0.0001:
			_mouse_moved = true
			_mouse_relative += mm.relative


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _links_dirty or _connections_changed():
		_refresh_links()
	LogicBrickMessageBus.sync_tick()
	_evaluate_sensors(delta)
	_evaluate_controllers(delta)
	_evaluate_actuators(delta)

	# Consume per-tick transient mouse flags
	_mouse_wheel_up = false
	_mouse_wheel_down = false
	_mouse_moved = false
	_mouse_relative = Vector2.ZERO
	_key_events_this_tick.clear()


# --- Property API ---

func has_prop(prop_name: String) -> bool:
	if not _prop_map.is_empty():
		return _prop_map.has(prop_name)
	for p in properties:
		if p and p.name == prop_name:
			return true
	return false


func get_prop(prop_name: String, default: Variant = null) -> Variant:
	if _prop_map.has(prop_name):
		return (_prop_map[prop_name] as LogicBrickProperty).value
	for p in properties:
		if p and p.name == prop_name:
			return p.value
	return default


func set_prop(prop_name: String, value: Variant) -> void:
	var prop: LogicBrickProperty = _prop_map.get(prop_name) as LogicBrickProperty
	if prop == null:
		for p in properties:
			if p and p.name == prop_name:
				prop = p
				_prop_map[prop_name] = p
				break
	if prop == null:
		push_warning("Logic Brick Object '%s': Property '%s' does not exist." % [name, prop_name])
		return
	prop.value = LogicBrickProperty.coerce_value(value, prop.type)


# --- Actuator Activation API ---

func request_activate(act: LogicBrickActuator, source_controller_id: String = "_direct") -> void:
	if act == null:
		return
	if not _actuator_owners.has(act.id):
		_actuator_owners[act.id] = {}
	(_actuator_owners[act.id] as Dictionary)[source_controller_id] = true


func request_deactivate(act: LogicBrickActuator, source_controller_id: String = "_direct") -> void:
	if act == null:
		return
	if _actuator_owners.has(act.id):
		(_actuator_owners[act.id] as Dictionary).erase(source_controller_id)


func consume_mouse_flag(flag: String) -> bool:
	match flag:
		"wheel_up":
			return _mouse_wheel_up
		"wheel_down":
			return _mouse_wheel_down
		"movement":
			return _mouse_moved
	return false


func consume_mouse_relative() -> Vector2:
	var relative := _mouse_relative
	_mouse_relative = Vector2.ZERO
	return relative


func get_actuator_active(actuator_name: String) -> bool:
	for actuator in actuators:
		if actuator and actuator.name == actuator_name:
			return actuator.active
	return false


func mark_character_move() -> void:
	_moving_bodies[get_physics_host()] = true


func resolve_target(actuator: LogicBrickActuator = null) -> Node:
	if actuator and not actuator.target_override.is_empty():
		return get_node_or_null(actuator.target_override)
	match target_mode:
		"Self": return self
		"Custom Node": return get_node_or_null(target_node) if not target_node.is_empty() else null
	return get_parent()


func get_physics_host() -> Node:
	return _actuator_host if is_instance_valid(_actuator_host) else resolve_target()


# --- Internal Setup & Evaluation ---

# Exported arrays can be edited in place without emitting Resource.changed.
func _connections_changed() -> bool:
	if sensors != _brick_lists[0] or controllers != _brick_lists[1] or actuators != _brick_lists[2]:
		return true
	for sensor in sensors:
		if sensor and _sensor_map.get(sensor.id) != sensor:
			return true
	for c in controllers:
		if c and (_controller_map.get(c.id) != c or _links[c].ids != c.sensor_ids or _links[c].paths != c.sensor_owner_paths):
			return true
	for a in actuators:
		if a and (_actuator_map.get(a.id) != a or _links[a].ids != a.controller_ids or _links[a].paths != a.controller_owner_paths):
			return true
	return false


func _cache_link(brick: Resource, ids: Array[String], paths: Array[NodePath]) -> void:
	paths.resize(ids.size())
	var sources: Array[LogicBrickObject] = []
	for i in ids.size():
		sources.append(_resolve_connection_owner(paths, i))
	_links[brick] = {"ids": ids.duplicate(), "paths": paths.duplicate(), "sources": sources}


func _refresh_links() -> void:
	_links_dirty = false
	_brick_lists = [sensors.duplicate(), controllers.duplicate(), actuators.duplicate()]
	var old_sensors := _sensor_map
	var old_controllers := _controller_map
	var old_actuators := _actuator_map
	var old_state := _runtime_state
	var old_links := _links
	_sensor_map = {}
	_controller_map = {}
	_actuator_map = {}
	_runtime_state = {}
	_links = {}
	_sensor_controller_masks = {}
	_ctrl_to_actuators.clear()
	_prop_map.clear()
	for p in properties:
		if p:
			_prop_map[p.name] = p
	for s in sensors:
		if not s:
			continue
		_sensor_map[s.id] = s
		if old_sensors.get(s.id) == s:
			_runtime_state[s.id] = old_state[s.id]
		else:
			s.reset_runtime()
			_runtime_state[s.id] = {}
			BrickImpl.setup_sensor(self, s, _runtime_state[s.id])
	for c in controllers:
		if not c:
			continue
		_controller_map[c.id] = c
		_ctrl_to_actuators[c.id] = []
		_cache_link(c, c.sensor_ids, c.sensor_owner_paths)
		for i in c.sensor_ids.size():
			if _links[c].sources[i] == self:
				var sid := c.sensor_ids[i]
				_sensor_controller_masks[sid] = int(_sensor_controller_masks.get(sid, 0)) | c.state_mask
		if old_controllers.get(c.id) != c or old_links.get(c) != _links[c]:
			c.reset_runtime()
	for a in actuators:
		if not a:
			continue
		_actuator_map[a.id] = a
		_cache_link(a, a.controller_ids, a.controller_owner_paths)
		if old_actuators.get(a.id) == a:
			_runtime_state[a.id] = old_state[a.id]
		else:
			a.reset_runtime()
			_actuator_owners[a.id] = {}
			_runtime_state[a.id] = {}
			BrickImpl.setup_actuator(self, a, _runtime_state[a.id])
		for i in a.controller_ids.size():
			var cid := a.controller_ids[i]
			if _links[a].sources[i] == self and _controller_map.has(cid):
				_ctrl_to_actuators[cid].append(a)
		var owners: Dictionary = _actuator_owners[a.id]
		for cid in owners.keys():
			if cid == "_direct":
				continue
			var c: LogicBrickController = _controller_map.get(cid)
			if not c or old_controllers.get(cid) != c or old_links.get(c) != _links[c] or not _ctrl_to_actuators[cid].has(a):
				owners.erase(cid)
	for id in old_actuators:
		var removed: LogicBrickActuator = old_actuators[id]
		if removed != _actuator_map.get(id):
			if removed.active:
				removed.active = false
				BrickImpl.on_actuator_deactivate(self, removed, old_state[id])
			if not _actuator_map.has(id):
				_actuator_owners.erase(id)


func _evaluate_sensors(delta: float) -> void:
	for s in sensors:
		if s == null:
			continue
		var state: Dictionary = _runtime_state.get(s.id, {})
		var linked_mask := int(_sensor_controller_masks.get(s.id, 0))
		var state_eligible := linked_mask == 0 or (linked_mask & active_states) != 0
		if not state_eligible:
			state["_triggered"] = false
			s.triggered = false
			s.positive = false
			s.prev_raw = false
			s.status = LogicBrickSensor.STATUS_NONE
			continue
		var available := not s.muted and (s.type not in ["collision", "near", "radar", "ray", "armature", "message"] or resolve_target() != null)
		var raw: bool = available and BrickImpl.eval_sensor(self, s, delta, state)
		if available and s.invert:
			raw = not raw

		var raw_rising: bool = raw and not s.prev_raw
		var raw_falling: bool = not raw and s.prev_raw
		s.prev_raw = raw
		s.prev_positive = s.positive

		var triggered := false
		if s.tap:
			# Release the tap on the next tick, even when the input stays held.
			s.positive = raw_rising
			triggered = s.positive != s.prev_positive
			s.skip_counter = 0
			if s.positive:
				s.status = LogicBrickSensor.STATUS_JUST_ACTIVATED
			elif s.prev_positive:
				s.status = LogicBrickSensor.STATUS_JUST_DEACTIVATED
			else:
				s.status = LogicBrickSensor.STATUS_NONE
		else:
			if raw_rising:
				s.positive = true
				s.status = LogicBrickSensor.STATUS_JUST_ACTIVATED
				s.skip_counter = 0
				triggered = true
			elif raw_falling:
				s.positive = false
				s.status = LogicBrickSensor.STATUS_JUST_DEACTIVATED
				s.skip_counter = 0
				triggered = true
			elif raw:
				s.positive = true
				s.status = LogicBrickSensor.STATUS_ACTIVE
				if s.pulse_true:
					if s.skip_counter >= s.skip:
						s.skip_counter = 0
						triggered = true
					else:
						s.skip_counter += 1
			else:
				s.positive = false
				s.status = LogicBrickSensor.STATUS_NONE
				if s.pulse_false:
					if s.skip_counter >= s.skip:
						s.skip_counter = 0
						triggered = true
					else:
						s.skip_counter += 1

		if s.type == "mouse" and str(s.params.get("event", "")) == "MouseOverAny" and bool(s.params.get("pulse_on_object_change", false)) and bool(state.get("object_changed", false)):
			triggered = true
		if s.type == "collision" and bool(s.params.get("pulse_on_change", false)) and bool(state.get("contact_changed", false)):
			triggered = true
		if s.type == "message" and not (state.get("messages", []) as Array).is_empty():
			# A message batch is an event each tick, even if the sensor was already positive.
			triggered = true

		# Stash trigger flag in runtime state for controller pass
		state["_triggered"] = triggered
		s.triggered = triggered
		if s.type == "keyboard":
			state["key_events"] = _key_events_this_tick.duplicate(true)
			s.key_events = state["key_events"]
		if s.type == "joystick":
			s.joystick_device = int(state.get("joystick_device", -1))
			s.joystick_axes = (state.get("joystick_axes", {}) as Dictionary).duplicate()
			s.joystick_buttons = (state.get("joystick_buttons", {}) as Dictionary).duplicate()
		if s.type == "mouse" and str(s.params.get("event", "")) in ["MouseOver", "MouseOverAny"]:
			s.hovered_object = state.get("hovered_object") as Node
			s.mouse_hit_position = state.get("mouse_hit_position", Vector3.ZERO if resolve_target() is Node3D else Vector2.ZERO)
			s.mouse_hit_normal = state.get("mouse_hit_normal", Vector3.ZERO if resolve_target() is Node3D else Vector2.ZERO)
			s.mouse_position = state.get("mouse_position", Vector2.ZERO)
			s.mouse_ray_direction = state.get("mouse_ray_direction", Vector3.ZERO if resolve_target() is Node3D else Vector2.ZERO)
			s.mouse_uv = state.get("mouse_uv", Vector2.ZERO)
		if s.type == "collision":
			s.hit_object = state.get("hit_object") as Node
			s.hit_objects = []
			for hit_node in state.get("hit_objects", []):
				if hit_node is Node and is_instance_valid(hit_node):
					s.hit_objects.append(hit_node)
		if s.type == "near":
			s.near_object = state.get("near_object") as Node
			s.near_objects = []
			for near_node in state.get("near_objects", []):
				if near_node is Node and is_instance_valid(near_node):
					s.near_objects.append(near_node)
		if s.type == "radar":
			s.radar_origin = state.get("radar_origin", Vector3.ZERO if resolve_target() is Node3D else Vector2.ZERO)
			s.radar_target = state.get("radar_target", Vector3.ZERO if resolve_target() is Node3D else Vector2.ZERO)
			s.radar_objects = []
			for radar_node in state.get("radar_objects", []):
				if radar_node is Node and is_instance_valid(radar_node):
					s.radar_objects.append(radar_node)
		if s.type == "ray":
			s.ray_object = state.get("ray_object") as Node
			s.ray_position = state.get("ray_position", Vector3.ZERO if resolve_target() is Node3D else Vector2.ZERO)
			s.ray_normal = state.get("ray_normal", Vector3.ZERO if resolve_target() is Node3D else Vector2.ZERO)
			s.ray_direction = state.get("ray_direction", Vector3.ZERO if resolve_target() is Node3D else Vector2.ZERO)
		if s.type == "message":
			s.messages = (state.get("messages", []) as Array).duplicate(true)
			s.message_count = s.messages.size()
			s.message_subjects.clear()
			s.message_bodies.clear()
			for message in s.messages:
				s.message_subjects.append(str(message.get("subject", "")))
				s.message_bodies.append(message.get("body", ""))


func _evaluate_controllers(delta: float) -> void:
	# Priority controllers execute first
	var ordered: Array[LogicBrickController] = []
	for c in controllers:
		if c and c.use_priority:
			ordered.append(c)
	for c in controllers:
		if c and not c.use_priority:
			ordered.append(c)

	for c in ordered:
		c.triggered = false
		var entering_state := not c.was_eligible
		c.was_eligible = not c.muted and (c.state_mask & active_states) != 0
		if not c.was_eligible:
			c.active = false
			for item in _ctrl_to_actuators.get(c.id, []):
				var gated_actuator := item as LogicBrickActuator
				if gated_actuator:
					request_deactivate(gated_actuator, c.id)
			continue
		var connected_sensors: Array[LogicBrickSensor] = []
		var any_triggered := false

		for i in c.sensor_ids.size():
			var sensor_owner: LogicBrickObject = _links[c].sources[i]
			if not is_instance_valid(sensor_owner) or not sensor_owner.is_inside_tree():
				continue
			var sid: String = c.sensor_ids[i]
			var s: LogicBrickSensor = sensor_owner._sensor_map.get(sid) as LogicBrickSensor
			if s == null or s.muted:
				continue
			connected_sensors.append(s)
			# A shared sensor can deliver Level to several newly eligible controllers.
			if s.triggered or (entering_state and s.level and not s.tap):
				any_triggered = true

		if connected_sensors.is_empty() or connected_sensors.size() != c.sensor_ids.size():
			c.active = false
			for item in _ctrl_to_actuators.get(c.id, []):
				request_deactivate(item as LogicBrickActuator, c.id)
			continue

		c.triggered = any_triggered
		var linked_acts: Array = _ctrl_to_actuators.get(c.id, [])
		# Boolean and Expression controllers process sensor pulses. Their previous
		# result remains in force between pulses, so actuators can continue stepping.
		if not any_triggered:
			continue

		if c.gate == "GDScript Module" or c.gate == "GDSCRIPT" or c.gate == "Python" or c.gate == "GDScript Script":
			var cont := LogicBrickControllerContext.new()
			cont.owner = self
			cont.controller = c
			cont.delta = delta
			for s in connected_sensors:
				cont.sensor_list.append(s)
				cont.sensors[s.name] = s
				var delivered := s.triggered or (entering_state and s.level and not s.tap)
				cont.sensor_triggered[s.name] = delivered
				if s.type == "keyboard":
					cont.key_events[s.name] = s.key_events.duplicate(true)
				elif s.type == "joystick":
					cont.joystick_readings[s.name] = cont.get_joystick_reading(s)
				elif s.type == "mouse":
					cont.mouse_readings[s.name] = cont.get_mouse_reading(s)
				elif s.type == "collision":
					cont.collision_readings[s.name] = cont.get_collision_reading(s)
				elif s.type == "near":
					cont.near_readings[s.name] = cont.get_near_reading(s)
				elif s.type == "radar":
					cont.radar_readings[s.name] = cont.get_radar_reading(s)
				elif s.type == "ray":
					cont.ray_readings[s.name] = cont.get_ray_reading(s)
				elif s.type == "message":
					cont.message_readings[s.name] = cont.get_message_reading(s)
				if delivered:
					cont.triggered_sensors.append(s)
			for item in linked_acts:
				var a := item as LogicBrickActuator
				if a:
					cont.actuator_list.append(a)
					cont.actuators[a.name] = a
			if c.gate == "GDScript Script":
				_module_loader.call_script_resource(c.script_module, cont)
			else:
				_module_loader.call_module(c.script_module, cont, c.debug_reload)
			c.active = true
		elif c.gate == "Expression":
			var expr := Expression.new()
			var names: PackedStringArray = []
			var values: Array = []
			for i in connected_sensors.size():
				var variable_name := "s%d" % (i + 1)
				names.append(variable_name)
				values.append(connected_sensors[i].positive)
			var bound_names: Dictionary = {}
			for i in connected_sensors.size():
				var sensor_name := connected_sensors[i].name.strip_edges()
				if sensor_name.is_valid_identifier() and not names.has(sensor_name) and not bound_names.has(sensor_name):
					names.append(sensor_name)
					values.append(connected_sensors[i].positive)
					bound_names[sensor_name] = true
			for property in properties:
				if property == null:
					continue
				var property_name := property.name.strip_edges()
				if property_name.is_valid_identifier() and not names.has(property_name) and not bound_names.has(property_name):
					names.append(property_name)
					values.append(property.value)
					bound_names[property_name] = true
			var parse_error := expr.parse(c.script_module, names)
			var result: Variant = false
			if parse_error == OK:
				result = expr.execute(values, self, false)
			if expr.has_execute_failed():
				push_warning("Logic Bricks Expression controller '%s' failed: %s" % [c.name, expr.get_error_text()])
			c.active = bool(result) if parse_error == OK else false
			for item in linked_acts:
				var a := item as LogicBrickActuator
				if a:
					if c.active:
						request_activate(a, c.id)
					else:
						request_deactivate(a, c.id)
		else:
			var result := _eval_gate(c.gate, connected_sensors)
			c.active = result
			for item in linked_acts:
				var a := item as LogicBrickActuator
				if a == null:
					continue
				if result:
					request_activate(a, c.id)
				else:
					request_deactivate(a, c.id)


func _resolve_connection_owner(paths: Array[NodePath], index: int) -> LogicBrickObject:
	if index >= paths.size() or paths[index].is_empty():
		return self
	var node := get_node_or_null(paths[index])
	if node is LogicBrickObject:
		return node as LogicBrickObject
	return null


# Remote ownership is derived from the current source, so a removed wire
# cannot leave a persistent activation in the local owners dictionary.
func _remote_active(a: LogicBrickActuator) -> bool:
	for i in a.controller_ids.size():
		var source: LogicBrickObject = _links[a].sources[i]
		if not is_instance_valid(source) or source == self or not source.is_inside_tree():
			continue
		var c: LogicBrickController = source._controller_map.get(a.controller_ids[i])
		if c and c.active:
			return true
	return false


func _collect_headers(node: Node, output: Array[LogicBrickObject]) -> void:
	if node is LogicBrickObject:
		output.append(node as LogicBrickObject)
	for child in node.get_children():
		_collect_headers(child, output)


func _eval_gate(gate: String, list: Array[LogicBrickSensor]) -> bool:
	var pos_count := 0
	for s in list:
		if s.positive:
			pos_count += 1
	var total := list.size()

	match gate:
		"AND":
			return pos_count == total
		"OR":
			return pos_count > 0
		"NAND":
			return pos_count != total
		"NOR":
			return pos_count == 0
		"XOR":
			return pos_count > 0 and pos_count < total
		"XNOR":
			return pos_count == 0 or pos_count == total
	return false


func _evaluate_actuators(delta: float) -> void:
	_moving_bodies.clear()

	for a in actuators:
		if a == null:
			continue
		var owners_dict: Dictionary = _actuator_owners.get(a.id, {})
		a.prev_active = a.active
		_actuator_host = resolve_target(a)
		a.active = not a.muted and _actuator_host != null and (not owners_dict.is_empty() or _remote_active(a))
		var state: Dictionary = _runtime_state.get(a.id, {})

		if a.active and not a.prev_active:
			BrickImpl.on_actuator_activate(self, a, state)
		if a.active:
			BrickImpl.step_actuator(self, a, delta, state)
		elif a.prev_active and not a.active:
			BrickImpl.on_actuator_deactivate(self, a, state)

		_actuator_host = null

	for body in _moving_bodies:
		if is_instance_valid(body) and body.is_inside_tree():
			body.move_and_slide()

	if EngineDebugger.is_active():
		_debug_time += delta
		var active: Array = []
		for sensor in sensors:
			if sensor and sensor.positive: active.append(sensor.id)
		for controller in controllers:
			if controller and controller.active: active.append(controller.id)
		for actuator in actuators:
			if actuator and actuator.active: active.append(actuator.id)
		if active != _last_debug or _debug_time >= 1.0:
			_last_debug = active
			_debug_time = 0.0
			var scene := get_tree().current_scene
			if scene and (scene == self or scene.is_ancestor_of(self)):
				EngineDebugger.send_message("logic_bricks:activity", [scene.scene_file_path, str(scene.get_path_to(self)), active])
