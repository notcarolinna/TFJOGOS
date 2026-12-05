
extends Node2D

signal lightbulb_exploded
signal sequence_completed

@onready var heavy_footstep: AudioStreamPlayer2D = $HeavyFootstep
@onready var door_slam: AudioStreamPlayer2D = $DoorSlam
@onready var lightbulb_break: AudioStreamPlayer2D = $LightbulbBreak
@onready var stair_lamp: PointLight2D = $"../Luz_Eletrica"

@onready var first_trigger: Area2D = $FirstFootstepTrigger
@onready var second_trigger: Area2D = $SecondFootstepTrigger
@onready var staircase_trigger: Area2D = $StaircaseTrigger

var footstep_played: bool = false
var door_slam_played: bool = false
var lightbulb_played: bool = false
var sequence_busy: bool = false


func _ready() -> void:
	heavy_footstep.stop()
	door_slam.stop()
	lightbulb_break.stop()
	stair_lamp.enabled = not GameState.has_flag(&"basement_light_broken")

	first_trigger.body_entered.connect(_on_first_trigger_entered)
	second_trigger.body_entered.connect(_on_second_trigger_entered)
	staircase_trigger.body_entered.connect(_on_staircase_trigger_entered)

	DialogueManager.dialogue_finished.connect(_on_dialogue_finished)

	print("[BasementSequence] Initialized.")


func _can_trigger(body: Node2D) -> bool:
	if not body.is_in_group("sanity_source"):
		return false

	if sequence_busy:
		return false

	if DialogueManager.is_active:
		return false

	if not GameState.has_flag(&"wish_made"):
		return false

	if GameState.has_flag(&"basement_light_broken"):
		return false

	var stage = GameState.get_stage()

	return stage == GameState.PrologueStage.BLACKOUT \
		or stage == GameState.PrologueStage.NOISES


func _lock_sequence() -> void:
	sequence_busy = true
	add_to_group("narrative_movement_lock")


func _unlock_sequence() -> void:
	sequence_busy = false
	remove_from_group("narrative_movement_lock")


func _start_oliver_dialogue(
	dialogue_id: StringName,
	texts: Array[String]
) -> void:
	var lines: Array[Dictionary] = []

	for text in texts:
		lines.append({
			"speaker": "Oliver",
			"text": text
		})

	DialogueManager.start_dialogue(dialogue_id, lines)


func _on_first_trigger_entered(body: Node2D) -> void:
	if not _can_trigger(body):
		return

	if footstep_played:
		return

	footstep_played = true

	_lock_sequence()

	if GameState.get_stage() == GameState.PrologueStage.BLACKOUT:
		GameState.advance_stage(GameState.PrologueStage.NOISES)

	heavy_footstep.play()

	print("[BasementSequence] Heavy footstep played.")

	await get_tree().create_timer(1.2).timeout

	_start_oliver_dialogue(
		&"basement_footstep_dialogue",
		[
			"O que é isso?",
			"...?",
			"Estranho..."
		]
	)


func _on_second_trigger_entered(body: Node2D) -> void:
	if not _can_trigger(body):
		return

	if not footstep_played:
		return

	if door_slam_played:
		return

	door_slam_played = true

	_lock_sequence()

	heavy_footstep.stop()
	door_slam.play()

	GameState.set_flag(&"atelier_sounds_triggered", true)

	print("[BasementSequence] Door slam played.")

	await get_tree().create_timer(1.0).timeout

	_start_oliver_dialogue(
		&"basement_door_slam_dialogue",
		[
			"Que merda foi essa?!",
			"Veio do ateliê...",
			"Não tem como ter alguém aqui.",
			"Tem...?"
		]
	)


func _on_staircase_trigger_entered(body: Node2D) -> void:
	if not _can_trigger(body):
		return

	if not door_slam_played:
		return

	if lightbulb_played:
		return

	lightbulb_played = true

	_lock_sequence()

	heavy_footstep.stop()
	door_slam.stop()

	lightbulb_break.play()
	stair_lamp.enabled = false

	GameState.set_flag(&"basement_light_broken", true)

	lightbulb_exploded.emit()

	print("[BasementSequence] Lightbulb exploded.")

	await get_tree().create_timer(1.0).timeout

	_start_oliver_dialogue(
		&"basement_lightbulb_dialogue",
		[
			"Ok, tenho que sair daqui agora."
		]
	)


func _on_dialogue_finished(dialogue_id: StringName) -> void:
	match dialogue_id:
		&"basement_footstep_dialogue":
			heavy_footstep.stop()
			_unlock_sequence()

		&"basement_door_slam_dialogue":
			door_slam.stop()
			_unlock_sequence()

		&"basement_lightbulb_dialogue":
			lightbulb_break.stop()

			GameState.advance_stage(
				GameState.PrologueStage.ESCAPE
			)

			ObjectiveManager.set_objective(
				"Saia do porão."
			)

			_unlock_sequence()

			sequence_completed.emit()

			print("[BasementSequence] Sequence completed.")
