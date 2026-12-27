@tool
class_name LogicBrickResources
extends RefCounted

const BrickImpl := preload("res://addons/logic_bricks/impl/logic_brick_impl.gd")


static func generate_id(prefix: String, existing_ids: Dictionary) -> String:
	var idx := 1
	while existing_ids.has("%s_%d" % [prefix, idx]):
		idx += 1
	return "%s_%d" % [prefix, idx]


static func collect_sensor_ids(list: Array[LogicBrickSensor]) -> Dictionary:
	var d := {}
	for item in list:
		if item:
			d[item.id] = true
	return d


static func collect_controller_ids(list: Array[LogicBrickController]) -> Dictionary:
	var d := {}
	for item in list:
		if item:
			d[item.id] = true
	return d


static func collect_actuator_ids(list: Array[LogicBrickActuator]) -> Dictionary:
	var d := {}
	for item in list:
		if item:
			d[item.id] = true
	return d


static func unique_name(base: String, used_names: Dictionary) -> String:
	if not used_names.has(base):
		return base
	var idx := 1
	while used_names.has("%s_%d" % [base, idx]):
		idx += 1
	return "%s_%d" % [base, idx]


static func make_sensor(type_key: String, existing: Array[LogicBrickSensor]) -> LogicBrickSensor:
	var ids := collect_sensor_ids(existing)
	var names := {}
	for item in existing:
		if item:
			names[item.name] = true
	var schema: Dictionary = BrickImpl.SENSOR_SCHEMAS.get(type_key, {"label": type_key.capitalize(), "params": {}})
	var s := LogicBrickSensor.new()
	s.id = generate_id("s", ids)
	s.type = type_key
	s.name = unique_name(str(schema.get("label", type_key)), names)
	s.params = BrickImpl.make_default_params(schema.get("params", {}))
	return s


static func make_controller(gate: String, existing: Array[LogicBrickController]) -> LogicBrickController:
	var ids := collect_controller_ids(existing)
	var names := {}
	for item in existing:
		if item:
			names[item.name] = true
	var c := LogicBrickController.new()
	c.id = generate_id("c", ids)
	c.gate = gate
	c.name = unique_name(gate, names)
	return c


static func make_actuator(type_key: String, existing: Array[LogicBrickActuator]) -> LogicBrickActuator:
	var ids := collect_actuator_ids(existing)
	var names := {}
	for item in existing:
		if item:
			names[item.name] = true
	var schema: Dictionary = BrickImpl.ACTUATOR_SCHEMAS.get(type_key, {"label": type_key.capitalize(), "params": {}})
	var a := LogicBrickActuator.new()
	a.id = generate_id("a", ids)
	a.type = type_key
	a.name = unique_name(str(schema.get("label", type_key)), names)
	a.params = BrickImpl.make_default_params(schema.get("params", {}))
	return a


static func make_property(prop_name: String, prop_type: int, existing: Array[LogicBrickProperty]) -> LogicBrickProperty:
	var names := {}
	for p in existing:
		if p:
			names[p.name] = true
	var p := LogicBrickProperty.new()
	p.name = unique_name(prop_name, names)
	p.type = prop_type
	p.value = LogicBrickProperty.default_for_type(prop_type)
	return p
