class_name LogicBrickBrickImpl
extends RefCounted

# ==============================================================================
# SCHEMAS (drive data-driven UI generation in brick_card.gd)
# ==============================================================================

const SENSOR_SCHEMAS: Dictionary = {
	"always": {
		"label": "Always",
		"params": {}
	},
	"actuator": {
		"label": "Actuator",
		"params": {
			"actuator_name": {"type": TYPE_STRING, "default": "", "label": "Actuator Name"}
		}
	},
	"armature": {
		"label": "Armature",
		"params": {
			"skeleton_path": {"type": TYPE_STRING, "default": "Skeleton3D", "label": "Skeleton NodePath"},
			"bone_name": {"type": TYPE_STRING, "default": "", "label": "Bone Name"},
			"constraint_path": {"type": TYPE_STRING, "default": "", "label": "Constraint NodePath"},
			"test_type": {"type": "enum", "options": ["Rotation Threshold", "State Changed", "Linear Error Above", "Linear Error Below", "Rotational Error Above", "Rotational Error Below"], "default": "Rotation Threshold", "label": "Test Type"},
			"target_path": {"type": TYPE_STRING, "default": "", "label": "Target NodePath"},
			"linear_threshold": {"type": TYPE_FLOAT, "default": 0.1, "min": 0.0, "max": 10000.0, "label": "Linear Error Threshold"},
			"rotational_threshold": {"type": TYPE_FLOAT, "default": 0.1, "min": 0.0, "max": 3.14, "label": "Rotational Error Threshold (rad)"},
			"rotation_threshold": {"type": TYPE_FLOAT, "default": 0.01, "min": 0.0, "max": 3.14, "label": "Rotation Threshold (rad)"}
		}
	},
	"delay": {
		"label": "Delay",
		"params": {
			"delay_ticks": {"type": TYPE_INT, "default": 60, "min": 0, "max": 99999, "label": "Delay (ticks)"},
			"duration_ticks": {"type": TYPE_INT, "default": 0, "min": 0, "max": 99999, "label": "Duration (ticks)"},
			"repeat": {"type": TYPE_BOOL, "default": false, "label": "Repeat"}
		}
	},
	"keyboard": {
		"label": "Keyboard",
		"params": {
			"input_mode": {"type": "enum", "options": ["Input Actions", "Raw Keys"], "default": "Input Actions", "label": "Input Mode"},
			"action": {"type": "input_action", "default": "ui_accept", "label": "Input Action"},
			"keycode": {"type": "keycode", "default": KEY_SPACE, "label": "Raw Key"},
			"qualifier1": {"type": "keycode", "default": KEY_NONE, "label": "Qualifier 1"},
			"qualifier2": {"type": "keycode", "default": KEY_NONE, "label": "Qualifier 2"},
			"log_toggle_property": {"type": TYPE_STRING, "default": "", "label": "Log Toggle Property"},
			"log_target_property": {"type": TYPE_STRING, "default": "", "label": "Log Target Property"},
			"all_keys": {"type": TYPE_BOOL, "default": false, "label": "All Keys / Actions"}
		}
	},
	"joystick": {
		"label": "Joystick",
		"params": {
			"device": {"type": TYPE_INT, "default": 0, "min": -1, "max": 15, "label": "Device (-1 = any)"},
			"all_events": {"type": TYPE_BOOL, "default": false, "label": "All Events"},
			"input_type": {"type": "enum", "options": ["Button", "Axis", "Axis Pair", "Hat"], "default": "Button", "label": "Input Type"},
			"button": {"type": TYPE_INT, "default": 0, "min": 0, "max": 63, "label": "Button Index"},
			"axis": {"type": TYPE_INT, "default": 0, "min": 0, "max": 15, "label": "Axis Index"},
			"axis_y": {"type": TYPE_INT, "default": 1, "min": 0, "max": 15, "label": "Second Axis"},
			"pair_direction": {"type": "enum", "options": ["Up", "Down", "Left", "Right"], "default": "Right", "label": "Pair Direction"},
			"hat_direction": {"type": "enum", "options": ["Up", "Down", "Left", "Right", "UpLeft", "UpRight", "DownLeft", "DownRight"], "default": "Up", "label": "Hat Direction"},
			"threshold": {"type": TYPE_FLOAT, "default": 0.5, "min": 0.0, "max": 1.0, "label": "Axis Threshold"},
			"direction": {"type": "enum", "options": ["Positive", "Negative", "Either"], "default": "Positive", "label": "Axis Direction"}
		}
	},
	"mouse": {
		"label": "Mouse",
		"params": {
			"pulse_on_object_change": {"type": TYPE_BOOL, "default": false, "label": "Pulse on Object Change"},
			"group": {"type": TYPE_STRING, "default": "", "label": "Group Filter"},
			"property": {"type": TYPE_STRING, "default": "", "label": "Property Filter"},
			"mask": {"type": TYPE_INT, "default": 1, "min": 0, "max": 2147483647, "label": "Collision Mask"},
			"material": {"type": TYPE_STRING, "default": "", "label": "Material Resource Path"},
			"xray": {"type": TYPE_BOOL, "default": false, "label": "X-Ray"},
			"event": {
				"type": "enum",
				"options": ["LeftClick", "RightClick", "MiddleClick", "WheelUp", "WheelDown", "Movement", "MouseOver", "MouseOverAny"],
				"default": "LeftClick",
				"label": "Event"
			}
		}
	},
	"collision": {
		"label": "Collision",
		"params": {
			"pulse_on_change": {"type": TYPE_BOOL, "default": false, "label": "Pulse on Contact Change"},
			"group": {"type": TYPE_STRING, "default": "", "label": "Group Filter"},
			"property": {"type": TYPE_STRING, "default": "", "label": "Property Filter"},
			"material": {"type": TYPE_STRING, "default": "", "label": "Material Resource Path"}
		}
	},
	"near": {
		"label": "Near",
		"params": {
			"distance": {"type": TYPE_FLOAT, "default": 4.0, "min": 0.01, "max": 1000.0, "label": "Distance"},
			"reset_distance": {"type": TYPE_FLOAT, "default": 5.0, "min": 0.01, "max": 1000.0, "label": "Reset Dist"},
			"group": {"type": TYPE_STRING, "default": "", "label": "Group Filter"},
			"property": {"type": TYPE_STRING, "default": "", "label": "Property Filter"}
		}
	},
	"radar": {
		"label": "Radar",
		"params": {
			"angle": {"type": TYPE_FLOAT, "default": 60.0, "min": 0.0, "max": 360.0, "label": "Cone Angle (deg)"},
			"distance": {"type": TYPE_FLOAT, "default": 10.0, "min": 0.01, "max": 1000.0, "label": "Distance"},
			"axis": {"type": "enum", "options": ["+X", "-X", "+Y", "-Y", "+Z", "-Z"], "default": "-Z", "label": "Axis"},
			"group": {"type": TYPE_STRING, "default": "", "label": "Group Filter"},
			"property": {"type": TYPE_STRING, "default": "", "label": "Property Filter"}
		}
	},
	"ray": {
		"label": "Ray",
		"params": {
			"axis": {"type": "enum", "options": ["+X", "-X", "+Y", "-Y", "+Z", "-Z"], "default": "-Z", "label": "Axis"},
			"range": {"type": TYPE_FLOAT, "default": 10.0, "min": 0.01, "max": 1000.0, "label": "Range"},
			"group": {"type": TYPE_STRING, "default": "", "label": "Group Filter"},
			"property": {"type": TYPE_STRING, "default": "", "label": "Property Filter"},
			"mask": {"type": TYPE_INT, "default": 1, "min": 0, "max": 2147483647, "label": "Collision Mask"},
			"material": {"type": TYPE_STRING, "default": "", "label": "Material Resource Path"},
			"xray": {"type": TYPE_BOOL, "default": false, "label": "X-Ray"}
		}
	},
	"property": {
		"label": "Property",
		"params": {
			"eval_type": {
				"type": "enum",
				"options": ["Equal", "NotEqual", "Interval", "Greater", "Less", "Changed"],
				"default": "Equal",
				"label": "Eval Type"
			},
			"prop_name": {"type": TYPE_STRING, "default": "", "label": "Property"},
			"value": {"type": TYPE_STRING, "default": "", "label": "Value"},
			"min_val": {"type": TYPE_STRING, "default": "0", "label": "Min"},
			"max_val": {"type": TYPE_STRING, "default": "1", "label": "Max"}
		}
	},
	"message": {
		"label": "Message",
		"params": {
			"subject": {"type": TYPE_STRING, "default": "", "label": "Subject"}
		}
	},
	"random": {
		"label": "Random",
		"params": {
			"probability": {"type": TYPE_FLOAT, "default": 0.5, "min": 0.0, "max": 1.0, "label": "Probability"},
			"seed": {"type": TYPE_INT, "default": 0, "min": 0, "max": 2147483647, "label": "Seed (0 = Random)"}
		}
	}
}


