
extends Node

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	print("\n========== GAME STATE TESTS ==========")

	test_initial_state()
	test_stage_progression()
	test_flags()
	test_room_access()
	test_reset()
	test_export_import()

	GameState.reset_state()

	print("\n========== TEST RESULTS ==========")
	print("Passed: ", passed)
	print("Failed: ", failed)
	print("Total: ", passed + failed)

	if failed == 0:
		print("ALL TESTS PASSED!")
	else:
		push_error("Some GameState tests failed.")


# ==================================================
# TEST HELPER
# ==================================================

func check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("[PASS] ", description)
	else:
		failed += 1
		print("[FAIL] ", description)


# ==================================================
# INITIAL STATE
# ==================================================

func test_initial_state() -> void:
	GameState.reset_state()

	check(
		GameState.get_stage() == GameState.PrologueStage.WAITING,
		"Initial stage is WAITING"
	)

	check(
		not GameState.has_flag(&"phone_call_received"),
		"Phone call flag starts false"
	)

	check(
		not GameState.is_prologue_completed(),
		"Prologue starts incomplete"
	)


# ==================================================
# STAGE PROGRESSION
# ==================================================

func test_stage_progression() -> void:
	GameState.reset_state()

	check(
		GameState.advance_stage(GameState.PrologueStage.PHONE_CALL),
		"Valid stage transition"
	)

	check(
		not GameState.advance_stage(GameState.PrologueStage.WISH),
		"Invalid stage transition rejected"
	)

	check(
		GameState.get_stage() == GameState.PrologueStage.PHONE_CALL,
		"Stage preserved after invalid transition"
	)


# ==================================================
# FLAGS
# ==================================================

func test_flags() -> void:
	GameState.reset_state()

	check(
		GameState.trigger_once(&"phone_call_received"),
		"First event trigger accepted"
	)

	check(
		not GameState.trigger_once(&"phone_call_received"),
		"Duplicate event trigger rejected"
	)

	check(
		GameState.has_flag(&"phone_call_received"),
		"Event flag stored"
	)

	check(
		not GameState.set_flag(&"invalid_flag"),
		"Unknown flag rejected"
	)


# ==================================================
# ROOM ACCESS
# ==================================================

func test_room_access() -> void:
	GameState.reset_state()

	check(
		GameState.can_access_room(&"garden"),
		"Garden initially accessible"
	)

	check(
		not GameState.can_access_room(&"game_room"),
		"Basement initially locked"
	)

	GameState.set_flag(&"basement_key_collected")

	check(
		not GameState.can_access_room(&"game_room"),
		"Key collection does not unlock basement"
	)

	GameState.set_flag(&"basement_unlocked")

	check(
		GameState.can_access_room(&"game_room"),
		"Game room unlocked"
	)

	check(
		not GameState.can_access_room(&"gym"),
		"Gym remains locked"
	)

	GameState.set_flag(&"second_floor_unlocked")

	check(
		not GameState.can_access_room(&"game_room"),
		"Basement locked after escape"
	)

	check(
		GameState.can_access_room(&"upper_hall"),
		"Second floor unlocked"
	)

	check(
		GameState.can_access_room(&"ensuite_bathroom"),
		"Bathroom accessible during reunion"
	)

	check(
		not GameState.can_access_room(&"guest_bedroom"),
		"Guest bedroom locked during prologue"
	)


# ==================================================
# RESET
# ==================================================

func test_reset() -> void:
	GameState.reset_state()

	GameState.advance_stage(GameState.PrologueStage.PHONE_CALL)

	for flag in GameState.VALID_FLAGS:
		GameState.set_flag(flag)

	GameState.reset_state()

	check(
		GameState.get_stage() == GameState.PrologueStage.WAITING,
		"Reset restores initial stage"
	)

	var all_flags_reset := true

	for flag in GameState.VALID_FLAGS:
		if GameState.has_flag(flag):
			all_flags_reset = false

	check(
		all_flags_reset,
		"Reset clears all flags"
	)

	check(
		not GameState.can_access_room(&"game_room"),
		"Reset restores room restrictions"
	)


# ==================================================
# EXPORT AND IMPORT
# ==================================================

func test_export_import() -> void:
	GameState.reset_state()

	GameState.advance_stage(GameState.PrologueStage.PHONE_CALL)
	GameState.set_flag(&"phone_call_received")

	var saved_data := GameState.export_state()

	GameState.reset_state()

	check(
		GameState.import_state(saved_data),
		"Valid state imported"
	)

	check(
		GameState.export_state() == saved_data,
		"Restored state matches exported state"
	)

	var invalid_data := saved_data.duplicate(true)
	invalid_data["prologue_stage"] = 999

	check(
		not GameState.import_state(invalid_data),
		"Invalid state rejected"
	)

	check(
		GameState.export_state() == saved_data,
		"State preserved after invalid import"
	)
