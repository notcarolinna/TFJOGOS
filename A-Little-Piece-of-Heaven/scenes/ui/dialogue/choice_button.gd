
extends TextureButton


# ==================================================
# SETTINGS
# ==================================================

@export var normal_color: Color = Color("#D0B9B9")
@export var selected_color: Color = Color("#FFFFFF")
@export var pressed_color: Color = Color("#E5C28F")

var is_selected: bool = false
var highlight_tween: Tween


# ==================================================
# NODE REFERENCES
# ==================================================

@onready var choice_text: Label = $ChoiceText


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)

	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)

	self_modulate = normal_color


# ==================================================
# PUBLIC METHODS
# ==================================================

func set_choice_text(text: String) -> void:
	choice_text.text = text


func set_selected(value: bool) -> void:
	is_selected = value
	_update_visual()


# ==================================================
# VISUAL FEEDBACK
# ==================================================

func _update_visual() -> void:
	if is_selected or has_focus():
		_animate_color(selected_color)
	else:
		_animate_color(normal_color)


func _animate_color(target_color: Color) -> void:
	if highlight_tween != null:
		highlight_tween.kill()

	highlight_tween = create_tween()

	highlight_tween.tween_property(
		self,
		"self_modulate",
		target_color,
		0.15
	)


# ==================================================
# INPUT EVENTS
# ==================================================

func _on_mouse_entered() -> void:
	grab_focus()
	_update_visual()


func _on_mouse_exited() -> void:
	_update_visual()


func _on_focus_entered() -> void:
	_update_visual()


func _on_focus_exited() -> void:
	_update_visual()


func _on_button_down() -> void:
	_animate_color(pressed_color)


func _on_button_up() -> void:
	_update_visual()