const ACTUATOR_SCHEMAS: Dictionary = {
	"motion": {
		"label": "Motion",
		"params": {
			"mode": {
				"type": "enum",
				"options": ["Translate", "Velocity", "Force", "Impulse", "Jump", "Servo"],
				"default": "Velocity",
				"label": "Mode"
			},
			"linear": {"type": TYPE_VECTOR3, "default": Vector3.ZERO, "label": "Linear (X/Y/Z)"},
			"angular": {"type": TYPE_VECTOR3, "default": Vector3.ZERO, "label": "Angular (deg/s)"},
			"reference_path": {"type": TYPE_STRING, "default": "", "label": "Reference NodePath"},
			"local_location": {"type": TYPE_BOOL, "default": true, "label": "Local Location"},
			"local_rotation": {"type": TYPE_BOOL, "default": true, "label": "Local Rotation"},
			"local_velocity": {"type": TYPE_BOOL, "default": true, "label": "Local Velocity"},
			"local_force": {"type": TYPE_BOOL, "default": true, "label": "Local Force"},
			"servo_gain": {"type": TYPE_FLOAT, "default": 8.0, "min": 0.0, "max": 1000.0, "label": "Servo Gain"},
			"servo_integral": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 1000.0, "label": "Servo Integral Gain"},
			"servo_derivative": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 1000.0, "label": "Servo Derivative Gain"},
			"servo_damping": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 1.0, "label": "Servo Damping"},
			"max_force": {"type": TYPE_FLOAT, "default": 100.0, "min": 0.0, "max": 100000.0, "label": "Servo Max Force"},
			"use_servo_limit_x": {"type": TYPE_BOOL, "default": false, "label": "Limit Servo X"},
			"servo_min_x": {"type": TYPE_FLOAT, "default": -100.0, "label": "Servo Min X"},
			"servo_max_x": {"type": TYPE_FLOAT, "default": 100.0, "label": "Servo Max X"},
			"use_servo_limit_y": {"type": TYPE_BOOL, "default": false, "label": "Limit Servo Y"},
			"servo_min_y": {"type": TYPE_FLOAT, "default": -100.0, "label": "Servo Min Y"},
			"servo_max_y": {"type": TYPE_FLOAT, "default": 100.0, "label": "Servo Max Y"},
			"use_servo_limit_z": {"type": TYPE_BOOL, "default": false, "label": "Limit Servo Z"},
			"servo_min_z": {"type": TYPE_FLOAT, "default": -100.0, "label": "Servo Min Z"},
			"servo_max_z": {"type": TYPE_FLOAT, "default": 100.0, "label": "Servo Max Z"},
			"local": {"type": TYPE_BOOL, "default": true, "label": "Local Space"}
		}
	},
	"armature": {
		"label": "Armature",
		"params": {
			"skeleton_path": {"type": TYPE_STRING, "default": "Skeleton3D", "label": "Skeleton NodePath"},
			"bone_name": {"type": TYPE_STRING, "default": "", "label": "Bone Name"},
			"constraint_path": {"type": TYPE_STRING, "default": "", "label": "SkeletonModifier NodePath"},
			"target_path": {"type": TYPE_STRING, "default": "", "label": "Constraint Target NodePath"},
			"mode": {"type": "enum", "options": ["Set Rotation", "Reset Pose", "Enable Constraint", "Disable Constraint", "Set Influence", "Set Target"], "default": "Set Rotation", "label": "Mode"},
			"rotation": {"type": TYPE_VECTOR3, "default": Vector3.ZERO, "label": "Bone Rotation (deg)"},
			"influence": {"type": TYPE_FLOAT, "default": 1.0, "min": 0.0, "max": 1.0, "label": "Constraint Influence"}
		}
	},
	"camera": {
		"label": "Camera",
		"params": {
			"camera_path": {"type": TYPE_STRING, "default": "Camera3D", "label": "Camera NodePath"},
			"mode": {"type": "enum", "options": ["Make Current", "Look At Target", "Follow Target"], "default": "Make Current", "label": "Mode"},
			"target_path": {"type": TYPE_STRING, "default": "", "label": "Target NodePath"},
			"follow_offset": {"type": TYPE_VECTOR3, "default": Vector3(0, 2, 6), "label": "Follow Offset"},
			"follow_axis": {"type": "enum", "options": ["Use Offset", "+X", "-X", "+Y", "-Y"], "default": "Use Offset", "label": "Follow Axis (target local)"},
			"smoothing": {"type": TYPE_FLOAT, "default": 6.0, "min": 0.0, "max": 100.0, "label": "Smoothing"},
			"min_distance": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 10000.0, "label": "Minimum Distance"},
			"max_distance": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 10000.0, "label": "Maximum Distance (0 = Off)"},
			"min_height": {"type": TYPE_FLOAT, "default": -1000.0, "min": -10000.0, "max": 10000.0, "label": "Minimum Height"},
			"max_height": {"type": TYPE_FLOAT, "default": 1000.0, "min": -10000.0, "max": 10000.0, "label": "Maximum Height"},
			"use_collision": {"type": TYPE_BOOL, "default": false, "label": "Avoid Obstacles"},
			"collision_margin": {"type": TYPE_FLOAT, "default": 0.2, "min": 0.0, "max": 10.0, "label": "Collision Margin"}
		}
	},
	"constraint": {
		"label": "Constraint",
		"params": {
			"body_path": {"type": TYPE_STRING, "default": "..", "label": "RigidBody NodePath"},
			"mode": {"type": "enum", "options": ["Freeze", "Unfreeze", "Lock Rotation", "Unlock Rotation", "Lock X (3D)", "Unlock X (3D)", "Lock Y (3D)", "Unlock Y (3D)", "Lock Z (3D)", "Unlock Z (3D)", "Maintain Distance"], "default": "Freeze", "label": "Mode"},
			"target_path": {"type": TYPE_STRING, "default": "", "label": "Target NodePath"},
			"distance": {"type": TYPE_FLOAT, "default": 5.0, "min": 0.0, "max": 100000.0, "label": "Distance"},
			"spring_gain": {"type": TYPE_FLOAT, "default": 8.0, "min": 0.0, "max": 1000.0, "label": "Spring Gain"}
		}
	},
	"filter_2d": {
		"label": "Filter 2D",
		"params": {
			"mode": {"type": "enum", "options": ["Enable Grayscale", "Disable Filter", "Set Tint", "Invert", "Sepia", "Blur", "Sharpen", "Dilation", "Erosion", "Laplacian", "Sobel", "Prewitt", "Custom Shader"], "default": "Enable Grayscale", "label": "Mode"},
			"tint": {"type": TYPE_STRING, "default": "#ffffff", "label": "Canvas Tint"},
			"shader_path": {"type": "resource_path", "default": "", "filter": "*.gdshader", "label": "Canvas Shader (.gdshader)"},
			"strength": {"type": TYPE_FLOAT, "default": 1.0, "min": 0.0, "max": 1.0, "label": "Effect Strength"}
		}
	},
	"property": {
		"label": "Property",
		"params": {
			"mode": {
				"type": "enum",
				"options": ["Assign", "Add", "Copy", "Toggle", "Level"],
				"default": "Assign",
				"label": "Mode"
			},
			"prop_name": {"type": TYPE_STRING, "default": "", "label": "Property"},
			"value": {"type": TYPE_STRING, "default": "", "label": "Value / Source Prop"},
			"target_path": {"type": TYPE_STRING, "default": "", "label": "Copy NodePath"}
		}
	},
	"edit_object": {
		"label": "Edit Object",
		"params": {
			"mode": {
				"type": "enum",
				"options": ["Add Object", "End Object", "Replace Mesh", "Track To", "Enable Dynamics", "Disable Dynamics"],
				"default": "Add Object",
				"label": "Mode"
			},
			"scene_path": {"type": "resource_path", "default": "", "filter": "*.tscn,*.scn,*.tres,*.res", "label": "Scene / Mesh"},
			"target_path": {"type": TYPE_STRING, "default": "", "label": "Target NodePath"},
			"up_axis": {"type": "enum", "options": ["Y", "Z"], "default": "Y", "label": "Up Axis"},
			"linear_velocity": {"type": TYPE_VECTOR3, "default": Vector3.ZERO, "label": "Spawn Vel"},
			"angular_velocity": {"type": TYPE_VECTOR3, "default": Vector3.ZERO, "label": "Spawn Angular Velocity (rad/s)"},
			"lifetime": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 9999.0, "label": "Lifetime (s)"}
		}
	},
	"visibility": {
		"label": "Visibility",
		"params": {
			"visible": {"type": TYPE_BOOL, "default": true, "label": "Visible"},
			"disable_collision": {"type": TYPE_BOOL, "default": false, "label": "Sync Collision"},
			"recursive": {"type": TYPE_BOOL, "default": true, "label": "Apply to Children"}
		}
	},
	"animation": {
		"label": "Action",
		"params": {
			"mode": {
				"type": "enum",
				"options": ["Play", "Play Backwards", "Flipper", "Ping Pong", "Play Loop", "Loop End", "Loop Stop on Deactivate", "Property", "Stop", "Pause", "Resume"],
				"default": "Play",
				"label": "Mode"
			},
			"player_path": {"type": TYPE_STRING, "default": "", "label": "AnimPlayer Path"},
			"anim_name": {"type": TYPE_STRING, "default": "", "label": "Animation"},
			"blend": {"type": TYPE_FLOAT, "default": -1.0, "min": -1.0, "max": 10.0, "label": "Blend Time"},
			"start_time": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 999999.0, "label": "Start Time (s)"},
			"end_time": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 999999.0, "label": "End Time (s, 0 = Full Animation)"},
			"continue_last_frame": {"type": TYPE_BOOL, "default": false, "label": "Continue from Last Position"},
			"property_name": {"type": TYPE_STRING, "default": "", "label": "Position Property (s)"},
			"frame_property": {"type": TYPE_STRING, "default": "", "label": "Position Output Property (s)"},
			"speed": {"type": TYPE_FLOAT, "default": 1.0, "min": 0.0, "max": 16.0, "label": "Playback Speed"}
		}
	},
	"sound": {
		"label": "Sound",
		"params": {
			"mode": {
				"type": "enum",
				"options": ["Play", "Play End", "Play Loop", "Loop Stop on Deactivate", "Loop End", "Loop Ping Pong", "Loop Ping Pong End", "Stop", "Pause", "Resume"],
				"default": "Play",
				"label": "Mode"
			},
			"player_path": {"type": TYPE_STRING, "default": "", "label": "AudioPlayer Path"},
			"stream_path": {"type": "resource_path", "default": "", "filter": "*.wav,*.ogg,*.mp3", "label": "Optional Stream"},
			"volume_db": {"type": TYPE_FLOAT, "default": 0.0, "min": -80.0, "max": 24.0, "label": "Volume (dB)"},
			"pitch_scale": {"type": TYPE_FLOAT, "default": 1.0, "min": 0.01, "max": 4.0, "label": "Pitch Scale"},
			"start_position": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 999999.0, "label": "Start Position (s)"},
			"max_distance": {"type": TYPE_FLOAT, "default": 100.0, "min": 0.1, "max": 100000.0, "label": "3D Max Distance"},
			"unit_size": {"type": TYPE_FLOAT, "default": 1.0, "min": 0.01, "max": 1000.0, "label": "3D Unit Size"},
			"attenuation_model": {"type": "enum", "options": ["Inverse", "Inverse Square", "Logarithmic", "Disabled"], "default": "Inverse", "label": "3D Attenuation Model"},
			"emission_angle_enabled": {"type": TYPE_BOOL, "default": false, "label": "3D Directional Emission"},
			"emission_angle_degrees": {"type": TYPE_FLOAT, "default": 90.0, "min": 0.0, "max": 360.0, "label": "3D Emission Angle"},
			"emission_angle_filter_attenuation_db": {"type": TYPE_FLOAT, "default": -12.0, "min": -80.0, "max": 0.0, "label": "3D Outside Cone Attenuation (dB)"}
		}
	},
	"message": {
		"label": "Message",
		"params": {
			"subject": {"type": TYPE_STRING, "default": "", "label": "Subject"},
			"body": {"type": TYPE_STRING, "default": "", "label": "Body"},
			"target": {"type": TYPE_STRING, "default": "", "label": "Target (name/group)"},
			"target_path": {"type": TYPE_STRING, "default": "", "label": "Target NodePath (optional)"}
		}
	},
	"scene": {
		"label": "Scene",
		"params": {
			"mode": {
				"type": "enum",
				"options": ["Change Scene", "Add Scene", "Remove Scene", "Restart", "Pause", "Resume"],
				"default": "Restart",
				"label": "Mode"
			},
			"scene_path": {"type": "resource_path", "default": "", "filter": "*.tscn,*.scn", "label": "Scene Path"},
			"scene_node_path": {"type": TYPE_STRING, "default": "", "label": "Scene NodePath to Remove"}
		}
	},
	"parent": {
		"label": "Parent",
		"params": {
			"mode": {
				"type": "enum",
				"options": ["Set Parent", "Remove Parent"],
				"default": "Set Parent",
				"label": "Mode"
			},
			"parent_path": {"type": TYPE_STRING, "default": "", "label": "Parent NodePath"},
			"preserve_transform": {"type": TYPE_BOOL, "default": true, "label": "Preserve Global Transform"},
			"ghost": {"type": TYPE_BOOL, "default": false, "label": "Ghost While Parented"},
			"compound": {"type": TYPE_BOOL, "default": false, "label": "Compound Collision Shape"}
		}
	},
	"state": {
		"label": "State",
		"params": {
			"mode": {
				"type": "enum",
				"options": ["Set", "Add", "Remove", "Change", "Set Mask", "Change Mask"],
				"default": "Set",
				"label": "Mode"
			},
			"state_bit": {"type": TYPE_INT, "default": 1, "min": 1, "max": 32, "label": "State (1-32)"},
			"state_mask": {"type": TYPE_INT, "default": 1, "min": 0, "max": 4294967295, "label": "State Mask"}
		}
	},
	"random": {
		"label": "Random",
		"params": {
			"prop_name": {"type": TYPE_STRING, "default": "", "label": "Property"},
			"value_type": {"type": "enum", "options": ["Int", "Float", "Bool"], "default": "Int", "label": "Value Type"},
			"min_value": {"type": TYPE_FLOAT, "default": 0.0, "label": "Minimum"},
			"max_value": {"type": TYPE_FLOAT, "default": 1.0, "label": "Maximum"},
			"distribution": {"type": "enum", "options": ["Constant", "Uniform", "Bernoulli", "Poisson", "Normal", "Negative Exponential"], "default": "Uniform", "label": "Distribution"},
			"constant_value": {"type": TYPE_FLOAT, "default": 0.0, "label": "Constant Value"},
			"mean": {"type": TYPE_FLOAT, "default": 0.0, "label": "Mean"},
			"deviation": {"type": TYPE_FLOAT, "default": 1.0, "min": 0.0, "label": "Deviation"},
			"chance": {"type": TYPE_FLOAT, "default": 0.5, "min": 0.0, "max": 1.0, "label": "Chance"},
			"half_life": {"type": TYPE_FLOAT, "default": 1.0, "min": 0.0001, "max": 1000.0, "label": "Half Life"},
			"seed": {"type": TYPE_INT, "default": 0, "min": 0, "max": 2147483647, "label": "Seed (0 = Random)"}
		}
	},
	"game": {
		"label": "Game",
		"params": {
			"mode": {"type": "enum", "options": ["Start", "Restart", "Quit", "Save Config", "Load Config", "Screenshot"], "default": "Quit", "label": "Mode"},
			"config_path": {"type": "resource_path", "default": "user://logic_bricks.cfg", "filter": "*.cfg", "label": "Config Path"},
			"screenshot_path": {"type": TYPE_STRING, "default": "user://screenshot.png", "label": "Screenshot Path"}
		}
	},
	"mouse": {
		"label": "Mouse",
		"params": {
			"mode": {"type": "enum", "options": ["Capture", "Visible", "Hidden", "Release", "Warp", "Look"], "default": "Capture", "label": "Mode"},
			"position": {"type": TYPE_VECTOR2, "default": Vector2.ZERO, "label": "Warp Position"},
			"sensitivity": {"type": TYPE_FLOAT, "default": 0.01, "min": 0.0, "max": 1.0, "label": "Look Sensitivity"},
			"threshold_x": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 1000.0, "label": "Horizontal Motion Threshold"},
			"threshold_y": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 1000.0, "label": "Vertical Motion Threshold"},
			"limit_yaw": {"type": TYPE_BOOL, "default": false, "label": "Limit Yaw"},
			"yaw_min": {"type": TYPE_FLOAT, "default": -180.0, "min": -360.0, "max": 360.0, "label": "Minimum Yaw (deg)"},
			"yaw_max": {"type": TYPE_FLOAT, "default": 180.0, "min": -360.0, "max": 360.0, "label": "Maximum Yaw (deg)"},
			"pitch_min": {"type": TYPE_FLOAT, "default": -89.0, "min": -180.0, "max": 180.0, "label": "Minimum Pitch (deg)"},
			"pitch_max": {"type": TYPE_FLOAT, "default": 89.0, "min": -180.0, "max": 180.0, "label": "Maximum Pitch (deg)"}
		}
	},
	"steering": {
		"label": "Steering",
		"params": {
			"mode": {"type": "enum", "options": ["Seek", "Flee", "Path Following"], "default": "Path Following", "label": "Mode"},
			"agent_path": {"type": TYPE_STRING, "default": "NavigationAgent3D", "label": "NavigationAgent NodePath"},
			"target_path": {"type": TYPE_STRING, "default": "", "label": "Target NodePath"},
			"speed": {"type": TYPE_FLOAT, "default": 5.0, "min": 0.0, "max": 1000.0, "label": "Speed"},
			"acceleration": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 1000.0, "label": "Maximum Acceleration (0 = Instant)"},
			"relax_distance": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 1000.0, "label": "Relax Distance"},
			"facing": {"type": TYPE_BOOL, "default": false, "label": "Face Movement Direction"},
			"facing_axis": {"type": "enum", "options": ["+X", "+Y", "+Z", "-X", "-Y", "-Z"], "default": "+X", "label": "Facing Axis (3D)"},
			"turn_speed": {"type": TYPE_FLOAT, "default": 0.0, "min": 0.0, "max": 720.0, "label": "Maximum Turn Speed (deg/s, 0 = Instant)"}
		}
	}
}


static func make_default_params(param_schema: Dictionary) -> Dictionary:
	var out := {}
	for key in param_schema.keys():
		var entry: Dictionary = param_schema[key]
		var def: Variant = entry.get("default")
		if def is Dictionary:
			out[key] = def.duplicate(true)
		elif def is Array:
			out[key] = def.duplicate(true)
		else:
			out[key] = def
	return out


# ==============================================================================
# SENSOR SETUP & EVALUATION
# ==============================================================================

static func setup_sensor(owner: LogicBrickObject, sensor: LogicBrickSensor, state: Dictionary) -> void:
	var host := owner.get_physics_host()
	if host == null and sensor.type in ["near", "collision"]:
		return
	match sensor.type:
		"delay":
			state["tick"] = 0
		"collision":
			_setup_collision_sensor(host, state)
		"near":
			_setup_near_sensor(host, sensor, state)
		"property":
			state["init"] = false
			state["last_val"] = null


static func _setup_collision_sensor(owner: Node, state: Dictionary) -> void:
	state["contacts"] = {} # instance_id -> Node
	var contacts: Dictionary = state["contacts"]

	if owner is RigidBody3D:
		var rb := owner as RigidBody3D
		rb.contact_monitor = true
		if rb.max_contacts_reported < 8:
			rb.max_contacts_reported = 8
		rb.body_entered.connect(func(b: Node) -> void: contacts[b.get_instance_id()] = b)
		rb.body_exited.connect(func(b: Node) -> void: contacts.erase(b.get_instance_id()))
	elif owner is RigidBody2D:
		var rb2 := owner as RigidBody2D
		rb2.contact_monitor = true
		if rb2.max_contacts_reported < 8:
			rb2.max_contacts_reported = 8
		rb2.body_entered.connect(func(b: Node) -> void: contacts[b.get_instance_id()] = b)
		rb2.body_exited.connect(func(b: Node) -> void: contacts.erase(b.get_instance_id()))
	elif owner is Area3D:
		var area := owner as Area3D
		area.body_entered.connect(func(b: Node) -> void: contacts[b.get_instance_id()] = b)
		area.body_exited.connect(func(b: Node) -> void: contacts.erase(b.get_instance_id()))
		area.area_entered.connect(func(a: Node) -> void: contacts[a.get_instance_id()] = a)
		area.area_exited.connect(func(a: Node) -> void: contacts.erase(a.get_instance_id()))
	elif owner is Area2D:
		var area2 := owner as Area2D
		area2.body_entered.connect(func(b: Node) -> void: contacts[b.get_instance_id()] = b)
		area2.body_exited.connect(func(b: Node) -> void: contacts.erase(b.get_instance_id()))
		area2.area_entered.connect(func(a: Node) -> void: contacts[a.get_instance_id()] = a)
		area2.area_exited.connect(func(a: Node) -> void: contacts.erase(a.get_instance_id()))


static func _setup_near_sensor(owner: Node, sensor: LogicBrickSensor, state: Dictionary) -> void:
	var dist: float = maxf(0.01, float(sensor.params.get("distance", 4.0)))
	var reset_dist: float = maxf(dist, float(sensor.params.get("reset_distance", dist)))
	state["is_near"] = false
	state["dist"] = dist
	state["reset_dist"] = reset_dist
	state["candidates"] = {}

	var candidates: Dictionary = state["candidates"]

	if owner is Node3D:
		var area := Area3D.new()
		area.name = "__LogicBrickNear_" + sensor.id
		area.monitoring = true
		area.monitorable = false
		var col := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = reset_dist
		col.shape = shape
		area.add_child(col)
		area.body_entered.connect(func(b: Node) -> void:
			if b != owner:
				candidates[b.get_instance_id()] = b
		)
		area.body_exited.connect(func(b: Node) -> void: candidates.erase(b.get_instance_id()))
		owner.add_child(area)
		state["area"] = area
	elif owner is Node2D:
		var area2 := Area2D.new()
		area2.name = "__LogicBrickNear_" + sensor.id
		area2.monitoring = true
		area2.monitorable = false
		var col2 := CollisionShape2D.new()
		var shape2 := CircleShape2D.new()
		shape2.radius = reset_dist
		col2.shape = shape2
		area2.add_child(col2)
		area2.body_entered.connect(func(b: Node) -> void:
			if b != owner:
				candidates[b.get_instance_id()] = b
		)
		area2.body_exited.connect(func(b: Node) -> void: candidates.erase(b.get_instance_id()))
		owner.add_child(area2)
		state["area"] = area2


