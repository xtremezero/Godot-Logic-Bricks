# Logic Bricks demos

Open either scene from your Godot project and run it.

- `logic_bricks_2d_demo.tscn` creates a CharacterBody2D. Hold `ui_right` to move it.
- `logic_bricks_3d_demo.tscn` creates a CharacterBody3D. Hold `ui_up` to move it forward. A camera is included.

The 2D scene also demonstrates a tapped Keyboard sensor, an integer property, an OR controller, and a Property actuator that increments `score` when you press `ui_accept`.
The 3D scene adds a Collision sensor, an OR controller, and a Visibility actuator that hides the player after it touches the floor.

Both scenes build a Logic Brick Object child at runtime. Select that child in the editor to inspect its bricks in the Logic Bricks panel.
