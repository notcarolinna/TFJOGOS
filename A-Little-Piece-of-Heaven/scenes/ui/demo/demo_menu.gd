extends CanvasLayer

const MENU_SCENE := "res://scenes/ui/demo/demo_menu.tscn"
const DEMO_START_SCENE := "res://scenes/levels/first_floor/garden/level.tscn"

@export var ending: bool = false

@onready var _ending_text: Control = %EndingText
@onready var _start_button: Button = %StartDemo
@onready var _menu_button: Button = %ReturnToMenu
@onready var _restart_button: Button = %RestartDemo


func _ready() -> void:
	InventoryManager.close_inventory()
	ObjectiveManager.hide_objective()

	_ending_text.visible = ending
	_start_button.visible = not ending
	_menu_button.visible = ending
	_restart_button.visible = ending

	_start_button.pressed.connect(_start_demo)
	_menu_button.pressed.connect(_return_to_menu)
	_restart_button.pressed.connect(_start_demo)

	var first_button := _menu_button if ending else _start_button
	first_button.grab_focus()


func _start_demo() -> void:
	if _change_scene(DEMO_START_SCENE):
		GameState.reset_state()
		ObjectiveManager.clear_objective()


func _return_to_menu() -> void:
	_change_scene(MENU_SCENE)


func _change_scene(path: String) -> bool:
	var tree := get_tree()
	if tree == null or tree.has_group(&"active_room_transition"):
		return false

	var error := tree.change_scene_to_file(path)
	if error != OK:
		push_error("Could not open %s: %s" % [path, error_string(error)])
		return false

	return true
