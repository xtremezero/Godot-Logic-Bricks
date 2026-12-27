# Works automatically via static var double-buffering so every LogicBrickObject in the
# same physics frame sees the same messages regardless of tree order, with zero
# Autoload setup required.

@tool
class_name LogicBrickMessageBus
extends RefCounted

static var _last_physics_frame: int = -1
static var _current_messages: Array[Dictionary] = []
static var _next_messages: Array[Dictionary] = []


static func sync_tick() -> void:
	var frame := Engine.get_physics_frames()
	if frame != _last_physics_frame:
		_last_physics_frame = frame
		_current_messages = _next_messages
		_next_messages = []


static func send(subject: String, body: Variant = "", target: String = "", sender: Node = null, target_node: Node = null) -> void:
	sync_tick()
	_next_messages.append({
		"subject": subject,
		"body": body,
		"target": target, # Empty = broadcast, or node name / group name
		"target_node": target_node,
		"sender": sender,
	})


static func get_matching(subject: String, recipient: Node) -> Array[Dictionary]:
	sync_tick()
	var results: Array[Dictionary] = []
	for msg in _current_messages:
		var msg_subj: String = msg.get("subject", "")
		if not subject.is_empty() and msg_subj != subject:
			continue
		var target: String = msg.get("target", "")
		var target_node: Node = msg.get("target_node") as Node
		if target_node != null:
			if is_instance_valid(target_node) and (recipient == target_node or target_node.is_ancestor_of(recipient)):
				results.append(msg)
		elif target.is_empty():
			results.append(msg)
		elif recipient != null and (recipient.name == target or recipient.is_in_group(target)):
			results.append(msg)
	return results


static func clear() -> void:
	_current_messages.clear()
	_next_messages.clear()
	_last_physics_frame = -1
