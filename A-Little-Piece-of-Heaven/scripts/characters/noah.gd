extends CharacterBody2D

enum Action { IDLE, SIT, STAND, WALK, RUN }

const SPRITESHEET: Texture2D = preload("res://assets/sprites/characters/noah/Noah_Akita_Spritesheet.png")
const WALK_SPEED: float = 48.0
const RUN_SPEED: float = 92.0
const WALK_FRAME_RATE: float = 12.5
const RUN_FRAME_RATE: float = 15.0
const GARDEN_MIN: Vector2 = Vector2(-470.0, -170.0)
const GARDEN_MAX: Vector2 = Vector2(205.0, 320.0)

# Each 128 × 360 cell has a fixed crop that aligns the paws at the bottom.
const FRAME_COUNT := 16
const FRAME_SIZE := Vector2(128, 144)
const ROW_HEIGHT := 360
const FRAME_TOP := 192

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _action: Action = Action.IDLE
var _action_time := 0.0
var _target := Vector2.ZERO
var _last_direction := "right"
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.randomize()
	sprite.sprite_frames = _build_frames()
	sprite.animation_finished.connect(_on_animation_finished)
	add_to_group("characters")
	sprite.play("idle")
	_choose_action()


func _physics_process(delta: float) -> void:
	_action_time -= delta
	if _action_time <= 0.0:
		if _action == Action.SIT:
			_action = Action.STAND
			_action_time = 0.95
			sprite.speed_scale = 1.0
			sprite.play("stand_up")
		else:
			_choose_action()

	if _action == Action.WALK or _action == Action.RUN:
		_move_toward_target()
	else:
		velocity = Vector2.ZERO
		move_and_slide()


func _choose_action() -> void:
	var choice := _random.randf()
	if choice < 0.27:
		_action = Action.IDLE
		_action_time = _random.randf_range(1.8, 4.0)
		sprite.flip_h = false
		sprite.speed_scale = 1.0
		sprite.play("idle")
	elif choice < 0.46:
		_action = Action.SIT
		_action_time = _random.randf_range(2.5, 5.5) + 0.7
		sprite.flip_h = false
		sprite.speed_scale = 1.0
		sprite.play("sit_down")
	else:
		_action = Action.RUN if choice > 0.88 else Action.WALK
		_action_time = _random.randf_range(1.6, 4.0)
		_target = Vector2(
			_random.randf_range(GARDEN_MIN.x, GARDEN_MAX.x),
			_random.randf_range(GARDEN_MIN.y, GARDEN_MAX.y)
		)
		_update_facing(_target - global_position)
		_play_movement_animation()


func _move_toward_target() -> void:
	var direction := global_position.direction_to(_target)
	if global_position.distance_to(_target) < 12.0:
		_action_time = 0.0
		velocity = Vector2.ZERO
		move_and_slide()
		return

	_update_facing(direction)
	var speed := RUN_SPEED if _action == Action.RUN else WALK_SPEED
	velocity = direction * speed
	move_and_slide()
	if get_slide_collision_count() > 0:
		_action_time = minf(_action_time, 0.25)


func _update_facing(direction: Vector2) -> void:
	if absf(direction.x) >= absf(direction.y):
		_last_direction = "right" if direction.x >= 0.0 else "left"
	else:
		_last_direction = "back" if direction.y < 0.0 else "front"


func _play_movement_animation() -> void:
	if _action == Action.RUN and (_last_direction == "right" or _last_direction == "left"):
		sprite.play("run")
		sprite.flip_h = _last_direction == "left"
		sprite.speed_scale = 1.0
	else:
		sprite.flip_h = false
		sprite.play("walk_" + _last_direction)
		sprite.speed_scale = RUN_FRAME_RATE / WALK_FRAME_RATE if _action == Action.RUN else 1.0


func _on_animation_finished() -> void:
	if sprite.animation == "sit_down" and _action == Action.SIT:
		sprite.speed_scale = 1.0
		sprite.play("sit")
	elif sprite.animation == "stand_up" and _action == Action.STAND:
		sprite.speed_scale = 1.0
		sprite.flip_h = false
		sprite.play("idle")


func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")

	_add_sheet_animation(frames, &"walk_right", 0, 0, FRAME_COUNT, WALK_FRAME_RATE)
	_add_sheet_animation(frames, &"walk_left", 1, 0, FRAME_COUNT, WALK_FRAME_RATE)
	_add_sheet_animation(frames, &"walk_front", 2, 0, FRAME_COUNT, WALK_FRAME_RATE)
	_add_sheet_animation(frames, &"walk_back", 3, 0, FRAME_COUNT, WALK_FRAME_RATE)
	_add_sheet_animation(frames, &"idle", 4, 0, FRAME_COUNT, 5.0)
	_add_sheet_animation(frames, &"sit_down", 5, 0, 6, 8.0, false)
	_add_sheet_animation(frames, &"sit", 5, 6, 10, 5.0)
	_add_sheet_animation(frames, &"stand_up", 5, 10, FRAME_COUNT, 10.0, false)
	_add_sheet_animation(frames, &"run", 6, 0, FRAME_COUNT, RUN_FRAME_RATE)
	return frames


func _add_sheet_animation(
		frames: SpriteFrames,
		animation_name: StringName,
		row: int,
		first_column: int,
		end_column: int,
		frame_rate: float,
		loop: bool = true
) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, frame_rate)
	frames.set_animation_loop(animation_name, loop)
	var top := row * ROW_HEIGHT + FRAME_TOP
	for column in range(first_column, end_column):
		var frame := AtlasTexture.new()
		frame.atlas = SPRITESHEET
		frame.region = Rect2(Vector2(column * FRAME_SIZE.x, top), FRAME_SIZE)
		frame.filter_clip = true
		frames.add_frame(animation_name, frame)
