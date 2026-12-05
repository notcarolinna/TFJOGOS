extends CanvasLayer

signal item_added(item_id: StringName, quantity: int)
signal item_removed(item_id: StringName, quantity: int)
signal inventory_changed

const INVENTORY_FONT = preload(
	"res://assets/fonts/CrimsonText-Regular.ttf"
)

const CATEGORIES: Array[String] = [
	"items", "keys"
]

const ANNA_ATELIER_KEY: StringName = &"anna_atelier_key"
const ANNA_ATELIER_KEY_TEXTURE_PATH := "res://assets/sprites/props/anna_safe/atelier_key.png"

const GOLD = Color("#DDB88A")
const CREAM = Color("#F2DFC4")
const MUTED = Color("#B39C82")
const ART_SCALE: float = 0.9

var items: Dictionary = {}

var current_category: String = "items"
var selected_item: StringName = &""
var selected_index: int = 0
var description_visible: bool = false

var category_buttons: Array[Button] = []
var item_buttons: Array[Button] = []
var item_arrows: Array[Label] = []

var item_list: VBoxContainer
var item_scroll: ScrollContainer

var objective_label: Label
var category_title: Label
var empty_label: Label
var category_indicator: Label

var preview: TextureRect
var item_name: Label
var item_description: RichTextLabel

var arrow_tween: Tween

@onready var inventory_container: Control = $InventoryContainer
@onready var background: TextureRect = $InventoryContainer/InventoryBackground


func _ready() -> void:
	layer = 6

	_create_interface()

	GameState.state_reset.connect(clear_inventory)
	GameState.state_loaded.connect(_restore_anna_atelier_key)

	ObjectiveManager.objective_changed.connect(
		_on_objective_changed
	)

	ObjectiveManager.objective_cleared.connect(
		_on_objective_cleared
	)

	DialogueManager.dialogue_started.connect(
		_on_dialogue_started
	)

	_update_objective()
	inventory_container.hide()

	print("[InventoryManager] Initialized successfully.")



func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if DialogueManager.is_active or get_tree().has_group(&"demo_menu"):
		return

	if event.keycode == KEY_I:
		toggle_inventory()
		get_viewport().set_input_as_handled()
		return

	if not is_inventory_open():
		return

	match event.keycode:
		KEY_W, KEY_UP:
			_move_category(-1)

		KEY_S, KEY_DOWN:
			_move_category(1)

		KEY_A, KEY_LEFT:
			_move_selection(-1)

		KEY_D, KEY_RIGHT:
			_move_selection(1)

		KEY_E:
			_confirm_selection()

		KEY_ESCAPE:
			close_inventory()

		_:
			return

	get_viewport().set_input_as_handled()

func _create_interface() -> void:
	inventory_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_create_categories()
	_create_objective()
	_create_item_list()
	_create_details()

	_refresh_interface()


func _create_categories() -> void:
	for index in range(CATEGORIES.size()):
		var button := Button.new()

		button.position = Vector2(
			69, 458 + index * 77
		) * ART_SCALE

		button.size = Vector2(
			278, 67
		) * ART_SCALE

		button.focus_mode = Control.FOCUS_NONE

		button.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND
		)

		_style_button(button)

		background.add_child(button)

		button.pressed.connect(
			_select_category.bind(CATEGORIES[index])
		)

		category_buttons.append(button)

	category_indicator = _create_label(
		"▶", 24, GOLD
	)

	category_indicator.size = Vector2(25, 40)

	background.add_child(category_indicator)


func _create_objective() -> void:
	objective_label = _create_label(
		"", 23, CREAM
	)

	objective_label.position = Vector2(
		84, 716
	) * ART_SCALE

	objective_label.size = Vector2(
		238, 125
	) * ART_SCALE

	objective_label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	background.add_child(objective_label)


