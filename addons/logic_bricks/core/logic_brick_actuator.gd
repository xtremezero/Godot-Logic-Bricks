@tool
class_name LogicBrickActuator
extends Resource

@export var id: String = ""
@export var name: String = "Actuator"
@export var type: String = "motion"
@export var params: Dictionary = {}
@export var controller_ids: Array[String] = []
@export var controller_owner_paths: Array[NodePath] = []
@export var target_override: NodePath
@export var muted := false
@export var expanded: bool = true

# Runtime state (not serialized)
var active: bool = false
var prev_active: bool = false


func reset_runtime() -> void:
	active = false
	prev_active = false


func duplicate_clean() -> LogicBrickActuator:
	var copy := LogicBrickActuator.new()
	copy.target_override = target_override
	copy.muted = muted
	copy.id = id
	copy.name = name
	copy.type = type
	copy.params = params.duplicate(true)
	copy.controller_ids = controller_ids.duplicate()
	copy.controller_owner_paths = controller_owner_paths.duplicate()
	copy.expanded = expanded
	return copy
