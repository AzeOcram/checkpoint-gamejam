extends SceneTree

# Headless check: Energy and Luck changes go through their owners and keep the UI and signals in sync. Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script tests/test_resource_ownership.gd

var failures := 0
var energy_changes := 0
var luck_changes := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _initialize() -> void:
	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	main.get_node("Systems/DaySystem").set_process(false)
	await process_frame

	var energy = main.get_node("Systems/EnergySystem")
	var events = main.get_node("Systems/EventQTESystem")
	var stats = main.get_node("Systems/StatsSystem")
	var manager = main.get_node("Systems/FriendQTEManager")
	var player = root.get_node("Player")

	events.timer.stop()
	energy.energy_changed.connect(func(): energy_changes += 1)
	player.luck_changed.connect(func(): luck_changes += 1)

	# Adding Energy refreshes the label and announces the change.
	player.energy = 0
	energy.add(7)
	check(player.energy == 7, "add() stores Energy in Player")
	check(energy.energy_label.text == "Energy: 7", "add() refreshes the Energy label, got '%s'" % energy.energy_label.text)
	check(energy_changes == 1, "add() emits energy_changed once, got %d" % energy_changes)

	# An event QTE win pays lerp(20, 50, progress) through the Energy system.
	player.energy = 0
	player.progress_score = 0.5
	energy_changes = 0
	events.event_qte_pending = true
	events.on_qte_finish(QTEData.Result.SUCCESS)
	events.timer.stop()
	check(player.energy == 35, "event win at 0.5 progress pays 35 Energy, got %d" % player.energy)
	check(energy.energy_label.text == "Energy: 35", "event reward refreshes the Energy label, got '%s'" % energy.energy_label.text)
	check(energy_changes == 1, "event reward emits energy_changed once, got %d" % energy_changes)

	# A shop Luck upgrade announces Luck once.
	player.luck = 0.0
	luck_changes = 0
	energy.add(1000)
	check(stats.upgrade("luck"), "luck upgrade succeeds")
	check(is_equal_approx(player.luck, 0.025), "luck upgrade adds 2.5%")
	check(luck_changes == 1, "luck upgrade emits luck_changed once, got %d" % luck_changes)

	# A friend's Luck reward is claimed once, announces Luck once, and stops at the cap.
	var friend = load("res://resources/friends/friend_data.gd").new()
	friend.connection = 100
	friend.luck = 0.8
	player.luck = 0.5
	luck_changes = 0
	FriendQTEManager.check_luck_reward(friend)
	check(is_equal_approx(player.luck, player.MAX_LUCK), "friend Luck reward stops at MAX_LUCK, got %s" % player.luck)
	check(friend.luck_bonus_claimed, "friend Luck reward is marked claimed")
	check(luck_changes == 1, "friend Luck reward emits luck_changed once, got %d" % luck_changes)
	FriendQTEManager.check_luck_reward(friend)
	check(luck_changes == 1, "friend Luck reward is not claimed twice")

	print("test_resource_ownership: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
