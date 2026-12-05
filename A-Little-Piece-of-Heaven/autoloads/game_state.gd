extends Node


# ==================================================
# SIGNALS
# ==================================================

signal stage_changed(previous: int, current: int)
signal flag_changed(flag: StringName, value: bool)
signal trust_changed(previous: int, current: int)
signal trust_choice_applied(event_id: StringName, amount: int)
signal state_reset
signal state_loaded


# ==================================================
# PROLOGUE STAGES
# ==================================================

enum PrologueStage {
	WAITING,
	PHONE_CALL,
	DRINK,
	KEY,
	WISH,
	BLACKOUT,
	NOISES,
	ESCAPE,
	SUITE,
	REUNION,
	COMPLETED
}

var prologue_stage: PrologueStage = PrologueStage.WAITING

const INITIAL_OLIVER_SANITY: float = 100.0

# Every room reads the same sanity value, including during scene initialization.
var oliver_sanity: float = INITIAL_OLIVER_SANITY:
	set(value):
		oliver_sanity = clampf(value, 0.0, INITIAL_OLIVER_SANITY)


# ==================================================
# DEBUG CONFIGURATION
# ==================================================

const DEBUG_SKIP_PROLOGUE: bool = false


# ==================================================
# TRUST SYSTEM
# ==================================================

const INITIAL_TRUST: int = 0

var anna_trust: int = INITIAL_TRUST

var applied_trust_choices: Dictionary = {}


# ==================================================
# NARRATIVE FLAGS
# ==================================================

var phone_call_received: bool = false
var drink_cabinet_inspected: bool = false
var basement_key_collected: bool = false
var basement_unlocked: bool = false
var drink_consumed: bool = false
var wish_made: bool = false
var blackout_completed: bool = false
var atelier_sounds_triggered: bool = false
var basement_light_broken: bool = false
var second_floor_unlocked: bool = false
var vase_event_triggered: bool = false
var anna_found: bool = false
var anna_bath_completed: bool = false
var chess_memory_unlocked: bool = false
var wine_preferences_known: bool = false

const ANNA_SAFE_DISCOVERED: StringName = &"anna_safe_discovered"
const ANNA_SAFE_OPENED: StringName = &"anna_safe_opened"
const ANNA_ATELIER_KEY_COLLECTED: StringName = &"anna_atelier_key_collected"

var anna_safe_discovered: bool = false
var anna_safe_opened: bool = false
var anna_atelier_key_collected: bool = false


# ==================================================
# CHAPTER II - MEMORY DISCOVERY
# ==================================================

var couple_bed_unlocked: bool = false
var pumpkin_tortei_unlocked: bool = false
var amsterdam_photo_unlocked: bool = false
var amsterdam_painting_unlocked: bool = false
var freezer_heart_unlocked: bool = false
var hydrangea_painting_unlocked: bool = false
var window_bench_unlocked: bool = false
var sofa_memory_unlocked: bool = false
var armchair_memory_unlocked: bool = false


# ==================================================
# CHAPTER II - MEMORY CONVERSATIONS
# ==================================================

var couple_bed_discussed: bool = false
var pumpkin_tortei_discussed: bool = false
var amsterdam_photo_discussed: bool = false
var amsterdam_painting_discussed: bool = false
var hydrangea_painting_discussed: bool = false
var window_bench_discussed: bool = false
var sofa_memory_discussed: bool = false
var armchair_memory_discussed: bool = false


# ==================================================
# STATE CONFIGURATION
# ==================================================

const STATE_VERSION: int = 4

# Both the original demo and the parallel Chapter II build can be imported.
const OPTIONAL_SAVED_FLAGS = [
	ANNA_SAFE_DISCOVERED,
	ANNA_SAFE_OPENED,
	ANNA_ATELIER_KEY_COLLECTED,
	&"amsterdam_photo_unlocked",
	&"amsterdam_photo_discussed",
	&"amsterdam_painting_unlocked",
	&"amsterdam_painting_discussed",
	&"freezer_heart_unlocked",
]

