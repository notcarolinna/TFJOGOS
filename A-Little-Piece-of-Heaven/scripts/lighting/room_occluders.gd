@tool
extends StaticBody2D

const RoomShadowLighting := preload("res://scripts/lighting/room_shadow_lighting.gd")
const SURFACE_LIGHT_MATERIAL := preload("res://resources/materials/room_surface_lighting.tres")

@export var background: Sprite2D
## Walls cast direct shadows. Other colliders cast short floor shadows through the distance field.
@export var direct_light_blockers: Array[CollisionPolygon2D] = []:
	set(value):
		direct_light_blockers = value
		_geometry.clear()
## Enables short contact shadows from furniture on the room floor.
@export var receive_furniture_shadows: bool = false

var _geometry: Dictionary[CollisionPolygon2D, PackedVector2Array] = {}
var _geometry_layer: Node2D
var _texture: Texture2D
var _bounds := Rect2()


func _ready() -> void:
	_update_geometry()
	set_process(Engine.is_editor_hint())


func _exit_tree() -> void:
	if is_instance_valid(_geometry_layer):
		_geometry_layer.queue_free()


func _process(_delta: float) -> void:
	_update_geometry()


func _update_geometry() -> void:
	if not is_instance_valid(background) or background.texture == null:
		return
	var receiver := background.material as ShaderMaterial
	if receiver != null:
		receiver.set_shader_parameter(&"receive_furniture_shadows", receive_furniture_shadows)

	var world_to_background := background.global_transform.affine_inverse()
	var geometry: Dictionary[CollisionPolygon2D, PackedVector2Array] = {}
	for child in get_children():
		var obstacle := child as CollisionPolygon2D
		if obstacle == null:
			continue
		_collect_polygon(geometry, obstacle, world_to_background)
		for area in obstacle.get_children():
			if area is Area2D:
				for contour in area.get_children():
					_collect_polygon(geometry, contour as CollisionPolygon2D, world_to_background)

	var bounds := background.get_rect()
	if is_instance_valid(_geometry_layer):
		if _geometry_layer.get_parent() == background and geometry == _geometry and background.texture == _texture and bounds == _bounds:
			return
		_geometry_layer.get_parent().remove_child(_geometry_layer)
		_geometry_layer.queue_free()

	_geometry = geometry
	_texture = background.texture
	_bounds = bounds
	_geometry_layer = Node2D.new()
	_geometry_layer.name = "CollisionLighting"
	# Rendering follows the background even when the physics colliders are hidden.
	background.add_child(_geometry_layer, false, Node.INTERNAL_MODE_BACK)

	var background_polygon := PackedVector2Array([
		bounds.position,
		Vector2(bounds.end.x, bounds.position.y),
		bounds.end,
		Vector2(bounds.position.x, bounds.end.y),
	])
	for collider: CollisionPolygon2D in geometry:
		var points := geometry[collider]
		var obstacle := collider
		if collider.get_parent() is Area2D:
			obstacle = collider.get_parent().get_parent() as CollisionPolygon2D
		var blocks_direct_light := obstacle in direct_light_blockers
		if collider == obstacle:
			_add_light_occluder(points, blocks_direct_light)
		for contour in Geometry2D.intersect_polygons(points, background_polygon):
			_add_surface(contour, null if blocks_direct_light else obstacle)


func _collect_polygon(
	geometry: Dictionary[CollisionPolygon2D, PackedVector2Array],
	collider: CollisionPolygon2D,
	world_to_background: Transform2D,
) -> void:
	if collider != null and not collider.disabled and collider.polygon.size() >= 3:
		geometry[collider] = (world_to_background * collider.global_transform) * collider.polygon


func _add_light_occluder(points: PackedVector2Array, blocks_direct_light: bool) -> void:
	# Block light entering the obstacle. Lights placed on it can still illuminate the room.
	if not Geometry2D.is_polygon_clockwise(points):
		points = points.duplicate()
		points.reverse()
	var shape := OccluderPolygon2D.new()
	shape.polygon = points
	shape.cull_mode = OccluderPolygon2D.CULL_COUNTER_CLOCKWISE
	var occluder := LightOccluder2D.new()
	occluder.occluder = shape
	occluder.occluder_light_mask = 1 if blocks_direct_light else 0
	occluder.sdf_collision = not blocks_direct_light
	_geometry_layer.add_child(occluder)


func _add_surface(points: PackedVector2Array, footprint: CollisionPolygon2D) -> void:
	# Redraw the obstacle above the floor shadows with Godot's normal light and occlusion.
	var surface := Polygon2D.new()
	surface.z_as_relative = false
	surface.z_index = -1
	surface.polygon = points
	surface.uv = Transform2D(0.0, -_bounds.position) * points
	surface.texture = _texture
	surface.material = SURFACE_LIGHT_MATERIAL
	var receiver := background as RoomShadowLighting
	if footprint != null and receiver != null:
		receiver.configure_furniture_shadow_receiver(surface, footprint)
	surface.texture_filter = background.texture_filter
	surface.light_mask = background.light_mask
	_geometry_layer.add_child(surface)
