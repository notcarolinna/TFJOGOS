@tool
extends Node2D
## Keeps room geometry guides visible in the editor and hidden in play.

func _enter_tree() -> void:
	visible = Engine.is_editor_hint()
