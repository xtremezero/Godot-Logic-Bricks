@tool
class_name LogicBrickController
extends Resource

const GATES: Array[String] = ["AND", "OR", "NAND", "NOR", "XOR", "XNOR", "Expression", "GDScript Module", "GDScript Script"]

@export var id: String = ""
@export var name: String = "AND"
@export var gate: String = "AND"
@export var sensor_ids: Array[String] = []
@export var sensor_owner_paths: Array[NodePath] = []
@export var script_module: String = ""
@export var debug_reload: bool = false
@export var use_priority: bool = false
@export var state_mask: int = 1
@export var muted := false
@export var expanded: bool = true

# Runtime state (not serialized)
var active: bool = false
var was_eligible: bool = false
var triggered: bool = false


func reset_runtime() -> void:
	was_eligible = false
	active = false
	triggered = false


func duplicate_clean() -> LogicBrickController:
	var copy := LogicBrickController.new()
	copy.muted = muted
	copy.id = id
	copy.name = name
	copy.gate = gate
	copy.sensor_ids = sensor_ids.duplicate()
	copy.sensor_owner_paths = sensor_owner_paths.duplicate()
	copy.script_module = script_module
	copy.debug_reload = debug_reload
	copy.use_priority = use_priority
	copy.state_mask = state_mask
	copy.expanded = expanded
	return copy
