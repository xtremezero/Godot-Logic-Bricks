@tool
class_name LogicBrickBrickCard
extends PanelContainer

signal pin_clicked(side: String, kind: String, brick_id: String)
signal pin_drag_started(side: String, kind: String, brick_id: String)
signal pin_drag_released(global_pos: Vector2)
signal removed(kind: String, brick_id: String)
signal brick_renamed(kind: String, brick_id: String, new_name: String)
signal field_changed(kind: String, brick_id: String, field: String, value: Variant)
signal param_changed(kind: String, brick_id: String, key: String, value: Variant)
signal open_script_requested(module_spec: String)
signal layout_changed()
signal edit_requested(command: String, destination: String)
var logic: LogicBrickObject
var _brick: Resource
var _badge: Label
var _menu: MenuButton
var _capture: Button


const BrickImpl := preload("res://addons/logic_bricks/impl/logic_brick_impl.gd")

var kind: String = "" # "S", "C", "A"
var brick_id: String = ""

var _in_pin: Button
var _out_pin: Button
var _body: VBoxContainer
var _collapse_btn: Button
var _expanded: bool = true


func setup_sensor(s: LogicBrickSensor) -> void:
	kind = "S"
	brick_id = s.id
	_brick = s
	_expanded = s.expanded
	_build_shell(s.name, s.type.to_upper(), Color(0.24, 0.42, 0.56), false, true)

	# Pulse row
	var pulse_row := HBoxContainer.new()
	pulse_row.add_theme_constant_override("separation", 6)
	_body.add_child(pulse_row)

	var chk_inv := CheckBox.new()
	chk_inv.text = "Inv"
	chk_inv.tooltip_text = "Invert the sensor result"
	chk_inv.button_pressed = s.invert
	chk_inv.toggled.connect(func(v: bool) -> void: field_changed.emit(kind, brick_id, "invert", v))
	pulse_row.add_child(chk_inv)

	var chk_pt := CheckBox.new()
	chk_pt.text = "T+"
	chk_pt.tooltip_text = "TRUE Level Triggering"
	chk_pt.button_pressed = s.pulse_true
	chk_pt.toggled.connect(func(v: bool) -> void: field_changed.emit(kind, brick_id, "pulse_true", v))
	pulse_row.add_child(chk_pt)

	var chk_pf := CheckBox.new()
	chk_pf.text = "F-"
	chk_pf.tooltip_text = "FALSE Level Triggering"
	chk_pf.button_pressed = s.pulse_false
	chk_pf.toggled.connect(func(v: bool) -> void: field_changed.emit(kind, brick_id, "pulse_false", v))
	pulse_row.add_child(chk_pf)

	var chk_tap := CheckBox.new()
	chk_tap.text = "Tap"
	chk_tap.tooltip_text = "Send a one-tick pulse when pressed"
	chk_tap.button_pressed = s.tap
	chk_tap.toggled.connect(func(v: bool) -> void: field_changed.emit(kind, brick_id, "tap", v))
	pulse_row.add_child(chk_tap)

	var chk_level := CheckBox.new()
	chk_level.text = "Level"
	chk_level.tooltip_text = "Send the current sensor state when a controller becomes eligible (Tap takes precedence)"
	chk_level.button_pressed = s.level
	chk_level.toggled.connect(func(v: bool) -> void: field_changed.emit(kind, brick_id, "level", v))
	pulse_row.add_child(chk_level)

	var skip_row := HBoxContainer.new()
	var skip_lbl := Label.new()
	skip_lbl.text = "Skip:"
	skip_lbl.tooltip_text = "Physics ticks between repeated pulses"
	skip_lbl.custom_minimum_size.x = 70
	skip_row.add_child(skip_lbl)
	var skip_spin := SpinBox.new()
	skip_spin.min_value = 0
	skip_spin.max_value = 9999
	skip_spin.step = 1
	skip_spin.value = s.skip
	skip_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_spin.value_changed.connect(func(v: float) -> void: field_changed.emit(kind, brick_id, "skip", int(v)))
	skip_row.add_child(skip_spin)
	_body.add_child(skip_row)

	var schema: Dictionary = BrickImpl.SENSOR_SCHEMAS.get(s.type, {})
	_build_param_editors(schema.get("params", {}), s.params)


