extends Node

@export var opening_position := Vector2(0, 305)

@onready var oliver: CharacterBody2D = $"../Oliver"


func _ready() -> void:
	_start_opening.call_deferred()


func _start_opening() -> void:
	if GameState.get_stage() != GameState.PrologueStage.WAITING:
		return
	if GameState.has_flag(&"phone_call_received"):
		return
	oliver.position = opening_position
	oliver.reset_physics_interpolation()
	PrologueController.start_prologue()
