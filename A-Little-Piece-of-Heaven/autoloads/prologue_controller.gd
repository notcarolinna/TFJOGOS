extends Node


# ==================================================
# SIGNALS
# ==================================================

signal prologue_started
signal opening_started
signal phone_ringing
signal phone_answered
signal phone_shock_started
signal phone_call_finished
signal grief_started
signal grief_finished
signal exploration_started

signal drink_cabinet_inspected
signal basement_key_collected
signal drink_consumed
signal wish_made


# ==================================================
# CONSTANTS
# ==================================================

const OPENING_EVENT: StringName = &"prologue_opening"
const OPENING_DIALOGUE: StringName = &"prologue_waiting"
const PHONE_DIALOGUE: StringName = &"prologue_phone_call"
const GRIEF_DIALOGUE: StringName = &"prologue_grief"

const CABINET_EVENT: StringName = &"inspect_drink_cabinet"
const CABINET_DIALOGUE: StringName = &"prologue_drink_cabinet"

const KEY_EVENT: StringName = &"collect_basement_key"
const KEY_DIALOGUE: StringName = &"prologue_basement_key"

const OPENING_DURATION: float = 5.0
const PHONE_RING_DURATION: float = 3.16
const PHONE_RINGTONE_PATH = "res://assets/audio/sfx/first_floor/ringtone.wav"
const PHONE_VOLUME_DB: float = -5.0
const GRIEF_SILENCE_DURATION: float = 3.0

const SHOCK_LINE: String = "A Anna morreu?"


# ==================================================
# STATE
# ==================================================

var wish_accepted: bool = false
var opening_active: bool = false
var phone_shock_triggered: bool = false
var phone_audio: AudioStreamPlayer

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	phone_audio = AudioStreamPlayer.new()
	phone_audio.stream = load(PHONE_RINGTONE_PATH) as AudioStream
	phone_audio.volume_db = PHONE_VOLUME_DB
	phone_audio.bus = &"Master"
	add_child(phone_audio)
	
	StoryEventManager.event_triggered.connect(
		_on_event_triggered
	)

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	DialogueManager.line_changed.connect(
		_on_line_changed
	)

	DialogueManager.choice_selected.connect(_on_game_room_choice)

	GameState.state_reset.connect(
		_reset_controller
	)

	print("[PrologueController] Initialized successfully.")


# ==================================================
# PROLOGUE START
# ==================================================

func start_prologue() -> void:
	if opening_active:
		return

	if GameState.is_prologue_completed():
		return

	if GameState.has_flag(&"phone_call_received"):
		return

	if GameState.get_stage() != GameState.PrologueStage.WAITING:
		return

	if DialogueManager.is_active:
		return

	StoryEventManager.trigger_event(
		OPENING_EVENT,
		true
	)


# ==================================================
# STORY EVENTS
# ==================================================

func _on_event_triggered(event_id: StringName) -> void:
	match event_id:
		OPENING_EVENT:
			_start_opening()

		CABINET_EVENT:
			_start_cabinet_interaction()

		KEY_EVENT:
			_start_key_interaction()

		&"collect_drink_bottle", &"inspect_wish_twig", &"inspect_chess", &"inspect_animal_heads", &"inspect_wine_collection":
			_start_game_room_event(event_id)

		_:
			StoryEventManager.cancel_event(event_id)


# ==================================================
# OPENING - GARDEN
# ==================================================

func _start_opening() -> void:
	opening_active = true
	phone_shock_triggered = false

	add_to_group(&"narrative_movement_lock")

	ObjectiveManager.clear_objective()

	prologue_started.emit()
	opening_started.emit()

	await get_tree().create_timer(
		OPENING_DURATION
	).timeout

	if not opening_active:
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Ela já deveria ter chegado..."
		},
		{
			"speaker": "Oliver",
			"text": "Será que perdeu a noção da hora de novo?"
		},
	]

	DialogueManager.start_dialogue(
		OPENING_DIALOGUE,
		lines
	)


# ==================================================
# DIALOGUE EVENTS
# ==================================================

func _on_dialogue_finished(dialogue_id: StringName) -> void:
	if _finish_game_room_event(dialogue_id):
		return

	if dialogue_id == KEY_DIALOGUE:
		_finish_key_interaction()
		return

	if dialogue_id == CABINET_DIALOGUE:
		_finish_cabinet_interaction()
		return

	if not opening_active:
		return

	match dialogue_id:
		OPENING_DIALOGUE:
			_start_phone_call.call_deferred()

		PHONE_DIALOGUE:
			_start_grief.call_deferred()

		GRIEF_DIALOGUE:
			_finish_opening.call_deferred()


