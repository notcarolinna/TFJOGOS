
extends CanvasLayer
class_name RoomTransitionRunner

const DEMO_ENDING_SCENE := "res://scenes/ui/demo/demo_ending.tscn"

var destination_scene_path: String
var destination_room_id: StringName
var destination_marker_id: StringName
var source_room_id: StringName
var fade_duration: float = 0.3
var _cover: ColorRect


func _ready() -> void:
	add_to_group(&"active_room_transition")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100

	_cover = ColorRect.new()
	_cover.color = Color(0.0, 0.0, 0.0, 0.0)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(_cover)

	_cover.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)


func run(departing_oliver: CharacterBody2D) -> void:
	var departing_room := (
		get_tree().current_scene.scene_file_path
		.get_base_dir().get_file()
	)

	var was_moving := departing_oliver.is_physics_processing()

	departing_oliver.set_physics_process(false)

	await _fade_to(1.0)

	var tree := get_tree()

	var destination := ResourceLoader.load(
		destination_scene_path,
		"PackedScene"
	) as PackedScene

	if destination == null or tree.change_scene_to_packed(destination) != OK:
		push_error(
			"Could not open destination room: %s"
			% destination_scene_path
		)

		await _fade_to(0.0)

		if is_instance_valid(departing_oliver):
			departing_oliver.set_physics_process(was_moving)

		queue_free()
		return

	await tree.scene_changed

	var arriving_oliver := tree.get_first_node_in_group(
		&"sanity_source"
	) as CharacterBody2D

	if arriving_oliver != null:
		was_moving = arriving_oliver.is_physics_processing()

		arriving_oliver.set_physics_process(false)

		_place_character_at_arrival(arriving_oliver)

	await tree.process_frame

	await _fade_to(0.0)

	if is_instance_valid(arriving_oliver):
		_complete_basement_escape(departing_room)

		await _finish_reunion_transition(departing_room)

		if is_instance_valid(arriving_oliver):
			await _finish_demo_at_atelier()
			if is_instance_valid(arriving_oliver):
				arriving_oliver.set_physics_process(was_moving)

	queue_free()


func _finish_demo_at_atelier() -> void:
	if destination_room_id != &"ritual_room":
		return

	var lines: Array[Dictionary] = [
		{"speaker": "Oliver", "text": "Coração, crucifixo, pata de macaco, símbolos ocultistas..."},
		{"speaker": "Oliver", "text": "Anna..."},
		{"speaker": "Oliver", "text": "Quem era você?"},
		{"speaker": "Oliver", "text": "Quem É você?", "auto_advance_after": 1.5},
	]
	if not DialogueManager.start_dialogue(&"atelier_arrival_dialogue", lines):
		return

	await DialogueManager.dialogue_finished

	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0, 1.15)

	var tree := get_tree()
	var error := tree.change_scene_to_file(DEMO_ENDING_SCENE)
	if error == OK:
		await tree.scene_changed
	else:
		push_error("Could not open the demo ending: %s" % error_string(error))

	await _fade_to(0.0, 0.8)


# ==================================================
# BASEMENT ESCAPE
# ==================================================

func _complete_basement_escape(departing_room: String) -> void:
	if departing_room != "flooded_stairwell":
		return

	if destination_room_id != &"main_staircase":
		return

	if GameState.get_stage() != GameState.PrologueStage.ESCAPE:
		return

	if not GameState.has_flag(&"wish_made"):
		return

	if not GameState.has_flag(&"basement_light_broken"):
		return

	if GameState.has_flag(&"second_floor_unlocked"):
		return

	GameState.set_flag(&"second_floor_unlocked", true)

	GameState.advance_stage(
		GameState.PrologueStage.SUITE
	)

	ObjectiveManager.set_objective("Suba ao segundo andar.")

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Meu Deus... O que foi aquilo?"
		}
	]

	DialogueManager.start_dialogue(
		&"basement_escape_dialogue",
		lines
	)

	print("[RoomTransition] Basement escape completed.")
	print("[RoomAccess] Second floor unlocked.")
	print("[RoomAccess] Basement access blocked.")


# ==================================================
# ARRIVAL POSITION
# ==================================================

func _place_character_at_arrival(oliver: CharacterBody2D) -> void:
	for node in get_tree().get_nodes_in_group(
		&"room_arrival_markers"
	):
		var marker := node as RoomArrivalMarker

		if marker == null or marker.marker_id != destination_marker_id:
			continue

		if marker.arrival_from_room_id.is_empty() or marker.arrival_from_room_id == source_room_id:
			oliver.global_position = marker.global_position
			oliver.reset_physics_interpolation()
			return

	push_warning(
		"No matching RoomArrivalMarker found for '%s' from '%s'."
		% [destination_marker_id, source_room_id]
	)


# ==================================================
# FADE
# ==================================================

func _fade_to(alpha: float, duration: float = -1.0) -> void:
	var tween := create_tween().set_trans(
		Tween.TRANS_SINE
	).set_ease(
		Tween.EASE_IN_OUT
	)

	tween.tween_property(
		_cover,
		"color:a",
		alpha,
		fade_duration if duration < 0.0 else duration
	)

	await tween.finished

func _finish_reunion_transition(departing_room: String) -> void:
	if departing_room != "ensuite_bathroom":
		return

	if destination_room_id != &"closet":
		return

	if GameState.get_stage() != GameState.PrologueStage.REUNION:
		return

	if not GameState.has_trust_choice(&"reunion_privacy"):
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Ela tá viva."
		},
		{
			"speaker": "Oliver",
			"text": "Disseram que ela tinha morrido... Eu ouvi."
		},
		{
			"speaker": "Oliver",
			"text": "Mas ela tá aqui."
		},
		{
			"speaker": "Oliver",
			"text": "Ela tá aqui..."
		}
	]

	if not DialogueManager.start_dialogue(&"reunion_final_monologue", lines):
		return
	await DialogueManager.dialogue_finished

	GameState.advance_stage(
		GameState.PrologueStage.COMPLETED
	)

	ObjectiveManager.set_objective(
		"Encontre cinco memórias enquanto Anna toma banho."
	)

	print("[Prologue] Completed.")