const VALID_FLAGS = [
	&"phone_call_received",
	&"drink_cabinet_inspected",
	&"basement_key_collected",
	&"basement_unlocked",
	&"drink_consumed",
	&"wish_made",
	&"blackout_completed",
	&"atelier_sounds_triggered",
	&"basement_light_broken",
	&"second_floor_unlocked",
	&"vase_event_triggered",
	&"anna_found",
	&"anna_bath_completed",
	&"chess_memory_unlocked",
	&"wine_preferences_known",
	ANNA_SAFE_DISCOVERED,
	ANNA_SAFE_OPENED,
	ANNA_ATELIER_KEY_COLLECTED,

	# Chapter II - Memory discovery
	&"couple_bed_unlocked",
	&"pumpkin_tortei_unlocked",
	&"amsterdam_photo_unlocked",
	&"amsterdam_painting_unlocked",
	&"freezer_heart_unlocked",
	&"hydrangea_painting_unlocked",
	&"window_bench_unlocked",
	&"sofa_memory_unlocked",
	&"armchair_memory_unlocked",

	# Chapter II - Memory conversations
	&"couple_bed_discussed",
	&"pumpkin_tortei_discussed",
	&"amsterdam_photo_discussed",
	&"amsterdam_painting_discussed",
	&"hydrangea_painting_discussed",
	&"window_bench_discussed",
	&"sofa_memory_discussed",
	&"armchair_memory_discussed"
]


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	if OS.is_debug_build() and DEBUG_SKIP_PROLOGUE:
		prologue_stage = PrologueStage.COMPLETED
		anna_found = true
		second_floor_unlocked = true
		applied_trust_choices["reunion_privacy"] = 0

		print("[GameState] DEBUG: Prologue skipped.")

	print("[GameState] Initialized successfully.")

	print(
		"[GameState] Current stage: ",
		PrologueStage.keys()[prologue_stage]
	)

	print("[GameState] Anna trust: ", anna_trust)
	print("[GameState] Registered flags: ", VALID_FLAGS.size())


# ==================================================
# STAGE MANAGEMENT
# ==================================================

func get_stage() -> PrologueStage:
	return prologue_stage


func advance_stage(next_stage: PrologueStage) -> bool:
	if next_stage != prologue_stage + 1:
		push_warning("[GameState] Invalid stage transition.")
		return false

	var previous_stage := prologue_stage

	prologue_stage = next_stage

	stage_changed.emit(previous_stage, prologue_stage)

	print(
		"[GameState] Stage changed: ",
		PrologueStage.keys()[previous_stage],
		" -> ",
		PrologueStage.keys()[prologue_stage]
	)

	return true


func is_prologue_completed() -> bool:
	return prologue_stage == PrologueStage.COMPLETED


# ==================================================
# TRUST MANAGEMENT
# ==================================================

func get_trust() -> int:
	return anna_trust


func has_trust_choice(event_id: StringName) -> bool:
	return applied_trust_choices.has(String(event_id))


func apply_trust_choice(
	event_id: StringName,
	amount: int
) -> bool:

	if event_id == &"":
		push_warning("[Trust] Invalid event ID.")
		return false

	if has_trust_choice(event_id):
		push_warning(
			"[Trust] Choice already applied: " + String(event_id)
		)
		return false

	var previous_trust := anna_trust

	applied_trust_choices[String(event_id)] = amount

	anna_trust += amount

	if previous_trust != anna_trust:
		trust_changed.emit(previous_trust, anna_trust)

	trust_choice_applied.emit(event_id, amount)

	print(
		"[Trust] Choice: ",
		event_id,
		" | Change: ",
		amount,
		" | Total: ",
		anna_trust
	)

	return true


# ==================================================
# FLAG MANAGEMENT
# ==================================================

func has_flag(flag: StringName) -> bool:
	if not VALID_FLAGS.has(flag):
		push_warning("[GameState] Unknown flag: " + str(flag))
		return false

	return get(flag) == true


func set_flag(
	flag: StringName,
	value: bool = true
) -> bool:

	if not VALID_FLAGS.has(flag):
		push_warning("[GameState] Unknown flag: " + str(flag))
		return false

	if has_flag(flag) == value:
		return false

	set(flag, value)

	flag_changed.emit(flag, value)

	print("[GameState] Flag changed: ", flag, " = ", value)

	return true


func trigger_once(flag: StringName) -> bool:
	return set_flag(flag, true)


# ==================================================
# ROOM ACCESS MANAGEMENT
# ==================================================

