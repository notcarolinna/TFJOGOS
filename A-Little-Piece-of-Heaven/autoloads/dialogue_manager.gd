
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal dialogue_started(dialogue_id: StringName)
signal line_changed(speaker: String, text: String)
signal dialogue_finished(dialogue_id: StringName)

signal choices_requested(choices: Array[Dictionary])
signal choice_selected(choice_id: StringName)


# ==================================================
# DIALOGUE STATE
# ==================================================

var is_active: bool = false
var is_waiting_for_choice: bool = false

var current_dialogue_id: StringName = &""
var current_lines: Array[Dictionary] = []
var current_line_index: int = -1

var current_choices: Array[Dictionary] = []


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	print("[DialogueManager] Initialized successfully.")


# ==================================================
# DIALOGUE MANAGEMENT
# ==================================================

func start_dialogue(
	dialogue_id: StringName,
	lines: Array[Dictionary]
) -> bool:

	if is_active:
		push_warning("[DialogueManager] Dialogue already active.")
		return false

	if dialogue_id == &"" or lines.is_empty():
		push_warning("[DialogueManager] Invalid dialogue.")
		return false

	if not _validate_lines(lines):
		push_warning("[DialogueManager] Invalid dialogue content.")
		return false

	current_dialogue_id = dialogue_id
	current_lines = lines.duplicate(true)
	current_line_index = 0

	is_active = true
	is_waiting_for_choice = false
	current_choices.clear()

	print("[DialogueManager] Started: ", dialogue_id)

	dialogue_started.emit(dialogue_id)
	_show_current_line()

	return true


func advance_dialogue() -> void:
	if not is_active or is_waiting_for_choice:
		return

	var line := current_lines[current_line_index]

	if line.has("choices"):
		var options: Array = line["choices"]

		if not options.is_empty():
			current_choices.clear()

			for option in options:
				current_choices.append(option)

			is_waiting_for_choice = true

			choices_requested.emit(current_choices.duplicate(true))
			return

	_move_to_next_line()


func get_auto_advance_delay() -> float:
	if not is_active or is_waiting_for_choice:
		return 0.0

	var line := current_lines[current_line_index]
	if line.has("choices"):
		return 0.0

	return float(line.get("auto_advance_after", 0.0))


func finish_dialogue() -> void:
	if not is_active:
		return

	var finished_id := current_dialogue_id

	is_active = false
	is_waiting_for_choice = false

	current_dialogue_id = &""
	current_lines.clear()
	current_choices.clear()
	current_line_index = -1

	print("[DialogueManager] Finished: ", finished_id)

	dialogue_finished.emit(finished_id)


# ==================================================
# CHOICE MANAGEMENT
# ==================================================

func select_choice(index: int) -> void:
	if not is_active or not is_waiting_for_choice:
		return

	if index < 0 or index >= current_choices.size():
		return

	var selected_choice := current_choices[index]
	var selected_id := StringName(selected_choice["id"])

	is_waiting_for_choice = false
	current_choices.clear()

	print("[DialogueManager] Choice selected: ", selected_id)

	if selected_choice.has("lines"):
		var branch_lines: Array = selected_choice["lines"]

		var insertion_index := current_line_index + 1

		for branch_line in branch_lines:
			current_lines.insert(
				insertion_index,
				branch_line.duplicate(true)
			)

			insertion_index += 1

	choice_selected.emit(selected_id)

	if is_active:
		_move_to_next_line()


# ==================================================
# INTERNAL FUNCTIONS
# ==================================================

func _move_to_next_line() -> void:
	current_line_index += 1

	if current_line_index >= current_lines.size():
		finish_dialogue()
		return

	_show_current_line()


func _show_current_line() -> void:
	var line := current_lines[current_line_index]

	var speaker: String = line["speaker"]
	var text: String = line["text"]

	print("[DialogueManager] ", speaker, ": ", text)

	line_changed.emit(speaker, text)


func _validate_lines(lines: Array) -> bool:
	for line in lines:
		if not line is Dictionary:
			return false

		if not line.has("speaker") or not line.has("text"):
			return false

		if not line["speaker"] is String:
			return false

		if not line["text"] is String:
			return false

		if line.has("choices"):
			if not line["choices"] is Array:
				return false

			var used_ids: Array[StringName] = []

			for option in line["choices"]:
				if not option is Dictionary:
					return false

				if not option.has("id") or not option.has("text"):
					return false

				if not (
					option["id"] is String
					or option["id"] is StringName
				):
					return false

				if not option["text"] is String:
					return false

				var option_id := StringName(option["id"])

				if option_id == &"" or used_ids.has(option_id):
					return false

				used_ids.append(option_id)

				if option.has("lines"):
					if not option["lines"] is Array:
						return false

					if not _validate_lines(option["lines"]):
						return false

	return true
