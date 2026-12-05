@tool
extends Resource
class_name InteractionPage

@export var image: Texture2D
@export_multiline var text: String = ""
## Optional zero-argument method on the player; it must return true to show this page.
@export var condition_method: StringName = &""
