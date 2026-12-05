@tool
extends Node2D

const ROOM_SHADOW_SHADER := preload("res://resources/shaders/room_shadow_lighting.gdshader")
const CANDLE_SCENE := preload("res://scenes/props/Luz_Vela.tscn")
const ROOM_LIGHT_GROUP: StringName = &"character_shadow_lights"
const REFERENCE_ROOM_SIZE := Vector2(1670.0, 941.0)
const REFERENCE_WALK_SPEED := 195.0
const MIN_ROOM_WALK_SPEED := 140.0
const MAX_ROOM_WALK_SPEED := 310.0

@export var floor_name: String = ""
@export var room_name: String = ""
@export var background_texture: Texture2D
@export var spawn_position := Vector2.ZERO
@export var camera_zoom := 1.0
@export var ambient_color := Color.WHITE
@export var light_positions := PackedVector2Array()

@onready var oliver: CharacterBody2D = $Oliver
@onready var anna: CharacterBody2D = $Anna
@onready var camera: Camera2D = $Camera2D
@onready var ambient: CanvasModulate = $Ambient


func _enter_tree() -> void:
	# Occluders use the texture and material when their own _ready() runs.
	var background: Sprite2D = $Background
	if background_texture != null:
		background.texture = background_texture
	background.centered = true
	background.z_index = -3
	background.process_priority = 100
	var receiver := ShaderMaterial.new()
	receiver.shader = ROOM_SHADOW_SHADER
	background.material = receiver


func _ready() -> void:
	y_sort_enabled = true
	if Engine.is_editor_hint():
		return

	camera.zoom = Vector2.ONE * camera_zoom
	_spawn_characters_at_room_entry()
	_set_oliver_room_speed()
	_create_room_bounds()


func _set_oliver_room_speed() -> void:
	if background_texture == null:
		return

	var room_area := background_texture.get_size().x * background_texture.get_size().y
	var reference_area := REFERENCE_ROOM_SIZE.x * REFERENCE_ROOM_SIZE.y
	var room_scale := sqrt(room_area / reference_area)
	var camera_scale := maxf(camera_zoom, 0.1)
	oliver.set("speed", clampf(
		REFERENCE_WALK_SPEED * room_scale / camera_scale,
		MIN_ROOM_WALK_SPEED,
		MAX_ROOM_WALK_SPEED
	))


func _spawn_characters_at_room_entry() -> void:
	oliver.position = spawn_position
	anna.position = spawn_position + Vector2(220.0, 0.0)


func _create_room_bounds() -> void:
	if background_texture == null:
		return
	var background: Sprite2D = $Background
	var background_rect := background.get_rect()
	var background_to_room := global_transform.affine_inverse() * background.global_transform
	var corners := PackedVector2Array([
		background_to_room * background_rect.position,
		background_to_room * Vector2(background_rect.end.x, background_rect.position.y),
		background_to_room * background_rect.end,
		background_to_room * Vector2(background_rect.position.x, background_rect.end.y),
	])
	var bounds := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		bounds = bounds.expand(corner)
	var center := bounds.get_center()
	var body := StaticBody2D.new()
	body.name = "RoomBounds"
	body.collision_layer = 1
	body.collision_mask = 1
	add_child(body)
	_add_wall(body, "North", Vector2(center.x, bounds.position.y), Vector2(bounds.size.x, 32.0))
	_add_wall(body, "South", Vector2(center.x, bounds.end.y), Vector2(bounds.size.x, 32.0))
	_add_wall(body, "West", Vector2(bounds.position.x, center.y), Vector2(32.0, bounds.size.y))
	_add_wall(body, "East", Vector2(bounds.end.x, center.y), Vector2(32.0, bounds.size.y))


func _add_wall(body: StaticBody2D, wall_name: String, wall_position: Vector2, wall_size: Vector2) -> void:
	var collision := CollisionShape2D.new()
	collision.name = wall_name
	var shape := RectangleShape2D.new()
	shape.size = wall_size
	collision.shape = shape
	collision.position = wall_position
	body.add_child(collision)
