
@tool
extends Area2D
class_name RoomTransitionPortal

@export_file("*.tscn") var destination_scene_path: String
@export var destination_marker_id: StringName = &""
@export var source_room_id: StringName = &""

## Optional override for narrative room access.
@export var destination_room_id: StringName = &""

## Shows an E prompt and waits for input while Oliver is inside the portal.
@export var requires_interaction: bool = false

@export_range(0.05, 3.0, 0.05) var fade_duration: float = 0.3

@export var collider_size := Vector2(96.0, 48.0):
	set(value):
		collider_size = value.max(Vector2.ONE)
		if is_node_ready():
			_update_collider()

signal access_denied(room_id: StringName)

var _nearby_player: CharacterBody2D
var _access_warning_pending: bool = false

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _prompt: Panel = $InteractionPrompt


func _ready() -> void:
	_update_collider()
	set_process_unhandled_input(false)

	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)


func _update_collider() -> void:
	var rectangle := RectangleShape2D.new()
	rectangle.size = collider_size
	_collision_shape.shape = rectangle

	_prompt.position = Vector2(
		-_prompt.size.x * 0.5,
		-collider_size.y * 0.5 - _prompt.size.y - 10.0
	)


func _on_body_entered(body: Node2D) -> void:
	var player := body as CharacterBody2D

	if player == null or not player.is_in_group(&"sanity_source"):
		return

	if destination_scene_path.is_empty():
		push_warning(
			"RoomTransitionPortal needs a destination_scene_path."
		)
		return

	if requires_interaction:
		_nearby_player = player
		_prompt.show()
		set_process_unhandled_input(true)
		return

	_start_transition(player)


func _on_body_exited(body: Node2D) -> void:
	if body == _nearby_player:
		_nearby_player = null
		_prompt.hide()
		set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	if _is_transition_blocked():
		return

	if not is_instance_valid(_nearby_player):
		return

	if not event.is_action_pressed(&"interact"):
		return

	if event.is_echo():
		return

	get_viewport().set_input_as_handled()

	_start_transition(_nearby_player)


func _is_transition_blocked() -> bool:
	if DialogueManager.is_active:
		return true

	if get_tree().has_group(&"inventory_open") or get_tree().has_group(&"interaction_viewer_open"):
		return true

	if get_tree().has_group(&"active_room_transition"):
		return true

	if get_tree().has_group(&"narrative_movement_lock"):
		return true

	if _access_warning_pending:
		return true

	return false


func _resolve_destination_room_id() -> StringName:
	if destination_room_id != &"":
		return destination_room_id

	if destination_scene_path.is_empty():
		return &""

	var path := destination_scene_path
	if path.begins_with("uid://"):
		var uid := ResourceUID.text_to_id(path)
		if not ResourceUID.has_id(uid):
			return &""
		path = ResourceUID.get_id_path(uid)
	return StringName(path.get_base_dir().get_file())


func _can_access_destination() -> bool:
	var room_id := _resolve_destination_room_id()

	if room_id == &"":
		push_warning(
			"[RoomAccess] Destination room could not be identified."
		)
		return false

	if source_room_id == &"game_room" and room_id == &"flooded_stairwell":
		return true

	return GameState.can_access_room(room_id)


# ==================================================
# BASEMENT UNLOCK
# ==================================================

func _try_unlock_basement(room_id: StringName) -> void:
	if room_id != &"flooded_stairwell":
		return

	if GameState.has_flag(&"basement_unlocked"):
		return

	if GameState.has_flag(&"second_floor_unlocked"):
		return

	if GameState.get_stage() != GameState.PrologueStage.KEY:
		return

	if not GameState.has_flag(&"drink_cabinet_inspected"):
		return

	if not GameState.has_flag(&"basement_key_collected"):
		return

	if not InventoryManager.has_item(&"basement_key"):
		return

	GameState.set_flag(&"basement_unlocked", true)

	print("[RoomAccess] Basement unlocked successfully.")

func _is_basement_exit(room_id: StringName) -> bool:
	return (
		source_room_id == &"flooded_stairwell"
		and room_id == &"main_staircase"
	)