func _on_line_changed(
	speaker: String,
	text: String
) -> void:
	if not opening_active:
		return

	if phone_shock_triggered:
		return

	if speaker != "Oliver":
		return

	if text == SHOCK_LINE:
		phone_shock_triggered = true
		phone_shock_started.emit()


# ==================================================
# PHONE CALL
# ==================================================

func _start_phone_call() -> void:
	if not opening_active:
		return

	GameState.advance_stage(
		GameState.PrologueStage.PHONE_CALL
	)

	phone_ringing.emit()
	
	if phone_audio.stream != null:
		phone_audio.play()
	else:
		push_warning("Não foi possível carregar o toque.")

	await get_tree().create_timer(
		PHONE_RING_DURATION
	).timeout

	if not opening_active:
		return

	phone_answered.emit()
	phone_audio.stop()

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Alô?"
		},
		{
			"speaker": "Oliver",
			"text": "Sim, sou eu."
		},
		{
			"speaker": "Oliver",
			"text": "Do hospital...?"
		},
		{
			"speaker": "Oliver",
			"text": "Sim, Anna é minha esposa."
		},
		{
			"speaker": "Oliver",
			"text": "Como assim?"
		},
		{
			"speaker": "Oliver",
			"text": "..."
		},
		{
			"speaker": "Oliver",
			"text": "Meu Deus..."
		},
		{
			"speaker": "Oliver",
			"text": "Eu preciso ir até aí."
		},
		{
			"speaker": "Oliver",
			"text": "..."
		},
		{
			"speaker": "Oliver",
			"text": "Certo. Eu entendo."
		},
		{
			"speaker": "Oliver",
			"text": "Obrigado."
		}
	]

	DialogueManager.start_dialogue(
		PHONE_DIALOGUE,
		lines
	)


# ==================================================
# GRIEF
# ==================================================

func _start_grief() -> void:
	if not opening_active:
		return

	GameState.set_flag(
		&"phone_call_received",
		true
	)

	phone_call_finished.emit()
	grief_started.emit()

	await get_tree().create_timer(
		GRIEF_SILENCE_DURATION
	).timeout

	if not opening_active:
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Não..."
		},
		{
			"speaker": "Oliver",
			"text": "Anna..."
		},
		{
			"speaker": "Oliver",
			"text": "Você estava bem..."
		},
		{
			"speaker": "Oliver",
			"text": "Como isso pôde acontecer?"
		},
		{
			"speaker": "Oliver",
			"text": "Eu estava esperando você voltar."
		},
		{
			"speaker": "Oliver",
			"text": "..."
		},
		{
			"speaker": "Oliver",
			"text": "Por favor..."
		},
		{
			"speaker": "Oliver",
			"text": "Volta pra casa."
		},
		{
			"speaker": "Oliver",
			"text": "Eu não sei o que fazer."
		},
		{
			"speaker": "Oliver",
			"text": "Eu não consigo pensar."
		},
		{
			"speaker": "Oliver",
			"text": "Preciso de uma bebida."
		}
	]

	DialogueManager.start_dialogue(
		GRIEF_DIALOGUE,
		lines
	)


# ==================================================
# OPENING COMPLETION
# ==================================================

func _finish_opening() -> void:
	if not opening_active:
		return

	GameState.advance_stage(
		GameState.PrologueStage.DRINK
	)

	ObjectiveManager.set_objective(
		"Procure algo para beber."
	)

	grief_finished.emit()

	opening_active = false

	remove_from_group(&"narrative_movement_lock")

	StoryEventManager.complete_event(
		OPENING_EVENT
	)

	exploration_started.emit()

	print("[PrologueController] Opening completed.")


# ==================================================
# DRINK CABINET
# ==================================================

func _start_cabinet_interaction() -> void:
	if GameState.get_stage() != GameState.PrologueStage.DRINK:
		StoryEventManager.cancel_event(CABINET_EVENT)
		return

	if GameState.has_flag(&"drink_cabinet_inspected"):
		StoryEventManager.cancel_event(CABINET_EVENT)
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Whisky... Não, não é isso que eu tô procurando."
		},
		{
			"speaker": "Oliver",
			"text": "Deve estar no salão de jogos. Tenho quase certeza de que deixei lá."
		}
	]

	DialogueManager.start_dialogue(
		CABINET_DIALOGUE,
		lines
	)


