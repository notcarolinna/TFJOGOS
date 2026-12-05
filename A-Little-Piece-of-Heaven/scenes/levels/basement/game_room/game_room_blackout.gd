extends Node

@onready var electric_light: PointLight2D = $"../Luz_Eletrica"


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.state_reset.connect(_sync_light)
	GameState.state_loaded.connect(_sync_light)
	_sync_light()


func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag == &"wish_made":
		_sync_light()


func _sync_light() -> void:
	electric_light.enabled = not GameState.has_flag(&"wish_made") or GameState.is_prologue_completed()
