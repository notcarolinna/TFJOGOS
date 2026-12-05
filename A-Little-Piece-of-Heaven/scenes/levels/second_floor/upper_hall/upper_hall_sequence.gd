
extends Node2D

@onready var glass_break: AudioStreamPlayer2D = $GlassBreak

var sequence_running: bool = false


func _ready() -> void:
	glass_break.stop()

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	_start_sequence.call_deferred()

	print("[UpperHallSequence] Initialized.")


func _start_sequence() -> void:
	if GameState.get_stage() != GameState.PrologueStage.SUITE:
		return

	if GameState.has_flag(&"vase_event_triggered"):
		return

	if not GameState.has_flag(&"second_floor_unlocked"):
		return

	# Wait for the room transition to finish.
	while get_tree().has_group(&"active_room_transition"):
		await get_tree().process_frame

	while DialogueManager.is_active:
		await get_tree().process_frame

	sequence_running = true

	add_to_group(&"narrative_movement_lock")

	await get_tree().create_timer(0.5).timeout

	glass_break.play()

	GameState.set_flag(&"vase_event_triggered", true)

	print("[UpperHallSequence] Glass break played.")

	await get_tree().create_timer(1.2).timeout

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Que barulho foi esse?"
		},
		{
			"speaker": "Oliver",
			"text": "Parece que veio do banheiro..."
		}
	]

	DialogueManager.start_dialogue(
		&"upper_hall_glass_break",
		lines
	)


func _on_dialogue_finished(dialogue_id: StringName) -> void:
	if dialogue_id != &"upper_hall_glass_break":
		return

	if not sequence_running:
		return

	ObjectiveManager.set_objective(
		"Investigue o barulho."
	)

	sequence_running = false

	remove_from_group(&"narrative_movement_lock")

	print("[UpperHallSequence] Investigation started.")
