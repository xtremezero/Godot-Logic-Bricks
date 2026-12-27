@tool
class_name LogicBrickProperty
extends Resource

@export var name: String = "prop"
@export_enum("Bool:1", "Int:2", "Float:3", "String:4", "Vector2:5", "Vector3:9") var type: int = TYPE_INT
@export var value: Variant = 0
@export var debug: bool = false


func duplicate_clean() -> LogicBrickProperty:
	var copy := LogicBrickProperty.new()
	copy.name = name
	copy.type = type
	copy.value = value
	copy.debug = debug
	return copy


static func default_for_type(t: int) -> Variant:
	match t:
		TYPE_BOOL:
			return false
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_STRING:
			return ""
		TYPE_VECTOR2:
			return Vector2.ZERO
		TYPE_VECTOR3:
			return Vector3.ZERO
	return null


static func coerce_value(val: Variant, t: int) -> Variant:
	match t:
		TYPE_BOOL:
			if val is String:
				var s: String = val.strip_edges().to_lower()
				return s == "true" or s == "1" or s == "yes"
			return bool(val)
		TYPE_INT:
			return int(val)
		TYPE_FLOAT:
			return float(val)
		TYPE_STRING:
			return str(val)
		TYPE_VECTOR2:
			if val is Vector2:
				return val
			if val is Vector3:
				return Vector2(val.x, val.y)
			return Vector2.ZERO
		TYPE_VECTOR3:
			if val is Vector3:
				return val
			if val is Vector2:
				return Vector3(val.x, val.y, 0.0)
			return Vector3.ZERO
	return val