func setup_controller(c: LogicBrickController) -> void:
	kind = "C"
	brick_id = c.id
	_brick = c
	_expanded = c.expanded
	_build_shell(c.name, c.gate, Color(0.28, 0.50, 0.34), true, true)

	var gate_row := HBoxContainer.new()
	var gate_lbl := Label.new()
	gate_lbl.text = "Gate:"
	gate_lbl.custom_minimum_size.x = 60
	gate_row.add_child(gate_lbl)

	var gate_opt := OptionButton.new()
	gate_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in LogicBrickController.GATES.size():
		gate_opt.add_item(LogicBrickController.GATES[i], i)
		if LogicBrickController.GATES[i] == c.gate:
			gate_opt.select(i)
	gate_opt.item_selected.connect(func(idx: int) -> void:
		field_changed.emit(kind, brick_id, "gate", LogicBrickController.GATES[idx])
	)
	gate_row.add_child(gate_opt)
	_body.add_child(gate_row)

	var pri_chk := CheckBox.new()
	pri_chk.text = "Priority Execution"
	pri_chk.button_pressed = c.use_priority
	pri_chk.toggled.connect(func(v: bool) -> void: field_changed.emit(kind, brick_id, "use_priority", v))
	_body.add_child(pri_chk)

	var states_row := HBoxContainer.new()
	var states_label := Label.new()
	states_label.text = "State Mask:"
	states_label.custom_minimum_size.x = 96
	states_row.add_child(states_label)
	var states_edit := SpinBox.new()
	states_edit.min_value = 0
	states_edit.max_value = 4294967295
	states_edit.step = 1
	states_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	states_edit.value = c.state_mask
	states_edit.value_changed.connect(func(v: float) -> void: field_changed.emit(kind, brick_id, "state_mask", int(v)))
	states_row.add_child(states_edit)
	_body.add_child(states_row)

	if c.gate == "Expression":
		var expr_lbl := Label.new()
		expr_lbl.text = "Expression (use s1, s2, ... for linked sensors):"
		_body.add_child(expr_lbl)
		var expr_edit := LineEdit.new()
		expr_edit.placeholder_text = "s1 and (s2 or s3)"
		expr_edit.text = c.script_module
		expr_edit.text_submitted.connect(func(t: String) -> void: field_changed.emit(kind, brick_id, "script_module", t))
		expr_edit.focus_exited.connect(func() -> void:
			if expr_edit.text != c.script_module:
				field_changed.emit(kind, brick_id, "script_module", expr_edit.text)
		)
		_body.add_child(expr_edit)
	elif c.gate == "GDScript Module" or c.gate == "GDSCRIPT" or c.gate == "Python" or c.gate == "GDScript Script":
		var mod_lbl := Label.new()
		mod_lbl.text = "GDScript script path (run(context))" if c.gate == "GDScript Script" else "GDScript module (script.func or res://path.gd:func)"
		mod_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(mod_lbl)

		var mod_row := HBoxContainer.new()
		var mod_edit := LineEdit.new()
		mod_edit.placeholder_text = "res://scripts/player.gd" if c.gate == "GDScript Script" else "player.handle_jump"
		mod_edit.text = c.script_module
		mod_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mod_edit.text_submitted.connect(func(t: String) -> void: field_changed.emit(kind, brick_id, "script_module", t))
		mod_edit.focus_exited.connect(func() -> void:
			if mod_edit.text != c.script_module:
				field_changed.emit(kind, brick_id, "script_module", mod_edit.text)
		)
		mod_row.add_child(mod_edit)

		var open_btn := Button.new()
		open_btn.text = "Open/New"
		open_btn.pressed.connect(func() -> void:
			open_script_requested.emit(mod_edit.text)
		)
		mod_row.add_child(open_btn)
		_body.add_child(mod_row)
		if c.gate == "GDScript Module" or c.gate == "GDSCRIPT" or c.gate == "Python":
			var debug_reload_check := CheckBox.new()
			debug_reload_check.text = "Debug Reload"
			debug_reload_check.tooltip_text = "Reload the module when its source file changes"
			debug_reload_check.button_pressed = c.debug_reload
			debug_reload_check.toggled.connect(func(v: bool) -> void: field_changed.emit(kind, brick_id, "debug_reload", v))
			_body.add_child(debug_reload_check)


