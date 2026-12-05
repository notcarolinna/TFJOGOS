@tool
extends Marker2D
class_name RoomArrivalMarker

@export var marker_id: StringName = &"arrival"
@export var arrival_from_room_id: StringName = &""

func _ready() -> void:
	add_to_group("room_arrival_markers")