static func eval_sensor(owner: LogicBrickObject, sensor: LogicBrickSensor, _delta: float, state: Dictionary) -> bool:
	var p: Dictionary = sensor.params
	match sensor.type:
		"always":
			return true

		"actuator":
			return owner.get_actuator_active(str(p.get("actuator_name", "")))

		"armature":
			var skeleton_path := NodePath(str(p.get("skeleton_path", "Skeleton3D")))
			var skeleton := owner.get_physics_host().get_node_or_null(skeleton_path)
			var test_type := str(p.get("test_type", "Rotation Threshold"))
			if test_type in ["Linear Error Above", "Linear Error Below", "Rotational Error Above", "Rotational Error Below"]:
				var target_path := NodePath(str(p.get("target_path", "")))
				var target_node := owner.get_physics_host().get_node_or_null(target_path)
				var bone_name_for_error := str(p.get("bone_name", ""))
				var threshold_linear := float(p.get("linear_threshold", 0.1))
				var error_distance := -1.0
				var error_angle := -1.0
				if skeleton is Skeleton3D and target_node is Node3D:
					var skeleton3 := skeleton as Skeleton3D
					var bone_index := skeleton3.find_bone(bone_name_for_error)
					if bone_index >= 0:
						var bone_world := skeleton3.global_transform * skeleton3.get_bone_global_pose(bone_index)
						error_distance = bone_world.origin.distance_to((target_node as Node3D).global_position)
						error_angle = bone_world.basis.get_rotation_quaternion().angle_to((target_node as Node3D).global_basis.get_rotation_quaternion())
				elif skeleton is Skeleton2D and target_node is Node2D:
					var bone2 := (skeleton as Skeleton2D).find_child(bone_name_for_error, true, false) as Bone2D
					if bone2:
						error_distance = bone2.global_position.distance_to((target_node as Node2D).global_position)
						error_angle = absf(wrapf(bone2.global_rotation - (target_node as Node2D).global_rotation, -PI, PI))
				if test_type in ["Rotational Error Above", "Rotational Error Below"]:
					if error_angle < 0.0:
						return false
					var threshold_angle := float(p.get("rotational_threshold", 0.1))
					return error_angle > threshold_angle if test_type == "Rotational Error Above" else error_angle < threshold_angle
				if error_distance < 0.0:
					return false
				return error_distance > threshold_linear if test_type == "Linear Error Above" else error_distance < threshold_linear
			var constraint_path := str(p.get("constraint_path", "")).strip_edges()
			if not constraint_path.is_empty() and skeleton:
				var constraint := skeleton.get_node_or_null(NodePath(constraint_path))
				if constraint == null and skeleton.get_parent():
					constraint = skeleton.get_parent().get_node_or_null(NodePath(constraint_path))
				if constraint == null:
					return false
				var constraint_active: bool
				if constraint is SkeletonModifier3D:
					constraint_active = (constraint as SkeletonModifier3D).active
				elif "active" in constraint and constraint.get("active") is bool:
					constraint_active = constraint.get("active")
				elif "enabled" in constraint and constraint.get("enabled") is bool:
					constraint_active = constraint.get("enabled")
				else:
					return false
				if str(p.get("test_type", "Rotation Threshold")) == "State Changed":
					if not state.has("constraint_state_initialized"):
						state["constraint_state_initialized"] = true
						state["constraint_previous_state"] = constraint_active
						return false
					var changed := constraint_active != bool(state.get("constraint_previous_state", false))
					state["constraint_previous_state"] = constraint_active
					return changed
				return constraint_active
			var bone_name := str(p.get("bone_name", ""))
			var threshold := float(p.get("rotation_threshold", 0.01))
			if skeleton is Skeleton3D:
				var bone_idx := (skeleton as Skeleton3D).find_bone(bone_name)
				return bone_idx >= 0 and Quaternion.IDENTITY.angle_to((skeleton as Skeleton3D).get_bone_pose_rotation(bone_idx)) > threshold
			if skeleton is Skeleton2D:
				var bone := (skeleton as Skeleton2D).find_child(bone_name, true, false) as Bone2D
				return bone != null and absf(bone.rotation - bone.rest.get_rotation()) > threshold
			return false

		"delay":
			var tick: int = int(state.get("tick", 0))
			var delay_ticks: int = maxi(0, int(p.get("delay_ticks", 60)))
			var duration_ticks: int = maxi(0, int(p.get("duration_ticks", 0)))
			var repeat: bool = bool(p.get("repeat", false))
			var end_tick: int = delay_ticks + duration_ticks
			var res: bool = tick >= delay_ticks and (duration_ticks == 0 or tick < end_tick)
			if duration_ticks == 0 and not repeat and tick >= delay_ticks:
				# A zero duration means remain positive after the delay.
				state["tick"] = delay_ticks
			else:
				tick += 1
				if repeat and tick >= end_tick:
					tick = 0
				state["tick"] = tick
			return res

		"keyboard":
			if str(p.get("input_mode", "Input Actions")) == "Raw Keys":
				var qualifier1 := int(p.get("qualifier1", KEY_NONE)) as Key
				var qualifier2 := int(p.get("qualifier2", KEY_NONE)) as Key
				var all_keys := bool(p.get("all_keys", false))
				var primary_pressed := false
				if all_keys:
					primary_pressed = not owner._pressed_keycodes.is_empty()
				else:
					var raw_key := int(p.get("keycode", KEY_SPACE)) as Key
					primary_pressed = Input.is_key_pressed(raw_key)
				return primary_pressed and (qualifier1 == KEY_NONE or Input.is_key_pressed(qualifier1)) and (qualifier2 == KEY_NONE or Input.is_key_pressed(qualifier2))
			if bool(p.get("all_keys", false)):
				for act in InputMap.get_actions():
					if Input.is_action_pressed(act):
						return true
				return false
			var action_name: String = str(p.get("action", "")).strip_edges()
			if action_name.is_empty() or not InputMap.has_action(action_name):
				return false
			return Input.is_action_pressed(action_name)

		"joystick":
			var device := int(p.get("device", 0))
			var reading_device := -1
			var reading_axes: Dictionary = {}
			var reading_buttons: Dictionary = {}
			for joy_id in Input.get_connected_joypads():
				if device >= 0 and device != joy_id:
					continue
				if reading_device < 0:
					reading_device = joy_id
				for axis_index in range(JOY_AXIS_MAX):
					reading_axes[axis_index] = Input.get_joy_axis(joy_id, axis_index as JoyAxis)
				for button_index in range(JOY_BUTTON_MAX):
					reading_buttons[button_index] = Input.is_joy_button_pressed(joy_id, button_index as JoyButton)
				if str(p.get("input_type", "Button")) == "Button" and not bool(p.get("all_events", false)) and Input.is_joy_button_pressed(joy_id, int(p.get("button", 0)) as JoyButton):
					reading_device = joy_id
				if str(p.get("input_type", "Button")) in ["Axis", "Axis Pair"]:
					var selected_axis := int(p.get("axis", 0)) as JoyAxis
					if absf(Input.get_joy_axis(joy_id, selected_axis)) >= float(p.get("threshold", 0.5)):
						reading_device = joy_id
			state["joystick_device"] = reading_device
			state["joystick_axes"] = reading_axes
			state["joystick_buttons"] = reading_buttons
			if bool(p.get("all_events", false)):
				var event_type := str(p.get("input_type", "Button"))
				for joy_id in Input.get_connected_joypads():
					if device >= 0 and device != joy_id:
						continue
					if event_type == "Hat":
						for dpad in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
							if Input.is_joy_button_pressed(joy_id, dpad):
								state["joystick_device"] = joy_id
								return true
					elif event_type == "Button":
						for button_index in range(JOY_BUTTON_MAX):
							if Input.is_joy_button_pressed(joy_id, button_index as JoyButton):
								return true
					else:
						var threshold_all := maxf(0.00001, float(p.get("threshold", 0.5)))
						for axis_index in range(JOY_AXIS_MAX):
							if absf(Input.get_joy_axis(joy_id, axis_index as JoyAxis)) >= threshold_all:
								return true
				return false
			var input_type := str(p.get("input_type", "Button"))
			if input_type == "Button":
				var button := int(p.get("button", 0))
				if device >= 0:
					return Input.is_joy_button_pressed(device, button as JoyButton)
				for joy_id in Input.get_connected_joypads():
					if Input.is_joy_button_pressed(joy_id, button as JoyButton):
						return true
				return false
			if input_type == "Axis Pair":
				var axis_x := int(p.get("axis", 0)) as JoyAxis
				var axis_y := int(p.get("axis_y", 1)) as JoyAxis
				var pair_threshold := maxf(0.00001, float(p.get("threshold", 0.5)))
				var pair_direction := str(p.get("pair_direction", "Right"))
				for joy_id in Input.get_connected_joypads():
					if device >= 0 and device != joy_id:
						continue
					var x := Input.get_joy_axis(joy_id, axis_x)
					var y := Input.get_joy_axis(joy_id, axis_y)
					if pair_direction == "Right" and x >= pair_threshold: return true
					if pair_direction == "Left" and x <= -pair_threshold: return true
					if pair_direction == "Down" and y >= pair_threshold: return true
					if pair_direction == "Up" and y <= -pair_threshold: return true
				return false
			if input_type == "Hat":
				var hat_direction := str(p.get("hat_direction", "Up"))
				var dpad_button := -1
				match hat_direction:
					"Up": dpad_button = JOY_BUTTON_DPAD_UP
					"Down": dpad_button = JOY_BUTTON_DPAD_DOWN
					"Left": dpad_button = JOY_BUTTON_DPAD_LEFT
					"Right": dpad_button = JOY_BUTTON_DPAD_RIGHT
					"UpLeft": return _joy_buttons_pressed(device, [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT])
					"UpRight": return _joy_buttons_pressed(device, [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT])
					"DownLeft": return _joy_buttons_pressed(device, [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT])
					"DownRight": return _joy_buttons_pressed(device, [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT])
				return _joy_buttons_pressed(device, [dpad_button])
			var axis := int(p.get("axis", 0)) as JoyAxis
			var threshold := maxf(0.00001, float(p.get("threshold", 0.5)))
			var direction := str(p.get("direction", "Positive"))
			for joy_id in Input.get_connected_joypads():
				if device >= 0 and device != joy_id:
					continue
				var value := Input.get_joy_axis(joy_id, axis)
				if direction == "Either" and absf(value) >= threshold:
					return true
				if direction == "Positive" and value >= threshold:
					return true
				if direction == "Negative" and value <= -threshold:
					return true
			return false

		"mouse":
			var ev: String = str(p.get("event", "LeftClick"))
			match ev:
				"LeftClick":
					return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
				"RightClick":
					return Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
				"MiddleClick":
					return Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)
				"WheelUp":
					return owner.consume_mouse_flag("wheel_up")
				"WheelDown":
					return owner.consume_mouse_flag("wheel_down")
				"Movement":
					return owner.consume_mouse_flag("movement")
				"MouseOver":
					return _mouse_pick(owner.get_physics_host(), false, p, state)
				"MouseOverAny":
					var hovering := _mouse_pick(owner.get_physics_host(), true, p, state)
					var current_object: Object = state.get("hovered_object")
					var previous_object: Object = state.get("previous_hovered_object")
					state["object_changed"] = current_object != previous_object and (current_object != null or previous_object != null)
					state["previous_hovered_object"] = current_object
					return hovering
			return false

		"collision":
			return _eval_collision(owner.get_physics_host(), p, state)

		"near":
			return _eval_near(owner.get_physics_host(), p, state)

		"radar":
			return _eval_radar(owner.get_physics_host(), p, state)

		"ray":
			return _eval_ray(owner.get_physics_host(), p, state)

		"property":
			return _eval_property(owner, p, state)

		"message":
			var subj: String = str(p.get("subject", ""))
			var msgs := LogicBrickMessageBus.get_matching(subj, owner.get_physics_host())
			state["messages"] = msgs
			return not msgs.is_empty()

		"random":
			var rng: RandomNumberGenerator = state.get("rng") as RandomNumberGenerator
			if rng == null:
				rng = RandomNumberGenerator.new()
				var configured_seed := int(p.get("seed", 0))
				if configured_seed > 0:
					rng.seed = configured_seed
				else:
					rng.randomize()
				state["rng"] = rng
			return rng.randf() < clampf(float(p.get("probability", 0.5)), 0.0, 1.0)

	return false


static func _joy_buttons_pressed(device: int, buttons: Array[int]) -> bool:
	for joy_id in Input.get_connected_joypads():
		if device >= 0 and device != joy_id:
			continue
		var all_pressed := true
		for button in buttons:
			if not Input.is_joy_button_pressed(joy_id, button as JoyButton):
				all_pressed = false
				break
		if all_pressed:
			return true
	return false


static func _node_matches_filter(node: Node, group_filter: String, prop_filter: String) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if not group_filter.is_empty() and not node.is_in_group(group_filter):
		return false
	if not prop_filter.is_empty():
		if node is LogicBrickObject:
			return node.has_prop(prop_filter)
		for child in node.get_children():
			if child is LogicBrickObject and child.has_prop(prop_filter):
				return true
		return node.get(prop_filter) != null
	return true


static func _mouse_pick(host: Node, any_object: bool, p: Dictionary, state: Dictionary) -> bool:
	state["hovered_object"] = null
	state["mouse_hit_position"] = Vector3.ZERO if host is Node3D else Vector2.ZERO
	state["mouse_hit_normal"] = Vector3.ZERO if host is Node3D else Vector2.ZERO
	state["mouse_ray_direction"] = Vector3.ZERO if host is Node3D else Vector2.ZERO
	state["mouse_uv"] = Vector2.ZERO
	if host == null or not host.is_inside_tree():
		return false
	var viewport := host.get_viewport()
	var mouse_position := viewport.get_mouse_position()
	state["mouse_position"] = mouse_position
	if host is Node3D:
		var camera := viewport.get_camera_3d()
		if camera == null:
			return false
		var origin := camera.project_ray_origin(mouse_position)
		var ray_direction := camera.project_ray_normal(mouse_position)
		state["mouse_ray_direction"] = ray_direction
		var query := PhysicsRayQueryParameters3D.create(origin, origin + ray_direction * 10000.0)
		query.collision_mask = int(p.get("mask", 1))
		var space3 := (host as Node3D).get_world_3d().direct_space_state
		var excluded: Array[RID] = []
		for _attempt in 64:
			query.exclude = excluded
			var hit := space3.intersect_ray(query)
			if hit.is_empty():
				break
			var collider := hit.get("collider") as Node
			if collider and _node_matches_filter(collider, str(p.get("group", "")).strip_edges(), str(p.get("property", "")).strip_edges()) and (any_object or _node_is_self_or_child(collider, host)) and _node_matches_material(collider, str(p.get("material", "")).strip_edges()):
				state["hovered_object"] = collider
				state["mouse_hit_position"] = hit.get("position", Vector3.ZERO)
				state["mouse_hit_normal"] = hit.get("normal", Vector3.ZERO)
				state["mouse_uv"] = _mesh_hit_uv(collider, origin, ray_direction)
				return true
			if not bool(p.get("xray", false)):
				break
			if collider is CollisionObject3D:
				excluded.append((collider as CollisionObject3D).get_rid())
			else:
				break
	if host is Node2D:
		var space := (host as Node2D).get_world_2d().direct_space_state
		var query2 := PhysicsPointQueryParameters2D.new()
		query2.position = viewport.get_canvas_transform().affine_inverse() * mouse_position
		state["mouse_ray_direction"] = Vector2.ZERO
		query2.collide_with_areas = true
		query2.collide_with_bodies = true
		query2.collision_mask = int(p.get("mask", 1))
		var point_hits := space.intersect_point(query2, 64)
		for hit2 in point_hits:
			var collider2 := hit2.get("collider") as Node
			if _node_matches_filter(collider2, str(p.get("group", "")).strip_edges(), str(p.get("property", "")).strip_edges()) and (any_object or _node_is_self_or_child(collider2, host)) and _node_matches_material(collider2, str(p.get("material", "")).strip_edges()):
				state["hovered_object"] = collider2
				state["mouse_hit_position"] = query2.position
				state["mouse_uv"] = _sprite_hit_uv(collider2, query2.position)
				state["mouse_hit_normal"] = hit2.get("normal", Vector2.ZERO)
				return true
			if not bool(p.get("xray", false)):
				break
	state["hovered_object"] = null
	return false