func _finish_cabinet_interaction() -> void:
	if StoryEventManager.active_event != CABINET_EVENT:
		return

	GameState.set_flag(
		&"drink_cabinet_inspected",
		true
	)

	GameState.advance_stage(
		GameState.PrologueStage.KEY
	)

	ObjectiveManager.set_objective(
		"Vá para o porão." if GameState.has_flag(&"basement_key_collected") else "Encontre a chave do porão na cozinha."
	)

	StoryEventManager.complete_event(
		CABINET_EVENT
	)

	drink_cabinet_inspected.emit()

	print("[PrologueController] Drink cabinet inspected.")


# ==================================================
# BASEMENT KEY
# ==================================================

func _start_key_interaction() -> void:
	if opening_active or not GameState.has_flag(&"phone_call_received"):
		StoryEventManager.cancel_event(KEY_EVENT)
		return

	if GameState.get_stage() not in [GameState.PrologueStage.DRINK, GameState.PrologueStage.KEY]:
		StoryEventManager.cancel_event(KEY_EVENT)
		return

	if GameState.has_flag(&"basement_key_collected"):
		StoryEventManager.cancel_event(KEY_EVENT)
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Uma chave...? Ah, é a do porão."
		},
		{
			"speaker": "Oliver",
			"text": "Estranho... Não me lembro de ter guardado ela aqui."
		},
		{
			"speaker": "Oliver",
			"text": "Deve ter sido a Anna."
		}
	]

	DialogueManager.start_dialogue(KEY_DIALOGUE, lines)


func _finish_key_interaction() -> void:
	if StoryEventManager.active_event != KEY_EVENT:
		return

	if not InventoryManager.has_item(&"basement_key"):
		var added: bool = InventoryManager.add_item(
			&"basement_key",
			"Chave do porão",
			1,
			"keys",
			"Uma pequena chave metálica que dá acesso ao porão da residência."
		)

		if not added:
			push_warning("[PrologueController] Could not add basement key.")
			StoryEventManager.cancel_event(KEY_EVENT)
			return

	GameState.set_flag(&"basement_key_collected", true)
	if GameState.get_stage() == GameState.PrologueStage.KEY:
		ObjectiveManager.set_objective("Vá para o porão.")
	StoryEventManager.complete_event(KEY_EVENT)
	basement_key_collected.emit()

	print("[PrologueController] Basement key collected.")


# ==================================================
# DEBUG - SKIP OPENING
# ==================================================

func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return

	if not event is InputEventKey:
		return

	if not event.pressed or event.echo or event.keycode != KEY_F9:
		return

	if not opening_active:
		return

	get_viewport().set_input_as_handled()
	_debug_skip_opening()


func _debug_skip_opening() -> void:
	# Suppress normal dialogue completion callbacks while skipping.
	opening_active = false

	# Opening dialogues have no choices. Drain only the opening dialogue.
	for i in range(64):
		if not DialogueManager.is_active:
			break
		if DialogueManager.current_dialogue_id not in [OPENING_DIALOGUE, PHONE_DIALOGUE, GRIEF_DIALOGUE]:
			break
		DialogueManager.advance_dialogue()

	if GameState.get_stage() == GameState.PrologueStage.WAITING:
		GameState.advance_stage(GameState.PrologueStage.PHONE_CALL)

	if not GameState.has_flag(&"phone_call_received"):
		GameState.set_flag(&"phone_call_received", true)
		phone_call_finished.emit()

	# Reuse the normal completion path, including the movement unlock.
	opening_active = true
	_finish_opening()
	print("[PrologueController] DEBUG: Opening skipped (F9).")


# ==================================================
# PUBLIC STATE
# ==================================================

func is_opening_active() -> bool:
	return opening_active


# ==================================================
# RESET
# ==================================================

func _reset_controller() -> void:
	wish_accepted = false
	opening_active = false
	phone_shock_triggered = false

	remove_from_group(&"narrative_movement_lock")


# ==================================================
# GAME ROOM
# ==================================================

func _oliver_lines(texts: Array) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for text in texts:
		lines.append({"speaker": "Oliver", "text": str(text)})
	return lines


