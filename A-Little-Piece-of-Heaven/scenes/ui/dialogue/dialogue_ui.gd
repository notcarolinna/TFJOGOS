
extends CanvasLayer


# ==================================================
# RESOURCES
# ==================================================

const OLIVER_TEXTURE = preload(
	"res://assets/ui/dialogue/oliver_dialogue.png"
)

const ANNA_TEXTURE = preload(
	"res://assets/ui/dialogue/anna_dialogue.png"
)

const CHOICE_BUTTON_SCENE = preload(
	"res://scenes/ui/dialogue/choice_button.tscn"
)


# ==================================================
# SETTINGS
# ==================================================

@export var typing_speed: float = 35.0

@export var choices_bottom_y: float = 650.0
@export var choices_center_x: float = 960.0

var typing_tween: Tween
var indicator_tween: Tween
var auto_advance_tween: Tween

var is_typing: bool = false

var choice_buttons: Array[TextureButton] = []
var selected_choice_index: int = 0


# ==================================================
# NODE REFERENCES
# ==================================================

@onready var dialogue_container: Control = $DialogueContainer

@onready var dialogue_box: TextureRect = $DialogueContainer/DialogueBox

@onready var dialogue_text: RichTextLabel = $DialogueContainer/DialogueBox/DialogueText

@onready var continue_indicator: Label = $DialogueContainer/DialogueBox/ContinueIndicator

@onready var choices_container: VBoxContainer = $DialogueContainer/ChoicesContainer


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	dialogue_container.hide()
	choices_container.hide()

	dialogue_text.threaded = false

	_hide_continue_indicator()

	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.line_changed.connect(_on_line_changed)
	DialogueManager.dialogue_finished.connect(_on_dialogue_finished)

	DialogueManager.choices_requested.connect(_on_choices_requested)
	DialogueManager.choice_selected.connect(_on_choice_selected)

	print("[DialogueUI] Initialized successfully.")


# ==================================================
# INPUT MANAGEMENT
# ==================================================

func _input(event: InputEvent) -> void:
	if not DialogueManager.is_active:
		return

	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if DialogueManager.is_waiting_for_choice:

		match event.keycode:
			KEY_W, KEY_UP:
				_move_choice_selection(-1)
				get_viewport().set_input_as_handled()

			KEY_S, KEY_DOWN:
				_move_choice_selection(1)
				get_viewport().set_input_as_handled()

			KEY_E:
				_confirm_selected_choice()
				get_viewport().set_input_as_handled()

		return

	if event.keycode == KEY_E:

		if is_typing:
			skip_typing()
		else:
			DialogueManager.advance_dialogue()

		get_viewport().set_input_as_handled()


# ==================================================
# DIALOGUE EVENTS
# ==================================================

func _on_dialogue_started(_dialogue_id: StringName) -> void:
	_stop_typing()
	_clear_choices()
	_reset_dialogue_text()

	dialogue_container.show()


func _on_line_changed(speaker: String, text: String) -> void:
	_clear_choices()

	match speaker.to_lower():
		"oliver":
			dialogue_box.texture = OLIVER_TEXTURE

		"anna":
			dialogue_box.texture = ANNA_TEXTURE

		_:
			_stop_typing()
			dialogue_container.hide()

			push_warning(
				"[DialogueUI] Unknown speaker: " + speaker
			)

			return

	dialogue_container.show()
	_start_typing(text)


func _on_dialogue_finished(_dialogue_id: StringName) -> void:
	_stop_typing()
	_clear_choices()

	dialogue_container.hide()
	_reset_dialogue_text()


func _reset_dialogue_text() -> void:
	dialogue_text.text = ""
	dialogue_text.visible_characters = -1
	dialogue_text.visible_ratio = 1.0


# ==================================================
# TYPEWRITER EFFECT
# ==================================================

func _start_typing(text: String) -> void:
	_stop_typing()
	_reset_dialogue_text()

	dialogue_text.text = text

	var character_count := dialogue_text.get_total_character_count()

	if character_count == 0:
		_reveal_full_line()
		return

	dialogue_text.visible_characters = 0

	is_typing = true

	var duration := float(character_count) / maxf(typing_speed, 1.0)

	typing_tween = create_tween()

	typing_tween.tween_property(
		dialogue_text,
		"visible_characters",
		character_count,
		duration
	)

	typing_tween.finished.connect(_on_typing_finished)