static func _node_is_self_or_child(candidate: Node, host: Node) -> bool:
	return candidate != null and (candidate == host or host.is_ancestor_of(candidate))


static func _eval_collision(owner: Node, p: Dictionary, state: Dictionary) -> bool:
	var grp: String = str(p.get("group", "")).strip_edges()
	var prop: String = str(p.get("property", "")).strip_edges()
	var material_path := str(p.get("material", "")).strip_edges()

	var matching_ids: Dictionary = {}
	if owner is CharacterBody3D:
		var cb := owner as CharacterBody3D
		for i in cb.get_slide_collision_count():
			var col := cb.get_slide_collision(i)
			var collider := col.get_collider()
			if collider is Node and _node_matches_filter(collider as Node, grp, prop) and _node_matches_material(collider as Node, material_path):
				matching_ids[(collider as Node).get_instance_id()] = collider

	elif owner is CharacterBody2D:
		var cb2 := owner as CharacterBody2D
		for i in cb2.get_slide_collision_count():
			var col2 := cb2.get_slide_collision(i)
			var collider2 := col2.get_collider()
			if collider2 is Node and _node_matches_filter(collider2 as Node, grp, prop) and _node_matches_material(collider2 as Node, material_path):
				matching_ids[(collider2 as Node).get_instance_id()] = collider2
	else:
		var contacts: Dictionary = state.get("contacts", {})
		var stale: Array = []
		for key in contacts.keys():
			var b: Node = contacts[key] as Node
			if b == null or not is_instance_valid(b):
				stale.append(key)
				continue
			if _node_matches_filter(b, grp, prop) and _node_matches_material(b, material_path):
				matching_ids[key] = b
		for key in stale:
			contacts.erase(key)
	var previous_ids: Dictionary = state.get("matching_contact_ids", {})
	var changed := previous_ids.size() != matching_ids.size()
	if not changed:
		for key in matching_ids:
			if not previous_ids.has(key):
				changed = true
				break
	state["matching_contact_ids"] = matching_ids.duplicate()
	state["contact_changed"] = changed
	state["hit_objects"] = matching_ids.values()
	state["hit_object"] = matching_ids.values()[0] if not matching_ids.is_empty() else null
	return not matching_ids.is_empty()


static func _node_matches_material(node: Node, material_path: String) -> bool:
	if material_path.is_empty():
		return true
	if node == null or not ResourceLoader.exists(material_path):
		return false
	var wanted := load(material_path) as Resource
	if wanted == null:
		return false
	for visual in _collider_visuals(node):
		if visual is GeometryInstance3D and visual.material_override == wanted:
			return true
		if visual is MeshInstance3D and visual.mesh:
			for surface in visual.mesh.get_surface_count():
				if visual.get_active_material(surface) == wanted:
					return true
		if visual is CanvasItem and visual.material == wanted:
			return true
		if visual is Sprite2D and visual.texture == wanted:
			return true
	return false


# Physics queries return the body. Stop at nested bodies so their visuals
# cannot supply a material or UV for the parent.
static func _collider_visuals(body: Node) -> Array[Node]:
	var visuals: Array[Node] = []
	var pending: Array[Node] = [body]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is GeometryInstance3D or current is CanvasItem:
			visuals.append(current)
		for child in current.get_children():
			if not (child is CollisionObject3D or child is CollisionObject2D):
				pending.append(child)
	var parent := body.get_parent()
	if parent is MeshInstance3D or parent is Sprite2D:
		visuals.append(parent)
	return visuals


static func _sprite_hit_uv(body: Node, point: Vector2) -> Vector2:
	for visual in _collider_visuals(body):
		var sprite := visual as Sprite2D
		if not sprite or not sprite.texture or not sprite.is_visible_in_tree():
			continue
		var rect := sprite.get_rect()
		var local := sprite.to_local(point)
		if not rect.has_point(local):
			continue
		var uv := (local - rect.position) / rect.size
		if sprite.flip_h: uv.x = 1.0 - uv.x
		if sprite.flip_v: uv.y = 1.0 - uv.y
		uv = (Vector2(sprite.frame_coords) + uv) / Vector2(sprite.hframes, sprite.vframes)
		if sprite.region_enabled:
			uv = (sprite.region_rect.position + uv * sprite.region_rect.size) / sprite.texture.get_size()
		return uv
	return Vector2.ZERO


static func _mesh_hit_uv(body: Node, origin: Vector3, direction: Vector3) -> Vector2:
	var nearest := INF
	var uv := Vector2.ZERO
	for visual in _collider_visuals(body):
		var instance := visual as MeshInstance3D
		if not instance or not instance.mesh or not instance.is_visible_in_tree():
			continue
		if is_zero_approx(instance.global_basis.determinant()):
			continue
		var triangles := instance.mesh.generate_triangle_mesh()
		if not triangles:
			continue
		var hit := triangles.intersect_segment(instance.to_local(origin), instance.to_local(origin + direction * 10000.0))
		if hit.is_empty():
			continue
		var point: Vector3 = hit["position"]
		var distance := origin.distance_squared_to(instance.to_global(point))
		if distance < nearest:
			nearest = distance
			uv = _triangle_uv(instance.mesh, int(hit["face_index"]), point)
	return uv


static func _triangle_uv(mesh: Mesh, face: int, point: Vector3) -> Vector2:
	# Face indices span all triangle surfaces. Resolve indexed and unindexed meshes.
	var offset := face * 3
	for surface in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays := mesh.surface_get_arrays(surface)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count := vertices.size() if indices.is_empty() else indices.size()
		if offset >= count:
			offset -= count
			continue
		if offset < 0 or offset + 2 >= count or arrays[Mesh.ARRAY_TEX_UV] == null:
			return Vector2.ZERO
		var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var a := offset if indices.is_empty() else indices[offset]
		var b := offset + 1 if indices.is_empty() else indices[offset + 1]
		var c := offset + 2 if indices.is_empty() else indices[offset + 2]
		if coords.size() != vertices.size():
			return Vector2.ZERO
		var weights := Geometry3D.get_triangle_barycentric_coords(point, vertices[a], vertices[b], vertices[c])
		return coords[a] * weights.x + coords[b] * weights.y + coords[c] * weights.z
	return Vector2.ZERO


static func _eval_near(owner: Node, p: Dictionary, state: Dictionary) -> bool:
	var grp: String = str(p.get("group", "")).strip_edges()
	var prop: String = str(p.get("property", "")).strip_edges()
	var dist: float = float(state.get("dist", 4.0))
	var reset_dist: float = float(state.get("reset_dist", 5.0))
	var threshold: float = reset_dist if bool(state.get("is_near", false)) else dist
	var candidates: Dictionary = state.get("candidates", {})

	var matching: Array[Node] = []
	var stale: Array = []

	for key in candidates.keys():
		var b: Node = candidates[key] as Node
		if b == null or not is_instance_valid(b):
			stale.append(key)
			continue
		if not _node_matches_filter(b, grp, prop):
			continue
		if owner is Node3D and b is Node3D:
			if (owner as Node3D).global_position.distance_to((b as Node3D).global_position) <= threshold:
				matching.append(b)
		elif owner is Node2D and b is Node2D:
			if (owner as Node2D).global_position.distance_to((b as Node2D).global_position) <= threshold:
				matching.append(b)

	for key in stale:
		candidates.erase(key)
	state["is_near"] = not matching.is_empty()
	state["near_objects"] = matching
	state["near_object"] = matching[0] if not matching.is_empty() else null
	return not matching.is_empty()


static func _eval_radar(owner: Node, p: Dictionary, state: Dictionary) -> bool:
	var max_distance := maxf(0.01, float(p.get("distance", 10.0)))
	var half_angle := deg_to_rad(clampf(float(p.get("angle", 60.0)), 0.0, 360.0) * 0.5)
	var group_filter := str(p.get("group", "")).strip_edges()
	var prop_filter := str(p.get("property", "")).strip_edges()
	var axis := str(p.get("axis", "-Z"))
	var detected: Array[Node] = []
	if owner is Node3D:
		var n3 := owner as Node3D
		var local_dir := Vector3.FORWARD
		match axis:
			"+X": local_dir = Vector3.RIGHT
			"-X": local_dir = Vector3.LEFT
			"+Y": local_dir = Vector3.UP
			"-Y": local_dir = Vector3.DOWN
			"+Z": local_dir = Vector3.BACK
		var forward := (n3.global_basis * local_dir).normalized()
		var shape := SphereShape3D.new()
		shape.radius = max_distance
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.transform = Transform3D(Basis.IDENTITY, n3.global_position)
		if owner is CollisionObject3D:
			query.exclude = [(owner as CollisionObject3D).get_rid()]
		for hit in n3.get_world_3d().direct_space_state.intersect_shape(query, 64):
			var target := hit.get("collider") as Node3D
			if target and _node_matches_filter(target, group_filter, prop_filter):
				var offset := target.global_position - n3.global_position
				if not offset.is_zero_approx() and offset.length() <= max_distance and forward.angle_to(offset) <= half_angle:
					detected.append(target)
		state["radar_origin"] = n3.global_position
		state["radar_target"] = n3.global_position + forward * max_distance
	elif owner is Node2D:
		var n2 := owner as Node2D
		var forward2 := Vector2.RIGHT.rotated(n2.global_rotation)
		if axis == "-X" or axis == "-Z":
			forward2 = -forward2
		elif axis == "+Y":
			forward2 = Vector2.DOWN.rotated(n2.global_rotation)
		elif axis == "-Y":
			forward2 = Vector2.UP.rotated(n2.global_rotation)
		var shape2 := CircleShape2D.new()
		shape2.radius = max_distance
		var query2 := PhysicsShapeQueryParameters2D.new()
		query2.shape = shape2
		query2.transform = Transform2D(0.0, n2.global_position)
		if owner is CollisionObject2D:
			query2.exclude = [(owner as CollisionObject2D).get_rid()]
		for hit2 in n2.get_world_2d().direct_space_state.intersect_shape(query2, 64):
			var target2 := hit2.get("collider") as Node2D
			if target2 and _node_matches_filter(target2, group_filter, prop_filter):
				var offset2 := target2.global_position - n2.global_position
				if not offset2.is_zero_approx() and offset2.length() <= max_distance and absf(forward2.angle_to(offset2)) <= half_angle:
					detected.append(target2)
		state["radar_origin"] = n2.global_position
		state["radar_target"] = n2.global_position + forward2 * max_distance
	state["radar_objects"] = detected
	return not detected.is_empty()


static func _eval_ray(owner: Node, p: Dictionary, state: Dictionary) -> bool:
	state["ray_object"] = null
	state["ray_position"] = Vector3.ZERO if owner is Node3D else Vector2.ZERO
	state["ray_normal"] = Vector3.ZERO if owner is Node3D else Vector2.ZERO
	state["ray_direction"] = Vector3.ZERO if owner is Node3D else Vector2.ZERO
	var axis: String = str(p.get("axis", "-Z"))
	var ray_len: float = maxf(0.01, float(p.get("range", 10.0)))
	var grp: String = str(p.get("group", "")).strip_edges()
	var prop: String = str(p.get("property", "")).strip_edges()
	var mask: int = int(p.get("mask", 1))

	if owner is Node3D:
		var n3 := owner as Node3D
		var local_dir := Vector3.FORWARD
		match axis:
			"+X": local_dir = Vector3.RIGHT
			"-X": local_dir = Vector3.LEFT
			"+Y": local_dir = Vector3.UP
			"-Y": local_dir = Vector3.DOWN
			"+Z": local_dir = Vector3.BACK
			"-Z": local_dir = Vector3.FORWARD
		var from := n3.global_position
		var ray_direction := (n3.global_basis * local_dir).normalized()
		state["ray_direction"] = ray_direction
		var to := from + ray_direction * ray_len
		var query := PhysicsRayQueryParameters3D.create(from, to, mask)
		if owner is CollisionObject3D:
			query.exclude = [(owner as CollisionObject3D).get_rid()]
		var space3 := n3.get_world_3d().direct_space_state
		var excluded: Array[RID] = query.exclude.duplicate()
		for _attempt in 64:
			query.exclude = excluded
			var result := space3.intersect_ray(query)
			if result.is_empty(): return false
			var collider: Node = result.get("collider") as Node
			if _node_matches_filter(collider, grp, prop) and _node_matches_material(collider, str(p.get("material", "")).strip_edges()):
				state["ray_object"] = collider
				state["ray_position"] = result.get("position", Vector3.ZERO)
				state["ray_normal"] = result.get("normal", Vector3.ZERO)
				return true
			if not bool(p.get("xray", false)) or not collider is CollisionObject3D: return false
			excluded.append((collider as CollisionObject3D).get_rid())
		return false

	if owner is Node2D:
		var n2 := owner as Node2D
		var dir2 := Vector2.RIGHT
		match axis:
			"+X", "+Z": dir2 = Vector2.RIGHT
			"-X", "-Z": dir2 = Vector2.LEFT
			"+Y": dir2 = Vector2.DOWN
			"-Y": dir2 = Vector2.UP
		var from2 := n2.global_position
		var ray_direction2 := dir2.rotated(n2.global_rotation)
		state["ray_direction"] = ray_direction2
		var to2 := from2 + ray_direction2 * ray_len
		var query2 := PhysicsRayQueryParameters2D.create(from2, to2, mask)
		if owner is CollisionObject2D:
			query2.exclude = [(owner as CollisionObject2D).get_rid()]
		var space2 := n2.get_world_2d().direct_space_state
		var excluded2: Array[RID] = query2.exclude.duplicate()
		for _attempt2 in 64:
			query2.exclude = excluded2
			var result2 := space2.intersect_ray(query2)
			if result2.is_empty(): return false
			var collider2: Node = result2.get("collider") as Node
			if _node_matches_filter(collider2, grp, prop) and _node_matches_material(collider2, str(p.get("material", "")).strip_edges()):
				state["ray_object"] = collider2
				state["ray_position"] = result2.get("position", Vector2.ZERO)
				state["ray_normal"] = result2.get("normal", Vector2.ZERO)
				return true
			if not bool(p.get("xray", false)) or not collider2 is CollisionObject2D: return false
			excluded2.append((collider2 as CollisionObject2D).get_rid())
		return false

	return false