func setup_actuator(a: LogicBrickActuator) -> void:
	kind = "A"
	brick_id = a.id
	_brick = a
	_expanded = a.expanded
	_build_shell(a.name, a.type.to_upper(), Color(0.58, 0.36, 0.22), true, false)

	if a.type in ["motion", "steering", "visibility", "animation", "sound", "camera", "armature", "edit_object", "parent", "constraint", "filter_2d"]:
		_target_row(a)
	var schema: Dictionary = BrickImpl.ACTUATOR_SCHEMAS.get(a.type, {})
	_build_param_editors(schema.get("params", {}), a.params)


func get_in_pin_global_center() -> Vector2:
	if _in_pin:
		return _in_pin.get_global_rect().get_center()
	return get_global_rect().get_center()


func get_out_pin_global_center() -> Vector2:
	if _out_pin:
		return _out_pin.get_global_rect().get_center()
	return get_global_rect().get_center()


func is_point_on_in_pin(global_pos: Vector2) -> bool:
	return _in_pin != null and _in_pin.get_global_rect().grow(6.0).has_point(global_pos)


func is_point_on_out_pin(global_pos: Vector2) -> bool:
	return _out_pin != null and _out_pin.get_global_rect().grow(6.0).has_point(global_pos)


func set_pin_highlight(side: String, highlighted: bool) -> void:
	var btn := _in_pin if side == "in" else _out_pin
	if btn:
		btn.modulate = Color(1.0, 0.9, 0.2) if highlighted else Color.WHITE


func _build_shell(title_text: String, badge_text: String, tint: Color, has_in: bool, has_out: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.15, 0.17)
	sb.border_color = tint
	sb.set_border_width_all(1)
	sb.border_width_top = 3
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(4)
	add_theme_stylebox_override("panel", sb)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 4)
	add_child(root_vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	root_vbox.add_child(header)

	if has_in:
		_in_pin = _make_pin("in", Color(0.95, 0.72, 0.30))
		header.add_child(_in_pin)

	_collapse_btn = Button.new()
	_collapse_btn.text = "▾" if _expanded else "▸"
	_collapse_btn.flat = true
	_collapse_btn.custom_minimum_size = Vector2(20, 20)
	_collapse_btn.pressed.connect(_on_toggle_collapse)
	header.add_child(_collapse_btn)

	var name_edit := LineEdit.new()
	name_edit.text = title_text
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(t: String) -> void: brick_renamed.emit(kind, brick_id, t))
	name_edit.focus_exited.connect(func() -> void:
		if name_edit.text != title_text and not name_edit.text.strip_edges().is_empty():
			brick_renamed.emit(kind, brick_id, name_edit.text.strip_edges())
	)
	header.add_child(name_edit)

	var badge := Label.new()
	badge.text = badge_text
	badge.modulate = tint.lightened(0.45)
	badge.add_theme_font_size_override("font_size", 11)
	_badge = badge
	header.add_child(badge)
	badge.mouse_filter = Control.MOUSE_FILTER_STOP
	badge.mouse_default_cursor_shape = Control.CURSOR_DRAG
	badge.tooltip_text = "Drag to reorder"
	badge.set_drag_forwarding(_drag_brick, _can_drop_brick, _drop_brick)
	set_drag_forwarding(Callable(), _can_drop_brick, _drop_brick)
	_menu = MenuButton.new()
	_menu.text = "?"
	_menu.tooltip_text = "Brick options"
	var popup := _menu.get_popup()
	popup.add_item("Unmute" if _brick.muted else "Mute", 0)
	popup.add_item("Duplicate    Ctrl+D", 1)
	popup.add_item("Move Up", 2)
	popup.add_item("Move Down", 3)
	popup.add_item("Show Connected Bricks", 4)
	popup.id_pressed.connect(func(i: int) -> void:
		if i == 0: field_changed.emit(kind, brick_id, "muted", not _brick.muted)
		else: edit_requested.emit(["", "duplicate", "up", "down", "frame"][i], "")
	)
	header.add_child(_menu)
	if _brick.muted: modulate.a = 0.5

	var del_btn := Button.new()
	del_btn.text = "×"
	del_btn.flat = true
	del_btn.tooltip_text = "Delete Brick"
	del_btn.pressed.connect(func() -> void: removed.emit(kind, brick_id))
	header.add_child(del_btn)

	if has_out:
		_out_pin = _make_pin("out", Color(0.35, 0.85, 1.0))
		header.add_child(_out_pin)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 3)
	_body.visible = _expanded
	root_vbox.add_child(_body)