func _start_game_room_event(event_id: StringName) -> void:
	if not GameState.can_access_room(&"game_room"):
		StoryEventManager.cancel_event(event_id)
		return

	var lines: Array[Dictionary] = []
	match event_id:
		&"collect_drink_bottle":
			if GameState.get_stage() != GameState.PrologueStage.KEY or GameState.has_flag(&"drink_consumed"):
				StoryEventManager.cancel_event(event_id)
				return
			lines = _oliver_lines(["Aqui está. Era essa.", "...", "Isso não pode estar acontecendo."])
		&"inspect_chess":
			lines = _oliver_lines([
				"Nossa última partida...",
				"Ela sempre insistia em jogar com as peças brancas.",
				"Dizia que precisava de alguma vantagem, já que eu era engenheiro.",
				"Como se isso fizesse alguma diferença.",
				"No fim, era ela quem ganhava na maioria das vezes.",
				"Nunca consegui entender como conseguia me distrair tanto durante uma partida.",
				"Acho que nunca terminamos essa."
			])
		&"inspect_animal_heads":
			lines = _oliver_lines([
				"Nunca fui muito fã dessas peças.",
				"Anna encontrou todas numa feira de antiguidades.",
				"Disse que representavam proteção, força e renovação.",
				"Achei que combinavam com a lareira, pelo menos.",
				"Ela sempre encontrava algum significado nas coisas que comprava.",
				"Para mim, eram apenas enfeites."
			])
		&"inspect_wine_collection":
			lines = _oliver_lines([
				"Nossa pequena coleção.",
				"Anna gostava mais dos vinhos suaves. Eu sempre preferi os secos.",
				"Ela dizia que eu tinha o estranho hábito de gostar de coisas amargas.",
				"Café sem açúcar, chocolate amargo, vinho seco...",
				"Costumávamos abrir uma garrafa quando preparávamos alguma coisa especial para o jantar.",
				"Algumas dessas ainda estão esperando uma ocasião."
			])
		&"inspect_wish_twig":
			wish_accepted = false
			if GameState.has_flag(&"wish_made"):
				StoryEventManager.cancel_event(event_id)
				return
			if not GameState.has_flag(&"drink_consumed") or GameState.get_stage() != GameState.PrologueStage.WISH:
				lines = _oliver_lines(["Agora não."])
			else:
				lines = _oliver_lines([
					"Àquele que carrega um desejo verdadeiro, concede-se a possibilidade de realizá-lo.",
					"Pronuncia aquilo que mais deseja e rompe a matéria que o sustenta."
				])
				lines.append({
					"speaker": "Oliver",
					"text": "Deseja realizar um pedido?",
					"choices": [
						{"id": "wish_yes", "text": "Sim", "lines": _oliver_lines([
							"Se fosse tão fácil assim...",
							"Eu só queria que ela estivesse aqui.",
							"Gostaria de trazer a Anna de volta. A todo custo.",
							"... O que eu tô fazendo?"
						])},
						{"id": "wish_no", "text": "Não", "lines": _oliver_lines(["Que bobagem..."])}
					]
				})
	if not DialogueManager.start_dialogue(StringName("game_room_" + String(event_id)), lines):
		StoryEventManager.cancel_event(event_id)


func _on_game_room_choice(choice_id: StringName) -> void:
	if StoryEventManager.active_event == &"inspect_wish_twig" and DialogueManager.current_dialogue_id == &"game_room_inspect_wish_twig":
		wish_accepted = choice_id == &"wish_yes"


func _finish_game_room_event(dialogue_id: StringName) -> bool:
	var event_id: StringName = StoryEventManager.active_event
	if event_id not in [&"collect_drink_bottle", &"inspect_wish_twig", &"inspect_chess", &"inspect_animal_heads", &"inspect_wine_collection"]:
		return false
	if dialogue_id != StringName("game_room_" + String(event_id)):
		return false
	match event_id:
		&"collect_drink_bottle":
			GameState.set_flag(&"drink_consumed", true)
			GameState.advance_stage(GameState.PrologueStage.WISH)
			ObjectiveManager.set_objective("Examine o graveto na sala de jogos.")
			drink_consumed.emit()
		&"inspect_chess":
			MemoryManager.unlock_memory(&"chess_memory")
		&"inspect_wine_collection":
			MemoryManager.unlock_memory(&"wine_preferences")
		&"inspect_wish_twig":
			if not wish_accepted:
				StoryEventManager.cancel_event(event_id)
				return true
			wish_accepted = false
			GameState.set_flag(&"wish_made", true)
			GameState.advance_stage(GameState.PrologueStage.BLACKOUT)
			ObjectiveManager.set_objective("Volte à escadaria do porão.")
			wish_made.emit()
	StoryEventManager.complete_event(event_id)
	return true
