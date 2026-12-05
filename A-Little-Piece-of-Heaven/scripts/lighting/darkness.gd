@tool
extends CanvasModulate
## Reusable global darkness overlay. Adjust the color in the Inspector.

@export var darkness_color: Color = Color(0.18, 0.16, 0.18, 1.0):
	set(value):
		darkness_color = value
		color = value

func _ready() -> void:
	color = darkness_color