func _make_pin(side: String, color: Color) -> Button:
	var btn := Button.new()
	btn.text = "●"
	btn.flat = false
	btn.custom_minimum_size = Vector2(22, 22)
	btn.tooltip_text = "Click or drag to wire"
	btn.add_theme_color_override("font_color", color)
	btn.pressed.connect(func() -> void: pin_clicked.emit(side, kind, brick_id))
	btn.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					pin_drag_started.emit(side, kind, brick_id)
				else:
					pin_drag_released.emit(btn.global_position + mb.position)
	)
	return btn


func _on_toggle_collapse() -> void:
	_expanded = not _expanded
	_body.visible = _expanded
	_collapse_btn.text = "▾" if _expanded else "▸"
	field_changed.emit(kind, brick_id, "expanded", _expanded)
	layout_changed.emit()


func _build_param_editors(param_schema: Dictionary, params: Dictionary) -> void:
	for key in param_schema.keys():
		if not _show_param(key, params): continue
		var meta: Dictionary = param_schema[key]
		var val: Variant = params.get(key, meta.get("default"))
		var lbl_text: String = str(meta.get("label", key))
		var ptype: Variant = meta.get("type")

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_body.add_child(row)

		var lbl := Label.new()
		lbl.text = lbl_text
		lbl.custom_minimum_size.x = 96
		lbl.add_theme_font_size_override("font_size", 11)
		row.add_child(lbl)

		if ptype is String and ptype == "enum":
			var opt := OptionButton.new()
			opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var options: Array = meta.get("options", [])
			for i in options.size():
				opt.add_item(str(options[i]), i)
				if str(options[i]) == str(val):
					opt.select(i)
			opt.item_selected.connect(func(idx: int) -> void:
				param_changed.emit(kind, brick_id, key, str(options[idx]))
			)
			row.add_child(opt)
		elif ptype is String and ptype == "input_action":
			var opt := OptionButton.new()
			opt.fit_to_longest_item = false
			opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_fill_actions(opt, str(val))
			opt.get_popup().about_to_popup.connect(func() -> void: _fill_actions(opt, str(opt.get_item_metadata(opt.selected))))
			opt.item_selected.connect(func(idx: int) -> void: param_changed.emit(kind, brick_id, key, opt.get_item_metadata(idx)))
			row.add_child(opt)
		elif ptype is String and ptype == "keycode":
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.text = OS.get_keycode_string(int(val))
			btn.tooltip_text = "Click, then press a key"
			btn.pressed.connect(func() -> void:
				_capture = btn
				btn.text = "Press a key?"
				btn.grab_focus()
			)
			btn.focus_exited.connect(func() -> void:
				if _capture == btn:
					btn.text = OS.get_keycode_string(int(val))
					_capture = null
			)
			row.add_child(btn)
		elif ptype is int and ptype == TYPE_STRING and (str(key).ends_with("_path") or key in ["prop_name", "anim_name"]):
			_build_choice(row, key, str(val), params)
		elif ptype is String and ptype == "resource_path":
			var le := LineEdit.new()
			le.text = str(val)
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.text_submitted.connect(func(t: String) -> void: param_changed.emit(kind, brick_id, key, t))
			le.focus_exited.connect(func() -> void:
				if le.text != str(val):
					param_changed.emit(kind, brick_id, key, le.text)
			)
			row.add_child(le)
			var browse := Button.new()
			browse.text = "..."
			browse.pressed.connect(func() -> void:
				var fd := EditorFileDialog.new()
				fd.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
				fd.access = EditorFileDialog.ACCESS_RESOURCES
				var flt := str(meta.get("filter", "*"))
				for f in flt.split(","):
					fd.add_filter(f.strip_edges())
				fd.file_selected.connect(func(path: String) -> void:
					le.text = path
					param_changed.emit(kind, brick_id, key, path)
					fd.queue_free()
				)
				fd.canceled.connect(func() -> void: fd.queue_free())
				get_tree().root.add_child(fd)
				fd.popup_centered_ratio(0.5)
			)
			row.add_child(browse)
		elif ptype == TYPE_BOOL:
			var chk := CheckBox.new()
			chk.button_pressed = bool(val)
			chk.toggled.connect(func(v: bool) -> void: param_changed.emit(kind, brick_id, key, v))
			row.add_child(chk)
		elif ptype == TYPE_INT:
			var spin := SpinBox.new()
			spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			spin.min_value = float(meta.get("min", -99999))
			spin.max_value = float(meta.get("max", 99999))
			spin.step = 1
			spin.value = float(val)
			spin.value_changed.connect(func(v: float) -> void: param_changed.emit(kind, brick_id, key, int(v)))
			row.add_child(spin)
		elif ptype == TYPE_FLOAT:
			var spin := SpinBox.new()
			spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			spin.min_value = float(meta.get("min", -99999.0))
			spin.max_value = float(meta.get("max", 99999.0))
			spin.step = 0.01
			spin.value = float(val)
			spin.value_changed.connect(func(v: float) -> void: param_changed.emit(kind, brick_id, key, v))
			row.add_child(spin)
		elif ptype == TYPE_VECTOR3:
			var vec: Vector3 = val as Vector3 if val is Vector3 else Vector3.ZERO
			var holder := HBoxContainer.new()
			holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(holder)
			var sx := _make_vec_spin(vec.x)
			var sy := _make_vec_spin(vec.y)
			var sz := _make_vec_spin(vec.z)
			var emit_v := func(_v: float) -> void:
				param_changed.emit(kind, brick_id, key, Vector3(sx.value, sy.value, sz.value))
			sx.value_changed.connect(emit_v)
			sy.value_changed.connect(emit_v)
			sz.value_changed.connect(emit_v)
			holder.add_child(sx)
			holder.add_child(sy)
			holder.add_child(sz)
		elif ptype == TYPE_VECTOR2:
			var vec2: Vector2 = val as Vector2 if val is Vector2 else Vector2.ZERO
			var holder2 := HBoxContainer.new()
			holder2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(holder2)
			var s2x := _make_vec_spin(vec2.x)
			var s2y := _make_vec_spin(vec2.y)
			var emit_v2 := func(_v: float) -> void:
				param_changed.emit(kind, brick_id, key, Vector2(s2x.value, s2y.value))
			s2x.value_changed.connect(emit_v2)
			s2y.value_changed.connect(emit_v2)
			holder2.add_child(s2x)
			holder2.add_child(s2y)
		else:
			var edit := LineEdit.new()
			edit.text = str(val)
			edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			edit.text_submitted.connect(func(t: String) -> void: param_changed.emit(kind, brick_id, key, t))
			edit.focus_exited.connect(func() -> void:
				if edit.text != str(val):
					param_changed.emit(kind, brick_id, key, edit.text)
			)
			row.add_child(edit)


