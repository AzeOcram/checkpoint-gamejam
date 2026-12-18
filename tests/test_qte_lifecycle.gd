extends SceneTree

# Headless check: the Slice QTE reports its result after its feedback delay, once. Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script tests/test_qte_lifecycle.gd

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


# Starts a fresh Slice QTE, lets `setup` push it toward a result, then checks the result and feedback.
func run_case(name: String, expected: QTEData.Result, feedback: String, setup: Callable, timer_text := "") -> void:
	var qte = load("res://scenes/qte/slice_qte.tscn").instantiate()
	qte.difficulty = QTEData.Difficulty.HARD
	root.add_child(qte)
	qte.start(QTEData.new())

	var results: Array = []
	qte.finished.connect(func(result): results.append(result))

	setup.call(qte)
	await process_frame
	await process_frame

	check(qte.is_finished, "%s: the QTE is finished right away" % name)
	check(qte.feedback_label.text == feedback, "%s: feedback says '%s', got '%s'" % [name, feedback, qte.feedback_label.text])
	check(results.is_empty(), "%s: the result waits for the feedback delay" % name)
	if timer_text != "":
		check(qte.timer_label.text == timer_text, "%s: the timer shows '%s', got '%s'" % [name, timer_text, qte.timer_label.text])

	# A second finish is ignored.
	qte._finish(QTEData.Result.SUCCESS if expected == QTEData.Result.FAILURE else QTEData.Result.FAILURE)

	await qte.finished
	check(results == [expected], "%s: reports %s once, got %s" % [name, expected, results])


func _initialize() -> void:
	# Safety net so a missing signal fails the run instead of hanging it.
	create_timer(30.0).timeout.connect(func():
		printerr("FAIL: lifecycle test timed out")
		quit(1))

	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.get_node("Systems/EventQTESystem").timer.stop()

	await run_case("timeout", QTEData.Result.FAILURE, "FAILURE!",
		func(qte): qte.time_remaining = 0.0, "0.0")

	await run_case("good cut", QTEData.Result.SUCCESS, "SUCCESS!",
		func(qte):
			qte.is_cutting = true
			qte.cut_elapsed = 1.5
			qte._complete_cut())

	await run_case("cut too fast", QTEData.Result.FAILURE, "FAILURE!",
		func(qte):
			qte.is_cutting = true
			qte.cut_elapsed = 0.1
			qte._complete_cut())

	# The per-frame check: a cut that drags on past the maximum fails on the next frame.
	await run_case("cut too slow", QTEData.Result.FAILURE, "FAILURE!",
		func(qte):
			qte.is_cutting = true
			qte.cut_elapsed = 99.0)

	print("test_qte_lifecycle: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