static func _eval_property(owner: LogicBrickObject, p: Dictionary, state: Dictionary) -> bool:
	var prop_name: String = str(p.get("prop_name", "")).strip_edges()
	if prop_name.is_empty() or not owner.has_prop(prop_name):
		return false
	var current: Variant = owner.get_prop(prop_name)
	var eval_type: String = str(p.get("eval_type", "Equal"))
	var target_str: String = str(p.get("value", ""))

	match eval_type:
		"Changed":
			if not bool(state.get("init", false)):
				state["init"] = true
				state["last_val"] = current
				return false
			var changed: bool = current != state.get("last_val")
			state["last_val"] = current
			return changed
		"Equal":
			return _compare_variant(current, target_str) == 0
		"NotEqual":
			return _compare_variant(current, target_str) != 0
		"Greater":
			return _compare_variant(current, target_str) > 0
		"Less":
			return _compare_variant(current, target_str) < 0
		"Interval":
			var lo := float(p.get("min_val", "0"))
			var hi := float(p.get("max_val", "1"))
			var num := float(current)
			return num >= lo and num <= hi
	return false


static func _compare_variant(current: Variant, target_str: String) -> int:
	if current is bool:
		var t := target_str.strip_edges().to_lower()
		var tb := t == "true" or t == "1"
		if current == tb:
			return 0
		return 1 if current else -1
	if current is int or current is float:
		var a := float(current)
		var b := float(target_str)
		if is_equal_approx(a, b):
			return 0
		return 1 if a > b else -1
	var sa := str(current)
	if sa == target_str:
		return 0
	return 1 if sa > target_str else -1


# ==============================================================================
# ACTUATOR SETUP & EXECUTION
# ==============================================================================

static func setup_actuator(_owner: LogicBrickObject, _actuator: LogicBrickActuator, _state: Dictionary) -> void:
	pass


static func on_actuator_activate(owner: LogicBrickObject, actuator: LogicBrickActuator, state: Dictionary) -> void:
	var p: Dictionary = actuator.params
	match actuator.type:
		"armature":
			_run_armature(owner, p)
		"camera":
			_run_camera(owner, p)
		"constraint":
			_run_constraint(owner, p, not actuator.target_override.is_empty())
		"filter_2d":
			_run_filter_2d(owner, p)
		"mouse":
			_run_mouse(owner, p)
		"property":
			_run_property(owner, p)
		"edit_object":
			_run_edit_object(owner, p)
		"visibility":
			_run_visibility(owner, p)
		"animation":
			_run_animation(owner, p, state)
		"sound":
			_run_sound(owner, p)
		"message":
			var message_host := owner.get_physics_host()
			var target_path := str(p.get("target_path", "")).strip_edges()
			var target_node := message_host.get_node_or_null(NodePath(target_path)) if not target_path.is_empty() else null
			LogicBrickMessageBus.send(str(p.get("subject", "")), str(p.get("body", "")), str(p.get("target", "")), message_host, target_node)
		"scene":
			_run_scene(owner, p)
		"parent":
			_run_parent(owner, p, state)
		"state":
			_run_state(owner, p)
		"random":
			_run_random(owner, p, state)
		"game":
			_run_game(owner, p)
		"motion":
			# Impulse and Jump fire cleanly on activation edge
			var mode: String = str(p.get("mode", "Velocity"))
			if mode == "Impulse" or mode == "Jump":
				_run_motion(owner, p, owner.get_physics_process_delta_time())


static func step_actuator(owner: LogicBrickObject, actuator: LogicBrickActuator, delta: float, state: Dictionary) -> void:
	if actuator.type == "motion":
		var mode: String = str(actuator.params.get("mode", "Velocity"))
		if mode != "Impulse" and mode != "Jump":
			_run_motion(owner, actuator.params, delta, state)
	elif actuator.type == "steering":
		_run_steering(owner, actuator.params, delta)
	elif actuator.type == "camera" and str(actuator.params.get("mode", "")) == "Follow Target":
		_run_camera(owner, actuator.params)
	elif actuator.type == "constraint" and str(actuator.params.get("mode", "")) == "Maintain Distance":
		_run_constraint(owner, actuator.params, not actuator.target_override.is_empty(), delta)
	elif actuator.type == "mouse" and str(actuator.params.get("mode", "")) == "Look":
		_run_mouse_look(owner, actuator.params)
	elif actuator.type == "animation":
		_step_animation(owner, actuator.params)
	elif actuator.type == "property" and str(actuator.params.get("mode", "")) == "Level":
		_set_property_level(owner, actuator.params, true)


static func on_actuator_deactivate(owner: LogicBrickObject, actuator: LogicBrickActuator, state: Dictionary) -> void:
	if actuator.type == "property" and str(actuator.params.get("mode", "")) == "Level":
		_set_property_level(owner, actuator.params, false)
	elif actuator.type == "sound":
		var sound_mode := str(actuator.params.get("mode", ""))
		var player := _find_audio_player(owner, actuator.params)
		if player and sound_mode in ["Play", "Loop Stop on Deactivate"]:
			player.call("stop")
		elif player and sound_mode in ["Loop End", "Loop Ping Pong End"]:
			var stream: Variant = player.get("stream")
			if stream is AudioStreamWAV:
				(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
			elif stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = false
	elif actuator.type == "animation" and str(actuator.params.get("mode", "")) == "Loop Stop on Deactivate":
		var player := _find_animation_player(owner, actuator.params)
		if player:
			player.stop()
	elif actuator.type == "animation" and str(actuator.params.get("mode", "")) in ["Loop End", "Flipper"]:
		var player := _find_animation_player(owner, actuator.params)
		var anim_name := str(actuator.params.get("anim_name", ""))
		if player and player.has_animation(anim_name):
			var animation := player.get_animation(anim_name)
			if str(actuator.params.get("mode", "")) == "Loop End":
				animation.loop_mode = Animation.LOOP_NONE
			elif player.current_animation == anim_name:
				var current_position := player.current_animation_position
				player.play(anim_name, float(actuator.params.get("blend", -1.0)), -absf(float(actuator.params.get("speed", 1.0))))
				player.seek(current_position, true)
	elif actuator.type == "animation" and str(actuator.params.get("mode", "")) in ["Play", "Play Backwards"]:
		var player := _find_animation_player(owner, actuator.params)
		var anim_name := str(actuator.params.get("anim_name", ""))
		if player and player.current_animation == anim_name:
			if bool(actuator.params.get("continue_last_frame", false)):
				state["last_animation_position"] = {"animation": anim_name, "position": player.current_animation_position}
				player.pause()
			else:
				state.erase("last_animation_position")
				player.stop()


static func _run_armature(owner: LogicBrickObject, p: Dictionary) -> void:
	var host := owner.get_physics_host()
	var mode := str(p.get("mode", "Set Rotation"))
	if mode in ["Enable Constraint", "Disable Constraint", "Set Influence", "Set Target"]:
		var modifier := host.get_node_or_null(NodePath(str(p.get("constraint_path", "")))) as SkeletonModifier3D
		if modifier == null:
			push_warning("Logic Bricks Armature: Constraint modes require a SkeletonModifier3D at the configured path.")
			return
		match mode:
			"Enable Constraint": modifier.active = true
			"Disable Constraint": modifier.active = false
			"Set Influence": modifier.influence = clampf(float(p.get("influence", 1.0)), 0.0, 1.0)
			"Set Target":
				var target := host.get_node_or_null(NodePath(str(p.get("target_path", ""))))
				var has_target_property := false
				for property_info in modifier.get_property_list():
					if str(property_info.get("name", "")) == "target":
						has_target_property = true
						break
				if target and has_target_property:
					modifier.set("target", target)
				else:
					push_warning("Logic Bricks Armature: Selected SkeletonModifier3D has no writable target property.")
		return
	var skeleton := host if host is Skeleton2D or host is Skeleton3D else host.get_node_or_null(NodePath(str(p.get("skeleton_path", "Skeleton3D"))))
	var bone_name := str(p.get("bone_name", ""))
	var reset := mode == "Reset Pose"
	if skeleton is Skeleton3D:
		var skel3d := skeleton as Skeleton3D
		var bone_idx := skel3d.find_bone(bone_name)
		if bone_idx < 0:
			return
		if reset:
			skel3d.reset_bone_pose(bone_idx)
		else:
			var degrees: Vector3 = p.get("rotation", Vector3.ZERO)
			skel3d.set_bone_pose_rotation(bone_idx, Quaternion.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))))
	elif skeleton is Skeleton2D:
		var bone2d := (skeleton as Skeleton2D).find_child(bone_name, true, false) as Bone2D
		if bone2d:
			if reset:
				bone2d.apply_rest()
			else:
				var degrees2: Vector3 = p.get("rotation", Vector3.ZERO)
				bone2d.rotation = deg_to_rad(degrees2.z)


static func _run_camera(owner: LogicBrickObject, p: Dictionary) -> void:
	var host := owner.get_physics_host()
	var camera := host if host is Camera2D or host is Camera3D else host.get_node_or_null(NodePath(str(p.get("camera_path", "Camera3D"))))
	if camera == null:
		return
	if str(p.get("mode", "Make Current")) == "Look At Target":
		var target := host.get_node_or_null(NodePath(str(p.get("target_path", ""))))
		if camera is Camera3D and target is Node3D and target != camera:
			camera.look_at((target as Node3D).global_position, Vector3.UP)
		elif camera is Camera2D and target is Node2D and target != camera:
			(camera as Camera2D).global_rotation = ((target as Node2D).global_position - (camera as Camera2D).global_position).angle()
	elif str(p.get("mode", "")) == "Follow Target":
		var target := host.get_node_or_null(NodePath(str(p.get("target_path", ""))))
		var smoothing := maxf(0.0, float(p.get("smoothing", 6.0)))
		var weight := 1.0 if smoothing == 0.0 else 1.0 - exp(-smoothing * owner.get_physics_process_delta_time())
		if camera is Camera3D and target is Node3D and target != camera:
			var offset: Vector3 = p.get("follow_offset", Vector3(0, 2, 6))
			var target_position := (target as Node3D).global_position
			var follow_axis := str(p.get("follow_axis", "Use Offset"))
			var min_distance := maxf(0.0, float(p.get("min_distance", 0.0)))
			var max_distance := maxf(0.0, float(p.get("max_distance", 0.0)))
			var desired_offset := offset
			if follow_axis == "Use Offset":
				var offset_length := offset.length()
				if offset_length < min_distance and offset_length > 0.0: offset_length = min_distance
				if max_distance > 0.0 and offset_length > max_distance: offset_length = max_distance
				if offset.length() > 0.0:
					desired_offset = offset.normalized() * offset_length
			else:
				var horizontal_distance := Vector2(offset.x, offset.z).length()
				if horizontal_distance < min_distance: horizontal_distance = min_distance
				if max_distance > 0.0 and horizontal_distance > max_distance: horizontal_distance = max_distance
				var basis := (target as Node3D).global_basis
				var axis_direction := Vector3.ZERO
				match follow_axis:
					"+X": axis_direction = basis.x
					"-X": axis_direction = -basis.x
					"+Y": axis_direction = -basis.z
					"-Y": axis_direction = basis.z
				axis_direction.y = 0.0
				if axis_direction.is_zero_approx(): axis_direction = Vector3.BACK
				desired_offset = axis_direction.normalized() * horizontal_distance + Vector3.UP * offset.y
			var desired := target_position + desired_offset
			desired.y = clampf(desired.y, float(p.get("min_height", -1000.0)), float(p.get("max_height", 1000.0)))
			if bool(p.get("use_collision", false)):
				var query := PhysicsRayQueryParameters3D.create(target_position, desired)
				if camera is CollisionObject3D:
					query.exclude = [(camera as CollisionObject3D).get_rid()]
				var hit := (camera as Camera3D).get_world_3d().direct_space_state.intersect_ray(query)
				if not hit.is_empty():
					var away := (desired - target_position).normalized()
					desired = (hit.get("position") as Vector3) - away * float(p.get("collision_margin", 0.2))
			(camera as Camera3D).global_position = (camera as Camera3D).global_position.lerp(desired, weight)
			(camera as Camera3D).look_at((target as Node3D).global_position, Vector3.UP)
		elif camera is Camera2D and target is Node2D and target != camera:
			var offset2: Vector3 = p.get("follow_offset", Vector3.ZERO)
			var desired2 := (target as Node2D).global_position + Vector2(offset2.x, offset2.y)
			(camera as Camera2D).global_position = (camera as Camera2D).global_position.lerp(desired2, weight)
	else:
		if camera is Camera3D:
			(camera as Camera3D).make_current()
		elif camera is Camera2D:
			(camera as Camera2D).make_current()


static func _run_constraint(owner: LogicBrickObject, p: Dictionary, override_body: bool, delta: float = 0.0) -> void:
	var body := owner.get_physics_host() if override_body or str(p.get("body_path", "..")) == ".." else owner.get_node_or_null(NodePath(str(p.body_path)))
	var mode := str(p.get("mode", "Freeze"))
	if mode == "Maintain Distance":
		var target := owner.get_node_or_null(NodePath(str(p.get("target_path", ""))))
		if body is Node3D and target is Node3D and body != target:
			var direction := (body as Node3D).global_position - (target as Node3D).global_position
			if direction.is_zero_approx(): direction = Vector3.BACK
			var desired := (target as Node3D).global_position + direction.normalized() * maxf(0.0, float(p.get("distance", 5.0)))
			var weight := 1.0 if delta <= 0.0 else 1.0 - exp(-maxf(0.0, float(p.get("spring_gain", 8.0))) * delta)
			(body as Node3D).global_position = (body as Node3D).global_position.lerp(desired, weight)
		elif body is Node2D and target is Node2D and body != target:
			var direction2 := (body as Node2D).global_position - (target as Node2D).global_position
			if direction2.is_zero_approx(): direction2 = Vector2.RIGHT
			var desired2 := (target as Node2D).global_position + direction2.normalized() * maxf(0.0, float(p.get("distance", 5.0)))
			var weight2 := 1.0 if delta <= 0.0 else 1.0 - exp(-maxf(0.0, float(p.get("spring_gain", 8.0))) * delta)
			(body as Node2D).global_position = (body as Node2D).global_position.lerp(desired2, weight2)
		return
	if body is RigidBody3D:
		var rb := body as RigidBody3D
		match mode:
			"Freeze": rb.freeze = true
			"Unfreeze": rb.freeze = false
			"Lock Rotation": rb.lock_rotation = true
			"Unlock Rotation": rb.lock_rotation = false
			"Lock X (3D)": rb.axis_lock_linear_x = true
			"Unlock X (3D)": rb.axis_lock_linear_x = false
			"Lock Y (3D)": rb.axis_lock_linear_y = true
			"Unlock Y (3D)": rb.axis_lock_linear_y = false
			"Lock Z (3D)": rb.axis_lock_linear_z = true
			"Unlock Z (3D)": rb.axis_lock_linear_z = false
	elif body is RigidBody2D:
		var rb2 := body as RigidBody2D
		match mode:
			"Freeze": rb2.freeze = true
			"Unfreeze": rb2.freeze = false
			"Lock Rotation": rb2.lock_rotation = true
			"Unlock Rotation": rb2.lock_rotation = false


