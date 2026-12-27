@tool
class_name LogicBrickSensor
extends Resource

const STATUS_NONE := 0
const STATUS_JUST_ACTIVATED := 1
const STATUS_ACTIVE := 2
const STATUS_JUST_DEACTIVATED := 3

@export var id: String = ""
@export var name: String = "Sensor"
@export var type: String = "always"
@export var params: Dictionary = {}
@export var invert: bool = false
@export var pulse_true: bool = false
@export var pulse_false: bool = false
@export var tap: bool = false
@export var level: bool = false
@export var skip: int = 0
@export var muted := false
@export var expanded: bool = true

# Runtime pulse state (not serialized)
var positive: bool = false
var prev_positive: bool = false
var prev_raw: bool = false
var status: int = STATUS_NONE
var triggered: bool = false
var key_events: Array[Dictionary] = []
var joystick_device: int = -1
var joystick_axes: Dictionary = {}
var joystick_buttons: Dictionary = {}
var hovered_object: Node
var mouse_hit_position: Variant = Vector3.ZERO
var mouse_hit_normal: Variant = Vector3.ZERO
var mouse_position: Vector2 = Vector2.ZERO
var mouse_ray_direction: Variant = Vector3.ZERO
var mouse_uv: Vector2 = Vector2.ZERO
var hit_object: Node
var hit_objects: Array[Node] = []
var near_object: Node
var near_objects: Array[Node] = []
var radar_objects: Array[Node] = []
var radar_origin: Variant = Vector3.ZERO
var radar_target: Variant = Vector3.ZERO
var ray_object: Node
var ray_position: Variant = Vector3.ZERO
var ray_normal: Variant = Vector3.ZERO
var ray_direction: Variant = Vector3.ZERO
var message_count: int = 0
var message_subjects: Array[String] = []
var message_bodies: Array[Variant] = []
var messages: Array[Dictionary] = []
var skip_counter: int = 0


func reset_runtime() -> void:
	positive = false
	prev_positive = false
	prev_raw = false
	status = STATUS_NONE
	triggered = false
	key_events.clear()
	joystick_device = -1
	joystick_axes.clear()
	joystick_buttons.clear()
	hovered_object = null
	mouse_hit_position = Vector3.ZERO
	mouse_hit_normal = Vector3.ZERO
	mouse_position = Vector2.ZERO
	mouse_ray_direction = Vector3.ZERO
	mouse_uv = Vector2.ZERO
	hit_object = null
	hit_objects.clear()
	near_object = null
	near_objects.clear()
	radar_objects.clear()
	radar_origin = Vector3.ZERO
	radar_target = Vector3.ZERO
	ray_object = null
	ray_position = Vector3.ZERO
	ray_normal = Vector3.ZERO
	ray_direction = Vector3.ZERO
	message_count = 0
	message_subjects.clear()
	message_bodies.clear()
	messages.clear()
	skip_counter = 0


func duplicate_clean() -> LogicBrickSensor:
	var copy := LogicBrickSensor.new()
	copy.muted = muted
	copy.id = id
	copy.name = name
	copy.type = type
	copy.params = params.duplicate(true)
	copy.invert = invert
	copy.pulse_true = pulse_true
	copy.pulse_false = pulse_false
	copy.tap = tap
	copy.level = level
	copy.skip = skip
	copy.expanded = expanded
	return copy
