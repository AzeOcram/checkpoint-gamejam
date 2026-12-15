extends SceneTree

# Headless check: HP reaching 0 through damage ends the run; a friend crisis does not (kept as is, see plan.md). Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script tests/test_game_over.gd

var failures := 0
var game_overs := 0
var hp_changes := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _initialize() -> void:
	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	var recruitment = main.get_node("Systems/RecruitmentSystem")
	var manager = main.get_node("Systems/FriendQTEManager")
	var events = main.get_node("Systems/EventQTESystem")
	var player = root.get_node("Player")

	events.timer.stop()
	player.game_over.connect(func(): game_overs += 1)
	player.hp_changed.connect(func(): hp_changes += 1)

	# Friend crisis: mood reaching 0 costs 1 HP and tells the UI, but never ends the run.
	var data: FriendData = recruitment.available_friends[0]
	data.mood = 1
	data.mood_loss = 1
	data.connection = 50
	var node = recruitment._complete_recruitment(data)
	await process_frame
	node.check_timer.stop()
	player.hp = 1
	hp_changes = 0
	manager._on_qte_finished(QTEData.Result.FAILURE, node)
	check(player.hp == 0, "a friend crisis takes 1 HP, got %d" % player.hp)
	check(hp_changes == 1, "a friend crisis emits hp_changed once, got %d" % hp_changes)
	check(game_overs == 0, "a friend crisis does not end the run")
	await process_frame
	check(current_scene == null or current_scene.scene_file_path != "res://scenes/main/game_over.tscn", "a friend crisis does not open the game over scene")

	# Damage that reaches 0 HP ends the run.
	player.hp = 1
	hp_changes = 0
	player.take_damage(1)
	check(player.hp == 0, "damage takes HP down to 0")
	check(hp_changes == 1, "damage emits hp_changed once, got %d" % hp_changes)
	check(game_overs == 1, "HP reaching 0 emits game_over once, got %d" % game_overs)
	for i in 3:
		await process_frame
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/main/game_over.tscn", "HP reaching 0 opens the game over scene")

	# Damage that leaves HP above 0 does not end the run.
	game_overs = 0
	player.hp = 3
	player.take_damage(1)
	check(player.hp == 2 and game_overs == 0, "non-lethal damage keeps the run going")

	print("test_game_over: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