static func _run_filter_2d(owner: LogicBrickObject, p: Dictionary) -> void:
	var mode := str(p.get("mode", "Enable Grayscale"))
	var layer := owner.get_physics_host().get_node_or_null("__LogicBrickFilter2D") as CanvasLayer
	if mode == "Disable Filter":
		if layer:
			layer.visible = false
		return
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "__LogicBrickFilter2D"
		layer.layer = 100
		owner.get_physics_host().add_child(layer)
		var overlay := ColorRect.new()
		overlay.name = "Filter"
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shader := Shader.new()
		shader.code = """
			shader_type canvas_item;
			uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
			uniform bool grayscale = true;
			uniform vec4 tint : source_color = vec4(1.0);
			uniform float strength : hint_range(0.0, 1.0) = 1.0;
			uniform int effect = 0;
			void fragment() {
				vec4 color = texture(screen_texture, SCREEN_UV);
				if (effect == 0) {
					float luminance = dot(color.rgb, vec3(0.2126, 0.7152, 0.0722));
					color.rgb = mix(color.rgb, vec3(luminance), strength);
				} else if (effect == 1) {
					color.rgb *= mix(vec3(1.0), tint.rgb, strength);
				} else if (effect == 2) {
					color.rgb = mix(color.rgb, vec3(1.0) - color.rgb, strength);
				} else if (effect == 3) {
					vec3 sepia = vec3(dot(color.rgb, vec3(0.393, 0.769, 0.189)), dot(color.rgb, vec3(0.349, 0.686, 0.168)), dot(color.rgb, vec3(0.272, 0.534, 0.131)));
					color.rgb = mix(color.rgb, sepia, strength);
				} else if (effect == 4) {
					vec2 pixel = SCREEN_PIXEL_SIZE * 2.0;
					vec3 blurred = texture(screen_texture, SCREEN_UV + vec2(pixel.x, 0.0)).rgb + texture(screen_texture, SCREEN_UV - vec2(pixel.x, 0.0)).rgb + texture(screen_texture, SCREEN_UV + vec2(0.0, pixel.y)).rgb + texture(screen_texture, SCREEN_UV - vec2(0.0, pixel.y)).rgb;
					color.rgb = mix(color.rgb, blurred * 0.25, strength);
				} else if (effect >= 5) {
					vec2 pixel = SCREEN_PIXEL_SIZE;
					vec3 tl = texture(screen_texture, SCREEN_UV + pixel * vec2(-1.0, -1.0)).rgb;
					vec3 tc = texture(screen_texture, SCREEN_UV + pixel * vec2(0.0, -1.0)).rgb;
					vec3 tr = texture(screen_texture, SCREEN_UV + pixel * vec2(1.0, -1.0)).rgb;
					vec3 ml = texture(screen_texture, SCREEN_UV + pixel * vec2(-1.0, 0.0)).rgb;
					vec3 mr = texture(screen_texture, SCREEN_UV + pixel * vec2(1.0, 0.0)).rgb;
					vec3 bl = texture(screen_texture, SCREEN_UV + pixel * vec2(-1.0, 1.0)).rgb;
					vec3 bc = texture(screen_texture, SCREEN_UV + pixel * vec2(0.0, 1.0)).rgb;
					vec3 br = texture(screen_texture, SCREEN_UV + pixel * vec2(1.0, 1.0)).rgb;
					vec3 filtered = color.rgb;
					if (effect == 5) {
						filtered = clamp(color.rgb * 5.0 - tc - ml - mr - bc, 0.0, 1.0);
					} else if (effect == 6 || effect == 7) {
					filtered = effect == 6 ? max(max(max(tl, tc), max(tr, ml)), max(max(color.rgb, mr), max(max(bl, bc), br))) : min(min(min(tl, tc), min(tr, ml)), min(min(color.rgb, mr), min(min(bl, bc), br)));
				} else if (effect == 8) {
					filtered = abs(color.rgb * 8.0 - tl - tc - tr - ml - mr - bl - bc - br);
				} else if (effect == 9) {
					vec3 gx = -tl + tr - 2.0 * ml + 2.0 * mr - bl + br;
					vec3 gy = -tl - 2.0 * tc - tr + bl + 2.0 * bc + br;
					filtered = clamp(sqrt(gx * gx + gy * gy), 0.0, 1.0);
				} else if (effect == 10) {
					vec3 gx = -tl + tr - ml + mr - bl + br;
					vec3 gy = -tl - tc - tr + bl + bc + br;
					filtered = clamp(sqrt(gx * gx + gy * gy), 0.0, 1.0);
				}
				color.rgb = mix(color.rgb, filtered, strength);
				}
				COLOR = color;
			}
		"""
		var material := ShaderMaterial.new()
		material.shader = shader
		overlay.material = material
		layer.add_child(overlay)
	layer.visible = true
	var filter := layer.get_node("Filter") as ColorRect
	var material := filter.material as ShaderMaterial
	if mode == "Custom Shader":
		var shader_path := str(p.get("shader_path", "")).strip_edges()
		if shader_path.is_empty() or not ResourceLoader.exists(shader_path):
			push_warning("Logic Bricks Filter 2D: Custom Shader mode needs a valid .gdshader resource path.")
			return
		var custom_shader := load(shader_path) as Shader
		if custom_shader == null:
			push_warning("Logic Bricks Filter 2D: Could not load shader '%s'." % shader_path)
			return
		material.shader = custom_shader
		material.set_meta("logic_bricks_custom_shader", true)
		return
	if bool(material.get_meta("logic_bricks_custom_shader", false)):
		material.shader = _get_filter_2d_shader()
		material.set_meta("logic_bricks_custom_shader", false)
	var effect_index := 0
	match mode:
		"Set Tint": effect_index = 1
		"Invert": effect_index = 2
		"Sepia": effect_index = 3
		"Blur": effect_index = 4
		"Sharpen": effect_index = 5
		"Dilation": effect_index = 6
		"Erosion": effect_index = 7
		"Laplacian": effect_index = 8
		"Sobel": effect_index = 9
		"Prewitt": effect_index = 10
	material.set_shader_parameter("effect", effect_index)
	material.set_shader_parameter("tint", Color.from_string(str(p.get("tint", "#ffffff")), Color.WHITE))
	material.set_shader_parameter("strength", clampf(float(p.get("strength", 1.0)), 0.0, 1.0))


static func _get_filter_2d_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """
		shader_type canvas_item;
		uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
		uniform vec4 tint : source_color = vec4(1.0);
		uniform float strength : hint_range(0.0, 1.0) = 1.0;
		uniform int effect = 0;
		void fragment() {
			vec4 color = texture(screen_texture, SCREEN_UV);
			if (effect == 0) {
				float luminance = dot(color.rgb, vec3(0.2126, 0.7152, 0.0722));
				color.rgb = mix(color.rgb, vec3(luminance), strength);
			} else if (effect == 1) {
				color.rgb *= mix(vec3(1.0), tint.rgb, strength);
			} else if (effect == 2) {
				color.rgb = mix(color.rgb, vec3(1.0) - color.rgb, strength);
			} else if (effect == 3) {
				vec3 sepia = vec3(dot(color.rgb, vec3(0.393, 0.769, 0.189)), dot(color.rgb, vec3(0.349, 0.686, 0.168)), dot(color.rgb, vec3(0.272, 0.534, 0.131)));
				color.rgb = mix(color.rgb, sepia, strength);
			} else if (effect == 4) {
				vec2 pixel = SCREEN_PIXEL_SIZE * 2.0;
				vec3 blurred = texture(screen_texture, SCREEN_UV + vec2(pixel.x, 0.0)).rgb + texture(screen_texture, SCREEN_UV - vec2(pixel.x, 0.0)).rgb + texture(screen_texture, SCREEN_UV + vec2(0.0, pixel.y)).rgb + texture(screen_texture, SCREEN_UV - vec2(0.0, pixel.y)).rgb;
				color.rgb = mix(color.rgb, blurred * 0.25, strength);
			} else if (effect >= 5) {
				vec2 pixel = SCREEN_PIXEL_SIZE;
				vec3 tl = texture(screen_texture, SCREEN_UV + pixel * vec2(-1.0, -1.0)).rgb;
				vec3 tc = texture(screen_texture, SCREEN_UV + pixel * vec2(0.0, -1.0)).rgb;
				vec3 tr = texture(screen_texture, SCREEN_UV + pixel * vec2(1.0, -1.0)).rgb;
				vec3 ml = texture(screen_texture, SCREEN_UV + pixel * vec2(-1.0, 0.0)).rgb;
				vec3 mr = texture(screen_texture, SCREEN_UV + pixel * vec2(1.0, 0.0)).rgb;
				vec3 bl = texture(screen_texture, SCREEN_UV + pixel * vec2(-1.0, 1.0)).rgb;
				vec3 bc = texture(screen_texture, SCREEN_UV + pixel * vec2(0.0, 1.0)).rgb;
				vec3 br = texture(screen_texture, SCREEN_UV + pixel * vec2(1.0, 1.0)).rgb;
				vec3 filtered = color.rgb;
				if (effect == 5) {
					filtered = clamp(color.rgb * 5.0 - tc - ml - mr - bc, 0.0, 1.0);
				} else if (effect == 6 || effect == 7) {
					filtered = effect == 6 ? max(max(max(tl, tc), max(tr, ml)), max(max(color.rgb, mr), max(max(bl, bc), br))) : min(min(min(tl, tc), min(tr, ml)), min(min(color.rgb, mr), min(min(bl, bc), br)));
				} else if (effect == 8) {
					filtered = abs(color.rgb * 8.0 - tl - tc - tr - ml - mr - bl - bc - br);
				} else if (effect == 9) {
					vec3 gx = -tl + tr - 2.0 * ml + 2.0 * mr - bl + br;
					vec3 gy = -tl - 2.0 * tc - tr + bl + 2.0 * bc + br;
					filtered = clamp(sqrt(gx * gx + gy * gy), 0.0, 1.0);
				} else if (effect == 10) {
					vec3 gx = -tl + tr - ml + mr - bl + br;
					vec3 gy = -tl - tc - tr + bl + bc + br;
					filtered = clamp(sqrt(gx * gx + gy * gy), 0.0, 1.0);
				}
				color.rgb = mix(color.rgb, filtered, strength);
			}
			COLOR = color;
		}
	"""
	return shader


static func _run_mouse(owner: LogicBrickObject, p: Dictionary) -> void:
	match str(p.get("mode", "Capture")):
		"Capture": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		"Visible": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"Hidden": Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		"Release": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if str(p.get("mode", "")) == "Warp":
		Input.warp_mouse(p.get("position", Vector2.ZERO))


static func _run_mouse_look(owner: LogicBrickObject, p: Dictionary) -> void:
	var body := owner.get_physics_host()
	var relative := owner.consume_mouse_relative()
	var sensitivity := float(p.get("sensitivity", 0.01))
	if absf(relative.x) < maxf(0.0, float(p.get("threshold_x", 0.0))): relative.x = 0.0
	if absf(relative.y) < maxf(0.0, float(p.get("threshold_y", 0.0))): relative.y = 0.0
	if body is Node3D:
		var n3 := body as Node3D
		n3.rotate_y(-relative.x * sensitivity)
		if bool(p.get("limit_yaw", false)):
			var yaw_min := deg_to_rad(float(p.get("yaw_min", -180.0)))
			var yaw_max := deg_to_rad(float(p.get("yaw_max", 180.0)))
			if yaw_min > yaw_max:
				var yaw_swap := yaw_min
				yaw_min = yaw_max
				yaw_max = yaw_swap
			n3.rotation.y = clampf(n3.rotation.y, yaw_min, yaw_max)
		var pitch := clampf(n3.rotation.x - relative.y * sensitivity, deg_to_rad(float(p.get("pitch_min", -89.0))), deg_to_rad(float(p.get("pitch_max", 89.0))))
		n3.rotation.x = pitch
	elif body is Node2D:
		(body as Node2D).rotation -= relative.x * sensitivity


static func _run_steering(owner: Node, p: Dictionary, delta: float = 0.0) -> void:
	var body: Node = owner.get_physics_host() if owner is LogicBrickObject else owner
	var target := body.get_node_or_null(NodePath(str(p.get("target_path", ""))))
	if target == null:
		return
	var mode := str(p.get("mode", "Path Following"))
	var speed := float(p.get("speed", 5.0))
	var acceleration := maxf(0.0, float(p.get("acceleration", 0.0)))
	var relax_distance := maxf(0.0, float(p.get("relax_distance", 0.0)))
	var agent := body.get_node_or_null(NodePath(str(p.get("agent_path", "NavigationAgent3D"))))
	if body is CharacterBody3D and target is Node3D:
		var body3 := body as CharacterBody3D
		var direction := Vector3.ZERO
		if mode == "Path Following":
			if not agent is NavigationAgent3D:
				return
			var nav := agent as NavigationAgent3D
			nav.target_position = (target as Node3D).global_position
			if nav.is_navigation_finished():
				body3.velocity.x = 0.0
				body3.velocity.z = 0.0
				return
			direction = nav.get_next_path_position() - body3.global_position
		else:
			direction = (target as Node3D).global_position - body3.global_position
		if mode == "Flee":
			direction = -direction
		direction.y = 0.0
		var distance3 := direction.length()
		var desired_velocity := Vector3.ZERO if mode != "Flee" and distance3 <= relax_distance else direction.normalized() * speed
		if acceleration > 0.0:
			var planar_velocity := Vector2(body3.velocity.x, body3.velocity.z).move_toward(Vector2(desired_velocity.x, desired_velocity.z), acceleration * delta)
			body3.velocity.x = planar_velocity.x
			body3.velocity.z = planar_velocity.y
		else:
			body3.velocity.x = desired_velocity.x
			body3.velocity.z = desired_velocity.z
		if bool(p.get("facing", false)) and not desired_velocity.is_zero_approx():
			_steering_face_3d(body3, desired_velocity, str(p.get("facing_axis", "+X")), float(p.get("turn_speed", 0.0)), delta)
		if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
	elif body is CharacterBody2D and target is Node2D:
		var body2 := body as CharacterBody2D
		var direction2 := Vector2.ZERO
		if mode == "Path Following":
			if not agent is NavigationAgent2D:
				return
			var nav2 := agent as NavigationAgent2D
			nav2.target_position = (target as Node2D).global_position
			if nav2.is_navigation_finished():
				body2.velocity = Vector2.ZERO
				return
			direction2 = nav2.get_next_path_position() - body2.global_position
		else:
			direction2 = (target as Node2D).global_position - body2.global_position
		if mode == "Flee":
			direction2 = -direction2
		var distance2 := direction2.length()
		var desired_velocity2 := Vector2.ZERO if mode != "Flee" and distance2 <= relax_distance else direction2.normalized() * speed
		body2.velocity = body2.velocity.move_toward(desired_velocity2, acceleration * delta) if acceleration > 0.0 else desired_velocity2
		if bool(p.get("facing", false)) and not desired_velocity2.is_zero_approx():
			var target_angle := desired_velocity2.angle()
			var max_turn := deg_to_rad(maxf(0.0, float(p.get("turn_speed", 0.0)))) * maxf(0.0, delta)
			body2.rotation = target_angle if max_turn <= 0.0 else body2.rotation + clampf(wrapf(target_angle - body2.rotation, -PI, PI), -max_turn, max_turn)
		if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()


static func _steering_face_3d(body: Node3D, velocity: Vector3, facing_axis: String, turn_speed: float, delta: float) -> void:
	var local_axis := Vector3.RIGHT
	match facing_axis:
		"+Y": local_axis = Vector3.UP
		"+Z": local_axis = Vector3.BACK
		"-X": local_axis = Vector3.LEFT
		"-Y": local_axis = Vector3.DOWN
		"-Z": local_axis = Vector3.FORWARD
	var current_axis := (body.global_basis * local_axis).normalized()
	var target_axis := velocity.normalized()
	var correction := Quaternion(current_axis, target_axis)
	var angle := correction.get_angle()
	if angle <= 0.00001:
		return
	var max_angle := deg_to_rad(maxf(0.0, turn_speed)) * maxf(0.0, delta)
	var weight := 1.0 if max_angle <= 0.0 else clampf(max_angle / angle, 0.0, 1.0)
	body.global_basis = Basis(Quaternion.IDENTITY.slerp(correction, weight)) * body.global_basis