func _on_typing_finished() -> void:
	is_typing = false
	typing_tween = null

	_reveal_full_line()


func _reveal_full_line() -> void:
	dialogue_text.visible_characters = -1

	var delay := DialogueManager.get_auto_advance_delay()
	if delay <= 0.0:
		_show_continue_indicator()
		return

	auto_advance_tween = create_tween()
	auto_advance_tween.tween_interval(delay)
	auto_advance_tween.tween_callback(_advance_revealed_line)


func _advance_revealed_line() -> void:
	auto_advance_tween = null
	DialogueManager.advance_dialogue()


func _stop_typing() -> void:
	if typing_tween != null:
		typing_tween.kill()
		typing_tween = null

	if auto_advance_tween != null:
		auto_advance_tween.kill()
		auto_advance_tween = null

	is_typing = false

	_hide_continue_indicator()


func skip_typing() -> void:
	_stop_typing()
	_reveal_full_line()


# ==================================================
# CONTINUE INDICATOR
# ==================================================

func _show_continue_indicator() -> void:
	_hide_continue_indicator()

	if DialogueManager.is_waiting_for_choice:
		return

	continue_indicator.modulate.a = 1.0
	continue_indicator.show()

	indicator_tween = create_tween()
	indicator_tween.set_loops()

	indicator_tween.set_trans(Tween.TRANS_SINE)
	indicator_tween.set_ease(Tween.EASE_IN_OUT)

	indicator_tween.tween_property(
		continue_indicator,
		"modulate:a",
		0.15,
		0.7
	)

	indicator_tween.tween_property(
		continue_indicator,
		"modulate:a",
		1.0,
		0.7
	)


func _hide_continue_indicator() -> void:
	if indicator_tween != null:
		indicator_tween.kill()
		indicator_tween = null

	continue_indicator.hide()
	continue_indicator.modulate.a = 1.0


# ==================================================
# CHOICE MANAGEMENT
# ==================================================

func _on_choices_requested(
	choices: Array[Dictionary]
) -> void:

	_clear_choices()
	_hide_continue_indicator()

	selected_choice_index = 0

	for index in range(choices.size()):

		var button := CHOICE_BUTTON_SCENE.instantiate() as TextureButton

		choices_container.add_child(button)

		button.set_choice_text(
			str(choices[index]["text"])
		)

		button.pressed.connect(
			_on_choice_pressed.bind(index)
		)

		button.focus_entered.connect(
			_on_choice_focused.bind(index)
		)

		choice_buttons.append(button)

	choices_container.show()

	_position_choices()
	_update_choice_selection()


func _position_choices() -> void:
	var minimum_size := choices_container.get_combined_minimum_size()

	choices_container.size = minimum_size

	choices_container.position = Vector2(
		choices_center_x - minimum_size.x / 2.0,
		choices_bottom_y - minimum_size.y
	)


func _move_choice_selection(direction: int) -> void:
	if choice_buttons.is_empty():
		return

	selected_choice_index = wrapi(
		selected_choice_index + direction,
		0,
		choice_buttons.size()
	)

	_update_choice_selection()


func _update_choice_selection() -> void:
	if choice_buttons.is_empty():
		return

	for index in range(choice_buttons.size()):
		choice_buttons[index].set_selected(
			index == selected_choice_index
		)

	var selected_button := choice_buttons[selected_choice_index]

	if not selected_button.has_focus():
		selected_button.grab_focus()


func _on_choice_focused(index: int) -> void:
	if not DialogueManager.is_waiting_for_choice:
		return

	if index < 0 or index >= choice_buttons.size():
		return

	selected_choice_index = index

	for button_index in range(choice_buttons.size()):
		choice_buttons[button_index].set_selected(
			button_index == selected_choice_index
		)


func _confirm_selected_choice() -> void:
	if choice_buttons.is_empty():
		return

	DialogueManager.select_choice(selected_choice_index)


func _on_choice_pressed(index: int) -> void:
	DialogueManager.select_choice(index)


func _on_choice_selected(_choice_id: StringName) -> void:
	_clear_choices()


func _clear_choices() -> void:
	choices_container.hide()

	for child in choices_container.get_children():
		choices_container.remove_child(child)
		child.queue_free()

	choice_buttons.clear()
	selected_choice_index = 0