func _create_item_list() -> void:
	category_title = _create_label(
		"ITENS", 26, GOLD
	)

	category_title.position = Vector2(
		415, 280
	) * ART_SCALE

	category_title.size = Vector2(
		500, 45
	) * ART_SCALE

	background.add_child(category_title)

	item_scroll = ScrollContainer.new()

	item_scroll.position = Vector2(
		405, 345
	) * ART_SCALE

	item_scroll.size = Vector2(
		560, 465
	) * ART_SCALE

	item_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)

	item_scroll.mouse_filter = Control.MOUSE_FILTER_STOP

	background.add_child(item_scroll)

	item_list = VBoxContainer.new()

	item_list.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	item_list.add_theme_constant_override(
		"separation", 20
	)

	item_scroll.add_child(item_list)

	empty_label = _create_label(
		"Nenhum item.", 28, MUTED
	)

	empty_label.position = Vector2(
		415, 350
	) * ART_SCALE

	empty_label.size = Vector2(
		500, 60
	) * ART_SCALE

	background.add_child(empty_label)


func _create_details() -> void:
	preview = TextureRect.new()

	preview.position = Vector2(
		1090, 300
	) * ART_SCALE

	preview.size = Vector2(
		230, 230
	) * ART_SCALE

	preview.expand_mode = (
		TextureRect.EXPAND_IGNORE_SIZE
	)

	preview.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)

	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE

	background.add_child(preview)

	item_name = _create_label(
		"", 30, GOLD
	)

	item_name.position = Vector2(
		1000, 550
	) * ART_SCALE

	item_name.size = Vector2(
		420, 65
	) * ART_SCALE

	item_name.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	item_name.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	background.add_child(item_name)

	item_description = RichTextLabel.new()

	item_description.position = Vector2(
		1020, 630
	) * ART_SCALE

	item_description.size = Vector2(
		380, 180
	) * ART_SCALE

	item_description.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	item_description.scroll_active = false

	item_description.add_theme_font_override(
		"normal_font", INVENTORY_FONT
	)

	item_description.add_theme_font_size_override(
		"normal_font_size", 24
	)

	item_description.add_theme_color_override(
		"default_color", CREAM
	)

	background.add_child(item_description)


func _create_label(
	value: String,
	font_size: int,
	color: Color
) -> Label:

	var label := Label.new()

	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	label.add_theme_font_override(
		"font", INVENTORY_FONT
	)

	label.add_theme_font_size_override(
		"font_size", font_size
	)

	label.add_theme_color_override(
		"font_color", color
	)

	return label


func _style_button(button: Button) -> void:
	var normal := StyleBoxEmpty.new()

	var hover := StyleBoxFlat.new()

	hover.bg_color = Color(
		1.0, 0.75, 0.4, 0.08
	)

	hover.set_corner_radius_all(8)

	var pressed := hover.duplicate() as StyleBoxFlat

	pressed.bg_color = Color(
		1.0, 0.75, 0.4, 0.18
	)

	button.add_theme_stylebox_override(
		"normal", normal
	)

	button.add_theme_stylebox_override(
		"hover", hover
	)

	button.add_theme_stylebox_override(
		"pressed", pressed
	)

	button.add_theme_stylebox_override(
		"focus", normal
	)


func add_item(
	item_id: StringName,
	display_name: String,
	quantity: int = 1,
	category: String = "items",
	description: String = "",
	texture: Texture2D = null
) -> bool:

	if item_id == &"" or quantity <= 0:
		return false

	if not CATEGORIES.has(category):
		return false

	if items.has(item_id):
		items[item_id]["quantity"] += quantity
	else:
		items[item_id] = {
			"name": display_name,
			"quantity": quantity,
			"category": category,
			"description": description,
			"texture": texture
		}

	_refresh_interface()

	item_added.emit(item_id, quantity)
	inventory_changed.emit()

	print("[InventoryManager] Added: ", item_id)

	return true


func remove_item(
	item_id: StringName,
	quantity: int = 1
) -> bool:

	if quantity <= 0:
		return false

	if not has_item(item_id, quantity):
		return false

	items[item_id]["quantity"] -= quantity

	if items[item_id]["quantity"] <= 0:
		items.erase(item_id)

		if selected_item == item_id:
			selected_item = &""
			description_visible = false

	_refresh_interface()

	item_removed.emit(item_id, quantity)
	inventory_changed.emit()

	return true


