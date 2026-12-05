@tool
extends Node2D

@export var wall_junction := PackedVector2Array()
@export var opening_guides: Array[PackedVector2Array] = []
@export var wall_color := Color(0.2, 0.9, 1.0, 0.95)
@export var footprint_color := Color(0.2, 1.0, 0.45, 0.95)
@export var occlusion_color := Color(1.0, 0.25, 0.85, 0.95)
@export var opening_color := Color(1.0, 0.75, 0.2, 0.95)
@export_range(0.5, 4.0, 0.25) var guide_width := 1.25


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return

	if wall_junction.size() >= 2:
		draw_polyline(wall_junction, wall_color, guide_width, false)
	for opening in opening_guides:
		_draw_outline(opening, opening_color)

	var collision_root := get_parent()
	if collision_root == null:
		return
	for obstacle in collision_root.get_children():
		if not obstacle is CollisionPolygon2D:
			continue
		var color := wall_color if obstacle.name.begins_with("Wall_") else footprint_color
		_draw_collider_outline(obstacle, color)
		for area in obstacle.get_children():
			if not area is Area2D:
				continue
			for contour in area.get_children():
				if contour is CollisionPolygon2D:
					_draw_collider_outline(contour, occlusion_color)


func _draw_collider_outline(collider: CollisionPolygon2D, color: Color) -> void:
	if collider.disabled or collider.polygon.size() < 3:
		return
	var points := PackedVector2Array()
	for point in collider.polygon:
		points.append(to_local(collider.to_global(point)))
	points.append(points[0])
	draw_polyline(points, color, guide_width, false)


func _draw_outline(points: PackedVector2Array, color: Color) -> void:
	if points.size() < 2:
		return
	var closed_path := points.duplicate()
	if closed_path[0] != closed_path[-1]:
		closed_path.append(closed_path[0])
	draw_polyline(closed_path, color, guide_width, false)