func can_access_room(room_id: StringName) -> bool:
	match room_id:

		# Always accessible
		&"garden", &"living_room", &"dining_room", \
		&"kitchen", &"main_staircase":
			return true

		# Basement
		&"flooded_stairwell", &"game_room":
			return is_prologue_completed() or (basement_unlocked and not second_floor_unlocked)

		# Second floor
		&"upper_hall", &"master_bedroom", &"closet":
			return second_floor_unlocked

		# Bathroom
		&"ensuite_bathroom":
			if not second_floor_unlocked:
				return false

			if has_trust_choice(&"reunion_privacy"):
				return anna_bath_completed

			return true

		# Optional rooms open once the prologue is finished.
		&"guest_bedroom", &"storage":
			return second_floor_unlocked and is_prologue_completed()

		&"atelier", &"ritual_room":
			return is_prologue_completed() and has_flag(ANNA_ATELIER_KEY_COLLECTED)

		&"garage_workshop", &"gym", &"ritual_corridor", \
		&"hidden_archive", &"grand_ritual_chamber":
			return is_prologue_completed()

		_:
			push_warning(
				"[GameState] Unknown room: " + str(room_id)
			)
			return false


# ==================================================
# STATE RESET
# ==================================================

func reset_state() -> void:
	var previous_trust := anna_trust

	oliver_sanity = INITIAL_OLIVER_SANITY
	prologue_stage = PrologueStage.WAITING

	for flag in VALID_FLAGS:
		set(flag, false)

	anna_trust = INITIAL_TRUST

	applied_trust_choices.clear()

	if previous_trust != anna_trust:
		trust_changed.emit(previous_trust, anna_trust)

	state_reset.emit()

	print("[GameState] State reset successfully.")
	print("[GameState] Anna trust reset: ", anna_trust)


# ==================================================
# STATE EXPORT
# ==================================================

func export_state() -> Dictionary:
	var flags: Dictionary = {}

	for flag in VALID_FLAGS:
		flags[str(flag)] = has_flag(flag)

	return {
		"version": STATE_VERSION,
		"prologue_stage": int(prologue_stage),
		"flags": flags,
		"anna_trust": anna_trust,
		"applied_trust_choices": applied_trust_choices.duplicate(true)
	}


# ==================================================
# STATE IMPORT
# ==================================================

func import_state(data: Dictionary) -> bool:
	if data.get("version", -1) not in [3, STATE_VERSION]:
		push_warning("[GameState] Incompatible state version.")
		return false

	var saved_stage = data.get("prologue_stage", -1)

	if not (saved_stage is int or saved_stage is float):
		return false

	if saved_stage != int(saved_stage):
		return false

	if not PrologueStage.values().has(int(saved_stage)):
		push_warning("[GameState] Invalid saved stage.")
		return false

	var saved_flags = data.get("flags", {})

	if not saved_flags is Dictionary:
		push_warning("[GameState] Invalid saved flags.")
		return false

	# Validate flags before restoring state.
	for flag in VALID_FLAGS:
		if not saved_flags.has(str(flag)):
			if OPTIONAL_SAVED_FLAGS.has(flag):
				continue
			push_warning("[GameState] Missing saved flag.")
			return false

		if not saved_flags[str(flag)] is bool:
			push_warning("[GameState] Invalid flag value.")
			return false

	# Validate saved trust.
	var saved_trust = data.get("anna_trust")

	if not (saved_trust is int or saved_trust is float):
		push_warning("[GameState] Invalid saved trust.")
		return false

	if saved_trust != int(saved_trust):
		return false

	# Validate saved trust choices.
	var saved_choices = data.get("applied_trust_choices")

	if not saved_choices is Dictionary:
		push_warning("[GameState] Invalid saved trust choices.")
		return false

	var validated_choices: Dictionary = {}
	var calculated_trust: int = INITIAL_TRUST

	for event_id in saved_choices:
		if not event_id is String:
			return false

		if event_id.is_empty():
			return false

		var amount = saved_choices[event_id]

		if not (amount is int or amount is float):
			return false

		if amount != int(amount):
			return false

		validated_choices[event_id] = int(amount)
		calculated_trust += int(amount)

	if calculated_trust != int(saved_trust):
		push_warning("[GameState] Inconsistent saved trust.")
		return false

	# Restore validated state.
	var previous_trust := anna_trust

	prologue_stage = int(saved_stage) as PrologueStage

	for flag in VALID_FLAGS:
		set(flag, saved_flags.get(str(flag), false))

	anna_trust = int(saved_trust)

	applied_trust_choices = validated_choices

	if previous_trust != anna_trust:
		trust_changed.emit(previous_trust, anna_trust)

	state_loaded.emit()

	print("[GameState] State loaded successfully.")
	print("[GameState] Anna trust restored: ", anna_trust)

	return true
