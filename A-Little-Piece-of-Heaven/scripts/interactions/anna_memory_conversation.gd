extends Interactable

const TOPIC_DIALOGUE: StringName = &"anna_memory_topics"
const MEMORY_DIALOGUES := {
	&"couple_bed": ["Você ainda lembra de por que escolheu o lado esquerdo da cama?", "Eu gostava de dormir perto da janela. Ainda lembro de você reclamando dos meus pés frios."],
	&"pumpkin_tortei": ["Achei a receita de tortéi na cozinha. Tinha uma anotação sobre noz-moscada.", "Você dizia que eu usava noz-moscada demais. Mesmo assim, sempre pedia mais um tortéi."],
	&"amsterdam_photo": ["Eu vi a nossa foto em Amsterdã. Você escreveu uma pergunta sobre as flores.", "Eu lembro. Naquele dia, eu só queria que você parasse um pouco para vê-las comigo."],
	&"amsterdam_painting": ["O quadro de Amsterdã me fez lembrar de quando nos conhecemos.", "À beira do canal? Você perguntou das flores. Depois daquele dia, passou a aparecer por lá de novo."],
	&"hydrangea_painting": ["As hortênsias daquele quadro sempre me fazem pensar em você.", "Eu gostava de ver as hortênsias mudarem de cor. Você lembrava disso?"],
	&"window_bench": ["Lembrei de você no banco da janela, esperando que eu chegasse.", "Do banco eu via a rua. Quando reconhecia seus passos, já ia abrir a porta."],
	&"sofa_memory": ["Lembra das nossas noites de cinema no sofá?", "Ainda quero escolher o próximo filme. Você sempre pegava no sono antes do final."],
	&"armchair_memory": ["Você costumava ler naquela poltrona por horas.", "Eu perdia a hora lendo ali. Às vezes eu só ficava esperando ouvir você chegar."]
}

@export var room_id: StringName

@onready var anna: CharacterBody2D = $"../Anna"

var _chosen_memory: StringName
var _conversation_active := false
var _original_position: Vector2
var _original_collision_layer: int
var _original_collision_mask: int


func _ready() -> void:
	event_id = TOPIC_DIALOGUE
	_original_position = anna.position
	_original_collision_layer = anna.collision_layer
	_original_collision_mask = anna.collision_mask
	super._ready()
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.state_reset.connect(_update_anna_presence)
	GameState.state_loaded.connect(_update_anna_presence)
	DialogueManager.choice_selected.connect(_on_choice_selected)
	DialogueManager.dialogue_finished.connect(_on_dialogue_finished)
	_update_anna_presence.call_deferred()


func _update_anna_presence() -> void:
	var present := GameState.has_flag(&"anna_bath_completed") and GameState.is_prologue_completed()
	anna.position = position if present else _original_position
	anna.visible = present
	anna.collision_layer = _original_collision_layer if present else 0
	anna.collision_mask = _original_collision_mask if present else 0
	anna.reset_physics_interpolation()


func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag == &"anna_bath_completed":
		_update_anna_presence.call_deferred()


func is_interaction_available() -> bool:
	return super.is_interaction_available() and not MemoryManager.get_available_anna_topics(room_id, room_id).is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact") or event.is_echo() or not can_interact():
		return

	var choices: Array[Dictionary] = MemoryManager.get_anna_topic_choices(room_id, room_id)
	for choice in choices:
		var memory_id := StringName(choice["id"])
		choice["lines"] = [
			{"speaker": "Oliver", "text": MEMORY_DIALOGUES[memory_id][0]},
			{"speaker": "Anna", "text": MEMORY_DIALOGUES[memory_id][1]}
		]
	choices.append({"id": &"leave", "text": "Conversar depois"})
	var lines: Array[Dictionary] = [
		{"speaker": "Anna", "text": "O que foi, Oliver?", "choices": choices}
	]
	_chosen_memory = &""
	_conversation_active = DialogueManager.start_dialogue(TOPIC_DIALOGUE, lines)
	if _conversation_active:
		get_viewport().set_input_as_handled()


func _on_choice_selected(choice_id: StringName) -> void:
	if _conversation_active and DialogueManager.current_dialogue_id == TOPIC_DIALOGUE:
		_chosen_memory = choice_id


func _on_dialogue_finished(dialogue_id: StringName) -> void:
	if not _conversation_active or dialogue_id != TOPIC_DIALOGUE:
		return
	_conversation_active = false
	if not MEMORY_DIALOGUES.has(_chosen_memory) or not MemoryManager.mark_memory_discussed(_chosen_memory):
		return
	if MemoryManager.get_discussed_memory_count() == MEMORY_DIALOGUES.size():
		ObjectiveManager.clear_objective()
	else:
		ObjectiveManager.set_objective("Converse com Anna sobre as memórias restantes.")
