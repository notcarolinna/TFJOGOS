@tool
extends InteractiveCollision

const COMBINATION := "6121518"
const KEYPAD_LABELS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "X", "0", "E"]
const CLOSED_SAFE = preload("res://assets/sprites/props/anna_safe/safe_closed.png")
const OPEN_SAFE = preload("res://assets/sprites/props/anna_safe/safe_open.png")

var _entered_code := ""

@onready var _safe_viewer: CanvasLayer = $SafeViewer
@onready var _safe_preview: TextureRect = %SafePreview
@onready var _lock_panel: Control = %LockPanel
@onready var _display: Label = %Display
@onready var _keypad: GridContainer = %Keypad
@onready var _atelier_key: TextureButton = %AtelierKey
@onready var _close_button: Button = %CloseSafe


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return

	set_process_input(false)
	_close_button.pressed.connect(_close_viewer)
	_atelier_key.pressed.connect(_collect_atelier_key)
	GameState.state_reset.connect(_close_viewer)
	GameState.state_loaded.connect(_close_viewer)

	for value: String in KEYPAD_LABELS:
		var button := Button.new()
		button.text = value
		button.custom_minimum_size = Vector2(55, 44)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if value == "X":
			button.tooltip_text = "Limpar senha"
		elif value == "E":
			button.tooltip_text = "Confirmar senha"
		button.pressed.connect(_press_key.bind(value))
		_keypad.add_child(button)


func _unhandled_input(event: InputEvent) -> void:
	if not _viewer_open:
		super._unhandled_input(event)


func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return

	var key_code := key_event.keycode
	if event.is_action_pressed(&"ui_cancel"):
		_close_viewer()
	elif _lock_panel.visible:
		if key_code >= KEY_0 and key_code <= KEY_9:
			_press_key(str(key_code - KEY_0))
		elif key_code >= KEY_KP_0 and key_code <= KEY_KP_9:
			_press_key(str(key_code - KEY_KP_0))
		elif key_code == KEY_X:
			_press_key("X")
		elif key_code == KEY_E or event.is_action_pressed(&"interact"):
			_press_key("E")
		else:
			return
	else:
		return

	get_viewport().set_input_as_handled()


func _open_viewer() -> void:
	if not GameState.has_flag(GameState.ANNA_SAFE_DISCOVERED):
		var lines: Array[Dictionary] = [{
			"speaker": "Oliver",
			"text": "Um cofre atrás dos vestidos... Sete dígitos. A sequência deve ter alguma lógica. Talvez haja uma pista entre as coisas da Anna.",
		}]
		if DialogueManager.start_dialogue(&"anna_safe_discovery", lines):
			GameState.set_flag(GameState.ANNA_SAFE_DISCOVERED)
		return

	_entered_code = ""
	_refresh_viewer()
	_viewer_open = true
	add_to_group(&"interaction_viewer_open")
	_prompt.hide()
	_safe_viewer.show()
	set_process_input(true)


func _close_viewer() -> void:
	if not _viewer_open:
		return

	set_process_input(false)
	_safe_viewer.hide()
	super._close_viewer()


func _press_key(value: String) -> void:
	if not _viewer_open or GameState.has_flag(GameState.ANNA_SAFE_OPENED):
		return

	match value:
		"X":
			_entered_code = ""
		"E":
			if _entered_code == COMBINATION:
				GameState.set_flag(GameState.ANNA_SAFE_OPENED)
			_entered_code = ""
		_:
			if _entered_code.length() < COMBINATION.length():
				_entered_code += value

	_refresh_viewer()


func _refresh_viewer() -> void:
	var is_open := GameState.has_flag(GameState.ANNA_SAFE_OPENED)
	_safe_preview.texture = OPEN_SAFE if is_open else CLOSED_SAFE
	_lock_panel.visible = not is_open
	_display.text = _entered_code
	_atelier_key.visible = is_open and not GameState.has_flag(GameState.ANNA_ATELIER_KEY_COLLECTED)


func _collect_atelier_key() -> void:
	if _viewer_open and _atelier_key.visible and InventoryManager.collect_anna_atelier_key():
		_atelier_key.hide()