func _make_vec_spin(val: float) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = -10000.0
	s.max_value = 10000.0
	s.step = 0.1
	s.value = val
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s

func _input(event: InputEvent) -> void:
	if _capture and event is InputEventKey and event.pressed and not event.echo and event.keycode != KEY_NONE:
		get_viewport().set_input_as_handled()
		_capture.text = OS.get_keycode_string(event.keycode)
		_capture = null
		param_changed.emit(kind, brick_id, "keycode", int(event.keycode))


func _show_param(key: String, p: Dictionary) -> bool:
	var mode: String = p.get("mode", "")
	match _brick.type:
		"keyboard":
			var raw: bool = p.get("input_mode", "Input Actions") == "Raw Keys"
			if key == "keycode": return raw and not p.get("all_keys", false)
			if key in ["qualifier1", "qualifier2"]: return raw
			if key in ["log_toggle_property", "log_target_property"]: return raw
			if key == "all_keys": return true
			if key == "action": return not raw and not p.get("all_keys", false)
		"motion":
			if key in ["servo_gain", "max_force"]: return mode == "Servo"
		"constraint":
			if key == "body_path": return _brick.target_override.is_empty()
		"camera":
			if key == "target_path": return mode != "Make Current"
			if key in ["follow_offset", "smoothing"]: return mode == "Follow Target"
		"steering":
			if key == "agent_path": return mode == "Path Following"
		"parent":
			if key == "parent_path": return mode != "Remove Parent"
		"property":
			if key == "target_path": return mode == "Copy"
			if key == "value": return mode not in ["Toggle", "Level"] and p.get("eval_type", "") != "Changed"
		"joystick":
			var joystick_mode := str(p.get("input_type", "Button"))
			if key in ["button", "axis", "axis_y", "hat_direction", "direction", "pair_direction"] and p.get("all_events", false): return false
			if key == "button": return joystick_mode == "Button"
			if key == "axis": return joystick_mode in ["Axis", "Axis Pair"]
			if key == "axis_y": return joystick_mode == "Axis Pair"
			if key == "pair_direction": return joystick_mode == "Axis Pair"
			if key == "hat_direction": return joystick_mode == "Hat"
			if key == "threshold": return joystick_mode in ["Axis", "Axis Pair"]
			if key == "direction": return joystick_mode == "Axis"
		"mouse":
			if key == "pulse_on_object_change": return p.get("event", "") == "MouseOverAny"
			if key in ["group", "property", "material", "mask", "xray"]: return p.get("event", "") in ["MouseOver", "MouseOverAny"]
			if key == "position": return p.get("mode", "") == "Warp"
			if key in ["sensitivity", "threshold_x", "threshold_y", "limit_yaw", "pitch_min", "pitch_max"]: return p.get("mode", "") == "Look"
			if key in ["yaw_min", "yaw_max"]: return p.get("mode", "") == "Look" and p.get("limit_yaw", false)
		"collision":
			if key in ["material", "pulse_on_change"]: return true
		"ray":
			if key == "xray": return true
		"game":
			if key == "config_path": return p.get("mode", "") in ["Save Config", "Load Config"]
			if key == "screenshot_path": return p.get("mode", "") == "Screenshot"
		"edit_object":
			var edit_mode := str(p.get("mode", "Add Object"))
			if key == "scene_path": return edit_mode in ["Add Object", "Replace Mesh"]
			if key in ["linear_velocity", "angular_velocity", "lifetime"]: return edit_mode == "Add Object"
			if key == "target_path": return edit_mode == "Track To"
			if key == "up_axis": return edit_mode == "Track To"
		"animation":
			if key in ["anim_name", "blend", "start_time", "end_time", "speed"]: return p.get("mode", "") in ["Play", "Play Backwards", "Flipper", "Ping Pong", "Play Loop", "Loop End", "Loop Stop on Deactivate", "Property", "Resume"]
			if key == "continue_last_frame": return p.get("mode", "") in ["Play", "Play Backwards"]
			if key == "property_name": return p.get("mode", "") == "Property"
			if key == "frame_property": return p.get("mode", "") in ["Play", "Play Backwards", "Flipper", "Ping Pong", "Play Loop", "Loop End", "Loop Stop on Deactivate", "Property"]
		"camera":
			if key == "target_path": return p.get("mode", "") in ["Look At Target", "Follow Target"]
			if key in ["follow_offset", "follow_axis", "smoothing", "min_distance", "max_distance", "min_height", "max_height", "use_collision", "collision_margin"]: return p.get("mode", "") == "Follow Target"
			if key == "collision_margin": return p.get("mode", "") == "Follow Target" and p.get("use_collision", false)
		"constraint":
			if key == "target_path": return p.get("mode", "") == "Maintain Distance"
			if key in ["distance", "spring_gain"]: return p.get("mode", "") == "Maintain Distance"
		"scene":
			if key == "scene_path": return p.get("mode", "") in ["Change Scene", "Add Scene"]
			if key == "scene_node_path": return p.get("mode", "") == "Remove Scene"
		"message":
			if key == "target": return str(p.get("target_path", "")).is_empty()
		"parent":
			if key == "parent_path": return p.get("mode", "") == "Set Parent"
			if key in ["preserve_transform", "ghost", "compound"]: return p.get("mode", "") == "Set Parent"
		"filter_2d":
			if key == "tint": return p.get("mode", "") == "Set Tint"
			if key == "shader_path": return p.get("mode", "") == "Custom Shader"
			if key == "strength": return p.get("mode", "") not in ["Disable Filter", "Custom Shader"]
		"steering":
			if key == "agent_path": return p.get("mode", "") == "Path Following"
			if key in ["facing_axis", "turn_speed"]: return p.get("facing", false)
		"motion":
			if key == "reference_path": return p.get("mode", "") in ["Velocity", "Servo"]
			if key == "local_location": return p.get("mode", "") == "Translate"
			if key == "local_rotation": return true
			if key == "local_velocity": return p.get("mode", "") in ["Velocity", "Servo"]
			if key == "local_force": return p.get("mode", "") in ["Force", "Impulse", "Jump"]
			if key == "local": return false
			if key in ["servo_gain", "servo_integral", "servo_derivative", "servo_damping", "max_force", "use_servo_limit_x", "use_servo_limit_y", "use_servo_limit_z"]: return p.get("mode", "") == "Servo"
			if key in ["servo_min_x", "servo_max_x"]: return p.get("mode", "") == "Servo" and p.get("use_servo_limit_x", false)
			if key in ["servo_min_y", "servo_max_y"]: return p.get("mode", "") == "Servo" and p.get("use_servo_limit_y", false)
			if key in ["servo_min_z", "servo_max_z"]: return p.get("mode", "") == "Servo" and p.get("use_servo_limit_z", false)
		"sound":
			if key == "start_position": return p.get("mode", "") in ["Play", "Play End", "Play Loop", "Loop Stop on Deactivate", "Loop End", "Loop Ping Pong", "Loop Ping Pong End"]
		"state":
			if key == "state_bit": return p.get("mode", "") != "Set Mask" and p.get("mode", "") != "Change Mask"
			if key == "state_mask": return p.get("mode", "") in ["Set Mask", "Change Mask"]
		"armature":
			var test_type := str(p.get("test_type", "Rotation Threshold"))
			if key == "constraint_path": return test_type == "State Changed" or p.get("mode", "") in ["Enable Constraint", "Disable Constraint", "Set Influence", "Set Target"]
			if key == "influence": return p.get("mode", "") == "Set Influence"
			if key == "target_path": return test_type in ["Linear Error Above", "Linear Error Below", "Rotational Error Above", "Rotational Error Below"] or p.get("mode", "") == "Set Target"
			if key == "rotation": return p.get("mode", "") == "Set Rotation"
			if key == "target_path": return test_type in ["Linear Error Above", "Linear Error Below", "Rotational Error Above", "Rotational Error Below"]
			if key == "linear_threshold": return test_type in ["Linear Error Above", "Linear Error Below"]
			if key == "rotational_threshold": return test_type in ["Rotational Error Above", "Rotational Error Below"]
			if key == "rotation_threshold": return test_type == "Rotation Threshold"
		"random":
			var distribution := str(p.get("distribution", "Uniform"))
			if key in ["min_value", "max_value"]: return distribution in ["Uniform", "Negative Exponential"]
			if key == "constant_value": return distribution == "Constant"
			if key == "chance": return distribution == "Bernoulli"
			if key == "half_life": return distribution == "Negative Exponential"
			if key == "deviation": return distribution == "Normal"
			if key == "mean": return distribution in ["Normal", "Poisson"]
	return true


