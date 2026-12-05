
extends Node2D

signal reunion_completed

const DIALOGUE_ID: StringName = &"anna_reunion"
const TRUST_EVENT_ID: StringName = &"reunion_privacy"

var sequence_running: bool = false
var choice_registered: bool = false

@onready var anna: CharacterBody2D = $"../AnnaHospital"


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	DialogueManager.choice_selected.connect(
		_on_choice_selected
	)

	_start_reunion.call_deferred()

	print("[ReunionSequence] Initialized.")


# ==================================================
# REUNION TRIGGER
# ==================================================

func _start_reunion() -> void:
	if GameState.get_stage() != GameState.PrologueStage.SUITE:
		return

	if GameState.has_flag(&"anna_found"):
		return

	if not GameState.has_flag(&"vase_event_triggered"):
		return

	# Lock movement during the reunion.
	sequence_running = true

	add_to_group(&"narrative_movement_lock")

	# Wait for the room transition to finish.
	while get_tree().has_group(&"active_room_transition"):
		await get_tree().process_frame

	while DialogueManager.is_active:
		await get_tree().process_frame

	anna.position = Vector2(-315, 100)
	anna.reset_physics_interpolation()
	GameState.set_flag(&"anna_found", true)

	GameState.advance_stage(
		GameState.PrologueStage.REUNION
	)

	ObjectiveManager.clear_objective()

	print("[ReunionSequence] Anna found.")

	await get_tree().create_timer(0.8).timeout

	_start_reunion_dialogue()


# ==================================================
# REUNION DIALOGUE
# ==================================================

func _start_reunion_dialogue() -> void:
	var lines: Array[Dictionary] = [
		_line("Oliver", "...Anna?"),

		_line("Anna", "Oliver...?"),

		_line("Oliver", "Meu Deus... É você mesmo?"),

		_line("Anna", "O que foi...?"),

		_line(
			"Oliver",
			"O que aconteceu com você? Você tá machucada..."
		),

		_line("Anna", "Eu... Não sei."),

		_line("Oliver", "Como você chegou aqui?"),

		_line(
			"Anna",
			"Não me lembro. Minha cabeça tá doendo muito."
		),

		_line(
			"Oliver",
			"Mas... Me ligaram do hospital. Disseram que você..."
		),

		_line("Anna", "Que eu o quê?"),

		_line("Oliver", "..."),

		_line("Anna", "Tá tudo tão confuso..."),

		_line(
			"Oliver",
			"Tudo bem. Não precisa tentar lembrar agora."
		),

		_line(
			"Anna",
			"Que roupa é essa? Oliver... O que aconteceu comigo?"
		),

		_line("Oliver", "..."),

		_line("Anna", "Por que você tá me olhando assim?"),

		_line("Oliver", "Eu achei que tinha te perdido."),

		_line(
			"Anna",
			"Eu tô toda suja... Preciso me limpar."
		),

		_line("Anna", "Posso ficar sozinha um pouco?"),

		_line("Oliver", "Tem certeza?"),

		{
			"speaker": "Anna",
			"text": "Sim. Só preciso tomar um banho, colocar outra roupa. Depois a gente conversa, tá?",

			"choices": [
				{
					"id": &"privacy_positive",
					"text": "Claro. Vou estar lá fora se precisar de mim.",
					"lines": [
						_line("Anna", "Obrigada..."),
						_line(
							"Anna",
							"É bom saber que você tá aqui."
						)
					]
				},

				{
					"id": &"privacy_neutral",
					"text": "Tá bom. Depois a gente conversa.",
					"lines": [
						_line(
							"Anna",
							"Tá... Não vou demorar."
						)
					]
				},

				{
					"id": &"privacy_negative",
					"text": "Anna, você precisa me explicar o que aconteceu.",
					"lines": [
						_line(
							"Anna",
							"Eu já disse que não me lembro."
						),

						_line(
							"Oliver",
							"Só tô tentando entender."
						),

						_line(
							"Anna",
							"E eu só tô pedindo alguns minutos sozinha, Oliver."
						),

						_line("Oliver", "...Tá bom.")
					]
				}
			]
		}
	]

	DialogueManager.start_dialogue(
		DIALOGUE_ID,
		lines
	)


func _line(speaker: String, text: String) -> Dictionary:
	return {
		"speaker": speaker,
		"text": text
	}


# ==================================================
# TRUST CHOICE
# ==================================================

func _on_choice_selected(choice_id: StringName) -> void:
	if not sequence_running:
		return

	if choice_registered:
		return

	if DialogueManager.current_dialogue_id != DIALOGUE_ID:
		return

	var trust_amount: int = 0

	match choice_id:

		&"privacy_positive":
			trust_amount = 1

		&"privacy_neutral":
			trust_amount = 0

		&"privacy_negative":
			trust_amount = -1

		_:
			return

	var applied := GameState.apply_trust_choice(
		TRUST_EVENT_ID,
		trust_amount
	)

	if applied or GameState.has_trust_choice(TRUST_EVENT_ID):
		choice_registered = true

	print(
		"[ReunionSequence] Privacy choice: ",
		choice_id
	)

	print(
		"[ReunionSequence] Current trust: ",
		GameState.get_trust()
	)


# ==================================================
# DIALOGUE COMPLETION
# ==================================================

func _on_dialogue_finished(dialogue_id: StringName) -> void:
	if dialogue_id != DIALOGUE_ID:
		return

	if not sequence_running:
		return

	if not choice_registered:
		push_warning(
			"[ReunionSequence] Trust choice was not registered."
		)
		return

	sequence_running = false

	remove_from_group(&"narrative_movement_lock")

	reunion_completed.emit()

	print("[ReunionSequence] Reunion dialogue completed.")

	_leave_bathroom.call_deferred()

func _leave_bathroom() -> void:
	var bathroom := get_parent()

	var portal := bathroom.get_node_or_null(
		"ToCloset"
	) as RoomTransitionPortal

	var oliver := bathroom.get_node_or_null(
		"Oliver"
	) as CharacterBody2D

	if portal == null or oliver == null:
		push_error(
			"[ReunionSequence] Could not leave bathroom."
		)
		return

	portal._start_transition(oliver)