static func _clamp_servo_axes(value: Vector3, p: Dictionary) -> Vector3:
	var result := value
	if bool(p.get("use_servo_limit_x", false)):
		result.x = clampf(result.x, minf(float(p.get("servo_min_x", -100.0)), float(p.get("servo_max_x", 100.0))), maxf(float(p.get("servo_min_x", -100.0)), float(p.get("servo_max_x", 100.0))))
	if bool(p.get("use_servo_limit_y", false)):
		result.y = clampf(result.y, minf(float(p.get("servo_min_y", -100.0)), float(p.get("servo_max_y", 100.0))), maxf(float(p.get("servo_min_y", -100.0)), float(p.get("servo_max_y", 100.0))))
	if bool(p.get("use_servo_limit_z", false)):
		result.z = clampf(result.z, minf(float(p.get("servo_min_z", -100.0)), float(p.get("servo_max_z", 100.0))), maxf(float(p.get("servo_min_z", -100.0)), float(p.get("servo_max_z", 100.0))))
	return result


static func _run_motion(owner: Node, p: Dictionary, delta: float, state: Dictionary = {}) -> void:
	var body: Node = owner.get_physics_host() if owner is LogicBrickObject else owner
	var mode: String = str(p.get("mode", "Velocity"))
	var lin: Vector3 = p.get("linear", Vector3.ZERO) as Vector3
	var ang_deg: Vector3 = p.get("angular", Vector3.ZERO) as Vector3
	var ang := Vector3(deg_to_rad(ang_deg.x), deg_to_rad(ang_deg.y), deg_to_rad(ang_deg.z))
	var local_location: bool = bool(p.get("local_location", p.get("local", true)))
	var local_rotation: bool = bool(p.get("local_rotation", p.get("local", true)))
	var local_velocity: bool = bool(p.get("local_velocity", p.get("local", true)))
	var local_force: bool = bool(p.get("local_force", p.get("local", true)))
	var reference: Node = body.get_node_or_null(NodePath(str(p.get("reference_path", "")))) if not str(p.get("reference_path", "")).is_empty() else body

	if body is Node3D:
		var n3 := body as Node3D
		var ref_basis3 := (reference as Node3D).global_basis if reference is Node3D else n3.global_basis
		var dir_lin := (ref_basis3 * lin) if local_velocity or local_force else lin
		var dir_ang := (ref_basis3 * ang) if local_rotation else ang

		if body is RigidBody3D:
			var rb := body as RigidBody3D
			match mode:
				"Translate":
					rb.global_position += (ref_basis3 * lin if local_location else lin) * delta
					rb.rotation += (ang if local_rotation else ang) * delta
				"Velocity":
					rb.linear_velocity = dir_lin
					rb.angular_velocity = dir_ang
				"Servo":
					var velocity_error := dir_lin - rb.linear_velocity
					var integral_error: Vector3 = state.get("servo_integral_error", Vector3.ZERO)
					integral_error += velocity_error * maxf(delta, 0.0)
					var previous_error: Vector3 = state.get("servo_previous_error", velocity_error)
					var derivative_error := (velocity_error - previous_error) / maxf(delta, 0.000001)
					state["servo_integral_error"] = integral_error
					state["servo_previous_error"] = velocity_error
					var servo_force := velocity_error * float(p.get("servo_gain", 8.0)) + integral_error * float(p.get("servo_integral", 0.0)) + derivative_error * float(p.get("servo_derivative", 0.0))
					servo_force *= 1.0 - clampf(float(p.get("servo_damping", 0.0)), 0.0, 1.0)
					servo_force = _clamp_servo_axes(servo_force, p)
					var force_limit := maxf(0.0, float(p.get("max_force", 100.0)))
					if force_limit > 0.0:
						servo_force = servo_force.limit_length(force_limit)
					rb.apply_central_force(servo_force)
				"Force":
					rb.apply_central_force((ref_basis3 * lin) if local_force else lin)
					rb.apply_torque(dir_ang)
				"Impulse", "Jump":
					rb.apply_central_impulse((ref_basis3 * lin) if local_force else lin)
					rb.apply_torque_impulse(dir_ang)
		elif body is CharacterBody3D:
			var cb := body as CharacterBody3D
			match mode:
				"Translate":
					cb.position += (ref_basis3 * lin if local_location else lin) * delta
					cb.rotation += (ang if local_rotation else dir_ang) * delta
				"Velocity":
					if not is_zero_approx(lin.x) or not is_zero_approx(lin.z):
						cb.velocity.x = dir_lin.x
						cb.velocity.z = dir_lin.z
					if not is_zero_approx(lin.y):
						cb.velocity.y = dir_lin.y
					cb.rotation += (ang if local_rotation else dir_ang) * delta
					if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
				"Servo":
					var max_change := maxf(0.0, float(p.get("max_force", 100.0))) * delta
					var velocity_change := (dir_lin - cb.velocity).limit_length(max_change)
					velocity_change = _clamp_servo_axes(velocity_change, p)
					cb.velocity += velocity_change
					if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
				"Force":
					cb.velocity += (ref_basis3 * lin if local_force else lin) * delta
					if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
				"Impulse", "Jump":
					if mode == "Jump" and not is_zero_approx(lin.y):
						cb.velocity.y = lin.y
					else:
						cb.velocity += (ref_basis3 * lin if local_force else lin)
					if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
		else:
			if local_location:
				n3.global_position += ref_basis3 * lin * delta
			else:
				n3.global_position += lin * delta
			n3.rotation += ang * delta if local_rotation else dir_ang * delta

	elif body is Node2D:
		var n2 := body as Node2D
		var lin2 := Vector2(lin.x, lin.y)
		var ref_rotation2 := (reference as Node2D).global_rotation if reference is Node2D else n2.global_rotation
		var dir_lin2 := lin2.rotated(ref_rotation2) if local_velocity or local_force else lin2
		var ang2 := ang.z

		if body is RigidBody2D:
			var rb2 := body as RigidBody2D
			match mode:
				"Translate":
					rb2.global_position += dir_lin2 * delta
					rb2.rotation += ang2 * delta
				"Velocity":
					rb2.linear_velocity = dir_lin2
					rb2.angular_velocity = ang2
				"Servo":
					var velocity_error2 := dir_lin2 - rb2.linear_velocity
					var integral_error2: Vector3 = state.get("servo_integral_error", Vector3.ZERO)
					integral_error2 += Vector3(velocity_error2.x, velocity_error2.y, 0.0) * maxf(delta, 0.0)
					var previous_error2: Vector3 = state.get("servo_previous_error", Vector3(velocity_error2.x, velocity_error2.y, 0.0))
					var derivative_error2 := (Vector3(velocity_error2.x, velocity_error2.y, 0.0) - previous_error2) / maxf(delta, 0.000001)
					state["servo_integral_error"] = integral_error2
					state["servo_previous_error"] = Vector3(velocity_error2.x, velocity_error2.y, 0.0)
					var servo_force2 := velocity_error2 * float(p.get("servo_gain", 8.0)) + Vector2(integral_error2.x, integral_error2.y) * float(p.get("servo_integral", 0.0)) + Vector2(derivative_error2.x, derivative_error2.y) * float(p.get("servo_derivative", 0.0))
					servo_force2 *= 1.0 - clampf(float(p.get("servo_damping", 0.0)), 0.0, 1.0)
					var servo_force3 := _clamp_servo_axes(Vector3(servo_force2.x, servo_force2.y, 0.0), p)
					servo_force2 = Vector2(servo_force3.x, servo_force3.y)
					var force_limit2 := maxf(0.0, float(p.get("max_force", 100.0)))
					if force_limit2 > 0.0:
						servo_force2 = servo_force2.limit_length(force_limit2)
					rb2.apply_central_force(servo_force2)
				"Force":
					rb2.apply_central_force(lin2.rotated(ref_rotation2) if local_force else lin2)
					rb2.apply_torque(ang2)
				"Impulse", "Jump":
					rb2.apply_central_impulse(lin2.rotated(ref_rotation2) if local_force else lin2)
					rb2.apply_torque_impulse(ang2)
		elif body is CharacterBody2D:
			var cb2 := body as CharacterBody2D
			match mode:
				"Translate":
					cb2.position += dir_lin2 * delta
					cb2.rotation += ang2 * delta
				"Velocity":
					if not is_zero_approx(lin2.x):
						cb2.velocity.x = dir_lin2.x
					if not is_zero_approx(lin2.y):
						cb2.velocity.y = dir_lin2.y
					cb2.rotation += ang2 * delta
					if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
				"Servo":
					var max_change2 := maxf(0.0, float(p.get("max_force", 100.0))) * delta
					var velocity_change2 := (dir_lin2 - cb2.velocity).limit_length(max_change2)
					var velocity_change3 := _clamp_servo_axes(Vector3(velocity_change2.x, velocity_change2.y, 0.0), p)
					cb2.velocity += Vector2(velocity_change3.x, velocity_change3.y)
					if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
				"Force":
					cb2.velocity += dir_lin2 * delta
					if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
				"Impulse", "Jump":
					if mode == "Jump" and not is_zero_approx(lin2.y):
						cb2.velocity.y = lin2.y
					else:
						cb2.velocity += dir_lin2
					if owner is LogicBrickObject: (owner as LogicBrickObject).mark_character_move()
		else:
			n2.global_position += dir_lin2 * delta
			n2.rotation += ang2 * delta


static func _run_property(owner: LogicBrickObject, p: Dictionary) -> void:
	var mode: String = str(p.get("mode", "Assign"))
	var prop_name: String = str(p.get("prop_name", "")).strip_edges()
	var val_str: String = str(p.get("value", ""))
	if prop_name.is_empty() or not owner.has_prop(prop_name):
		return

	var current: Variant = owner.get_prop(prop_name)
	match mode:
		"Assign":
			owner.set_prop(prop_name, val_str)
		"Add":
			if current is int:
				owner.set_prop(prop_name, int(current) + int(val_str))
			elif current is float:
				owner.set_prop(prop_name, float(current) + float(val_str))
			elif current is String:
				owner.set_prop(prop_name, str(current) + val_str)
			elif current is Vector2:
				var parts := val_str.replace("(", "").replace(")", "").split(",")
				if parts.size() >= 2:
					owner.set_prop(prop_name, current + Vector2(float(parts[0]), float(parts[1])))
			elif current is Vector3:
				var parts3 := val_str.replace("(", "").replace(")", "").split(",")
				if parts3.size() >= 3:
					owner.set_prop(prop_name, current + Vector3(float(parts3[0]), float(parts3[1]), float(parts3[2])))
		"Toggle":
			if current is bool:
				owner.set_prop(prop_name, not bool(current))
		"Level":
			_set_property_level(owner, p, true)
		"Copy":
			var path_str: String = str(p.get("target_path", "")).strip_edges()
			var src_node: Node = owner if path_str.is_empty() else owner.get_node_or_null(NodePath(path_str))
			var src_header := _find_header(src_node)
			if src_header and src_header.has_prop(val_str):
				owner.set_prop(prop_name, src_header.get_prop(val_str))


static func _set_property_level(owner: LogicBrickObject, p: Dictionary, active: bool) -> void:
	var prop_name := str(p.get("prop_name", "")).strip_edges()
	if prop_name.is_empty() or not owner.has_prop(prop_name):
		return
	var current: Variant = owner.get_prop(prop_name)
	if current is bool:
		owner.set_prop(prop_name, active)
	elif current is int or current is float:
		owner.set_prop(prop_name, 1 if active else 0)


static func _find_header(node: Node) -> LogicBrickObject:
	if node is LogicBrickObject:
		return node as LogicBrickObject
	if node == null:
		return null
	for child in node.get_children():
		var found := _find_header(child)
		if found:
			return found
	return null


static func _run_edit_object(owner: Node, p: Dictionary) -> void:
	var body: Node = owner.get_physics_host() if owner is LogicBrickObject else owner
	var mode: String = str(p.get("mode", "Add Object"))
	var res_path: String = str(p.get("scene_path", "")).strip_edges()

	match mode:
		"End Object":
			body.queue_free()

		"Add Object":
			if res_path.is_empty() or not ResourceLoader.exists(res_path):
				push_warning("Logic Bricks EditObject: Scene not found '%s'." % res_path)
				return
			var packed := load(res_path) as PackedScene
			if packed == null:
				return
			var inst := packed.instantiate()
			var parent := body.get_parent()
			if parent == null:
				parent = body.get_tree().current_scene
			parent.add_child(inst)

			var spawn_vel: Vector3 = p.get("linear_velocity", Vector3.ZERO) as Vector3
			var spawn_angular: Vector3 = p.get("angular_velocity", Vector3.ZERO) as Vector3
			if body is Node3D and inst is Node3D:
				(inst as Node3D).global_transform = (body as Node3D).global_transform
				if inst is RigidBody3D and spawn_vel != Vector3.ZERO:
					(inst as RigidBody3D).linear_velocity = (body as Node3D).global_basis * spawn_vel
				if inst is RigidBody3D and spawn_angular != Vector3.ZERO:
					(inst as RigidBody3D).angular_velocity = (body as Node3D).global_basis * spawn_angular
			elif body is Node2D and inst is Node2D:
				(inst as Node2D).global_transform = (body as Node2D).global_transform
				if inst is RigidBody2D and spawn_vel != Vector3.ZERO:
					(inst as RigidBody2D).linear_velocity = Vector2(spawn_vel.x, spawn_vel.y).rotated((body as Node2D).global_rotation)
				if inst is RigidBody2D and spawn_angular.z != 0.0:
					(inst as RigidBody2D).angular_velocity = spawn_angular.z

			var lifetime: float = float(p.get("lifetime", 0.0))
			if lifetime > 0.0:
				body.get_tree().create_timer(lifetime).timeout.connect(func() -> void:
					if is_instance_valid(inst):
						inst.queue_free()
				)

		"Replace Mesh":
			if res_path.is_empty() or not ResourceLoader.exists(res_path):
				push_warning("Logic Bricks EditObject: Resource not found '%s'." % res_path)
				return
			var res := load(res_path)
			if body is MeshInstance3D and res is Mesh:
				(body as MeshInstance3D).mesh = res as Mesh
			elif body is Sprite2D and res is Texture2D:
				(body as Sprite2D).texture = res as Texture2D

		"Track To":
			var target := body.get_node_or_null(NodePath(str(p.get("target_path", ""))))
			if body is Node3D and target is Node3D:
				(body as Node3D).look_at((target as Node3D).global_position, Vector3.UP if str(p.get("up_axis", "Y")) == "Y" else Vector3.BACK)
			elif body is Node2D and target is Node2D:
				(body as Node2D).global_rotation = ((target as Node2D).global_position - (body as Node2D).global_position).angle()

		"Enable Dynamics", "Disable Dynamics":
			var enabled := mode == "Enable Dynamics"
			if body is RigidBody3D:
				(body as RigidBody3D).freeze = not enabled
			elif body is RigidBody2D:
				(body as RigidBody2D).freeze = not enabled
			else:
				push_warning("Logic Bricks Edit Object: Dynamics can only be toggled on RigidBody2D or RigidBody3D nodes. Collision shapes were left unchanged.")


static func _run_visibility(owner: Node, p: Dictionary) -> void:
	var body: Node = owner.get_physics_host() if owner is LogicBrickObject else owner
	var vis: bool = bool(p.get("visible", true))
	var sync_col: bool = bool(p.get("disable_collision", false))
	_set_visibility_recursive(body, vis, sync_col, bool(p.get("recursive", true)))


