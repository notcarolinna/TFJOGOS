
extends Node

signal event_triggered(event_id: StringName)
signal event_completed(event_id: StringName)

var active_event: StringName = &""
var completed_events: Array[StringName] = []


func _ready() -> void:
	print("[StoryEventManager] Initialized successfully.")
	GameState.state_reset.connect(reset_events)


func trigger_event(
	event_id: StringName,
	once: bool = true
) -> bool:
	if event_id == &"":
		return false

	if is_event_active():
		return false

	if DialogueManager.is_active:
		return false

	if once and has_completed_event(event_id):
		return false

	active_event = event_id

	print("[StoryEventManager] Triggered: ", event_id)
	event_triggered.emit(event_id)

	return true


func complete_event(event_id: StringName) -> void:
	if active_event != event_id or event_id == &"":
		return

	if not completed_events.has(event_id):
		completed_events.append(event_id)

	active_event = &""

	print("[StoryEventManager] Completed: ", event_id)
	event_completed.emit(event_id)


func cancel_event(event_id: StringName) -> void:
	if active_event == event_id:
		active_event = &""


func has_completed_event(event_id: StringName) -> bool:
	return completed_events.has(event_id)


func is_event_active() -> bool:
	return active_event != &""


func reset_events() -> void:
	active_event = &""
	completed_events.clear()
