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
	var lighting: Array = _get_lighting(day_progress)
	var blend: float = 1.0 - exp(-TRANSITION_SPEED * delta)

	ambient.color = ambient.color.lerp(lighting[0], blend)
	sunlight.color = sunlight.color.lerp(lighting[1], blend)
	sunlight.energy = lerpf(sunlight.energy, lighting[2], blend)


func _get_lighting(progress: float) -> Array:
	if progress < AFTERNOON_START:
		var blend := _smooth_progress(0.0, AFTERNOON_START, progress)
		return [
			MORNING_AMBIENT.lerp(AFTERNOON_AMBIENT, blend),
			MORNING_LIGHT.lerp(AFTERNOON_LIGHT, blend),
			lerpf(MORNING_ENERGY, AFTERNOON_ENERGY, blend)
		]

	if progress < EVENING_START:
		var blend := _smooth_progress(AFTERNOON_START, EVENING_START, progress)
		return [
			AFTERNOON_AMBIENT.lerp(EVENING_AMBIENT, blend),
			AFTERNOON_LIGHT.lerp(EVENING_LIGHT, blend),
			lerpf(AFTERNOON_ENERGY, EVENING_ENERGY, blend)
		]

	# Ease back toward morning near the end of the day so the next day
	# starts without an abrupt lighting change.
	var blend := _smooth_progress(EVENING_START, 1.0, progress)
	return [
		EVENING_AMBIENT.lerp(MORNING_AMBIENT, blend),
		EVENING_LIGHT.lerp(MORNING_LIGHT, blend),
		lerpf(EVENING_ENERGY, MORNING_ENERGY, blend)
	]


func _smooth_progress(start: float, finish: float, value: float) -> float:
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
