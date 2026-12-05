extends Node


# ==================================================
# SIGNALS
# ==================================================

signal memory_unlocked(memory_id: StringName)
signal memory_discussed(memory_id: StringName)
signal memories_reset


# ==================================================
# MEMORY CONFIGURATION
# ==================================================

const ANNA_BATH_MEMORY_REQUIREMENT: int = 5

const MEMORY_FLAGS: Dictionary = {
	&"chess_memory": &"chess_memory_unlocked",
	&"wine_preferences": &"wine_preferences_known",
	&"couple_bed": &"couple_bed_unlocked",
	&"pumpkin_tortei": &"pumpkin_tortei_unlocked",
	&"amsterdam_painting": &"amsterdam_painting_unlocked",
	&"amsterdam_photo": &"amsterdam_photo_unlocked",
	&"hydrangea_painting": &"hydrangea_painting_unlocked",
	&"window_bench": &"window_bench_unlocked",
	&"sofa_memory": &"sofa_memory_unlocked",
	&"armchair_memory": &"armchair_memory_unlocked",
	&"freezer_heart": &"freezer_heart_unlocked"
}

const MEMORY_DATA: Dictionary = {
	&"chess_memory": {
		"title": "Partidas de xadrez",
		"description": "Oliver recorda as partidas de xadrez com Anna.",
		"category": "relationship",
		"character": &"anna",
		"room_id": &"game_room",
		"counts_for_bath": false
	},

	&"wine_preferences": {
		"title": "Preferências de vinho",
		"description": "Oliver recorda as preferências de vinho de Anna.",
		"category": "preference",
		"character": &"anna",
		"counts_for_bath": false
	},

	&"couple_bed": {
		"number": 13,
		"title": "A cama do casal",
		"description": "Oliver recorda as noites ao lado de Anna.",
		"category": "relationship",
		"character": &"anna",
		"room_id": &"master_bedroom",
		"counts_for_bath": true,
		"dialogue_id": &"anna_couple_bed",
		"discussed_flag": &"couple_bed_discussed",
		"topic": "Falar sobre a cama do casal"
	},

	&"pumpkin_tortei": {
		"number": 8,
		"title": "Tortéi de abóbora",
		"description": "Oliver recorda as receitas de Anna.",
		"category": "preference",
		"character": &"anna",
		"room_id": &"kitchen",
		"counts_for_bath": true,
		"dialogue_id": &"anna_pumpkin_tortei",
		"discussed_flag": &"pumpkin_tortei_discussed",
		"topic": "Falar sobre o tortéi de abóbora"
	},

	&"amsterdam_painting": {
		"number": 6,
		"title": "Quadro de Amsterdã",
		"description": "Oliver recorda a viagem a Amsterdã.",
		"category": "relationship",
		"character": &"anna",
		"room_id": &"master_bedroom",
		"counts_for_bath": true,
		"dialogue_id": &"anna_amsterdam_painting",
		"discussed_flag": &"amsterdam_painting_discussed",
		"topic": "Falar sobre a viagem a Amsterdã"
	},

	&"amsterdam_photo": {
		"title": "Fotografia de Amsterdã",
		"description": "Oliver recorda uma fotografia de Anna durante a viagem.",
		"category": "relationship",
		"character": &"anna",
		"room_id": &"main_staircase",
		"conversation_room_id": &"living_room",
		"monologue": (
			"Essa foto foi tirada em Amsterdã.\n"
			+ "Foi uma das primeiras fotografias que tirei dela.\n"
			+ "Anna insistiu em guardar uma cópia impressa.\n"
			+ "Tem alguma coisa escrita aqui...\n"
			+ "\"Você sabe por que as flores sempre Florescem?\"\n"
			+ "Ela tinha essa mania de transformar perguntas simples em pequenos enigmas.\n"
			+ "Nunca entendi muito bem o que ela queria dizer.\n"
			+ "Talvez devesse ter perguntado."
		),
		"counts_for_bath": false,
		"dialogue_id": &"anna_amsterdam_photo",
		"discussed_flag": &"amsterdam_photo_discussed",
		"topic": "Falar sobre a fotografia de Amsterdã"
	},

	&"hydrangea_painting": {
		"number": 1,
		"title": "Quadro de hortênsias",
		"description": "Oliver recorda as flores favoritas de Anna.",
		"category": "preference",
		"character": &"anna",
		"room_id": &"dining_room",
		"counts_for_bath": true,
		"dialogue_id": &"anna_hydrangea_painting",
		"discussed_flag": &"hydrangea_painting_discussed",
		"topic": "Falar sobre as hortênsias"
	},

	&"window_bench": {
		"number": 2,
		"title": "Banco da janela",
		"description": "Oliver recorda Anna esperando por ele.",
		"category": "relationship",
		"character": &"anna",
		"room_id": &"dining_room",
		"counts_for_bath": true,
		"dialogue_id": &"anna_window_bench",
		"discussed_flag": &"window_bench_discussed",
		"topic": "Falar sobre o banco da janela"
	},

	&"sofa_memory": {
		"number": 4,
		"title": "Sofá",
		"description": "Oliver recorda as noites de cinema com Anna.",
		"category": "relationship",
		"character": &"anna",
		"room_id": &"living_room",
		"counts_for_bath": false,
		"dialogue_id": &"anna_sofa_memory",
		"discussed_flag": &"sofa_memory_discussed",
		"topic": "Falar sobre os filmes que assistiam juntos"
	},

	&"armchair_memory": {
		"number": 5,
		"title": "Poltrona",
		"description": "Oliver recorda os interesses de Anna.",
		"category": "preference",
		"character": &"anna",
		"room_id": &"living_room",
		"counts_for_bath": false,
		"dialogue_id": &"anna_armchair_memory",
		"discussed_flag": &"armchair_memory_discussed",
		"topic": "Falar sobre as leituras de Anna"
	},

	&"freezer_heart": {
		"title": "Coração no congelador",
		"description": "Oliver encontra um coração no congelador e acredita que seja de boi.",
		"category": "evidence",
		"character": &"oliver",
		"room_id": &"kitchen",
		"counts_for_bath": false
	}
}


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.state_reset.connect(_on_state_reset)
	GameState.stage_changed.connect(_on_stage_changed)
	GameState.state_loaded.connect(_on_state_loaded)

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	print("[MemoryManager] Initialized.")
	print("[MemoryManager] Registered memories: ", get_total_memory_count())


