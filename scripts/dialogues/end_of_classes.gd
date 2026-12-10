extends CanvasLayer

signal animation_finished

@onready var digit3: Label = $CenterContainer/Content/Clock/DigitContainer/Digit3
@onready var digit4: Label = $CenterContainer/Content/Clock/DigitContainer/Digit4


func _ready() -> void:
	await get_tree().create_timer(0.6).timeout

	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(digit3, "position:y", -30.0, 0.7)
	tween.tween_property(digit4, "position:y", 0.0, 0.7)

	await tween.finished
	animation_finished.emit()
