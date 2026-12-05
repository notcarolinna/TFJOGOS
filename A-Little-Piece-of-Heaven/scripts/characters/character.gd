
@tool
extends CharacterBody2D

signal sanity_changed(current: float, previous: float)

const WALK_REFERENCE_SPEED: float = 150.0
const OLIVER_WALK_SPEED_MULTIPLIER: float = 2.5

@export var controllable: bool = true
@export var speed: float = 195.0
@export var character_name: String = "Oliver"
@export var sprite_sheet: Texture2D
@export var directional_idle_sheet: Texture2D
@export var pivot_y: float = 246.0
@export var sprite_scale: float = 1.8
@export_range(0.1, 3600.0, 0.1) var sanity_decay_duration: float = 480.0
@export var sanity_decay_enabled: bool = false

var sanity: float:
	get:
		if Engine.is_editor_hint() or character_name != "Oliver":
			return 100.0
		return GameState.oliver_sanity
	set(value):
		if Engine.is_editor_hint() or character_name != "Oliver":
			return
		var previous := GameState.oliver_sanity
		GameState.oliver_sanity = value
		if GameState.oliver_sanity != previous:
			sanity_changed.emit(GameState.oliver_sanity, previous)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var last_direction: String = "front"


func _ready() -> void:
	add_to_group("characters")
	if character_name == "Oliver":
		add_to_group(&"sanity_source")
	_build_animations()
	sprite.offset = Vector2(0.0, 180.0 - pivot_y)
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	_play_idle_animation()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or character_name != "Oliver" or not sanity_decay_enabled:
		return

	if sanity <= 0.0:
		return

	var decay_rate := GameState.INITIAL_OLIVER_SANITY / maxf(sanity_decay_duration, 0.1)
	change_sanity(-decay_rate * delta)


func change_sanity(amount: float) -> void:
	if character_name == "Oliver":
		sanity += amount


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if not controllable:
		return

	if DialogueManager.is_active or get_tree().has_group(&"inventory_open") \
			or get_tree().has_group(&"narrative_movement_lock") \
			or get_tree().has_group(&"interaction_viewer_open"):
		velocity = Vector2.ZERO
		_play_idle_animation()
		return

	var direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	# Multiplicador exclusivo do Oliver
	var movement_speed := speed

	if character_name == "Oliver":
		movement_speed *= OLIVER_WALK_SPEED_MULTIPLIER

	velocity = direction * movement_speed
	move_and_slide()

	var displacement := get_position_delta()

	if direction == Vector2.ZERO or displacement.dot(direction.normalized()) <= 0.01:
		_play_idle_animation()
		return

	if absf(direction.x) > absf(direction.y):
		last_direction = "right" if direction.x > 0.0 else "left"
	else:
		last_direction = "back" if direction.y < 0.0 else "front"

	sprite.speed_scale = displacement.length() / (delta * WALK_REFERENCE_SPEED)
	sprite.play("walk_" + last_direction)


func _play_idle_animation() -> void:
	sprite.speed_scale = 1.0

	var animation_name := "idle_" + last_direction

	if not sprite.sprite_frames.has_animation(animation_name):
		animation_name = "idle_front"

	if sprite.animation != animation_name or not sprite.is_playing():
		sprite.play(animation_name)


func _build_animations() -> void:
	var sheet := sprite_sheet

	if sheet == null:
		if character_name == "Anna":
			sheet = load("res://assets/sprites/characters/anna/gipsy/Anna_Spritesheet.png")
		else:
			sheet = load("res://assets/sprites/characters/oliver/casual/sanity_100/Oliver_Spritesheet.png")

	var frames := SpriteFrames.new()
	frames.remove_animation("default")

	var names := [
		"walk_right",
		"walk_left",
		"walk_front",
		"walk_back",
		"idle_front"
	]

	for row in range(names.size()):
		var animation_name: String = names[row]

		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, 12.5)
		frames.set_animation_loop(animation_name, true)

		for column in range(16):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(
				column * 128,
				row * 360,
				128,
				360
			)
			frames.add_frame(animation_name, frame)

	if directional_idle_sheet != null:
		_add_directional_idle_animations(frames)

	sprite.sprite_frames = frames


func _add_directional_idle_animations(frames: SpriteFrames) -> void:
	var names := [
		&"idle_right",
		&"idle_left",
		&"idle_back"
	]

	for row in range(names.size()):
		var animation_name: StringName = names[row]

		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, 4.0)
		frames.set_animation_loop(animation_name, true)

		for column in range(3):
			var frame := AtlasTexture.new()
			frame.atlas = directional_idle_sheet
			frame.region = Rect2(
				column * 128,
				row * 360,
				128,
				360
			)

			frames.add_frame(
				animation_name,
				frame,
				1.0 if column == 1 else 4.0
			)

		# Use the middle pose again as the torso returns to rest.
		frames.add_frame(
			animation_name,
			frames.get_frame_texture(animation_name, 1)
		)
