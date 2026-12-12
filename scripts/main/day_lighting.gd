extends Node
class_name DayLighting


# Player.play_time is measured in in-game minutes.
const MINUTES_PER_DAY: float = 1.5
const AFTERNOON_START: float = 0.42
const EVENING_START: float = 0.78
const TRANSITION_SPEED: float = 2.5

# Ambient colors tint the map; the directional light adds sunlight and
# provides the light source that future CanvasTexture normal maps will use.
const MORNING_AMBIENT := Color(0.88, 0.86, 0.78)
const AFTERNOON_AMBIENT := Color(1.0, 0.98, 0.92)
const EVENING_AMBIENT := Color(0.62, 0.66, 0.82)

const MORNING_LIGHT := Color(1.0, 0.82, 0.58)
const AFTERNOON_LIGHT := Color(1.0, 0.96, 0.82)
const EVENING_LIGHT := Color(1.0, 0.48, 0.28)

const MORNING_ENERGY: float = 0.45
const AFTERNOON_ENERGY: float = 0.65
const EVENING_ENERGY: float = 0.30

var ambient: CanvasModulate
var sunlight: DirectionalLight2D


func _ready() -> void:
	ambient = CanvasModulate.new()
	ambient.name = "MapAmbient"
	ambient.color = MORNING_AMBIENT
	add_child(ambient)

	sunlight = DirectionalLight2D.new()
	sunlight.name = "Sunlight"
	sunlight.texture = _create_light_texture()
	sunlight.color = MORNING_LIGHT
	sunlight.energy = MORNING_ENERGY
	sunlight.height = 100.0
	sunlight.rotation = deg_to_rad(-35.0)
	sunlight.shadow_enabled = false
	add_child(sunlight)


func _process(delta: float) -> void:
	var day_progress: float = fposmod(Player.play_time, MINUTES_PER_DAY) / MINUTES_PER_DAY
	var blend: float = 1.0 - exp(-TRANSITION_SPEED * delta)

	ambient.color = ambient.color.lerp(_get_ambient_color(day_progress), blend)
	sunlight.color = sunlight.color.lerp(_get_sunlight_color(day_progress), blend)
	sunlight.energy = lerpf(sunlight.energy, _get_sunlight_energy(day_progress), blend)


func _get_ambient_color(progress: float) -> Color:
	if progress < AFTERNOON_START:
		return MORNING_AMBIENT.lerp(
			AFTERNOON_AMBIENT,
			_get_phase_blend(0.0, AFTERNOON_START, progress)
		)

	if progress < EVENING_START:
		return AFTERNOON_AMBIENT.lerp(
			EVENING_AMBIENT,
			_get_phase_blend(AFTERNOON_START, EVENING_START, progress)
		)

	return EVENING_AMBIENT.lerp(
		MORNING_AMBIENT,
		_get_phase_blend(EVENING_START, 1.0, progress)
	)


func _get_sunlight_color(progress: float) -> Color:
	if progress < AFTERNOON_START:
		return MORNING_LIGHT.lerp(
			AFTERNOON_LIGHT,
			_get_phase_blend(0.0, AFTERNOON_START, progress)
		)

	if progress < EVENING_START:
		return AFTERNOON_LIGHT.lerp(
			EVENING_LIGHT,
			_get_phase_blend(AFTERNOON_START, EVENING_START, progress)
		)

	return EVENING_LIGHT.lerp(
		MORNING_LIGHT,
		_get_phase_blend(EVENING_START, 1.0, progress)
	)


func _get_sunlight_energy(progress: float) -> float:
	if progress < AFTERNOON_START:
		return lerpf(
			MORNING_ENERGY,
			AFTERNOON_ENERGY,
			_get_phase_blend(0.0, AFTERNOON_START, progress)
		)

	if progress < EVENING_START:
		return lerpf(
			AFTERNOON_ENERGY,
			EVENING_ENERGY,
			_get_phase_blend(AFTERNOON_START, EVENING_START, progress)
		)

	return lerpf(
		EVENING_ENERGY,
		MORNING_ENERGY,
		_get_phase_blend(EVENING_START, 1.0, progress)
	)


func _get_phase_blend(start: float, finish: float, value: float) -> float:
	var progress := clampf((value - start) / (finish - start), 0.0, 1.0)
	return progress * progress * (3.0 - 2.0 * progress)


func _create_light_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])

	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 1
	texture.height = 1
	return texture
