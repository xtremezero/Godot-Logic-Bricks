@tool
class_name LogicBrickControllerContext
extends RefCounted

var owner: LogicBrickObject
var controller: LogicBrickController
var delta: float = 0.0

var sensors: Dictionary = {} # sensor.name -> LogicBrickSensor
var sensor_triggered: Dictionary = {} # sensor.name -> whether it generated a pulse this tick
var actuators: Dictionary = {} # actuator.name -> LogicBrickActuator

var sensor_list: Array[LogicBrickSensor] = []
var triggered_sensors: Array[LogicBrickSensor] = []
var key_events: Dictionary = {} # keyboard sensor name -> events received this tick
var joystick_readings: Dictionary = {} # joystick sensor name -> device, axes and buttons
var mouse_readings: Dictionary = {} # mouse sensor name -> hit details
var collision_readings: Dictionary = {} # collision sensor name -> matching colliders
var near_readings: Dictionary = {} # near sensor name -> in-range colliders
var radar_readings: Dictionary = {} # radar sensor name -> cone and detected objects
var ray_readings: Dictionary = {} # ray sensor name -> hit details
var message_readings: Dictionary = {} # message sensor name -> matching messages
var actuator_list: Array[LogicBrickActuator] = []


func activate(actuator: Variant) -> void:
	var a := _resolve_actuator(actuator)
	if a and owner:
		owner.request_activate(a, controller.id)


func deactivate(actuator: Variant) -> void:
	var a := _resolve_actuator(actuator)
	if a and owner:
		owner.request_deactivate(a, controller.id)


func all_positive() -> bool:
	if sensor_list.is_empty():
		return false
	for s in sensor_list:
		if not s.positive:
			return false
	return true


func any_positive() -> bool:
	for s in sensor_list:
		if s.positive:
			return true
	return false


func sensor_did_trigger(sensor: Variant) -> bool:
	if sensor is LogicBrickSensor:
		return triggered_sensors.has(sensor)
	return bool(sensor_triggered.get(str(sensor), false))


func get_key_events(sensor: Variant) -> Array[Dictionary]:
	var target: LogicBrickSensor
	if sensor is LogicBrickSensor:
		target = sensor as LogicBrickSensor
	else:
		target = sensors.get(str(sensor)) as LogicBrickSensor
	return target.key_events.duplicate(true) if target and target.type == "keyboard" else []


func get_joystick_reading(sensor: Variant) -> Dictionary:
	var target: LogicBrickSensor
	if sensor is LogicBrickSensor:
		target = sensor as LogicBrickSensor
	else:
		target = sensors.get(str(sensor)) as LogicBrickSensor
	if target == null or target.type != "joystick":
		return {}
	return {"device": target.joystick_device, "axes": target.joystick_axes.duplicate(), "buttons": target.joystick_buttons.duplicate()}


func get_mouse_reading(sensor: Variant) -> Dictionary:
	var target: LogicBrickSensor
	if sensor is LogicBrickSensor:
		target = sensor as LogicBrickSensor
	else:
		target = sensors.get(str(sensor)) as LogicBrickSensor
	if target == null or target.type != "mouse":
		return {}
	return {"object": target.hovered_object, "position": target.mouse_hit_position, "normal": target.mouse_hit_normal, "mouse_position": target.mouse_position, "ray_direction": target.mouse_ray_direction, "uv": target.mouse_uv}


func get_collision_reading(sensor: Variant) -> Dictionary:
	var target: LogicBrickSensor
	if sensor is LogicBrickSensor:
		target = sensor as LogicBrickSensor
	else:
		target = sensors.get(str(sensor)) as LogicBrickSensor
	if target == null or target.type != "collision":
		return {}
	return {"object": target.hit_object, "objects": target.hit_objects.duplicate()}


func get_near_reading(sensor: Variant) -> Dictionary:
	var target: LogicBrickSensor
	if sensor is LogicBrickSensor:
		target = sensor as LogicBrickSensor
	else:
		target = sensors.get(str(sensor)) as LogicBrickSensor
	if target == null or target.type != "near":
		return {}
	return {"object": target.near_object, "objects": target.near_objects.duplicate()}


func get_radar_reading(sensor: Variant) -> Dictionary:
	var target: LogicBrickSensor
	if sensor is LogicBrickSensor:
		target = sensor as LogicBrickSensor
	else:
		target = sensors.get(str(sensor)) as LogicBrickSensor
	if target == null or target.type != "radar":
		return {}
	return {"objects": target.radar_objects.duplicate(), "origin": target.radar_origin, "target": target.radar_target}


func get_ray_reading(sensor: Variant) -> Dictionary:
	var target: LogicBrickSensor
	if sensor is LogicBrickSensor:
		target = sensor as LogicBrickSensor
	else:
		target = sensors.get(str(sensor)) as LogicBrickSensor
	if target == null or target.type != "ray":
		return {}
	return {"object": target.ray_object, "position": target.ray_position, "normal": target.ray_normal, "direction": target.ray_direction}


func get_message_reading(sensor: Variant) -> Dictionary:
	var target: LogicBrickSensor
	if sensor is LogicBrickSensor:
		target = sensor as LogicBrickSensor
	else:
		target = sensors.get(str(sensor)) as LogicBrickSensor
	if target == null or target.type != "message":
		return {}
	return {"count": target.message_count, "subjects": target.message_subjects.duplicate(), "bodies": target.message_bodies.duplicate(true), "messages": target.messages.duplicate(true)}


func _resolve_actuator(actuator: Variant) -> LogicBrickActuator:
	if actuator is LogicBrickActuator:
		return actuator
	var key := str(actuator)
	if actuators.has(key):
		return actuators[key] as LogicBrickActuator
	push_warning("LogicBrickControllerContext: Actuator '%s' is not connected to controller '%s'." % [key, controller.name])
	return null
