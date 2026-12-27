@tool
class_name LogicBrickLogicPanel
extends PanelContainer

const Preset := preload("res://addons/logic_bricks/core/logic_brick_preset.gd")
const BrickImpl := preload("res://addons/logic_bricks/impl/logic_brick_impl.gd")

enum OptionId {
	COPY_BRICKS_SELECTED,
	COPY_PROPS_SELECTED_REPLACE,
	COPY_PROPS_SELECTED_MERGE,
	COPY_BRICKS_CLIPBOARD,
	PASTE_BRICKS_CLIPBOARD,
	COPY_PROPS_CLIPBOARD,
	PASTE_PROPS_CLIPBOARD,
	CLEAR_BRICKS,
	CLEAR_PROPS,
}

signal add_requested(parent: Node)
signal unpinned
var candidate: Node
var pin := Button.new()
var _add_logic := Button.new()
var _mode := OptionButton.new()
var _pick := Button.new()
var _columns: Control
var _activity := {}

var undo_redo: EditorUndoRedoManager
var _target: LogicBrickObject = null
var _selected_headers: Array[LogicBrickObject] = []

# Cross-scene clipboard
static var _clip_sensors: Array[LogicBrickSensor] = []
static var _clip_controllers: Array[LogicBrickController] = []
static var _clip_actuators: Array[LogicBrickActuator] = []
static var _clip_properties: Array[LogicBrickProperty] = []

# UI references
var _title_label: Label
var _props_toggle_btn: Button
var _props_panel: PanelContainer
var _props_list: VBoxContainer
var _sensor_list: VBoxContainer
var _ctrl_list: VBoxContainer
var _act_list: VBoxContainer
var _sensor_scroll: ScrollContainer
var _ctrl_scroll: ScrollContainer
var _act_scroll: ScrollContainer
var _wire_overlay: LogicBrickWireOverlay
var _options_btn: MenuButton
var _status_label: Label

# Card lookup for wiring
var _sensor_cards: Dictionary = {} # id -> LogicBrickBrickCard
var _ctrl_cards: Dictionary = {}   # id -> LogicBrickBrickCard
var _act_cards: Dictionary = {}    # id -> LogicBrickBrickCard
var _brick_owners: Dictionary = {} # kind:id -> LogicBrickObject

# Wiring interaction state
var _selected_pin: Dictionary = {} # {side, kind, id}
var _dragging_wire: bool = false
var _drag_pin: Dictionary = {}
var _ui_built: bool = false


func _ready() -> void:
	if not _ui_built:
		_build_ui()


func set_target(active: LogicBrickObject, all_selected: Array[LogicBrickObject]) -> void:
	if not _ui_built:
		_build_ui()
	_target = active
	_selected_headers = all_selected
	_clear_wire_selection()
	_refresh_all()


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and event.is_command_or_control_pressed() and event.keycode == KEY_D:
		var focus := get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit: return
		var hovered := get_viewport().gui_get_hovered_control()
		while hovered and not hovered is LogicBrickBrickCard:
			hovered = hovered.get_parent_control()
		if hovered and is_ancestor_of(hovered):
			get_viewport().set_input_as_handled()
			_edit_card("duplicate", "", hovered)
			return
	if not visible or _target == null or _wire_overlay == null:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging_wire:
			var from_pos := _get_pin_pos(_drag_pin["side"], _drag_pin["card"])
			_wire_overlay.update_drag_line(true, from_pos, mm.global_position, _pin_color(_drag_pin["kind"]))
		else:
			_wire_overlay.update_hover(mm.global_position)

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if not _selected_pin.is_empty() or _dragging_wire:
				_clear_wire_selection()
				_set_status("Wire selection cancelled")
			elif _wire_overlay.get_global_rect().has_point(mb.global_position):
				if _wire_overlay.try_remove_wire_at(mb.global_position):
					get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _dragging_wire:
			_finish_wire_drag(mb.global_position)


# ==============================================================================
# UI CONSTRUCTION
# ==============================================================================

