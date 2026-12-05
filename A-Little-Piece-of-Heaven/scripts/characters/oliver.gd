
extends CharacterBody2D

const OLIVER_WALK_SPEED_MULTIPLIER: float = 3.0

@export var speed: float = 150.0

@onready var sprite = $AnimatedSprite2D

var last_direction: String = "down"


func _physics_process(_delta):

	var direction = Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	print(direction)

	velocity = direction * speed * OLIVER_WALK_SPEED_MULTIPLIER
	move_and_slide()

	update_animation(direction)


func update_animation(direction: Vector2):

	if direction != Vector2.ZERO:

		if abs(direction.x) > abs(direction.y):

			if direction.x > 0:
				last_direction = "right"
			else:
				last_direction = "left"

		else:

			if direction.y > 0:
				last_direction = "down"
			else:
				last_direction = "up"

		var animation = "walk_" + last_direction

		if sprite.sprite_frames.has_animation(animation):
			sprite.play(animation)
		else:
			sprite.stop()

	else:

		var animation = "idle_" + last_direction

		if sprite.sprite_frames.has_animation(animation):
			sprite.play(animation)
		else:
			sprite.stop()
