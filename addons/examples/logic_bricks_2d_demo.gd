extends Node2D

func _ready() -> void:
	var player := CharacterBody2D.new()
	player.name = "Player"
	add_child(player)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(32, 32)
	shape.shape = rectangle
	player.add_child(shape)
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])
	visual.color = Color.CORNFLOWER_BLUE
	player.add_child(visual)
	var header = load("res://addons/logic_bricks/core/logic_brick_object.gd").new()
	header.name = "LogicBrickObject"
	var sensor = load("res://addons/logic_bricks/core/logic_brick_sensor.gd").new()
	sensor.id = "s1"
	sensor.name = "Move Right"
	sensor.type = "keyboard"
	sensor.params = {"action": "ui_right", "all_keys": false}
	header.sensors.append(sensor)
	var score = load("res://addons/logic_bricks/core/logic_brick_property.gd").new()
	score.name = "score"
	score.type = TYPE_INT
	score.value = 0
	header.properties.append(score)
	var jump_sensor = load("res://addons/logic_bricks/core/logic_brick_sensor.gd").new()
	jump_sensor.id = "s2"
	jump_sensor.name = "Add Score"
	jump_sensor.type = "keyboard"
	jump_sensor.params = {"action": "ui_accept", "all_keys": false}
	jump_sensor.tap = true
	header.sensors.append(jump_sensor)
	var controller = load("res://addons/logic_bricks/core/logic_brick_controller.gd").new()
	controller.id = "c1"
	controller.name = "Move"
	controller.gate = "OR"
	controller.sensor_ids.append("s1")
	controller.sensor_owner_paths.append(NodePath())
	header.controllers.append(controller)
	var score_controller = load("res://addons/logic_bricks/core/logic_brick_controller.gd").new()
	score_controller.id = "c2"
	score_controller.name = "Score on Tap"
	score_controller.gate = "OR"
	score_controller.sensor_ids.append("s2")
	score_controller.sensor_owner_paths.append(NodePath())
	header.controllers.append(score_controller)
	var actuator = load("res://addons/logic_bricks/core/logic_brick_actuator.gd").new()
	actuator.id = "a1"
	actuator.name = "Run"
	actuator.type = "motion"
	actuator.params = {"mode": "Velocity", "linear": Vector3(180, 0, 0), "angular": Vector3.ZERO, "local": false}
	actuator.controller_ids.append("c1")
	actuator.controller_owner_paths.append(NodePath())
	header.actuators.append(actuator)
	var score_actuator = load("res://addons/logic_bricks/core/logic_brick_actuator.gd").new()
	score_actuator.id = "a2"
	score_actuator.name = "Increment Score"
	score_actuator.type = "property"
	score_actuator.params = {"mode": "Add", "prop_name": "score", "value": "1", "target_path": ""}
	score_actuator.controller_ids.append("c2")
	score_actuator.controller_owner_paths.append(NodePath())
	header.actuators.append(score_actuator)
	player.add_child(header)