static func _set_visibility_recursive(node: Node, visible: bool, sync_collision: bool, recursive: bool) -> void:
	if node is Node3D:
		(node as Node3D).visible = visible
	elif node is CanvasItem:
		(node as CanvasItem).visible = visible
	if sync_collision:
		if node is CollisionShape3D:
			(node as CollisionShape3D).set_deferred("disabled", not visible)
		elif node is CollisionShape2D:
			(node as CollisionShape2D).set_deferred("disabled", not visible)
	if recursive:
		for child in node.get_children():
			_set_visibility_recursive(child, visible, sync_collision, true)


static func _run_animation(owner: LogicBrickObject, p: Dictionary, state: Dictionary) -> void:
	var player := _find_animation_player(owner, p)
	if player == null:
		push_warning("Logic Bricks Action: No AnimationPlayer found on '%s'." % owner.name)
		return
	var anim_name: String = str(p.get("anim_name", ""))
	var blend: float = float(p.get("blend", -1.0))
	var start_time := maxf(0.0, float(p.get("start_time", 0.0)))
	var speed := float(p.get("speed", 1.0))
	match str(p.get("mode", "Play")):
		"Property":
			if player.has_animation(anim_name):
				var position_property := str(p.get("property_name", "")).strip_edges()
				if position_property.is_empty() or not owner.has_prop(position_property):
					return
				player.play(anim_name, blend, 0.0)
				var position := float(owner.get_prop(position_property, 0.0))
				var end_time := float(p.get("end_time", 0.0))
				if end_time > 0.0:
					position = clampf(position, minf(start_time, end_time), maxf(start_time, end_time))
				player.seek(position, true)
		"Play", "Play Loop", "Loop Stop on Deactivate", "Loop End", "Ping Pong", "Flipper":
			if player.has_animation(anim_name):
				var animation := player.get_animation(anim_name)
				var mode := str(p.get("mode", "Play"))
				var last_position: Dictionary = state.get("last_animation_position", {})
				var resume_position := float(last_position.get("position", start_time)) if bool(p.get("continue_last_frame", false)) and str(last_position.get("animation", "")) == anim_name else start_time
				if mode in ["Play Loop", "Loop Stop on Deactivate", "Loop End", "Flipper"]:
					animation.loop_mode = Animation.LOOP_LINEAR
				elif mode == "Ping Pong":
					animation.loop_mode = Animation.LOOP_PINGPONG
				player.play(anim_name, blend, speed)
				player.seek(resume_position, true)
		"Play Backwards":
			if player.has_animation(anim_name):
				var end_time := float(p.get("end_time", 0.0))
				var last_position: Dictionary = state.get("last_animation_position", {})
				var resume_position := float(last_position.get("position", end_time if end_time > 0.0 else player.get_animation(anim_name).length)) if bool(p.get("continue_last_frame", false)) and str(last_position.get("animation", "")) == anim_name else (end_time if end_time > 0.0 else player.get_animation(anim_name).length)
				player.play(anim_name, blend, -absf(speed), true)
				player.seek(resume_position, true)
		"Stop":
			player.stop()
		"Pause":
			player.pause()
		"Resume":
			if player.current_animation.is_empty():
				if player.has_animation(anim_name):
					player.play(anim_name, blend)
			else:
				player.play()


static func _step_animation(owner: LogicBrickObject, p: Dictionary) -> void:
	var player := _find_animation_player(owner, p)
	var anim_name := str(p.get("anim_name", ""))
	if player == null or player.current_animation != anim_name:
		return
	var frame_property := str(p.get("frame_property", "")).strip_edges()
	if not frame_property.is_empty() and owner.has_prop(frame_property):
		owner.set_prop(frame_property, player.current_animation_position)
	var end_time := float(p.get("end_time", 0.0))
	var mode := str(p.get("mode", "Play"))
	if mode == "Play Backwards" and player.current_animation_position <= float(p.get("start_time", 0.0)):
		player.stop()
	elif mode != "Property" and end_time > 0.0 and player.current_animation_position >= end_time:
		player.stop()


static func _find_animation_player(owner: LogicBrickObject, p: Dictionary) -> AnimationPlayer:
	var host := owner.get_physics_host()
	var path_str := str(p.get("player_path", "")).strip_edges()
	if not path_str.is_empty():
		return host.get_node_or_null(NodePath(path_str)) as AnimationPlayer
	if host is AnimationPlayer:
		return host as AnimationPlayer
	for child in host.get_children():
		if child is AnimationPlayer:
			return child as AnimationPlayer
	return null


static func _run_sound(owner: LogicBrickObject, p: Dictionary) -> void:
	var node := _find_audio_player(owner, p)
	if node == null:
		push_warning("Logic Bricks Sound: No AudioStreamPlayer found on '%s'." % owner.name)
		return

	var stream_path: String = str(p.get("stream_path", "")).strip_edges()
	if not stream_path.is_empty() and ResourceLoader.exists(stream_path):
		var stream := load(stream_path) as AudioStream
		if stream:
			node.set("stream", stream)
	node.set("volume_db", float(p.get("volume_db", 0.0)))
	node.set("pitch_scale", float(p.get("pitch_scale", 1.0)))
	if node is AudioStreamPlayer3D:
		var player3d := node as AudioStreamPlayer3D
		player3d.max_distance = float(p.get("max_distance", 100.0))
		player3d.unit_size = float(p.get("unit_size", 1.0))
		match str(p.get("attenuation_model", "Inverse")):
			"Inverse Square": player3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
			"Logarithmic": player3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC
			"Disabled": player3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
			_: player3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		player3d.emission_angle_enabled = bool(p.get("emission_angle_enabled", false))
		player3d.emission_angle_degrees = float(p.get("emission_angle_degrees", 90.0))
		player3d.emission_angle_filter_attenuation_db = float(p.get("emission_angle_filter_attenuation_db", -12.0))

	match str(p.get("mode", "Play")):
		"Play", "Play End":
			if node.get("stream") is AudioStreamWAV:
				(node.get("stream") as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
			elif node.get("stream") is AudioStreamOggVorbis:
				(node.get("stream") as AudioStreamOggVorbis).loop = false
			node.call("play", float(p.get("start_position", 0.0)))
		"Play Loop", "Loop Stop on Deactivate", "Loop End", "Loop Ping Pong", "Loop Ping Pong End":
			if node.get("stream") is AudioStreamWAV:
				var loop_mode := AudioStreamWAV.LOOP_PINGPONG if str(p.get("mode", "")) in ["Loop Ping Pong", "Loop Ping Pong End"] else AudioStreamWAV.LOOP_FORWARD
				(node.get("stream") as AudioStreamWAV).loop_mode = loop_mode
			elif node.get("stream") is AudioStreamOggVorbis:
				if str(p.get("mode", "")) in ["Loop Ping Pong", "Loop Ping Pong End"]:
					push_warning("Logic Bricks Sound: Ping-pong looping is only supported for AudioStreamWAV resources.")
				(node.get("stream") as AudioStreamOggVorbis).loop = true
			node.call("play", float(p.get("start_position", 0.0)))
		"Stop": node.call("stop")
		"Pause": node.set("stream_paused", true)
		"Resume": node.set("stream_paused", false)


static func _find_audio_player(owner: LogicBrickObject, p: Dictionary) -> Node:
	var host := owner.get_physics_host()
	var path_str := str(p.get("player_path", "")).strip_edges()
	if not path_str.is_empty():
		return host.get_node_or_null(NodePath(path_str))
	if host is AudioStreamPlayer or host is AudioStreamPlayer2D or host is AudioStreamPlayer3D:
		return host
	for child in host.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer2D or child is AudioStreamPlayer3D:
			return child
	return null


static func _run_scene(owner: LogicBrickObject, p: Dictionary) -> void:
	var tree := owner.get_tree()
	match str(p.get("mode", "Restart")):
		"Change Scene":
			var path_str: String = str(p.get("scene_path", "")).strip_edges()
			if not path_str.is_empty() and ResourceLoader.exists(path_str):
				tree.change_scene_to_file(path_str)
			else:
				push_warning("Logic Bricks Scene: Invalid scene path '%s'." % path_str)
		"Add Scene":
			var path_add := str(p.get("scene_path", "")).strip_edges()
			var packed := load(path_add) as PackedScene if not path_add.is_empty() and ResourceLoader.exists(path_add) else null
			if packed:
				var instance := packed.instantiate()
				var parent := tree.current_scene if tree.current_scene else tree.root
				parent.add_child(instance)
		"Remove Scene":
			var scene_node := tree.current_scene.get_node_or_null(NodePath(str(p.get("scene_node_path", "")))) if tree.current_scene else null
			if scene_node and scene_node != tree.current_scene:
				scene_node.queue_free()
		"Restart":
			tree.reload_current_scene()
		"Pause":
			tree.paused = true
		"Resume":
			tree.paused = false


static func _run_game(owner: LogicBrickObject, p: Dictionary) -> void:
	var tree := owner.get_tree()
	match str(p.get("mode", "Quit")):
		"Start":
			var main_scene := str(ProjectSettings.get_setting("application/run/main_scene", ""))
			if not main_scene.is_empty() and ResourceLoader.exists(main_scene):
				tree.change_scene_to_file(main_scene)
		"Restart":
			tree.reload_current_scene()
		"Quit":
			tree.quit()
		"Save Config":
			_save_game_config(owner, str(p.get("config_path", "user://logic_bricks.cfg")))
		"Load Config":
			_load_game_config(owner, str(p.get("config_path", "user://logic_bricks.cfg")))
		"Screenshot":
			var image := owner.get_viewport().get_texture().get_image()
			var path := str(p.get("screenshot_path", "user://screenshot.png"))
			var error := image.save_png(path)
			if error != OK:
				push_warning("Logic Bricks Game: Could not save screenshot to '%s' (error %d)." % [path, error])


static func _save_game_config(owner: LogicBrickObject, path: String) -> void:
	var config := ConfigFile.new()
	for property in owner.properties:
		if property:
			config.set_value("logic_brick_properties", property.name, property.value)
	var error := config.save(path)
	if error != OK:
		push_warning("Logic Bricks Game: Could not save config to '%s' (error %d)." % [path, error])


static func _load_game_config(owner: LogicBrickObject, path: String) -> void:
	var config := ConfigFile.new()
	var error := config.load(path)
	if error != OK:
		push_warning("Logic Bricks Game: Could not load config from '%s' (error %d)." % [path, error])
		return
	for property in owner.properties:
		if property and config.has_section_key("logic_brick_properties", property.name):
			owner.set_prop(property.name, config.get_value("logic_brick_properties", property.name))


static func _run_parent(owner: LogicBrickObject, p: Dictionary, state: Dictionary = {}) -> void:
	var host := owner.get_physics_host()
	var root := owner.get_tree().current_scene
	if host == root or host == owner.get_tree().root:
		return
	match str(p.get("mode", "Set Parent")):
		"Set Parent":
			var path_str: String = str(p.get("parent_path", "")).strip_edges()
			var target := host.get_node_or_null(NodePath(path_str))
			if target and target != host and target != host.get_parent() and not host.is_ancestor_of(target):
				host.reparent(target, bool(p.get("preserve_transform", true)))
				if bool(p.get("ghost", false)):
					state["ghost_shapes"] = _set_collision_shapes_disabled(host, true)
				if bool(p.get("compound", false)):
					push_warning("Logic Bricks Parent: Compound collision merging is not supported. The nodes were parented normally.")
		"Remove Parent":
			if root and host.get_parent() != root and not host.is_ancestor_of(root):
				host.reparent(root, true)
				if state.has("ghost_shapes"):
					_restore_collision_shapes(state["ghost_shapes"])
					state.erase("ghost_shapes")


static func _set_collision_shapes_disabled(root: Node, disabled: bool) -> Array[Dictionary]:
	var saved: Array[Dictionary] = []
	var nodes: Array[Node] = [root]
	while not nodes.is_empty():
		var node := nodes.pop_back()
		for child in node.get_children():
			nodes.append(child)
		if node is CollisionShape2D or node is CollisionShape3D:
			var was_disabled := (node as CollisionShape2D).disabled if node is CollisionShape2D else (node as CollisionShape3D).disabled
			saved.append({"node": node, "disabled": was_disabled})
			node.set_deferred("disabled", disabled)
	return saved


static func _restore_collision_shapes(saved: Array) -> void:
	for item in saved:
		var node: Node = item.get("node") as Node
		if node and is_instance_valid(node):
			node.set_deferred("disabled", bool(item.get("disabled", false)))


static func _run_state(owner: LogicBrickObject, p: Dictionary) -> void:
	var bit: int = 1 << clampi(int(p.get("state_bit", 1)) - 1, 0, 31)
	match str(p.get("mode", "Set")):
		"Set":
			owner.active_states = bit
		"Add":
			owner.active_states |= bit
		"Remove":
			owner.active_states &= ~bit
		"Change":
			owner.active_states ^= bit
		"Set Mask":
			owner.active_states = int(p.get("state_mask", 1)) & 0xffffffff
		"Change Mask":
			owner.active_states ^= int(p.get("state_mask", 1)) & 0xffffffff


static func _run_random(owner: LogicBrickObject, p: Dictionary, state: Dictionary) -> void:
	var prop_name := str(p.get("prop_name", "")).strip_edges()
	if prop_name.is_empty() or not owner.has_prop(prop_name):
		return
	var minimum := float(p.get("min_value", 0.0))
	var maximum := float(p.get("max_value", 1.0))
	if minimum > maximum:
		var swap := minimum
		minimum = maximum
		maximum = swap
	var rng: RandomNumberGenerator = state.get("rng") as RandomNumberGenerator
	if rng == null:
		rng = RandomNumberGenerator.new()
		var configured_seed := int(p.get("seed", 0))
		if configured_seed > 0:
			rng.seed = configured_seed
		else:
			rng.randomize()
		state["rng"] = rng
	var value_type := str(p.get("value_type", "Int"))
	var distribution := str(p.get("distribution", "Uniform"))
	var value: Variant
	if distribution == "Constant":
		value = p.get("constant_value", 0.0)
	elif value_type == "Bool" and distribution == "Bernoulli":
		value = rng.randf() < clampf(float(p.get("chance", 0.5)), 0.0, 1.0)
	elif value_type == "Int" and distribution == "Poisson":
		var lambda := maxf(0.0001, float(p.get("mean", 1.0)))
		var limit := exp(-lambda)
		var product := 1.0
		var count := 0
		while product > limit and count < 10000:
			product *= maxf(rng.randf(), 0.000001)
			count += 1
		value = count - 1
	elif value_type == "Float" and distribution == "Normal":
		value = clampf(rng.randfn(float(p.get("mean", 0.0)), maxf(0.0, float(p.get("deviation", 1.0)))), minimum, maximum)
	elif value_type == "Float" and distribution == "Negative Exponential":
		var half_life := maxf(0.0001, float(p.get("half_life", 1.0)))
		var u := minf(rng.randf(), 0.999999)
		var sample := -log(1.0 - u) * half_life / 0.69314718056
		value = clampf(minimum + sample, minimum, maximum)
	elif value_type == "Bool":
		value = rng.randf() >= 0.5
	elif value_type == "Float":
		value = rng.randf_range(minimum, maximum)
	else:
		value = rng.randi_range(int(minimum), int(maximum))
	if value_type == "Bool":
		value = bool(value)
	elif value_type == "Int":
		value = int(value)
	else:
		value = float(value)
	owner.set_prop(prop_name, value)