func _fill_actions(opt: OptionButton, current: String) -> void:
	var names: Array[String] = []
	for entry in ProjectSettings.get_property_list():
		var path := str(entry.name)
		if path.begins_with("input/") and typeof(ProjectSettings.get_setting(path)) == TYPE_DICTIONARY:
			names.append(path.trim_prefix("input/"))
	names.sort()
	opt.clear()
	if not names.has(current):
		opt.add_item(current + " (missing)")
		opt.set_item_metadata(0, current)
	for action in names:
		opt.add_item(action)
		opt.set_item_metadata(opt.item_count - 1, action)
		if current == action: opt.select(opt.item_count - 1)


static func pick_node(parent_control: Control, base: Node, callback: Callable) -> void:
	if not is_instance_valid(base): return
	var dialog := ConfirmationDialog.new()
	dialog.title = "Pick a node"
	var tree := Tree.new()
	dialog.add_child(tree)
	parent_control.add_child(dialog)
	_add_branch(tree, null, EditorInterface.get_edited_scene_root())
	var choose := func() -> void:
		var item := tree.get_selected()
		if item and is_instance_valid(base):
			var node: Node = item.get_metadata(0)
			if is_instance_valid(node): callback.call(base.get_path_to(node))
		dialog.queue_free()
	tree.item_activated.connect(choose)
	dialog.confirmed.connect(choose)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(420, 440))


