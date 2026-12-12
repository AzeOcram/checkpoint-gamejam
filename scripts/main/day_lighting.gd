extends Node
class_name DayLighting


# Player.play_time is measured in in-game minutes.
const MINUTES_PER_DAY: float = 1.5
const MORNING_START: float = 0.2
const NOON_START: float = 0.4
const AFTERNOON_START: float = 0.6
const HAPON_START: float = 0.8
const TRANSITION_SPEED: float = 2.5

# Ambient colors tint only the map canvas.
const EARLY_MORNING_AMBIENT := Color(0.72, 0.76, 0.88)
const MORNING_AMBIENT := Color(0.88, 0.86, 0.78)
const NOON_AMBIENT := Color(1.0, 1.0, 0.96)
const AFTERNOON_AMBIENT := Color(1.0, 0.94, 0.82)
const HAPON_AMBIENT := Color(1.0, 0.88, 0.72)

# Window light, aligned to the three windows on the map.
const WINDOW_X: Array[float] = [48.0, 160.0, 272.0]
const BEAM_TOP: float = 44.0
const BEAM_BOTTOM: float = 140.0

# Phase order: early morning, morning, noon, afternoon, hapon, back to early.
const LIGHT_STRENGTH: Array[float] = [0.10, 0.18, 0.34, 0.48, 0.30, 0.10]
const SHADOW_LENGTH: Array[float] = [0.75, 0.60, 0.35, 0.50, 0.80, 0.75]
const LIGHT_COLORS: Array[Color] = [
	Color(0.75, 0.82, 1.0), Color(1.0, 0.93, 0.75), Color(1.0, 0.98, 0.88),
	Color(1.0, 0.88, 0.58), Color(1.0, 0.65, 0.35), Color(0.75, 0.82, 1.0),
]

const BEAM_SHADER := """
shader_type canvas_item;
render_mode blend_add;

uniform vec4 light_color : source_color;
uniform float strength;

void fragment() {
	float side = smoothstep(0.0, 0.3, UV.x) * smoothstep(0.0, 0.3, 1.0 - UV.x);
	float fade = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.35, 1.0, UV.y));
	float streaks = 0.82 + 0.18 * sin(UV.x * 22.0);
	COLOR = vec4(light_color.rgb, side * fade * streaks * strength);
}
"""

static var shadow_alpha: float = 0.0
static var shadow_length: float = 0.6

var beam_material: ShaderMaterial
var light_strength: float = LIGHT_STRENGTH[0]
var light_color: Color = LIGHT_COLORS[0]
var ambient: CanvasModulate
var current_day: int


func _ready() -> void:
	ambient = CanvasModulate.new()
	ambient.name = "MapAmbient"
	ambient.color = EARLY_MORNING_AMBIENT
	current_day = floori(Player.play_time / MINUTES_PER_DAY)
	add_child(ambient)
	_create_beams()


func _process(delta: float) -> void:
	var day: int = floori(Player.play_time / MINUTES_PER_DAY)
	if day != current_day:
		current_day = day
		ambient.color = EARLY_MORNING_AMBIENT
		light_strength = LIGHT_STRENGTH[0]
		light_color = LIGHT_COLORS[0]

	var day_progress: float = fposmod(Player.play_time, MINUTES_PER_DAY) / MINUTES_PER_DAY
	var blend: float = 1.0 - exp(-TRANSITION_SPEED * delta)

	ambient.color = ambient.color.lerp(_get_ambient_color(day_progress), blend)
	_update_window_light(day_progress, blend)


static func get_lean(x: float) -> float:
	var nearest: float = WINDOW_X[0]

	for window_x in WINDOW_X:
		if absf(x - window_x) < absf(x - nearest):
			nearest = window_x

	return clampf((x - nearest) / 80.0, -0.5, 0.5)


func _create_beams() -> void:
	var shader := Shader.new()
	shader.code = BEAM_SHADER
	beam_material = ShaderMaterial.new()
	beam_material.shader = shader

	# A 1x1 texture gives the polygons 0..1 UVs.
	var image := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var white := ImageTexture.create_from_image(image)

	for window_x in WINDOW_X:
		var beam := Polygon2D.new()
		beam.material = beam_material
		beam.texture = white
		beam.polygon = PackedVector2Array([
			Vector2(window_x - 16, BEAM_TOP), Vector2(window_x + 16, BEAM_TOP),
			Vector2(window_x + 34, BEAM_BOTTOM), Vector2(window_x - 34, BEAM_BOTTOM),
		])
		beam.uv = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		add_child(beam)


func _update_window_light(progress: float, blend: float) -> void:
	# The five phases are evenly spaced, 0.2 of a day each.
	var phase := mini(int(progress / MORNING_START), 4)
	var weight := _get_phase_blend(phase * MORNING_START, (phase + 1) * MORNING_START, progress)

	light_strength = lerpf(light_strength, lerpf(LIGHT_STRENGTH[phase], LIGHT_STRENGTH[phase + 1], weight), blend)
	light_color = light_color.lerp(LIGHT_COLORS[phase].lerp(LIGHT_COLORS[phase + 1], weight), blend)
	shadow_length = lerpf(SHADOW_LENGTH[phase], SHADOW_LENGTH[phase + 1], weight)
	shadow_alpha = 0.2 + light_strength * 0.65

	beam_material.set_shader_parameter(&"light_color", light_color)
	beam_material.set_shader_parameter(&"strength", light_strength)


func _get_ambient_color(progress: float) -> Color:
	if progress < MORNING_START:
		return EARLY_MORNING_AMBIENT.lerp(
			MORNING_AMBIENT,
			_get_phase_blend(0.0, MORNING_START, progress)
		)

	if progress < NOON_START:
		return MORNING_AMBIENT.lerp(
			NOON_AMBIENT,
			_get_phase_blend(MORNING_START, NOON_START, progress)
		)

	if progress < AFTERNOON_START:
		return NOON_AMBIENT.lerp(
			AFTERNOON_AMBIENT,
			_get_phase_blend(NOON_START, AFTERNOON_START, progress)
		)

	if progress < HAPON_START:
		return AFTERNOON_AMBIENT.lerp(
			HAPON_AMBIENT,
			_get_phase_blend(AFTERNOON_START, HAPON_START, progress)
		)

	return HAPON_AMBIENT.lerp(
		EARLY_MORNING_AMBIENT,
		_get_phase_blend(HAPON_START, 1.0, progress)
	)


func _get_phase_blend(start: float, finish: float, value: float) -> float:
	var progress := clampf((value - start) / (finish - start), 0.0, 1.0)
	return progress * progress * (3.0 - 2.0 * progress)
