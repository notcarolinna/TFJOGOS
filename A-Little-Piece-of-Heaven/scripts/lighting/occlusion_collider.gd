extends Area2D
## Draws the nearest Background sprite inside the collision polygon.
## Assign background to use another sprite, or foreground_visual to sort a separate item.

const RoomShadowLighting := preload("res://scripts/lighting/room_shadow_lighting.gd")
const SURFACE_LIGHT_MATERIAL := preload("res://resources/materials/room_surface_lighting.tres")

@export var background: Sprite2D
## Optional transparent cutout for objects with openings or fine details.
@export var cutout_texture: Texture2D
## Top-left pixel of the cutout in the background texture.
@export var cutout_texture_origin := Vector2.ZERO
## Moves the depth line in the room without moving the visible cutout.
@export var depth_offset: float = 0.0
@export var foreground_visual: CanvasItem
@export var character_group: StringName = &"characters"
@export var front_z_index: int = 1
@export var behind_z_index: int = -1

var _characters: Array[Node2D] = []

func _ready() -> void:
	if background == null and foreground_visual == null:
		background = _find_background()
	if background != null:
		_draw_background_cutout()
		set_process(false)
		return

	monitoring = true
	if foreground_visual == null and get_parent() is Sprite2D:
		foreground_visual = get_parent() as CanvasItem
	if foreground_visual != null:
		foreground_visual.z_index = behind_z_index
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _find_background() -> Sprite2D:
	var ancestor := get_parent()
	while ancestor != null and ancestor != get_tree().root:
		if ancestor.name == &"Background" and ancestor is Sprite2D:
			return ancestor as Sprite2D
		var candidate := ancestor.get_node_or_null(^"Background") as Sprite2D
		if candidate != null:
			return candidate
		ancestor = ancestor.get_parent()
	return null

func _process(_delta: float) -> void:
	if background != null or foreground_visual == null:
		return

	var should_draw_in_front := false
	for character in _characters:
		if is_instance_valid(character) and character.global_position.y < global_position.y:
			should_draw_in_front = true
			break

	foreground_visual.z_index = front_z_index if should_draw_in_front else behind_z_index

func _draw_background_cutout() -> void:
	var shape := get_node_or_null(^"CollisionPolygon2D") as CollisionPolygon2D
	if background.texture == null:
		return

	var room := background.get_parent() as Node2D
	if room == null:
		return

	var texture := background.texture
	var point_space: Node2D = shape
	var texture_origin := background.get_rect().position
	var points: PackedVector2Array
	if cutout_texture != null:
		texture = cutout_texture
		point_space = background
		texture_origin += cutout_texture_origin
		var bounds := Rect2(texture_origin, texture.get_size())
		points = PackedVector2Array([
			bounds.position,
			Vector2(bounds.end.x, bounds.position.y),
			bounds.end,
			Vector2(bounds.position.x, bounds.end.y),
		])
	elif shape == null or shape.disabled or shape.polygon.size() < 3:
		return
	else:
		points = shape.polygon

	var cutout := Polygon2D.new()
	var room_points := PackedVector2Array()
	var texture_points := PackedVector2Array()
	var depth_y := -INF
	for point in points:
		var world_point := point_space.to_global(point)
		var room_point := room.to_local(world_point)
		room_points.append(room_point)
		texture_points.append(background.to_local(world_point) - texture_origin)
		depth_y = maxf(depth_y, room_point.y)

	# Sort at the lower edge while keeping the cutout aligned with the background.
	cutout.position = Vector2(0.0, depth_y + depth_offset)
	for index in range(room_points.size()):
		room_points[index] -= cutout.position
	cutout.polygon = room_points
	cutout.uv = texture_points
	cutout.texture = texture
	cutout.material = SURFACE_LIGHT_MATERIAL
	var receiver := background as RoomShadowLighting
	var footprint := get_parent() as CollisionPolygon2D
	if footprint == null:
		footprint = shape
	if receiver != null and footprint != null:
		receiver.configure_furniture_shadow_receiver(cutout, footprint)
	cutout.texture_filter = background.texture_filter
	cutout.light_mask = background.light_mask
	room.y_sort_enabled = true
	room.add_child.call_deferred(cutout)
	tree_exiting.connect(cutout.queue_free)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(character_group) and not _characters.has(body):
		_characters.append(body)

func _on_body_exited(body: Node2D) -> void:
	_characters.erase(body)