static func _add_branch(tree: Tree, parent_item: TreeItem, node: Node) -> void:
	if not node: return
	var item := tree.create_item(parent_item)
	item.set_text(0, "%s  (%s)" % [node.name, node.get_class()])
	item.set_metadata(0, node)
	for child in node.get_children():
		_add_branch(tree, item, child)


func _target_row(a: LogicBrickActuator) -> void:
	var row := HBoxContainer.new()
	_body.add_child(row)
	var btn := Button.new()
	var host := logic.resolve_target(a)
	btn.text = "Target: " + ("Inherit" if a.target_override.is_empty() else str(host.name) if host else "Missing")
	btn.tooltip_text = "Choose a target for this actuator"
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(func() -> void:
		pick_node(self, logic, func(path: NodePath) -> void: field_changed.emit(kind, brick_id, "target_override", path))
	)
	row.add_child(btn)
	if not a.target_override.is_empty():
		var reset := Button.new()
		reset.text = "Reset"
		reset.pressed.connect(func() -> void: field_changed.emit(kind, brick_id, "target_override", NodePath()))
		row.add_child(reset)
	var warning := ""
	if not host: warning = "Choose a valid target."
	elif a.type in ["motion", "steering", "visibility"] and not (host is Node2D or host is Node3D or (host is CanvasItem and a.type == "visibility")):
		warning = "Choose a 2D or 3D target."
	elif a.type == "steering" and not (host is CharacterBody2D or host is CharacterBody3D):
		warning = "Steering needs a CharacterBody."
	elif a.type == "motion" and a.params.get("mode") in ["Force", "Impulse", "Servo", "Jump"] and not (host is RigidBody2D or host is RigidBody3D or host is CharacterBody2D or host is CharacterBody3D):
		warning = "Choose a RigidBody or CharacterBody."
	if warning:
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = warning
		label.modulate = Color.ORANGE
		_body.add_child(label)