func _build_ui() -> void:
	_ui_built = true
	custom_minimum_size = Vector2(0, 260)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	# Toolbar
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	root.add_child(toolbar)

	_title_label = Label.new()
	_title_label.text = "No Logic Brick Object Selected"
	toolbar.add_child(_title_label)
	_add_logic.text = "Add Logic Bricks"
	_add_logic.pressed.connect(func() -> void: add_requested.emit(candidate))
	toolbar.add_child(_add_logic)
	for mode in ["Parent", "Self", "Custom Node"]:
		_mode.add_item(mode)
	_mode.item_selected.connect(func(i: int) -> void:
		_undo_set_target_prop("target_mode", _target.target_mode, _mode.get_item_text(i), "Change Logic Target")
		if i == 2 and _target.target_node.is_empty(): _pick.pressed.emit()
	)
	toolbar.add_child(_mode)
	_pick.text = "Pick Node"
	_pick.pressed.connect(func() -> void:
		var source := _target
		LogicBrickBrickCard.pick_node(self, source, func(path: NodePath) -> void:
			if source == _target: _undo_set_target_prop("target_node", source.target_node, path, "Pick Logic Target")
		)
	)
	toolbar.add_child(_pick)
	pin.text = "Pin"
	pin.tooltip_text = "Keep editing this selection"
	pin.toggle_mode = true
	pin.toggled.connect(func(on: bool) -> void:
		if not on: unpinned.emit()
	)
	toolbar.add_child(pin)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(spacer)

	_props_toggle_btn = Button.new()
	_props_toggle_btn.text = "Properties"
	_props_toggle_btn.toggle_mode = true
	_props_toggle_btn.button_pressed = true
	_props_toggle_btn.toggled.connect(func(v: bool) -> void:
		_props_panel.visible = v
		call_deferred("_redraw_wires")
	)
	toolbar.add_child(_props_toggle_btn)

	_options_btn = MenuButton.new()
	_options_btn.text = "Options ▾"
	var opt_pop := _options_btn.get_popup()
	opt_pop.add_item("Copy Logic Bricks to Selected", OptionId.COPY_BRICKS_SELECTED)
	opt_pop.add_item("Copy Properties to Selected (Replace)", OptionId.COPY_PROPS_SELECTED_REPLACE)
	opt_pop.add_item("Copy Properties to Selected (Merge)", OptionId.COPY_PROPS_SELECTED_MERGE)
	opt_pop.add_separator()
	opt_pop.add_item("Copy Logic Bricks (Clipboard)", OptionId.COPY_BRICKS_CLIPBOARD)
	opt_pop.add_item("Paste Logic Bricks (Clipboard)", OptionId.PASTE_BRICKS_CLIPBOARD)
	opt_pop.add_item("Copy Properties (Clipboard)", OptionId.COPY_PROPS_CLIPBOARD)
	opt_pop.add_item("Paste Properties (Clipboard)", OptionId.PASTE_PROPS_CLIPBOARD)
	opt_pop.add_separator()
	opt_pop.add_item("Clear All Bricks", OptionId.CLEAR_BRICKS)
	opt_pop.add_item("Clear All Properties", OptionId.CLEAR_PROPS)
	opt_pop.add_separator()
	opt_pop.add_item("Save Brick Preset?", 100)
	opt_pop.add_item("Load Preset (Replace Bricks and Properties)?", 101)
	opt_pop.id_pressed.connect(_on_option_selected)
	toolbar.add_child(_options_btn)

	# Main split area: Properties | (3 Logic Columns + Wire Overlay)
	var main_hbox := HBoxContainer.new()
	main_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_hbox.add_theme_constant_override("separation", 6)
	root.add_child(main_hbox)
	_columns = main_hbox

	# Properties sidebar
	_props_panel = PanelContainer.new()
	_props_panel.custom_minimum_size = Vector2(230, 0)
	main_hbox.add_child(_props_panel)

	var props_vbox := VBoxContainer.new()
	_props_panel.add_child(props_vbox)

	var props_hdr := HBoxContainer.new()
	props_vbox.add_child(props_hdr)
	var p_lbl := Label.new()
	p_lbl.text = "PROPERTIES"
	p_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	props_hdr.add_child(p_lbl)

	var add_prop_btn := MenuButton.new()
	add_prop_btn.text = "+ Add"
	var pp := add_prop_btn.get_popup()
	pp.add_item("Bool", TYPE_BOOL)
	pp.add_item("Int", TYPE_INT)
	pp.add_item("Float", TYPE_FLOAT)
	pp.add_item("String", TYPE_STRING)
	pp.add_item("Vector2", TYPE_VECTOR2)
	pp.add_item("Vector3", TYPE_VECTOR3)
	pp.id_pressed.connect(_on_add_property)
	props_hdr.add_child(add_prop_btn)

	var props_scroll := ScrollContainer.new()
	props_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	props_vbox.add_child(props_scroll)
	_props_list = VBoxContainer.new()
	_props_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_props_list.add_theme_constant_override("separation", 4)
	props_scroll.add_child(_props_list)

	# Wrapper holding the 3 columns + wire overlay on top
	var brick_area := Control.new()
	brick_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brick_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brick_area.clip_contents = true
	brick_area.resized.connect(func() -> void: call_deferred("_redraw_wires"))
	main_hbox.add_child(brick_area)

	var cols := HBoxContainer.new()
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.add_theme_constant_override("separation", 28) # Gap for clean Bezier wires
	brick_area.add_child(cols)

	# Sensor column
	var s_res := _make_brick_column("SENSORS", BrickImpl.SENSOR_SCHEMAS, _on_add_sensor)
	cols.add_child(s_res["panel"])
	_sensor_scroll = s_res["scroll"]
	_sensor_list = s_res["list"]

	# Controller column
	var c_res := _make_controller_column()
	cols.add_child(c_res["panel"])
	_ctrl_scroll = c_res["scroll"]
	_ctrl_list = c_res["list"]

	# Actuator column
	var a_res := _make_brick_column("ACTUATORS", BrickImpl.ACTUATOR_SCHEMAS, _on_add_actuator)
	cols.add_child(a_res["panel"])
	_act_scroll = a_res["scroll"]
	_act_list = a_res["list"]

	# Wire overlay sits directly over all 3 brick columns
	_wire_overlay = LogicBrickWireOverlay.new()
	_wire_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wire_overlay.wire_remove_requested.connect(_on_wire_remove_requested)
	brick_area.add_child(_wire_overlay)

	# Re-render wires when any column scrolls
	for sc in [_sensor_scroll, _ctrl_scroll, _act_scroll]:
		sc.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: call_deferred("_redraw_wires"))

	# Status bar
	_status_label = Label.new()
	_status_label.text = "Click or drag pins to wire | Right-click a wire to remove"
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.modulate = Color(0.75, 0.80, 0.85)
	root.add_child(_status_label)


