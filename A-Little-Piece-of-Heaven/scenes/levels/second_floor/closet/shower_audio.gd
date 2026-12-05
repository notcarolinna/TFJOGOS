
extends AudioStreamPlayer


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.trust_choice_applied.connect(_on_trust_choice_applied)
	GameState.state_reset.connect(_update_shower_audio)
	GameState.state_loaded.connect(_update_shower_audio)

	_update_shower_audio()


# ==================================================
# SHOWER STATE
# ==================================================

func _should_play() -> bool:
	return (
		GameState.has_flag(&"anna_found")
		and GameState.has_trust_choice(&"reunion_privacy")
		and not GameState.has_flag(&"anna_bath_completed")
	)


func _update_shower_audio() -> void:
	if _should_play():
		if not playing:
			play()
			print("[ShowerAudio] Shower started.")

	else:
		if playing:
			stop()
			print("[ShowerAudio] Shower stopped.")


# ==================================================
# STATE SIGNALS
# ==================================================

func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag == &"anna_found" or flag == &"anna_bath_completed":
		_update_shower_audio()


func _on_trust_choice_applied(
	event_id: StringName,
	_amount: int
) -> void:
	if event_id == &"reunion_privacy":
		_update_shower_audio()