# ==================================================
# MEMORY MANAGEMENT
# ==================================================

func unlock_memory(memory_id: StringName) -> bool:
	if not MEMORY_FLAGS.has(memory_id):
		push_warning(
			"[MemoryManager] Unknown memory: %s" % memory_id
		)
		return false

	if has_memory(memory_id):
		return false

	var flag: StringName = MEMORY_FLAGS[memory_id]

	GameState.set_flag(flag, true)

	return has_memory(memory_id)


func has_memory(memory_id: StringName) -> bool:
	if not MEMORY_FLAGS.has(memory_id):
		return false

	var flag: StringName = MEMORY_FLAGS[memory_id]

	return GameState.has_flag(flag)


func get_unlocked_memories() -> Array[StringName]:
	var unlocked: Array[StringName] = []

	for memory_id in MEMORY_FLAGS:
		if has_memory(memory_id):
			unlocked.append(memory_id)

	return unlocked


func get_memory_data(memory_id: StringName) -> Dictionary:
	if not MEMORY_DATA.has(memory_id):
		return {}

	var data: Dictionary = MEMORY_DATA[memory_id]

	return data.duplicate(true)


func get_memory_count() -> int:
	return get_unlocked_memories().size()


func get_total_memory_count() -> int:
	return MEMORY_FLAGS.size()


func reset_memories() -> void:
	for memory_id in MEMORY_FLAGS:
		var flag: StringName = MEMORY_FLAGS[memory_id]

		GameState.set_flag(flag, false)

		var data := get_memory_data(memory_id)

		var discussed_flag := StringName(
			data.get("discussed_flag", "")
		)

		if discussed_flag != &"":
			GameState.set_flag(discussed_flag, false)

	memories_reset.emit()


# ==================================================
# CHARACTER MEMORIES
# ==================================================

func get_character_memories(
	character_id: StringName
) -> Array[StringName]:

	var unlocked: Array[StringName] = []

	for memory_id in get_unlocked_memories():
		var data := get_memory_data(memory_id)

		var owner := StringName(
			data.get("character", "")
		)

		if owner == character_id:
			unlocked.append(memory_id)

	return unlocked


func get_character_memory_count(
	character_id: StringName
) -> int:

	return get_character_memories(character_id).size()


func get_anna_memory_count() -> int:
	var count: int = 0

	for memory_id in get_character_memories(&"anna"):
		var data := get_memory_data(memory_id)

		if data.get("counts_for_bath", false):
			count += 1

	return count