func _is_basement_exit_blocked(room_id: StringName) -> bool:
	if not _is_basement_exit(room_id):
		return false

	if not GameState.has_flag(&"wish_made"):
		return false

	return not GameState.is_prologue_completed() and GameState.get_stage() != GameState.PrologueStage.ESCAPE

# ==================================================
# ROOM TRANSITION
# ==================================================

func _is_upper_floor_exit_blocked(room_id: StringName) -> bool:
	var current_room := source_room_id

	if current_room != "upper_hall":
		return false

	if room_id != &"main_staircase":
		return false

	if not GameState.has_flag(&"vase_event_triggered"):
		return false

	return not GameState.has_flag(&"anna_found")

func _start_transition(player: CharacterBody2D) -> bool:
	if Engine.is_editor_hint():
		return false

	if not is_instance_valid(player):
		return false

	if _is_transition_blocked():
		return false

	if destination_scene_path.is_empty():
		return false

	var room_id := _resolve_destination_room_id()

	if _is_upper_floor_exit_blocked(room_id):
		_access_warning_pending = true
		_show_access_denied.call_deferred(room_id)
		return false

	if _is_basement_exit_blocked(room_id):
		_access_warning_pending = true
		_show_access_denied.call_deferred(room_id)
		return false

	_try_unlock_basement(room_id)

	if not _can_access_destination():
		_access_warning_pending = true

		_show_access_denied.call_deferred(room_id)

		return false

	var transition := RoomTransitionRunner.new()

	transition.destination_scene_path = destination_scene_path
	transition.destination_room_id = room_id
	transition.destination_marker_id = destination_marker_id
	transition.source_room_id = source_room_id
	transition.fade_duration = fade_duration

	get_tree().root.add_child(transition)

	transition.run(player)

	return true


# ==================================================
# ACCESS DENIED
# ==================================================

func _show_access_denied(room_id: StringName) -> void:
	_access_warning_pending = false

	access_denied.emit(room_id)

	if _is_transition_blocked():
		return

	var message := _get_access_denied_message(room_id)

	if message.is_empty():
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": message
		}
	]

	var dialogue_id := StringName(
		"access_denied_" + String(room_id)
	)

	DialogueManager.start_dialogue(
		dialogue_id,
		lines
	)

	print("[RoomAccess] Access denied: ", room_id)


func _get_access_denied_message(room_id: StringName) -> String:
	match room_id:
		&"main_staircase":
			if _is_upper_floor_exit_blocked(room_id):
				return "Preciso investigar aquele barulho aqui em cima primeiro."

			if _is_basement_exit_blocked(room_id):
				return "Espera... Que barulho é esse?"

			return "Não preciso ir por aqui agora."

		&"flooded_stairwell", &"game_room":
			if GameState.has_flag(&"second_floor_unlocked"):
				return "Não quero voltar lá embaixo."

			if not GameState.has_flag(&"basement_unlocked"):

				if GameState.has_flag(&"basement_key_collected"):
					if not GameState.has_flag(&"drink_cabinet_inspected"):
						return "Não preciso descer agora."

				return "Trancada... Onde foi que eu deixei a chave?"

			return "Não posso ir por aqui agora."

		&"upper_hall", &"master_bedroom", &"closet":
			return "Não quero subir agora."

		&"ensuite_bathroom":
			if GameState.has_trust_choice(&"reunion_privacy"):
				if not GameState.has_flag(&"anna_bath_completed"):
					return "Melhor deixar ela terminar o banho."

			return "Agora não."


		&"guest_bedroom", &"storage":
			return "Não preciso entrar aqui agora."

		&"garage_workshop":
			return "Está trancada."

		&"gym":
			return "Trancado."

		&"atelier", &"ritual_room":
			return "A porta do ateliê está trancada."

		&"ritual_corridor":
			return "Está trancada."

		&"hidden_archive", &"grand_ritual_chamber":
			return "Trancado."

		_:
			return "Não preciso ir por aqui agora."