func has_item(
	item_id: StringName,
	quantity: int = 1
) -> bool:

	return (
		quantity > 0
		and get_quantity(item_id) >= quantity
	)


func collect_anna_atelier_key() -> bool:
	if not _add_anna_atelier_key():
		return false

	GameState.set_flag(GameState.ANNA_ATELIER_KEY_COLLECTED)
	return true


func _add_anna_atelier_key() -> bool:
	return has_item(ANNA_ATELIER_KEY) or add_item(
		ANNA_ATELIER_KEY,
		"Chave do ateliê",
		1,
		"keys",
		"Uma chave antiga de ferro escurecido, com anéis de bronze. Abre o ateliê de Anna no porão.",
		load(ANNA_ATELIER_KEY_TEXTURE_PATH) as Texture2D
	)


func _restore_anna_atelier_key() -> void:
	if GameState.has_flag(GameState.ANNA_ATELIER_KEY_COLLECTED):
		_add_anna_atelier_key()
	elif has_item(ANNA_ATELIER_KEY):
		remove_item(ANNA_ATELIER_KEY, get_quantity(ANNA_ATELIER_KEY))


func get_quantity(item_id: StringName) -> int:
	if not items.has(item_id):
		return 0

	return int(items[item_id]["quantity"])


func get_items() -> Dictionary:
	return items.duplicate(true)


func clear_inventory() -> void:
	items.clear()

	selected_item = &""
	selected_index = 0
	current_category = "items"
	description_visible = false

	_refresh_interface()
	close_inventory()

	inventory_changed.emit()


func _get_category_items() -> Array[StringName]:
	var result: Array[StringName] = []

	for item_id in items:
		if items[item_id]["category"] == current_category:
			result.append(StringName(item_id))

	return result


func _select_category(category: String) -> void:
	if not CATEGORIES.has(category):
		return

	current_category = category
	selected_index = 0
	selected_item = &""
	description_visible = false

	_refresh_interface()
	item_scroll.scroll_vertical = 0


func _move_category(direction: int) -> void:
	var index := CATEGORIES.find(current_category)

	index = wrapi(
		index + direction,
		0,
		CATEGORIES.size()
	)

	_select_category(CATEGORIES[index])


func _move_selection(direction: int) -> void:
	var category_items := _get_category_items()

	if category_items.is_empty():
		return

	selected_index = wrapi(
		selected_index + direction,
		0,
		category_items.size()
	)

	selected_item = category_items[selected_index]
	description_visible = false

	_update_selection()
	_update_preview()

	item_scroll.ensure_control_visible(
		item_buttons[selected_index]
	)


func _select_item(index: int) -> void:
	var category_items := _get_category_items()

	if index < 0 or index >= category_items.size():
		return

	selected_index = index
	selected_item = category_items[index]

	description_visible = true

	_update_selection()
	_update_preview()


func _confirm_selection() -> void:
	if selected_item == &"":
		return

	description_visible = true

	_update_preview()


func _refresh_interface() -> void:
	_stop_arrow_animation()

	for child in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()

	item_buttons.clear()
	item_arrows.clear()

	var category_items := _get_category_items()

	empty_label.visible = category_items.is_empty()

	if current_category == "items":
		category_title.text = "ITENS"
	else:
		category_title.text = "CHAVES"

	_update_category_indicator()

	if category_items.is_empty():
		selected_item = &""
		selected_index = 0
		description_visible = false
		_update_preview()
		return

	if category_items.has(selected_item):
		selected_index = category_items.find(selected_item)
	else:
		selected_index = clampi(
			selected_index,
			0,
			category_items.size() - 1
		)

		selected_item = category_items[selected_index]

	for index in range(category_items.size()):
		var item_id := category_items[index]
		var item: Dictionary = items[item_id]

		_create_item_row(item, index)

	_update_selection()
	_update_preview()