func get_anna_memory_progress() -> Dictionary:
	return {
		"current": get_anna_memory_count(),
		"required": ANNA_BATH_MEMORY_REQUIREMENT
	}


# ==================================================
# ROOM MEMORIES
# ==================================================

func get_memory_room(
	memory_id: StringName
) -> StringName:

	var data := get_memory_data(memory_id)

	return StringName(
		data.get("room_id", "")
	)


func get_room_memories(
	room_id: StringName
) -> Array[StringName]:

	var memories: Array[StringName] = []

	if room_id == &"":
		return memories

	for memory_id in get_unlocked_memories():
		if get_memory_room(memory_id) == room_id:
			memories.append(memory_id)

	return memories


func get_registered_room_memories(
	room_id: StringName
) -> Array[StringName]:

	var memories: Array[StringName] = []

	if room_id == &"":
		return memories

	for memory_id in MEMORY_DATA:
		if get_memory_room(memory_id) == room_id:
			memories.append(memory_id)

	return memories


# ==================================================
# MEMORY CONVERSATIONS
# ==================================================

func has_discussed_memory(
	memory_id: StringName
) -> bool:

	var data := get_memory_data(memory_id)

	var flag := StringName(
		data.get("discussed_flag", "")
	)

	if flag == &"":
		return false

	return GameState.has_flag(flag)


func can_discuss_memory(
	memory_id: StringName,
	oliver_room: StringName,
	anna_room: StringName
) -> bool:

	if not GameState.is_prologue_completed():
		return false

	if not GameState.has_flag(&"anna_bath_completed"):
		return false

	if oliver_room == &"" or anna_room == &"":
		return false

	if oliver_room != anna_room:
		return false

	if not has_memory(memory_id):
		return false

	var data := get_memory_data(memory_id)
	if data.get("conversation_room_id", data.get("room_id", &"")) != oliver_room:
		return false

	if data.get("character", &"") != &"anna":
		return false

	if data.get("dialogue_id", &"") == &"":
		return false

	if data.get("discussed_flag", &"") == &"":
		return false

	if has_discussed_memory(memory_id):
		return false

	return true


func get_available_anna_topics(
	oliver_room: StringName,
	anna_room: StringName
) -> Array[StringName]:

	var topics: Array[StringName] = []

	for memory_id in get_unlocked_memories():
		if can_discuss_memory(
			memory_id,
			oliver_room,
			anna_room
		):
			topics.append(memory_id)

	return topics


func get_anna_topic_choices(
	oliver_room: StringName,
	anna_room: StringName
) -> Array[Dictionary]:

	var choices: Array[Dictionary] = []

	var topics := get_available_anna_topics(
		oliver_room,
		anna_room
	)

	for memory_id in topics:
		var data := get_memory_data(memory_id)

		choices.append({
			"id": memory_id,
			"text": data.get("topic", data.get("title", "")),
			"dialogue_id": data.get("dialogue_id", &"")
		})

	return choices


func mark_memory_discussed(
	memory_id: StringName
) -> bool:

	if not has_memory(memory_id):
		return false

	if not GameState.has_flag(&"anna_bath_completed"):
		return false

	if has_discussed_memory(memory_id):
		return false

	var data := get_memory_data(memory_id)

	var flag := StringName(
		data.get("discussed_flag", "")
	)

	if flag == &"":
		return false

	return GameState.set_flag(flag, true)


func get_discussed_memories() -> Array[StringName]:
	var discussed: Array[StringName] = []

	for memory_id in get_unlocked_memories():
		if has_discussed_memory(memory_id):
			discussed.append(memory_id)

	return discussed


func get_discussed_memory_count() -> int:
	return get_discussed_memories().size()


# ==================================================
# ANNA BATH PROGRESSION
# ==================================================

