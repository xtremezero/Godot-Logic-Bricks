@tool
class_name LogicBrickWireOverlay
extends Control

signal wire_remove_requested(from_kind: String, from_id: String, to_kind: String, to_id: String, from_owner_id: int, to_owner_id: int)

# Array of {from_kind, from_id, to_kind, to_id, p0: Vector2, p1: Vector2, color: Color}
var _wires: Array[Dictionary] = []
var _drag_active: bool = false
var _drag_from_pos: Vector2 = Vector2.ZERO
var _drag_to_pos: Vector2 = Vector2.ZERO
var _drag_color: Color = Color(0.35, 0.85, 1.0, 0.95)
var _hovered_index: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func set_wires(wires: Array[Dictionary]) -> void:
	_wires = wires
	queue_redraw()


func update_drag_line(active: bool, from_global: Vector2 = Vector2.ZERO, to_global: Vector2 = Vector2.ZERO, color: Color = Color(0.35, 0.85, 1.0, 0.95)) -> void:
	_drag_active = active
	if active:
		var inv := get_global_transform().affine_inverse()
		_drag_from_pos = inv * from_global
		_drag_to_pos = inv * to_global
		_drag_color = color
	queue_redraw()


func try_remove_wire_at(global_pos: Vector2) -> bool:
	var local_pos := get_global_transform().affine_inverse() * global_pos
	var idx := _hit_test(local_pos, 8.0)
	if idx >= 0:
		var w: Dictionary = _wires[idx]
		wire_remove_requested.emit(w["from_kind"], w["from_id"], w["to_kind"], w["to_id"], int(w.get("from_owner_id", -1)), int(w.get("to_owner_id", -1)))
		return true
	return false


func update_hover(global_pos: Vector2) -> void:
	var local_pos := get_global_transform().affine_inverse() * global_pos
	var idx := _hit_test(local_pos, 7.0)
	if idx != _hovered_index:
		_hovered_index = idx
		queue_redraw()


var _active := {}

func set_activity(active: Dictionary) -> void:
	_active = active
	set_process(not active.is_empty())
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and not _active.is_empty(): queue_redraw()


func _draw() -> void:
	for i in _wires.size():
		var w: Dictionary = _wires[i]
		var col: Color = w["color"]
		var width := 2.2
		if _active.has("%d:%s" % [w.from_owner_id, w.from_id]):
			col = Color.GREEN_YELLOW
			width = 3.0 + sin(Time.get_ticks_msec() * 0.009)
		if i == _hovered_index:
			col = Color(1.0, 0.35, 0.35, 1.0)
			width = 3.2
		_draw_bezier(w["p0"], w["p1"], col, width)

	if _drag_active:
		_draw_bezier(_drag_from_pos, _drag_to_pos, _drag_color, 2.5)


func _draw_bezier(p0: Vector2, p3: Vector2, color: Color, width: float) -> void:
	var pts := _sample_bezier(p0, p3, 20)
	draw_polyline(pts, color, width, true)


func _sample_bezier(p0: Vector2, p3: Vector2, steps: int) -> PackedVector2Array:
	var dx := maxf(36.0, absf(p3.x - p0.x) * 0.45)
	var p1 := p0 + Vector2(dx, 0.0)
	var p2 := p3 - Vector2(dx, 0.0)
	var pts := PackedVector2Array()
	pts.resize(steps + 1)
	for i in steps + 1:
		var t := float(i) / float(steps)
		var omt := 1.0 - t
		pts[i] = omt * omt * omt * p0 + 3.0 * omt * omt * t * p1 + 3.0 * omt * t * t * p2 + t * t * t * p3
	return pts


func _hit_test(local_pos: Vector2, max_dist: float) -> int:
	var best := -1
	var best_d := max_dist
	for i in _wires.size():
		var w: Dictionary = _wires[i]
		var pts := _sample_bezier(w["p0"], w["p1"], 16)
		for j in pts.size() - 1:
			var closest := Geometry2D.get_closest_point_to_segment(local_pos, pts[j], pts[j + 1])
			var d := local_pos.distance_to(closest)
			if d < best_d:
				best_d = d
				best = i
	return best