func _create_item_row(
	item: Dictionary,
	index: int
) -> void:

	var button := Button.new()

	button.custom_minimum_size = Vector2(0, 48)

	button.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	button.focus_mode = Control.FOCUS_NONE

	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	_style_button(button)

	item_list.add_child(button)

	var row := HBoxContainer.new()

	button.add_child(row)

	row.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	row.add_theme_constant_override(
		"separation", 18
	)

	var arrow := _create_label(
		"▶", 27, GOLD
	)

	arrow.custom_minimum_size = Vector2(35, 0)

	arrow.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	arrow.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)

	row.add_child(arrow)

	var display_text := str(item["name"])

	if int(item["quantity"]) > 1:
		display_text += "  ×" + str(item["quantity"])

	var name_label := _create_label(
		display_text, 32, CREAM
	)

	name_label.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	name_label.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)

	row.add_child(name_label)

	button.pressed.connect(
		_select_item.bind(index)
	)

	item_buttons.append(button)
	item_arrows.append(arrow)


func _update_category_indicator() -> void:
	var index := CATEGORIES.find(current_category)

	category_indicator.position = Vector2(
		43, 474 + index * 77
	) * ART_SCALE

	for button_index in range(category_buttons.size()):
		var button := category_buttons[button_index]

		if button_index == index:
			button.add_theme_stylebox_override(
				"normal",
				button.get_theme_stylebox("hover")
			)
		else:
			button.add_theme_stylebox_override(
				"normal",
				StyleBoxEmpty.new()
			)


func _update_selection() -> void:
	_stop_arrow_animation()

	for index in range(item_arrows.size()):
		var arrow := item_arrows[index]

		arrow.modulate.a = 1.0

		if index == selected_index:
			arrow.add_theme_color_override(
				"font_color", Color("#FFD49A")
			)

			if is_inventory_open():
				_animate_arrow(arrow)
		else:
			arrow.add_theme_color_override(
				"font_color", GOLD
			)


func _animate_arrow(arrow: Label) -> void:
	arrow_tween = create_tween()

	arrow_tween.set_loops()
	arrow_tween.set_trans(Tween.TRANS_SINE)
	arrow_tween.set_ease(Tween.EASE_IN_OUT)

	arrow_tween.tween_property(
		arrow, "modulate:a", 0.25, 0.65
	)

	arrow_tween.tween_property(
		arrow, "modulate:a", 1.0, 0.65
	)


func _stop_arrow_animation() -> void:
	if arrow_tween != null:
		arrow_tween.kill()
		arrow_tween = null


func _update_preview() -> void:
	preview.texture = null
	item_name.text = ""
	item_description.text = ""

	if not description_visible:
		return

	if not items.has(selected_item):
		return

	var item: Dictionary = items[selected_item]

	preview.texture = item["texture"]
	item_name.text = str(item["name"])
	item_description.text = str(item["description"])

	if preview.texture == null:
		item_name.position = Vector2(
			1000, 340
		) * ART_SCALE

		item_description.position = Vector2(
			1020, 420
		) * ART_SCALE
	else:
		item_name.position = Vector2(
			1000, 550
		) * ART_SCALE

		item_description.position = Vector2(
			1020, 630
		) * ART_SCALE


func _update_objective() -> void:
	var objective: String = ObjectiveManager.get_objective()

	if objective.is_empty():
		objective_label.text = "Nenhum objetivo atual."
	else:
		objective_label.text = objective


func _on_objective_changed(objective: String) -> void:
	objective_label.text = objective


func _on_objective_cleared() -> void:
	objective_label.text = "Nenhum objetivo atual."


func _on_dialogue_started(
	_dialogue_id: StringName
) -> void:

	close_inventory()


func open_inventory() -> void:
	if DialogueManager.is_active:
		return
	if get_tree().has_group(&"active_room_transition") \
			or get_tree().has_group(&"interaction_viewer_open") \
			or get_tree().has_group(&"narrative_movement_lock"):
		return

	_update_objective()

	inventory_container.show()
	add_to_group(&"inventory_open")

	_refresh_interface()


func close_inventory() -> void:
	remove_from_group(&"inventory_open")
	_stop_arrow_animation()

	inventory_container.hide()


func toggle_inventory() -> void:
	if inventory_container.visible:
		close_inventory()
	else:
		open_inventory()


func is_inventory_open() -> bool:
	return inventory_container.visible
