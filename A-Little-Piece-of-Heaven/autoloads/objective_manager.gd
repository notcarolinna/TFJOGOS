
extends CanvasLayer

signal objective_changed(objective: String)
signal objective_cleared

var current_objective: String = ""

var objective_container: VBoxContainer
var objective_title: Label
var objective_text: Label

const OBJECTIVE_FONT = preload(
	"res://assets/fonts/CrimsonText-Regular.ttf"
)


func _ready() -> void:
	layer = 5
	_create_interface()
	print("[ObjectiveManager] Initialized successfully.")


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if event.keycode != KEY_O:
		return

	if DialogueManager.is_active or get_tree().has_group(&"demo_menu"):
		return

	toggle_objective()
	get_viewport().set_input_as_handled()


func _create_interface() -> void:
	objective_container = VBoxContainer.new()
	objective_container.position = Vector2(170, 110)
	objective_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_container.add_theme_constant_override("separation", 2)
	add_child(objective_container)

	# Objective title
	objective_title = Label.new()
	objective_title.text = "OBJETIVO ATUAL"
	objective_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_title.add_theme_font_override("font", OBJECTIVE_FONT)
	objective_title.add_theme_font_size_override("font_size", 18)
	objective_title.add_theme_color_override(
		"font_color", Color("#DDB88A")
	)
	objective_title.add_theme_color_override(
		"font_shadow_color", Color("#000000")
	)
	objective_title.add_theme_constant_override("shadow_offset_x", 2)
	objective_title.add_theme_constant_override("shadow_offset_y", 2)
	objective_title.add_theme_color_override(
		"font_outline_color", Color("#16100C")
	)
	objective_title.add_theme_constant_override("outline_size", 3)
	objective_container.add_child(objective_title)

	# Objective description
	objective_text = Label.new()
	objective_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_text.custom_minimum_size = Vector2(520, 0)
	objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_text.add_theme_font_override("font", OBJECTIVE_FONT)
	objective_text.add_theme_font_size_override("font_size", 26)
	objective_text.add_theme_color_override(
		"font_color", Color("#F2DFC4")
	)
	objective_text.add_theme_color_override(
		"font_shadow_color", Color("#000000")
	)
	objective_text.add_theme_constant_override("shadow_offset_x", 2)
	objective_text.add_theme_constant_override("shadow_offset_y", 2)
	objective_text.add_theme_color_override(
		"font_outline_color", Color("#16100C")
	)
	objective_text.add_theme_constant_override("outline_size", 4)
	objective_container.add_child(objective_text)

	objective_container.hide()


func set_objective(objective: String) -> void:
	if objective.strip_edges().is_empty():
		clear_objective()
		return

	current_objective = objective
	objective_text.text = objective

	objective_changed.emit(current_objective)
	print("[ObjectiveManager] New objective: ", current_objective)


func clear_objective() -> void:
	current_objective = ""
	objective_text.text = ""
	objective_container.hide()

	objective_cleared.emit()
	print("[ObjectiveManager] Objective cleared.")


func get_objective() -> String:
	return current_objective


func has_objective() -> bool:
	return not current_objective.is_empty()


func hide_objective() -> void:
	objective_container.hide()


func show_objective() -> void:
	if has_objective():
		objective_container.show()


func toggle_objective() -> void:
	if objective_container.visible:
		hide_objective()
	else:
		show_objective()
