extends PointLight2D

const BRIGHTNESS_TRANSITION := Vector2(0.7, 1.65)
const SWAY_TRANSITION := Vector2(0.38, 0.95)
const MAX_BRIGHTNESS_PAUSE := 0.26
const MAX_SWAY_PAUSE := 0.12
const FULL_SANITY_ENERGY_MULTIPLIER := 0.6
const FULL_SANITY_COLOR := Color(1.0, 0.92, 0.79)


class FlamePulse:
	var start := 0.0
	var target := 0.0
	var elapsed := 0.0
	var duration := 0.0
	var pause := 0.0

	func sample(delta: float, rng: RandomNumberGenerator, timing: Vector2, max_pause: float) -> float:
		if elapsed >= duration + pause:
			start = target
			target = rng.randf_range(-1.0, 1.0)
			elapsed = 0.0
			duration = rng.randf_range(timing.x, timing.y)
			pause = rng.randf_range(0.0, max_pause)
		elapsed += delta
		return lerpf(start, target, smoothstep(0.0, 1.0, elapsed / duration))


@export var low_sanity_color := Color(1.0, 0.82, 0.52)
@export var base_energy: float = 1.9
@export var flicker_amount: float = 0.22
@export var sway_pixels := Vector2.ZERO

@export_range(0.0, 2.0, 0.05) var sanity_response_time: float = 0.25

@onready var base_offset := offset

var rng := RandomNumberGenerator.new()
var brightness_pulse := FlamePulse.new()
var horizontal_pulse := FlamePulse.new()
var vertical_pulse := FlamePulse.new()


func _ready() -> void:
	rng.seed = randi()
	sync_to_sanity()


func sync_to_sanity() -> void:
	var sanity := GameState.oliver_sanity
	texture_scale = _get_sanity_texture_scale(sanity)
	color = _get_sanity_color(sanity)
	energy = base_energy * _get_sanity_energy_multiplier(sanity)


func _process(delta: float) -> void:
	var brightness := brightness_pulse.sample(delta, rng, BRIGHTNESS_TRANSITION, MAX_BRIGHTNESS_PAUSE)
	var sanity := GameState.oliver_sanity
	var target_scale := _get_sanity_texture_scale(sanity)
	var blend := 1.0 - exp(-delta / maxf(sanity_response_time, 0.001))
	texture_scale = lerpf(texture_scale, target_scale, blend)
	if absf(texture_scale - target_scale) < 0.001:
		texture_scale = target_scale
	color = color.lerp(_get_sanity_color(sanity), blend)
	var light_energy := maxf(0.0, base_energy + brightness * flicker_amount)
	energy = light_energy * _get_sanity_energy_multiplier(sanity)

	var horizontal := horizontal_pulse.sample(delta, rng, SWAY_TRANSITION, MAX_SWAY_PAUSE)
	var vertical := vertical_pulse.sample(delta, rng, SWAY_TRANSITION, MAX_SWAY_PAUSE)
	offset = base_offset + sway_pixels * Vector2(horizontal, vertical)


func _get_sanity_texture_scale(sanity: float) -> float:
	if sanity <= 50.0:
		return lerpf(1.4, 3.4, sanity / 50.0)
	return lerpf(3.4, 10.0, (sanity - 50.0) / 50.0)


func _get_sanity_color(sanity: float) -> Color:
	return FULL_SANITY_COLOR.lerp(low_sanity_color, 1.0 - sanity / 100.0)


func _get_sanity_energy_multiplier(sanity: float) -> float:
	return lerpf(1.0, FULL_SANITY_ENERGY_MULTIPLIER, smoothstep(50.0, 100.0, sanity))