func _build_choice(row: HBoxContainer, key: String, value: String, params: Dictionary) -> void:
	var edit := LineEdit.new()
	edit.text = value
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(edit)
	edit.text_submitted.connect(func(_text: String) -> void: edit.release_focus())
	edit.focus_exited.connect(func() -> void:
		if edit.text != str(_brick.params.get(key, value)): param_changed.emit(kind, brick_id, key, edit.text)
	)
	var host := logic.resolve_target(_brick as LogicBrickActuator)
	if key.ends_with("_path"):
		var btn := Button.new()
		btn.text = "?"
		btn.tooltip_text = "Pick a scene node"
		var base := logic if key == "body_path" or _brick.type == "property" else host
		btn.disabled = not base
		btn.pressed.connect(func() -> void:
			pick_node(self, base, func(path: NodePath) -> void:
				edit.text = str(path)
				param_changed.emit(kind, brick_id, key, edit.text)
			)
		)
		row.add_child(btn)
		return
	var menu := MenuButton.new()
	menu.text = "?"
	row.add_child(menu)
	var pop := menu.get_popup()
	if key == "prop_name":
		for prop in logic.properties:
			if prop: pop.add_item(prop.name)
	elif host:
		var path := str(params.get("player_path", ""))
		var player := host.get_node_or_null(NodePath(path)) as AnimationPlayer if path else host as AnimationPlayer
		if not path and not player:
			for child in host.get_children():
				if child is AnimationPlayer:
					player = child
					break
		if player:
			for anim in player.get_animation_list(): pop.add_item(anim)
	menu.disabled = pop.item_count == 0
	pop.index_pressed.connect(func(i: int) -> void:
		edit.text = pop.get_item_text(i)
		param_changed.emit(kind, brick_id, key, edit.text)
	)


func _drag_brick(_pos: Vector2) -> Variant:
	var preview := Label.new()
	preview.text = _brick.name
	set_drag_preview(preview)
	return self


func _can_drop_brick(_pos: Vector2, data: Variant) -> bool:
	return data is LogicBrickBrickCard and data != self and data.logic == logic and data.kind == kind


func _drop_brick(_pos: Vector2, data: Variant) -> void:
	data.edit_requested.emit("move", brick_id)


func show_active(active: bool) -> void:
	_badge.self_modulate = Color.GREEN_YELLOW if active else Color.WHITE
	self_modulate = Color(1.4, 1.8, 1.4) if active else Color.WHITE
