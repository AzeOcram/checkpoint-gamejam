extends CanvasLayer

signal animation_finished

@onready var digit3: Label = $CenterContainer/Content/Clock/DigitContainer/Digit3
@onready var digit4: Label = $CenterContainer/Content/Clock/DigitContainer/Digit4


func _ready() -> void:
	# Keep the original positions configured in the Inspector.
	var digit3_start := digit3.position
	var digit4_start := digit4.position

	# Briefly display 3PM before rolling.
	await get_tree().create_timer(1.5).timeout

	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)

	# Slide 3 upward and out of view.
	tween.tween_property(
		digit3,
		"position",
		digit3_start + Vector2(0, -30),
		2.0
	)

	# Slide 4 upward into the original position of 3.
	tween.tween_property(
		digit4,
		"position",
		digit3_start,
		2.0
	)

	await tween.finished
	await get_tree().create_timer(1.0).timeout

	animation_finished.emit()
