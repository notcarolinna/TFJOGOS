@tool
extends Node2D

@export var contact_radius := Vector2(39.0, 13.0)


func _process(_delta: float) -> void:
	# Tool scripts can keep processing while the editor reloads an instanced scene.
	var contact := get_node_or_null(^"Contato") as Sprite2D
	if contact == null:
		return

	var sprite := get_node_or_null(^"../AnimatedSprite2D") as AnimatedSprite2D
	contact.visible = sprite != null and contact.texture != null
	if contact.visible:
		contact.position = to_local(sprite.global_position)
		contact.scale = contact_radius * 2.0 / contact.texture.get_size()
