extends Control
class_name BaseQTE


signal finished(result: QTEData.Result)


var qte_data: QTEData


# Hard matches the original tuning; set before start().
var difficulty: QTEData.Difficulty = QTEData.Difficulty.HARD

var time_remaining: float = 0.0
var is_finished: bool = false

const SUCCESS_POPUP_TEX: Texture2D = preload("res://assets/art/qte/POP UPS_cropped/Success.PNG")
const FAILED_POPUP_TEX: Texture2D = preload("res://assets/art/qte/POP UPS_cropped/Failed.PNG")

@onready var result_sprite: Sprite2D = get_node_or_null("%ResultSprite")

func _init() -> void:
	# Runs while the tree is paused; z above the friend info panel (z 100).
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200


func _ready() -> void:
	_reset_result_sprite()
	if qte_data != null:
		start(qte_data)


func start(data: QTEData) -> void:
	qte_data = data
	time_remaining = qte_data.duration
	is_finished = false
	_reset_result_sprite()

	set_process(true)


# Value for the current difficulty tier.
func pick(easy, moderate, hard):
	match difficulty:
		QTEData.Difficulty.EASY:
			return easy
		QTEData.Difficulty.MODERATE:
			return moderate
	return hard


func _process(delta: float) -> void:
	if is_finished:
		return

	time_remaining -= delta

	if time_remaining <= 0.0:
		time_remaining = 0.0
		_on_timeout()
		return

	_update_qte(delta)


func _update_qte(_delta: float) -> void:
	pass


func _play_result_sfx(result: QTEData.Result) -> void:
	SFX.play(&"qte_success" if result == QTEData.Result.SUCCESS else &"qte_fail")


func _on_timeout() -> void:
	_finish(QTEData.Result.FAILURE)


func _finish(result: QTEData.Result) -> void:
	if is_finished:
		return

	is_finished = true
	set_process(false)

	finished.emit(result)
	queue_free()
	

func _reset_result_sprite() -> void:
	if result_sprite != null:
		result_sprite.visible = false
		result_sprite.texture = null

func _show_result_sprite(result: QTEData.Result) -> void:
	if result_sprite != null:
		result_sprite.texture = SUCCESS_POPUP_TEX if result == QTEData.Result.SUCCESS else FAILED_POPUP_TEX
		result_sprite.visible = true
