# Logic Bricks

Select a node in the scene tree, open **Logic Bricks** in the bottom panel, and click **Add Logic Bricks**. This creates a LogicBrickObject child. Selecting the parent opens its first direct logic child. Select a specific child to edit it when there are several. **Pin** keeps the current selection in the panel.

## Choosing a target

- **Parent** controls the node above the logic child. For example, add a Keyboard sensor, an AND controller and a Motion actuator to a CharacterBody2D. Connect their pins, choose Raw Keys, bind D, and set Linear X to 200 in Velocity mode.
- **Self** targets the LogicBrickObject. It is a plain Node. Use it for standalone logic or to work with its children. Motion needs a spatial target.
- **Custom Node** lets you pick another node in the scene. The path is relative to the LogicBrickObject.

For a switch that hides a door, leave the switch in Parent mode. Connect Keyboard → AND → Visibility. Click **Target** on Visibility, choose the door, and set visibility off. **Reset** restores the inherited target. Logic properties and controller states belong to the LogicBrickObject.

## Editing

Open **+ Add** and type to find an entry. Drag the type badge to another card in the same column to reorder it. The **⋮** menu offers mute, duplicate, move and show connected bricks. Ctrl+D duplicates the hovered card. Copies keep incoming links and receive a new ID.

Under **Options**, save a preset as a .tres file. Loading one replaces the active object's bricks and properties in one undoable edit. Check relative paths when reusing a preset elsewhere. External nodes are not included.

In an editor debug session, active cards and outgoing wires light up when the running scene and node paths match the edited scene. Runtime-created nodes without a matching editor node cannot be highlighted.