func _check_anna_bath_completion() -> void:
	# Only after the prologue.
	if not GameState.is_prologue_completed():
		return

	# Anna must have been found.
	if not GameState.has_flag(&"anna_found"):
		return

	# Privacy choice must have been completed.
	if not GameState.has_trust_choice(&"reunion_privacy"):
		return

	# Prevent repeated completion.
	if GameState.has_flag(&"anna_bath_completed"):
		return

	# Wait until the current dialogue finishes.
	if DialogueManager.is_active:
		return

	var memory_count := get_anna_memory_count()

	print(
		"[AnnaBath] Memory progress: ",
		memory_count,
		"/",
		ANNA_BATH_MEMORY_REQUIREMENT
	)

	if memory_count < ANNA_BATH_MEMORY_REQUIREMENT:
		ObjectiveManager.set_objective("Encontre memórias de Anna (%d/%d)." % [memory_count, ANNA_BATH_MEMORY_REQUIREMENT])
		return

	GameState.set_flag(
		&"anna_bath_completed",
		true
	)

	ObjectiveManager.set_objective(
		"Encontre Anna pela casa."
	)

	print("[AnnaBath] Anna finished her shower.")
	print("[RoomAccess] Bathroom unlocked.")
	print("[Anna] Free roaming unlocked.")


# ==================================================
# STATE SIGNALS
# ==================================================

func _on_flag_changed(
	flag: StringName,
	value: bool
) -> void:

	if not value:
		return

	for memory_id in MEMORY_FLAGS:
		if MEMORY_FLAGS[memory_id] == flag:

			print(
				"[MemoryManager] Memory unlocked: %s"
				% memory_id
			)

			memory_unlocked.emit(memory_id)

			_check_anna_bath_completion.call_deferred()

			return

	for memory_id in MEMORY_DATA:
		var data := get_memory_data(memory_id)

		var discussed_flag := StringName(
			data.get("discussed_flag", "")
		)

		if discussed_flag != &"" and discussed_flag == flag:

			print(
				"[MemoryManager] Memory discussed: %s"
				% memory_id
			)

			memory_discussed.emit(memory_id)

			return


func _on_stage_changed(
	_previous: int,
	current: int
) -> void:

	if current == GameState.PrologueStage.COMPLETED:
		_check_anna_bath_completion.call_deferred()


func _on_dialogue_finished(
	_dialogue_id: StringName
) -> void:

	_check_anna_bath_completion.call_deferred()


func _on_state_loaded() -> void:
	_check_anna_bath_completion.call_deferred()


func _on_state_reset() -> void:
	memories_reset.emit()


# ==================================================
# MEMORY-BASED CHOICES
# ==================================================

func filter_choices(
	choices: Array[Dictionary]
) -> Array[Dictionary]:

	var available_choices: Array[Dictionary] = []

	for choice in choices:
		var required_memory: StringName = StringName(
			choice.get("required_memory", "")
		)

		if required_memory != &"":
			if not has_memory(required_memory):
				continue

		var available_choice: Dictionary = choice.duplicate(true)

		available_choice.erase("required_memory")

		available_choices.append(available_choice)

	return available_choices


# ==================================================
# DEBUG
# ==================================================

func debug_test_choices() -> void:
	var choices: Array[Dictionary] = [
		{
			"id": &"normal",
			"text": "Normal answer"
		},
		{
			"id": &"chess",
			"text": "Chess answer",
			"required_memory": &"chess_memory"
		},
		{
			"id": &"wine",
			"text": "Wine answer",
			"required_memory": &"wine_preferences"
		}
	]

	var available := filter_choices(choices)

	print("[MemoryTest] Available choices: ", available.size())

	for choice in available:
		print("[MemoryTest] Choice: ", choice["id"])


func debug_print_memories() -> void:
	print("========================================")
	print("[MemoryTest] Registered: ", get_total_memory_count())
	print("[MemoryTest] Unlocked: ", get_memory_count())
	print("[MemoryTest] Discussed: ", get_discussed_memory_count())

	print(
		"[MemoryTest] Anna bath progress: ",
		get_anna_memory_count(),
		"/",
		ANNA_BATH_MEMORY_REQUIREMENT
	)

	for memory_id in MEMORY_DATA:
		print(
			"[MemoryTest] ",
			memory_id,
			" | Room: ",
			get_memory_room(memory_id),
			" | Unlocked: ",
			has_memory(memory_id),
			" | Discussed: ",
			has_discussed_memory(memory_id)
		)

	print("========================================")


func debug_print_anna_topics(
	oliver_room: StringName,
	anna_room: StringName
) -> void:

	var topics := get_available_anna_topics(
		oliver_room,
		anna_room
	)

	print("[AnnaTopics] Oliver room: ", oliver_room)
	print("[AnnaTopics] Anna room: ", anna_room)
	print("[AnnaTopics] Available topics: ", topics.size())

	for memory_id in topics:
		var data := get_memory_data(memory_id)

		print(
			"[AnnaTopics] ",
			data.get("topic", "")
		)