func _make_brick_column(title: String, schemas: Dictionary, add_cb: Callable) -> Dictionary:
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var hdr := HBoxContainer.new()
	panel.add_child(hdr)
	var lbl := Label.new()
	lbl.text = title
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(lbl)

	var add_btn := MenuButton.new()
	add_btn.text = "+ Add"
	var pop := add_btn.get_popup()
	pop.allow_search = true
	add_btn.tooltip_text = "Open and type to find a brick"
	var keys := schemas.keys()
	keys.sort()
	for i in keys.size():
		var k: String = str(keys[i])
		var label: String = str((schemas[k] as Dictionary).get("label", k))
		pop.add_item(label, i)
		pop.set_item_metadata(i, k)
	pop.id_pressed.connect(func(id: int) -> void:
		add_cb.call(str(pop.get_item_metadata(id)))
	)
	hdr.add_child(add_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	return {"panel": panel, "scroll": scroll, "list": list}


func _make_controller_column() -> Dictionary:
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var hdr := HBoxContainer.new()
	panel.add_child(hdr)
	var lbl := Label.new()
	lbl.text = "CONTROLLERS"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(lbl)

	var add_btn := MenuButton.new()
	add_btn.text = "+ Add"
	var pop := add_btn.get_popup()
	pop.allow_search = true
	add_btn.tooltip_text = "Open and type to find a brick"
	for i in LogicBrickController.GATES.size():
		pop.add_item(LogicBrickController.GATES[i], i)
	pop.id_pressed.connect(func(idx: int) -> void:
		_on_add_controller(LogicBrickController.GATES[idx])
	)
	hdr.add_child(add_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	return {"panel": panel, "scroll": scroll, "list": list}


# ==============================================================================
# REFRESH & WIRE RENDERING
# ==============================================================================

func _refresh_all() -> void:
	for c in _props_list.get_children():
		c.queue_free()
	for c in _sensor_list.get_children():
		c.queue_free()
	for c in _ctrl_list.get_children():
		c.queue_free()
	for c in _act_list.get_children():
		c.queue_free()
	_sensor_cards.clear()
	_ctrl_cards.clear()
	_act_cards.clear()
	_brick_owners.clear()

	var ready_target := is_instance_valid(_target) and _target.is_inside_tree()
	_columns.visible = ready_target
	_add_logic.visible = not ready_target and is_instance_valid(candidate)
	for control in [_mode, pin, _props_toggle_btn, _options_btn, _status_label]:
		control.visible = ready_target
	_pick.visible = ready_target and _target.target_mode == "Custom Node"
	if not ready_target:
		_title_label.text = str(candidate.name) if is_instance_valid(candidate) else "Select a node"
		_wire_overlay.set_wires([])
		return

	var multi_info := ""
	if _selected_headers.size() > 1:
		multi_info = "  (+%d selected)" % (_selected_headers.size() - 1)
	_mode.select(["Parent", "Self", "Custom Node"].find(_target.target_mode))
	var host := _target.resolve_target()
	_title_label.text = "Target: %s%s" % [str(host.name) if host else "Missing node", multi_info]
	_title_label.tooltip_text = str(_target.get_path())
	_status_label.text = "Drag between pins to connect. Right-click a wire to remove it." if host else "Choose a valid target node."

	# Properties
	for i in _target.properties.size():
		var prop := _target.properties[i]
		if prop == null:
			continue
		_props_list.add_child(_build_property_row(i, prop))

	# Sensors
	var shown_headers := _selected_headers if not _selected_headers.is_empty() else [_target]
	for header in shown_headers:
		if not is_instance_valid(header):
			continue
		for s in header.sensors:
			if s == null:
				continue
			var card := LogicBrickBrickCard.new()
			card.logic = header
			card.setup_sensor(s)
			card.set_meta("logic_brick_owner", header)
			card.set_meta("logic_brick_id", s.id)
			_connect_card(card)
			_sensor_list.add_child(card)
			_sensor_cards[_brick_key(header, s.id)] = card

	# Controllers
	for header in shown_headers:
		if not is_instance_valid(header):
			continue
		for c in header.controllers:
			if c == null:
				continue
			var card := LogicBrickBrickCard.new()
			card.logic = header
			card.setup_controller(c)
			card.set_meta("logic_brick_owner", header)
			card.set_meta("logic_brick_id", c.id)
			_connect_card(card)
			_ctrl_list.add_child(card)
			_ctrl_cards[_brick_key(header, c.id)] = card

	# Actuators
	for header in shown_headers:
		if not is_instance_valid(header):
			continue
		for a in header.actuators:
			if a == null:
				continue
			var card := LogicBrickBrickCard.new()
			card.logic = header
			card.setup_actuator(a)
			card.set_meta("logic_brick_owner", header)
			card.set_meta("logic_brick_id", a.id)
			_connect_card(card)
			_act_list.add_child(card)
			_act_cards[_brick_key(header, a.id)] = card

	call_deferred("_redraw_wires")


func _connect_card(card: LogicBrickBrickCard) -> void:
	card.pin_clicked.connect(func(side: String, kind: String, id: String) -> void: _on_pin_clicked(side, kind, id, card))
	card.pin_drag_started.connect(func(side: String, kind: String, id: String) -> void: _on_pin_drag_started(side, kind, id, card))
	card.pin_drag_released.connect(_finish_wire_drag)
	card.edit_requested.connect(_edit_card.bind(card))
	card.removed.connect(_on_brick_removed.bind(card.get_meta("logic_brick_owner")))
	card.brick_renamed.connect(_on_brick_renamed.bind(card.get_meta("logic_brick_owner")))
	card.field_changed.connect(_on_brick_field_changed.bind(card.get_meta("logic_brick_owner")))
	card.param_changed.connect(_on_brick_param_changed.bind(card.get_meta("logic_brick_owner")))
	card.open_script_requested.connect(_on_open_script_requested)
	card.layout_changed.connect(func() -> void: call_deferred("_redraw_wires"))


func _redraw_wires() -> void:
	if not is_inside_tree() or not is_instance_valid(_wire_overlay) or not is_instance_valid(_target):
		return
	# Wait until Godot has completed the current layout pass so pin rectangles
	# reflect their final positions after cards or columns resize.
	await get_tree().process_frame
	if not is_instance_valid(_wire_overlay) or not is_instance_valid(_target) or not is_inside_tree():
		return
	var inv := _wire_overlay.get_global_transform().affine_inverse()
	var wires: Array[Dictionary] = []
	var shown_headers := _selected_headers if not _selected_headers.is_empty() else [_target]
	for header in shown_headers:
		if not is_instance_valid(header): continue
		for c in header.controllers:
			var c_key := _brick_key(header, c.id) if c else ""
			if c == null or not _ctrl_cards.has(c_key):
				continue
			var c_card: LogicBrickBrickCard = _ctrl_cards[c_key]
			var c_in: Vector2 = inv * c_card.get_in_pin_global_center()
			for i in c.sensor_ids.size():
				var sid: String = c.sensor_ids[i]
				var sensor_owner: LogicBrickObject = header
				if i < c.sensor_owner_paths.size() and not c.sensor_owner_paths[i].is_empty():
					sensor_owner = header.get_node_or_null(c.sensor_owner_paths[i]) as LogicBrickObject
				var s_key := _brick_key(sensor_owner, sid) if sensor_owner else ""
				if sensor_owner == null or not _sensor_cards.has(s_key):
					continue
				var s_card: LogicBrickBrickCard = _sensor_cards[s_key]
				var s_out: Vector2 = inv * s_card.get_out_pin_global_center()
				wires.append({"from_kind":"S", "from_id":sid, "to_kind":"C", "to_id":c.id, "from_owner_id":sensor_owner.get_instance_id(), "to_owner_id":header.get_instance_id(), "p0":s_out, "p1":c_in, "color":Color(0.35, 0.85, 1.0, 0.90)})
	for header in shown_headers:
		if not is_instance_valid(header): continue
		for a in header.actuators:
			var a_key := _brick_key(header, a.id) if a else ""
			if a == null or not _act_cards.has(a_key):
				continue
			var a_card: LogicBrickBrickCard = _act_cards[a_key]
			var a_in: Vector2 = inv * a_card.get_in_pin_global_center()
			for i in a.controller_ids.size():
				var cid: String = a.controller_ids[i]
				var controller_owner: LogicBrickObject = header
				if i < a.controller_owner_paths.size() and not a.controller_owner_paths[i].is_empty():
					controller_owner = header.get_node_or_null(a.controller_owner_paths[i]) as LogicBrickObject
				var c_key := _brick_key(controller_owner, cid) if controller_owner else ""
				if controller_owner == null or not _ctrl_cards.has(c_key):
					continue
				var c_card2: LogicBrickBrickCard = _ctrl_cards[c_key]
				var c_out: Vector2 = inv * c_card2.get_out_pin_global_center()
				wires.append({"from_kind":"C", "from_id":cid, "to_kind":"A", "to_id":a.id, "from_owner_id":controller_owner.get_instance_id(), "to_owner_id":header.get_instance_id(), "p0":c_out, "p1":a_in, "color":Color(0.95, 0.65, 0.25, 0.90)})

	_wire_overlay.set_wires(wires)
	_update_activity()


func _build_property_row(index: int, prop: LogicBrickProperty) -> Control:
	var panel := PanelContainer.new()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var name_edit := LineEdit.new()
	name_edit.text = prop.name
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(t: String) -> void: _edit_property_field(index, "name", t))
	name_edit.focus_exited.connect(func() -> void:
		if name_edit.text != prop.name:
			_edit_property_field(index, "name", name_edit.text)
	)
	top.add_child(name_edit)

	var dbg := CheckBox.new()
	dbg.text = "D"
	dbg.tooltip_text = "Debug Flag"
	dbg.button_pressed = prop.debug
	dbg.toggled.connect(func(v: bool) -> void: _edit_property_field(index, "debug", v))
	top.add_child(dbg)

	var del := Button.new()
	del.text = "×"
	del.flat = true
	del.pressed.connect(func() -> void: _remove_property(index))
	top.add_child(del)

	var bottom := HBoxContainer.new()
	vbox.add_child(bottom)

	var type_opt := OptionButton.new()
	var types := [
		["Bool", TYPE_BOOL],
		["Int", TYPE_INT],
		["Float", TYPE_FLOAT],
		["Str", TYPE_STRING],
		["Vec2", TYPE_VECTOR2],
		["Vec3", TYPE_VECTOR3],
	]
	for i in types.size():
		type_opt.add_item(types[i][0], types[i][1])
		if types[i][1] == prop.type:
			type_opt.select(i)
	type_opt.item_selected.connect(func(idx: int) -> void:
		_change_property_type(index, int(type_opt.get_item_id(idx)))
	)
	bottom.add_child(type_opt)

	match prop.type:
		TYPE_BOOL:
			var chk := CheckBox.new()
			chk.button_pressed = bool(prop.value)
			chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chk.toggled.connect(func(v: bool) -> void: _edit_property_field(index, "value", v))
			bottom.add_child(chk)
		TYPE_INT:
			var sp := SpinBox.new()
			sp.min_value = -1000000
			sp.max_value = 1000000
			sp.step = 1
			sp.value = float(prop.value)
			sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sp.value_changed.connect(func(v: float) -> void: _edit_property_field(index, "value", int(v)))
			bottom.add_child(sp)
		TYPE_FLOAT:
			var spf := SpinBox.new()
			spf.min_value = -1000000.0
			spf.max_value = 1000000.0
			spf.step = 0.01
			spf.value = float(prop.value)
			spf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			spf.value_changed.connect(func(v: float) -> void: _edit_property_field(index, "value", v))
			bottom.add_child(spf)
		TYPE_VECTOR2:
			var v2: Vector2 = prop.value as Vector2 if prop.value is Vector2 else Vector2.ZERO
			var s2x := SpinBox.new()
			var s2y := SpinBox.new()
			for s in [s2x, s2y]:
				s.min_value = -10000.0
				s.max_value = 10000.0
				s.step = 0.1
				s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s2x.value = v2.x
			s2y.value = v2.y
			var cb2 := func(_v: float) -> void: _edit_property_field(index, "value", Vector2(s2x.value, s2y.value))
			s2x.value_changed.connect(cb2)
			s2y.value_changed.connect(cb2)
			bottom.add_child(s2x)
			bottom.add_child(s2y)
		TYPE_VECTOR3:
			var v3: Vector3 = prop.value as Vector3 if prop.value is Vector3 else Vector3.ZERO
			var s3x := SpinBox.new()
			var s3y := SpinBox.new()
			var s3z := SpinBox.new()
			for s in [s3x, s3y, s3z]:
				s.min_value = -10000.0
				s.max_value = 10000.0
				s.step = 0.1
				s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s3x.value = v3.x
			s3y.value = v3.y
			s3z.value = v3.z
			var cb3 := func(_v: float) -> void: _edit_property_field(index, "value", Vector3(s3x.value, s3y.value, s3z.value))
			s3x.value_changed.connect(cb3)
			s3y.value_changed.connect(cb3)
			s3z.value_changed.connect(cb3)
			bottom.add_child(s3x)
			bottom.add_child(s3y)
			bottom.add_child(s3z)
		_:
			var le := LineEdit.new()
			le.text = str(prop.value)
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.text_submitted.connect(func(t: String) -> void: _edit_property_field(index, "value", t))
			le.focus_exited.connect(func() -> void:
				if le.text != str(prop.value):
					_edit_property_field(index, "value", le.text)
			)
			bottom.add_child(le)

	return panel


# ==============================================================================
# WIRING INTERACTION
# ==============================================================================

func _on_pin_clicked(side: String, kind: String, brick_id: String, card: LogicBrickBrickCard) -> void:
	var owner: LogicBrickObject = card.get_meta("logic_brick_owner", _target)
	if _selected_pin.is_empty():
		_selected_pin = {"side": side, "kind": kind, "id": brick_id, "owner": owner, "card": card}
		card.set_pin_highlight(side, true)
		_set_status("Select a matching pin to toggle wire (Right-click to cancel)")
		return

	var a := _selected_pin
	var b := {"side": side, "kind": kind, "id": brick_id, "owner": owner, "card": card}
	_clear_wire_selection()
	_try_toggle_wire(a, b)


func _on_pin_drag_started(side: String, kind: String, brick_id: String, card: LogicBrickBrickCard) -> void:
	_dragging_wire = true
	_drag_pin = {"side": side, "kind": kind, "id": brick_id, "owner": card.get_meta("logic_brick_owner", _target), "card": card}
	var from_pos := _get_pin_pos(side, card)
	_wire_overlay.update_drag_line(true, from_pos, from_pos, _pin_color(kind))


func _finish_wire_drag(global_pos: Vector2) -> void:
	if not _dragging_wire:
		return
	var start := _drag_pin
	_dragging_wire = false
	_wire_overlay.update_drag_line(false)

	var hit := _find_pin_at(global_pos)
	if not hit.is_empty() and hit["card"] != start["card"]:
		_clear_wire_selection()
		_try_toggle_wire(start, hit)


func _find_pin_at(global_pos: Vector2) -> Dictionary:
	for value in _sensor_cards.values():
		var sensor_card := value as LogicBrickBrickCard
		if sensor_card.is_point_on_out_pin(global_pos):
			return {"side":"out", "kind":"S", "id":sensor_card.get_meta("logic_brick_id"), "card":sensor_card, "owner":sensor_card.get_meta("logic_brick_owner")}
	for value in _ctrl_cards.values():
		var card := value as LogicBrickBrickCard
		if card.is_point_on_in_pin(global_pos):
			return {"side":"in", "kind":"C", "id":card.get_meta("logic_brick_id"), "card":card, "owner":card.get_meta("logic_brick_owner")}
		if card.is_point_on_out_pin(global_pos):
			return {"side":"out", "kind":"C", "id":card.get_meta("logic_brick_id"), "card":card, "owner":card.get_meta("logic_brick_owner")}
	for value in _act_cards.values():
		var act_card := value as LogicBrickBrickCard
		if act_card.is_point_on_in_pin(global_pos):
			return {"side":"in", "kind":"A", "id":act_card.get_meta("logic_brick_id"), "card":act_card, "owner":act_card.get_meta("logic_brick_owner")}
	return {}


func _try_toggle_wire(p1: Dictionary, p2: Dictionary) -> void:
	if _target == null:
		return

	# Normalize direction to S->C or C->A
	var from_p := p1
	var to_p := p2
	if p1["kind"] == "C" and p2["kind"] == "S":
		from_p = p2
		to_p = p1
	elif p1["kind"] == "A" and p2["kind"] == "C":
		from_p = p2
		to_p = p1

	if from_p["kind"] == "S" and to_p["kind"] == "C":
		var c := _find_owned_brick(to_p.get("owner") as LogicBrickObject, "C", to_p["id"]) as LogicBrickController
		if c == null:
			return
		var old_ids := c.sensor_ids.duplicate()
		var new_ids := old_ids.duplicate()
		var old_paths := c.sensor_owner_paths.duplicate()
		old_paths.resize(old_ids.size())
		var new_paths := old_paths.duplicate()
		var sid: String = from_p["id"]
		var connection_index := _find_connection_index(new_ids, new_paths, sid, to_p.get("owner", _target), from_p.get("owner", _target))
		if connection_index >= 0:
			new_ids.remove_at(connection_index)
			new_paths.remove_at(connection_index)
			_set_status("Disconnected Sensor -> Controller")
		else:
			new_ids.append(sid)
			_set_status("Connected Sensor -> Controller")
			var from_owner: LogicBrickObject = from_p.get("owner", _target)
			var to_owner: LogicBrickObject = to_p.get("owner", _target)
			new_paths.append(to_owner.get_path_to(from_owner) if from_owner != to_owner else NodePath())
		_undo_set_connection(c, "sensor_ids", old_ids, new_ids, "sensor_owner_paths", old_paths, new_paths, "Toggle Sensor Wire")

	elif from_p["kind"] == "C" and to_p["kind"] == "A":
		var a := _find_owned_brick(to_p.get("owner") as LogicBrickObject, "A", to_p["id"]) as LogicBrickActuator
		if a == null:
			return
		var old_ids := a.controller_ids.duplicate()
		var new_ids := old_ids.duplicate()
		var old_paths := a.controller_owner_paths.duplicate()
		old_paths.resize(old_ids.size())
		var new_paths := old_paths.duplicate()
		var cid: String = from_p["id"]
		var connection_index := _find_connection_index(new_ids, new_paths, cid, to_p.get("owner", _target), from_p.get("owner", _target))
		if connection_index >= 0:
			new_ids.remove_at(connection_index)
			new_paths.remove_at(connection_index)
			_set_status("Disconnected Controller -> Actuator")
		else:
			new_ids.append(cid)
			_set_status("Connected Controller -> Actuator")
			var from_owner: LogicBrickObject = from_p.get("owner", _target)
			var to_owner: LogicBrickObject = to_p.get("owner", _target)
			new_paths.append(to_owner.get_path_to(from_owner) if from_owner != to_owner else NodePath())
		_undo_set_connection(a, "controller_ids", old_ids, new_ids, "controller_owner_paths", old_paths, new_paths, "Toggle Actuator Wire")
	else:
		_set_status("Connect Sensor -> Controller or Controller -> Actuator")


func _on_wire_remove_requested(from_kind: String, from_id: String, to_kind: String, to_id: String, from_owner_id: int, to_owner_id: int) -> void:
	if _target == null:
		return
	if from_kind == "S" and to_kind == "C":
		var target_owner := _selected_header_by_id(to_owner_id)
		var source_owner := _selected_header_by_id(from_owner_id)
		var c := _find_owned_brick(target_owner, "C", to_id) as LogicBrickController
		var index := _find_connection_index(c.sensor_ids if c else [], c.sensor_owner_paths if c else [], from_id, target_owner, source_owner)
		if c and index >= 0:
			var old_ids := c.sensor_ids.duplicate()
			var new_ids := old_ids.duplicate()
			var old_paths := c.sensor_owner_paths.duplicate()
			old_paths.resize(old_ids.size())
			var new_paths := old_paths.duplicate()
			new_ids.remove_at(index)
			new_paths.remove_at(index)
			_undo_set_connection(c, "sensor_ids", old_ids, new_ids, "sensor_owner_paths", old_paths, new_paths, "Remove Wire")
			_set_status("Removed Sensor -> Controller wire")
	elif from_kind == "C" and to_kind == "A":
		var target_owner := _selected_header_by_id(to_owner_id)
		var source_owner := _selected_header_by_id(from_owner_id)
		var a := _find_owned_brick(target_owner, "A", to_id) as LogicBrickActuator
		var index := _find_connection_index(a.controller_ids if a else [], a.controller_owner_paths if a else [], from_id, target_owner, source_owner)
		if a and index >= 0:
			var old_ids := a.controller_ids.duplicate()
			var new_ids := old_ids.duplicate()
			var old_paths := a.controller_owner_paths.duplicate()
			old_paths.resize(old_ids.size())
			var new_paths := old_paths.duplicate()
			new_ids.remove_at(index)
			new_paths.remove_at(index)
			_undo_set_connection(a, "controller_ids", old_ids, new_ids, "controller_owner_paths", old_paths, new_paths, "Remove Wire")
			_set_status("Removed Controller -> Actuator wire")


func _find_connection_index(ids: Array[String], paths: Array[NodePath], brick_id: String, target_owner: LogicBrickObject, source_owner: LogicBrickObject) -> int:
	for i in ids.size():
		if ids[i] == brick_id and _resolve_editor_owner(target_owner, paths[i] if i < paths.size() else NodePath()) == source_owner:
			return i
	return -1


func _selected_header_by_id(instance_id: int) -> LogicBrickObject:
	for header in _selected_headers:
		if header and header.get_instance_id() == instance_id:
			return header
	return _target if _target and _target.get_instance_id() == instance_id else null


func _resolve_editor_owner(header: LogicBrickObject, path: NodePath) -> LogicBrickObject:
	if not is_instance_valid(header):
		return null
	if path.is_empty():
		return header
	return header.get_node_or_null(path) as LogicBrickObject


func _clear_wire_selection() -> void:
	if not _selected_pin.is_empty():
		if is_instance_valid(_selected_pin["card"]):
			_selected_pin["card"].set_pin_highlight(_selected_pin["side"], false)
	_selected_pin = {}
	_dragging_wire = false
	if _wire_overlay:
		_wire_overlay.update_drag_line(false)


func _brick_key(header: LogicBrickObject, brick_id: String) -> String:
	return "%d:%s" % [header.get_instance_id(), brick_id]


func _get_pin_pos(side: String, card: LogicBrickBrickCard) -> Vector2:
	if not is_instance_valid(card):
		return Vector2.ZERO
	return card.get_in_pin_global_center() if side == "in" else card.get_out_pin_global_center()


func _pin_color(kind: String) -> Color:
	return Color(0.35, 0.85, 1.0, 0.95) if kind == "S" else Color(0.95, 0.65, 0.25, 0.95)


# ==============================================================================
# UNDO / REDO MUTATIONS
# ==============================================================================

func _mark_dirty(node: LogicBrickObject = null) -> void:
	var n := node if node != null else _target
	if n:
		n.notify_property_list_changed()
	if Engine.is_editor_hint():
		EditorInterface.mark_scene_as_unsaved()


func _undo_set_target_prop(prop_name: String, old_val: Variant, new_val: Variant, action_name: String) -> void:
	if _target == null:
		return
	if undo_redo:
		undo_redo.create_action(action_name, UndoRedo.MERGE_DISABLE, _target)
		undo_redo.add_do_property(_target, prop_name, new_val)
		undo_redo.add_undo_property(_target, prop_name, old_val)
		undo_redo.add_do_method(self, "_after_mutation")
		undo_redo.add_undo_method(self, "_after_mutation")
		undo_redo.commit_action()
	else:
		_target.set(prop_name, new_val)
		_after_mutation()


func _undo_set_res_prop(res: Resource, prop_name: String, old_val: Variant, new_val: Variant, action_name: String, rebuild_ui: bool = true) -> void:
	if _target == null or res == null:
		return
	var cb := "_after_mutation" if rebuild_ui else "_after_silent_mutation"
	if undo_redo:
		undo_redo.create_action(action_name, UndoRedo.MERGE_DISABLE, _target)
		undo_redo.add_do_property(res, prop_name, new_val)
		undo_redo.add_undo_property(res, prop_name, old_val)
		undo_redo.add_do_method(self, cb)
		undo_redo.add_undo_method(self, cb)
		undo_redo.commit_action()
	else:
		res.set(prop_name, new_val)
		call(cb)


func _undo_set_connection(res: Resource, ids_prop: String, old_ids: Array, new_ids: Array, paths_prop: String, old_paths: Array, new_paths: Array, action_name: String) -> void:
	if res == null:
		return
	if undo_redo:
		undo_redo.create_action(action_name, UndoRedo.MERGE_DISABLE, _target)
		undo_redo.add_do_property(res, ids_prop, new_ids)
		undo_redo.add_undo_property(res, ids_prop, old_ids)
		undo_redo.add_do_property(res, paths_prop, new_paths)
		undo_redo.add_undo_property(res, paths_prop, old_paths)
		undo_redo.add_do_method(self, "_after_mutation")
		undo_redo.add_undo_method(self, "_after_mutation")
		undo_redo.commit_action()
	else:
		res.set(ids_prop, new_ids)
		res.set(paths_prop, new_paths)
		_after_mutation()


func _after_mutation() -> void:
	_mark_dirty()
	_refresh_all()


func _after_silent_mutation() -> void:
	_mark_dirty()
	call_deferred("_redraw_wires")


# --- Brick CRUD ---

func _on_add_sensor(type_key: String) -> void:
	if _target == null:
		return
	var s := LogicBrickResources.make_sensor(type_key, _target.sensors)
	var old_arr: Array[LogicBrickSensor] = _target.sensors.duplicate()
	var new_arr: Array[LogicBrickSensor] = _target.sensors.duplicate()
	new_arr.append(s)
	_undo_set_target_prop("sensors", old_arr, new_arr, "Add Sensor")


func _on_add_controller(gate: String) -> void:
	if _target == null:
		return
	var c := LogicBrickResources.make_controller(gate, _target.controllers)
	var old_arr: Array[LogicBrickController] = _target.controllers.duplicate()
	var new_arr: Array[LogicBrickController] = _target.controllers.duplicate()
	new_arr.append(c)
	_undo_set_target_prop("controllers", old_arr, new_arr, "Add Controller")


func _on_add_actuator(type_key: String) -> void:
	if _target == null:
		return
	var a := LogicBrickResources.make_actuator(type_key, _target.actuators)
	var old_arr: Array[LogicBrickActuator] = _target.actuators.duplicate()
	var new_arr: Array[LogicBrickActuator] = _target.actuators.duplicate()
	new_arr.append(a)
	_undo_set_target_prop("actuators", old_arr, new_arr, "Add Actuator")


func _delete_change(obj: Object, field: String, value: Array) -> void:
	if undo_redo:
		undo_redo.add_do_property(obj, field, value)
		undo_redo.add_undo_property(obj, field, obj.get(field).duplicate())
	else:
		obj.set(field, value)


func _on_brick_removed(kind: String, brick_id: String, header: LogicBrickObject) -> void:
	var brick := _find_owned_brick(header, kind, brick_id)
	if brick == null:
		return
	if undo_redo:
		undo_redo.create_action("Delete Brick", UndoRedo.MERGE_DISABLE, header)
	var field: String = {"S":"sensors", "C":"controllers", "A":"actuators"}[kind]
	var remaining: Array = header.get(field).duplicate()
	remaining.erase(brick)
	_delete_change(header, field, remaining)
	if kind != "A":
		var root: Node = header
		while root.get_parent() and root != root.get_tree().edited_scene_root and not (root.get_parent() is Window):
			root = root.get_parent()
		var headers: Array[LogicBrickObject] = []
		header._collect_headers(root, headers)
		var prefix := "sensor" if kind == "S" else "controller"
		for target in headers:
			var links: Array = target.controllers if kind == "S" else target.actuators
			for link in links:
				if not link:
					continue
				var ids: Array[String] = link.get(prefix + "_ids").duplicate()
				var paths: Array[NodePath] = link.get(prefix + "_owner_paths").duplicate()
				paths.resize(ids.size())
				var count := ids.size()
				for i in range(count - 1, -1, -1):
					if ids[i] == brick_id and _resolve_editor_owner(target, paths[i]) == header:
						ids.remove_at(i)
						paths.remove_at(i)
				if count != ids.size():
					_delete_change(link, prefix + "_ids", ids)
					_delete_change(link, prefix + "_owner_paths", paths)
	if undo_redo:
		undo_redo.add_do_method(self, "_after_mutation")
		undo_redo.add_undo_method(self, "_after_mutation")
		undo_redo.commit_action()
	else:
		_after_mutation()


func _on_brick_renamed(kind: String, brick_id: String, new_name: String, header: LogicBrickObject) -> void:
	var res := _find_owned_brick(header, kind, brick_id)
	if res and str(res.get("name")) != new_name:
		_undo_set_res_prop(res, "name", res.get("name"), new_name, "Rename Brick", false)


func _on_brick_field_changed(kind: String, brick_id: String, field: String, value: Variant, header: LogicBrickObject) -> void:
	var res := _find_owned_brick(header, kind, brick_id)
	if res == null:
		return
	var old_val: Variant = res.get(field)
	if old_val == value:
		return
	var rebuild := field in ["gate", "target_override", "muted"]
	_undo_set_res_prop(res, field, old_val, value, "Edit Brick Field", rebuild)


func _on_brick_param_changed(kind: String, brick_id: String, key: String, value: Variant, header: LogicBrickObject) -> void:
	var res := _find_owned_brick(header, kind, brick_id)
	if res == null:
		return
	var old_params: Dictionary = (res.get("params") as Dictionary).duplicate(true)
	var new_params: Dictionary = old_params.duplicate(true)
	new_params[key] = value
	_undo_set_res_prop(res, "params", old_params, new_params, "Edit Brick Param", key in ["input_mode", "mode", "player_path", "all_keys", "input_type", "value_type", "eval_type"])


# --- Property CRUD ---

func _on_add_property(type_id: int) -> void:
	if _target == null:
		return
	var p := LogicBrickResources.make_property("prop", type_id, _target.properties)
	var old_arr: Array[LogicBrickProperty] = _target.properties.duplicate()
	var new_arr: Array[LogicBrickProperty] = _target.properties.duplicate()
	new_arr.append(p)
	_undo_set_target_prop("properties", old_arr, new_arr, "Add Property")


func _remove_property(index: int) -> void:
	if _target == null or index < 0 or index >= _target.properties.size():
		return
	var old_arr: Array[LogicBrickProperty] = _target.properties.duplicate()
	var new_arr: Array[LogicBrickProperty] = _target.properties.duplicate()
	new_arr.remove_at(index)
	_undo_set_target_prop("properties", old_arr, new_arr, "Remove Property")


func _edit_property_field(index: int, field: String, value: Variant) -> void:
	if _target == null or index < 0 or index >= _target.properties.size():
		return
	var prop := _target.properties[index]
	if prop == null or prop.get(field) == value:
		return
	_undo_set_res_prop(prop, field, prop.get(field), value, "Edit Property", false)


func _change_property_type(index: int, new_type: int) -> void:
	if _target == null or index < 0 or index >= _target.properties.size():
		return
	var prop := _target.properties[index]
	if prop == null or prop.type == new_type:
		return
	if undo_redo:
		undo_redo.create_action("Change Property Type", UndoRedo.MERGE_DISABLE, _target)
		undo_redo.add_do_property(prop, "type", new_type)
		undo_redo.add_do_property(prop, "value", LogicBrickProperty.default_for_type(new_type))
		undo_redo.add_undo_property(prop, "type", prop.type)
		undo_redo.add_undo_property(prop, "value", prop.value)
		undo_redo.add_do_method(self, "_after_mutation")
		undo_redo.add_undo_method(self, "_after_mutation")
		undo_redo.commit_action()
	else:
		prop.type = new_type
		prop.value = LogicBrickProperty.default_for_type(new_type)
		_after_mutation()


# ==============================================================================
# OPTIONS MENU (COPY BRICKS / COPY PROPERTIES / CLIPBOARD / CLEAR)
# ==============================================================================

func _on_option_selected(id: int) -> void:
	if _target == null:
		return

	match id:
		100, 101: _preset_dialog(id == 100)
		OptionId.COPY_BRICKS_SELECTED:
			_copy_bricks_to_selected()
		OptionId.COPY_PROPS_SELECTED_REPLACE:
			_copy_properties_to_selected(false)
		OptionId.COPY_PROPS_SELECTED_MERGE:
			_copy_properties_to_selected(true)
		OptionId.COPY_BRICKS_CLIPBOARD:
			_clip_sensors = _dup_sensors(_target.sensors)
			_clip_controllers = _dup_controllers(_target.controllers)
			_clip_actuators = _dup_actuators(_target.actuators)
			_set_status("Copied logic bricks to clipboard")
		OptionId.PASTE_BRICKS_CLIPBOARD:
			if _clip_sensors.is_empty() and _clip_controllers.is_empty() and _clip_actuators.is_empty():
				_set_status("Clipboard has no logic bricks")
				return
			_apply_bricks_with_undo(_target, _clip_sensors, _clip_controllers, _clip_actuators, "Paste Logic Bricks")
			_set_status("Pasted logic bricks onto '%s'" % _target.name)
		OptionId.COPY_PROPS_CLIPBOARD:
			_clip_properties = _dup_properties(_target.properties)
			_set_status("Copied %d properties to clipboard" % _clip_properties.size())
		OptionId.PASTE_PROPS_CLIPBOARD:
			if _clip_properties.is_empty():
				_set_status("Clipboard has no properties")
				return
			_undo_set_target_prop("properties", _target.properties.duplicate(), _dup_properties(_clip_properties), "Paste Properties")
			_set_status("Pasted properties onto '%s'" % _target.name)
		OptionId.CLEAR_BRICKS:
			var es: Array[LogicBrickSensor] = []
			var ec: Array[LogicBrickController] = []
			var ea: Array[LogicBrickActuator] = []
			_apply_bricks_with_undo(_target, es, ec, ea, "Clear All Bricks")
			_set_status("Cleared all bricks on '%s'" % _target.name)
		OptionId.CLEAR_PROPS:
			var ep: Array[LogicBrickProperty] = []
			_undo_set_target_prop("properties", _target.properties.duplicate(), ep, "Clear All Properties")
			_set_status("Cleared all properties on '%s'" % _target.name)


func _copy_bricks_to_selected() -> void:
	var targets := _other_selected_headers()
	if targets.is_empty():
		_set_status("Select at least two Logic Brick Objects. The last selected is the source.")
		return
	if undo_redo:
		undo_redo.create_action("Copy Logic Bricks to Selected", UndoRedo.MERGE_DISABLE, _target)
	for dst in targets:
		var ns := _dup_sensors(_target.sensors)
		var nc := _dup_controllers(_target.controllers)
		var na := _dup_actuators(_target.actuators)
		if undo_redo:
			undo_redo.add_do_property(dst, "sensors", ns)
			undo_redo.add_do_property(dst, "controllers", nc)
			undo_redo.add_do_property(dst, "actuators", na)
			undo_redo.add_undo_property(dst, "sensors", dst.sensors.duplicate())
			undo_redo.add_undo_property(dst, "controllers", dst.controllers.duplicate())
			undo_redo.add_undo_property(dst, "actuators", dst.actuators.duplicate())
			undo_redo.add_do_method(self, "_mark_dirty", dst)
			undo_redo.add_undo_method(self, "_mark_dirty", dst)
		else:
			dst.sensors = ns
			dst.controllers = nc
			dst.actuators = na
			_mark_dirty(dst)
	if undo_redo:
		undo_redo.commit_action()
	_set_status("Copied bricks from '%s' to %d object(s)" % [_target.name, targets.size()])


func _copy_properties_to_selected(merge_only: bool) -> void:
	var targets := _other_selected_headers()
	if targets.is_empty():
		_set_status("Select at least two Logic Brick Objects. The last selected is the source.")
		return
	if undo_redo:
		undo_redo.create_action("Copy Properties to Selected", UndoRedo.MERGE_DISABLE, _target)
	for dst in targets:
		var old_p: Array[LogicBrickProperty] = dst.properties.duplicate()
		var new_p: Array[LogicBrickProperty] = []
		if merge_only:
			new_p = _dup_properties(dst.properties)
			var existing_names := {}
			for ep in new_p:
				existing_names[ep.name] = true
			for sp in _target.properties:
				if sp and not existing_names.has(sp.name):
					new_p.append(sp.duplicate_clean())
		else:
			new_p = _dup_properties(_target.properties)

		if undo_redo:
			undo_redo.add_do_property(dst, "properties", new_p)
			undo_redo.add_undo_property(dst, "properties", old_p)
			undo_redo.add_do_method(self, "_mark_dirty", dst)
			undo_redo.add_undo_method(self, "_mark_dirty", dst)
		else:
			dst.properties = new_p
			_mark_dirty(dst)
	if undo_redo:
		undo_redo.commit_action()
	_set_status("Copied properties from '%s' to %d object(s)" % [_target.name, targets.size()])


func _apply_bricks_with_undo(dst: LogicBrickObject, s_src: Array[LogicBrickSensor], c_src: Array[LogicBrickController], a_src: Array[LogicBrickActuator], action_name: String, preset: Preset = null) -> void:
	var ns := _dup_sensors(s_src)
	var nc := _dup_controllers(c_src)
	var na := _dup_actuators(a_src)
	if undo_redo:
		undo_redo.create_action(action_name, UndoRedo.MERGE_DISABLE, dst)
		if preset:
			undo_redo.add_do_property(dst, "properties", _dup_properties(preset.properties))
			undo_redo.add_undo_property(dst, "properties", dst.properties.duplicate())
		undo_redo.add_do_property(dst, "sensors", ns)
		undo_redo.add_do_property(dst, "controllers", nc)
		undo_redo.add_do_property(dst, "actuators", na)
		undo_redo.add_undo_property(dst, "sensors", dst.sensors.duplicate())
		undo_redo.add_undo_property(dst, "controllers", dst.controllers.duplicate())
		undo_redo.add_undo_property(dst, "actuators", dst.actuators.duplicate())
		undo_redo.add_do_method(self, "_after_mutation")
		undo_redo.add_undo_method(self, "_after_mutation")
		undo_redo.commit_action()
	else:
		dst.sensors = ns
		dst.controllers = nc
		dst.actuators = na
		_after_mutation()


func _other_selected_headers() -> Array[LogicBrickObject]:
	var out: Array[LogicBrickObject] = []
	for h in _selected_headers:
		if h != null and h != _target and is_instance_valid(h):
			out.append(h)
	return out


func _dup_sensors(src: Array[LogicBrickSensor]) -> Array[LogicBrickSensor]:
	var out: Array[LogicBrickSensor] = []
	for s in src:
		if s:
			out.append(s.duplicate_clean())
	return out


func _dup_controllers(src: Array[LogicBrickController]) -> Array[LogicBrickController]:
	var out: Array[LogicBrickController] = []
	for c in src:
		if c:
			out.append(c.duplicate_clean())
	return out


func _dup_actuators(src: Array[LogicBrickActuator]) -> Array[LogicBrickActuator]:
	var out: Array[LogicBrickActuator] = []
	for a in src:
		if a:
			out.append(a.duplicate_clean())
	return out


func _dup_properties(src: Array[LogicBrickProperty]) -> Array[LogicBrickProperty]:
	var out: Array[LogicBrickProperty] = []
	for p in src:
		if p:
			out.append(p.duplicate_clean())
	return out


# ==============================================================================
# GDSCRIPT CONTROLLER OPEN / CREATE HELPER
# ==============================================================================

func _on_open_script_requested(module_spec: String) -> void:
	if _target == null:
		return
	var loader := LogicBrickModuleLoader.new()
	loader.base_dir = _target.script_base_dir
	var parsed := loader.parse_spec(module_spec)
	if parsed.is_empty():
		_set_status("Enter a valid module spec like 'player.jump' or 'res://scripts/player.gd:jump'")
		return

	var path: String = parsed["path"]
	var func_name: String = parsed["func"]

	if not FileAccess.file_exists(path):
		var abs_dir := ProjectSettings.globalize_path(path.get_base_dir())
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			_set_status("Failed to create script at '%s'" % path)
			return
		f.store_string(
"""extends RefCounted


static func %s(cont: LogicBrickControllerContext) -> void:
	if cont.all_positive():
		for act in cont.actuator_list:
			cont.activate(act)
	else:
		for act in cont.actuator_list:
			cont.deactivate(act)
""" % func_name
		)
		f.close()
		EditorInterface.get_resource_filesystem().scan()
		_set_status("Created '%s' with func '%s'" % [path, func_name])

	var res := load(path)
	if res is Script:
		EditorInterface.set_main_screen_editor("Script")
		EditorInterface.edit_script(res as Script)


# --- Lookups & Status ---

func _find_owned_brick(header: LogicBrickObject, kind: String, id: String) -> Resource:
	if not is_instance_valid(header):
		return null
	match kind:
		"S":
			for item in header.sensors:
				if item and item.id == id: return item
		"C":
			for item in header.controllers:
				if item and item.id == id: return item
		"A":
			for item in header.actuators:
				if item and item.id == id: return item
	return null






func _set_status(msg: String) -> void:
	if _status_label:
		_status_label.text = msg

func _edit_card(command: String, destination: String, card: LogicBrickBrickCard) -> void:
	var header := card.logic
	if not is_instance_valid(header): return
	var field := str({"S":"sensors", "C":"controllers", "A":"actuators"}[card.kind])
	var original: Array = header.get(field)
	var updated := original.duplicate()
	var brick := _find_owned_brick(header, card.kind, card.brick_id)
	var index := original.find(brick)
	if index < 0 or not brick: return
	if command == "frame":
		var source := _brick_key(header, card.brick_id)
		for wire in _wire_overlay._wires:
			var start := "%d:%s" % [wire.from_owner_id, wire.from_id]
			var end := "%d:%s" % [wire.to_owner_id, wire.to_id]
			if source != start and source != end: continue
			for cards in [_sensor_cards, _ctrl_cards, _act_cards]:
				var other: Control = cards.get(end if source == start else start)
				if other:
					var scroll := other.get_parent().get_parent() as ScrollContainer
					if scroll: scroll.ensure_control_visible(other)
		return
	if command == "duplicate":
		var ids := {}
		var names := {}
		for item in original:
			if item:
				ids[item.id] = true
				names[item.name] = true
		var copy: Resource = brick.duplicate_clean()
		copy.id = LogicBrickResources.generate_id(card.kind.to_lower(), ids)
		copy.name = LogicBrickResources.unique_name(brick.name, names)
		updated.insert(index + 1, copy)
	else:
		var to := index + (-1 if command == "up" else 1)
		if command == "move": to = original.find(_find_owned_brick(header, card.kind, destination))
		if to < 0 or to >= updated.size() or to == index: return
		updated.remove_at(index)
		updated.insert(to, brick)
	undo_redo.create_action("Duplicate Brick" if command == "duplicate" else "Reorder Bricks", UndoRedo.MERGE_DISABLE, header)
	undo_redo.add_do_property(header, field, updated)
	undo_redo.add_undo_property(header, field, original)
	undo_redo.add_do_method(self, "_after_mutation")
	undo_redo.add_undo_method(self, "_after_mutation")
	undo_redo.commit_action()


func _preset_dialog(save: bool) -> void:
	var dst := _target
	var dialog := EditorFileDialog.new()
	dialog.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE if save else EditorFileDialog.FILE_MODE_OPEN_FILE
	dialog.access = EditorFileDialog.ACCESS_RESOURCES
	dialog.add_filter("*.tres", "Logic Bricks Preset")
	dialog.title = "Save Brick Preset" if save else "Replace Bricks and Properties from Preset"
	add_child(dialog)
	dialog.canceled.connect(dialog.queue_free)
	dialog.file_selected.connect(func(path: String) -> void:
		dialog.queue_free()
		if not is_instance_valid(dst) or dst != _target: return
		if save:
			var preset := Preset.new()
			preset.sensors = _dup_sensors(dst.sensors)
			preset.controllers = _dup_controllers(dst.controllers)
			preset.actuators = _dup_actuators(dst.actuators)
			preset.properties = _dup_properties(dst.properties)
			var result := ResourceSaver.save(preset, path)
			_set_status("Preset saved" if result == OK else error_string(result))
		else:
			var preset := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Preset
			if not preset:
				_set_status("Choose a Logic Bricks preset")
				return
			_apply_bricks_with_undo(dst, preset.sensors, preset.controllers, preset.actuators, "Load Brick Preset", preset)
	)
	dialog.popup_centered_ratio(0.6)


func show_activity(data: Array) -> void:
	if data.is_empty():
		_activity.clear()
	else:
		var root := EditorInterface.get_edited_scene_root()
		if not root or root.scene_file_path != data[0]: return
		var node := root.get_node_or_null(NodePath(data[1]))
		if not node: return
		_activity[node.get_instance_id()] = data[2]
	if is_inside_tree(): _update_activity()


func _update_activity() -> void:
	var active := {}
	for cards in [_sensor_cards, _ctrl_cards, _act_cards]:
		for key in cards:
			var card: LogicBrickBrickCard = cards[key]
			if not is_instance_valid(card) or not is_instance_valid(card.logic): continue
			var live: bool = card.brick_id in _activity.get(card.logic.get_instance_id(), [])
			card.show_active(live)
			if live: active[key] = true
	_wire_overlay.set_activity(active)
