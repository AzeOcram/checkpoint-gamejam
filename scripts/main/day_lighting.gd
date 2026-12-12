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

var ambient: CanvasModulate
var current_day: int


func _ready() -> void:
	ambient = CanvasModulate.new()
	ambient.name = "MapAmbient"
	ambient.color = EARLY_MORNING_AMBIENT
	current_day = floori(Player.play_time / MINUTES_PER_DAY)
	add_child(ambient)


func _process(delta: float) -> void:
	var day: int = floori(Player.play_time / MINUTES_PER_DAY)
	if day != current_day:
		current_day = day
		ambient.color = EARLY_MORNING_AMBIENT

	var day_progress: float = fposmod(Player.play_time, MINUTES_PER_DAY) / MINUTES_PER_DAY
	var blend: float = 1.0 - exp(-TRANSITION_SPEED * delta)

	ambient.color = ambient.color.lerp(_get_ambient_color(day_progress), blend)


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
