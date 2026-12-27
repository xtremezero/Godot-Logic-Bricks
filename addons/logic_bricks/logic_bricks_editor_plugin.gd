@tool
extends EditorPlugin

const PANEL_SCENE := preload("res://addons/logic_bricks/ui/logic_panel.tscn")

var _panel: LogicBrickLogicPanel
var _panel_button: Button
var _selection: EditorSelection
var _debugger := ActivityDebugger.new()

class ActivityDebugger extends EditorDebuggerPlugin:
	signal activity(data: Array)

	func _has_capture(prefix: String) -> bool:
		return prefix == "logic_bricks"

	func _capture(message: String, data: Array, _session_id: int) -> bool:
		if message != "logic_bricks:activity" or data.size() != 3:
			return false
		activity.emit(data)
		return true

	func _setup_session(session_id: int) -> void:
		get_session(session_id).stopped.connect(func() -> void: activity.emit([]))



func _enter_tree() -> void:
	_panel = PANEL_SCENE.instantiate() as LogicBrickLogicPanel
	_panel.undo_redo = get_undo_redo()
	_panel_button = add_control_to_bottom_panel(_panel, "Logic Bricks")
	_panel_button.hide()
	_panel.add_requested.connect(_add_logic)
	_panel.unpinned.connect(_on_selection_changed)
	_debugger.activity.connect(_panel.show_activity)
	add_debugger_plugin(_debugger)
	scene_changed.connect(_scene_changed)
	get_tree().node_removed.connect(_removed)

	_selection = EditorInterface.get_selection()
	_selection.selection_changed.connect(_on_selection_changed)
	_on_selection_changed()


func _exit_tree() -> void:
	remove_debugger_plugin(_debugger)
	get_tree().node_removed.disconnect(_removed)
	scene_changed.disconnect(_scene_changed)
	if _selection and _selection.selection_changed.is_connected(_on_selection_changed):
		_selection.selection_changed.disconnect(_on_selection_changed)
	if _panel:
		remove_control_from_bottom_panel(_panel)
		_panel.queue_free()
		_panel = null


func _on_selection_changed() -> void:
	if _selection == null or _panel == null:
		return

	if _panel.pin.button_pressed and is_instance_valid(_panel._target) and _panel._target.is_inside_tree():
		return
	var headers: Array[LogicBrickObject] = []
	var candidate: Node
	for node in _selection.get_selected_nodes():
		if not node.is_inside_tree():
			continue
		candidate = node
		var logic := node as LogicBrickObject
		if not logic:
			for child in node.get_children():
				if child is LogicBrickObject:
					logic = child
					break
		if logic and not headers.has(logic):
			headers.append(logic)
	_panel_button.visible = candidate != null
	_panel.candidate = candidate
	_panel.set_target(headers.back() if headers else null, headers)
	if headers:
		make_bottom_panel_item_visible(_panel)


func _scene_changed(_root: Node) -> void:
	_panel.show_activity([])
	_panel.pin.set_pressed_no_signal(false)
	_on_selection_changed.call_deferred()


func _removed(node: Node) -> void:
	if _panel and node is LogicBrickObject and node in _panel._selected_headers:
		_panel.pin.set_pressed_no_signal(false)
		_on_selection_changed.call_deferred()


func _add_logic(parent: Node) -> void:
	var root := EditorInterface.get_edited_scene_root()
	if not root or not is_instance_valid(parent) or (root != parent and not root.is_ancestor_of(parent)):
		return
	for child in parent.get_children():
		if child is LogicBrickObject:
			_on_selection_changed()
			return
	var logic := LogicBrickObject.new()
	logic.name = "LogicBrickObject"
	var history := get_undo_redo()
	history.create_action("Add Logic Bricks", UndoRedo.MERGE_DISABLE, parent)
	history.add_do_method(parent, "add_child", logic, true)
	history.add_do_method(logic, "set_owner", root)
	history.add_do_reference(logic)
	history.add_undo_method(parent, "remove_child", logic)
	history.add_do_method(self, "_on_selection_changed")
	history.commit_action()
