extends Area2D
class_name Interactable


# ==================================================
# INTERACTION SETTINGS
# ==================================================

@export var event_id: StringName = &""
@export var interaction_text: String = "Interagir"
@export var one_shot: bool = true
@export var enabled: bool = true
@export var required_flag: StringName = &""
@export var blocked_flag: StringName = &""


# ==================================================
# GLOW SETTINGS
# ==================================================

@export_group("Interaction Glow")

@export var show_glow: bool = true
@export var glow_offset: Vector2 = Vector2(0, -45)
@export var glow_scale: float = 1.5
@export var glow_speed: float = 1.0


# ==================================================
# PROMPT SETTINGS
# ==================================================

@export_group("Interaction Prompt")

@export var prompt_offset: Vector2 = Vector2(-150, -75)


# ==================================================
# REFERENCES
# ==================================================

@onready var interaction_glow: AnimatedSprite2D = (
	get_node_or_null("InteractionGlow") as AnimatedSprite2D
)

var nearby_player: CharacterBody2D
var interaction_prompt: Label

const INTERACTION_FONT = preload(
	"res://assets/fonts/CrimsonText-Regular.ttf"
)
const INTERACTION_PROMPT_MATERIAL := preload(
	"res://resources/materials/interaction_prompt_unshaded.tres"
)


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	_create_prompt()
	_setup_glow()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_update_visuals()


# ==================================================
# UPDATE
# ==================================================

func _process(_delta: float) -> void:
	_update_visuals()


func _update_visuals() -> void:
	var available: bool = is_interaction_available()

	interaction_prompt.visible = (
		available
		and is_instance_valid(nearby_player)
	)

	interaction_prompt.position = prompt_offset

	_update_glow(available)


# ==================================================
# INPUT
# ==================================================

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact"):
		return

	if event.is_echo():
		return

	if not can_interact():
		return

	if StoryEventManager.trigger_event(event_id, one_shot):
		get_viewport().set_input_as_handled()
		_update_visuals()


# ==================================================
# INTERACTION AVAILABILITY
# ==================================================

func is_interaction_available() -> bool:
	if not enabled:
		return false

	if event_id == &"":
		return false

	if DialogueManager.is_active:
		return false

	if StoryEventManager.is_event_active():
		return false

	if get_tree().has_group(&"active_room_transition"):
		return false

	if get_tree().has_group(&"inventory_open") or get_tree().has_group(&"interaction_viewer_open"):
		return false

	if get_tree().has_group(&"narrative_movement_lock"):
		return false

	if one_shot and StoryEventManager.has_completed_event(event_id):
		return false

	if required_flag != &"":
		if not GameState.has_flag(required_flag):
			return false

	if blocked_flag != &"":
		if GameState.has_flag(blocked_flag):
			return false

	return true


func can_interact() -> bool:
	if not is_interaction_available():
		return false

	if not is_instance_valid(nearby_player):
		return false

	return true


# ==================================================
# PLAYER DETECTION
# ==================================================

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		if body.is_in_group(&"sanity_source"):
			nearby_player = body


func _on_body_exited(body: Node2D) -> void:
	if body == nearby_player:
		nearby_player = null


# ==================================================
# INTERACTION GLOW
# ==================================================

func _setup_glow() -> void:
	if not is_instance_valid(interaction_glow):
		return

	interaction_glow.position = glow_offset
	interaction_glow.scale = Vector2.ONE * glow_scale
	interaction_glow.speed_scale = glow_speed

	interaction_glow.hide()
	interaction_glow.stop()

	if interaction_glow.sprite_frames == null:
		push_warning(
			"[Interactable] InteractionGlow has no SpriteFrames."
		)
		return

	if not interaction_glow.sprite_frames.has_animation(&"glow"):
		push_warning(
			"[Interactable] Glow animation was not found."
		)


func _update_glow(available: bool) -> void:
	if not is_instance_valid(interaction_glow):
		return

	if interaction_glow.sprite_frames == null:
		return

	if not interaction_glow.sprite_frames.has_animation(&"glow"):
		return

	var should_show: bool = show_glow and available

	interaction_glow.visible = should_show

	if should_show:
		if not interaction_glow.is_playing():
			interaction_glow.play(&"glow")
	else:
		if interaction_glow.is_playing():
			interaction_glow.stop()


# ==================================================
# INTERACTION PROMPT
# ==================================================

func _create_prompt() -> void:
	interaction_prompt = Label.new()
	interaction_prompt.material = INTERACTION_PROMPT_MATERIAL

	interaction_prompt.text = "[E] " + interaction_text
	interaction_prompt.position = prompt_offset
	interaction_prompt.size = Vector2(300, 40)

	interaction_prompt.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	interaction_prompt.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	interaction_prompt.z_index = 100

	interaction_prompt.add_theme_font_override(
		"font", INTERACTION_FONT
	)

	interaction_prompt.add_theme_font_size_override(
		"font_size", 26
	)

	interaction_prompt.add_theme_color_override(
		"font_color", Color("#F2DFC4")
	)

	interaction_prompt.add_theme_color_override(
		"font_outline_color", Color("#16100C")
	)

	interaction_prompt.add_theme_constant_override(
		"outline_size", 5
	)

	add_child(interaction_prompt)
	interaction_prompt.hide()
