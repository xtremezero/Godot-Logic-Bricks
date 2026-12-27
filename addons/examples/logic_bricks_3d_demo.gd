extends Node3D

func _ready() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	add_child(player)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE
	shape.shape = box
	player.add_child(shape)
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.position = Vector3(0, -1.0, 0)
	add_child(floor_body)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(12, 1, 12)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	var floor_visual := MeshInstance3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(12, 1, 12)
	floor_visual.mesh = floor_mesh
	floor_body.add_child(floor_visual)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	visual.mesh = mesh
	player.add_child(visual)
	var header = load("res://addons/logic_bricks/core/logic_brick_object.gd").new()
	header.name = "LogicBrickObject"
	var sensor = load("res://addons/logic_bricks/core/logic_brick_sensor.gd").new()
	sensor.id = "s1"
	sensor.name = "Move Forward"
	sensor.type = "keyboard"
	sensor.params = {"action": "ui_up", "all_keys": false}
	header.sensors.append(sensor)
	var collision_sensor = load("res://addons/logic_bricks/core/logic_brick_sensor.gd").new()
	collision_sensor.id = "s2"
	collision_sensor.name = "Touch Floor"
	collision_sensor.type = "collision"
	header.sensors.append(collision_sensor)
	var controller = load("res://addons/logic_bricks/core/logic_brick_controller.gd").new()
	controller.id = "c1"
	controller.name = "Move"
	controller.gate = "OR"
	controller.sensor_ids.append("s1")
	controller.sensor_owner_paths.append(NodePath())
	header.controllers.append(controller)
	var collision_controller = load("res://addons/logic_bricks/core/logic_brick_controller.gd").new()
	collision_controller.id = "c2"
	collision_controller.name = "On Collision"
	collision_controller.gate = "OR"
	collision_controller.sensor_ids.append("s2")
	collision_controller.sensor_owner_paths.append(NodePath())
	header.controllers.append(collision_controller)
	var actuator = load("res://addons/logic_bricks/core/logic_brick_actuator.gd").new()
	actuator.id = "a1"
	actuator.name = "Run"
	actuator.type = "motion"
	actuator.params = {"mode": "Velocity", "linear": Vector3(0, 0, -5), "angular": Vector3.ZERO, "local": false}
	actuator.controller_ids.append("c1")
	actuator.controller_owner_paths.append(NodePath())
	header.actuators.append(actuator)
	var visibility_actuator = load("res://addons/logic_bricks/core/logic_brick_actuator.gd").new()
	visibility_actuator.id = "a2"
	visibility_actuator.name = "Hide Player"
	visibility_actuator.type = "visibility"
	visibility_actuator.params = {"visible": false, "disable_collision": false}
	visibility_actuator.controller_ids.append("c2")
	visibility_actuator.controller_owner_paths.append(NodePath())
	header.actuators.append(visibility_actuator)
	player.add_child(header)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 4, 8)
	add_child(camera)
	camera.look_at(Vector3.ZERO)
