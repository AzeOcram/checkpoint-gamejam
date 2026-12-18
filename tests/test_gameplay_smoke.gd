extends SceneTree

# Headless smoke test of the main loop through the systems' own APIs: tap, upgrade, Social Battery,
# recruit, friend QTE, queued QTE and endings. It clicks no UI. Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script tests/test_gameplay_smoke.gd

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _initialize() -> void:
	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	var energy = main.get_node("Systems/EnergySystem")
	var battery = main.get_node("Systems/SocialBatterySystem")
	var recruitment = main.get_node("Systems/RecruitmentSystem")
	var stats = main.get_node("Systems/StatsSystem")
	var manager = main.get_node("Systems/FriendQTEManager")
	var queue = main.get_node("Systems/QTEQueueManager")
	var events = main.get_node("Systems/EventQTESystem")
	var day = main.get_node("Systems/DaySystem")
	var player = root.get_node("Player")
	events.timer.stop()

	# Tapping adds Energy per tap and shows it.
	player.energy = 0
	for i in 3:
		energy._on_tapped(Vector2.ZERO)
	check(player.energy == 3 * player.energy_per_tap, "three taps add three times the tap value, got %d" % player.energy)
	check(energy.energy_label.text == "Energy: %d" % player.energy, "the Energy label follows taps")

	# An upgrade spends Energy and raises the stat.
	energy.add(100)
	var before: int = player.energy
	var cost: int = stats.get_cost("energy_per_tap")
	check(stats.upgrade("energy_per_tap"), "an upgrade is bought with enough Energy")
	check(player.energy == before - cost, "the upgrade spends its cost")
	check(player.energy_per_tap == 2, "the upgrade raises Energy per tap")

	# Social Battery generates and shows it.
	player.social_battery = 0
	battery.generate()
	check(player.social_battery == battery.get_total_generation(), "generating adds the total generation")
	check(battery.social_battery_label.text == "Social Battery: %d" % player.social_battery, "the Social Battery label follows generation")

	# Recruiting runs the recruitment QTE, then spends the cost and adds the friend.
	battery.add(100000)
	var target: FriendData
	for friend in recruitment.available_friends:
		if recruitment.can_recruit(friend):
			target = friend
			break
	check(target != null, "some friend can be recruited")
	var battery_before: int = player.social_battery
	var recruit_cost: int = recruitment.get_recruitment_cost(target)
	recruitment.recruit_friend(target)
	check(queue.active_qte.get_script().resource_path.ends_with("friend_recruitment_qte.gd"), "recruiting queues the recruitment QTE")
	queue.active_qte._finish(QTEData.Result.SUCCESS)
	check(target.unlocked and recruitment.get_friends_amount() >= 1, "a won recruitment adds the friend")
	check(player.social_battery == battery_before - recruit_cost, "recruiting spends the recruitment cost")

	# A friend QTE win raises connection by the friend's gain.
	var node = recruitment.friends[0]
	node.check_timer.stop()
	manager._on_friend_request_qte(node)
	check(manager.has_alert(node.data), "a friend alert opens")
	node.data.connection = 10
	manager.start_qte(node.data)
	check(queue.active_qte.get_script().resource_path.ends_with("friend_qte.gd"), "clicking the alert queues the friend QTE")
	queue.active_qte._finish(QTEData.Result.SUCCESS)
	check(node.data.connection == 10 + node.data.connection_gain, "a won friend QTE raises connection, got %d" % node.data.connection)
	check(not manager.warning_active(), "no warning is left after the friend QTE")
	node.check_timer.stop()

	# A queued QTE reports its result to the callback and frees the queue.
	var results := []
	var math_entry: Dictionary = events.qte_list[1]
	queue.enqueue_qte(math_entry["scene"], math_entry["data"], func(result): results.append(result))
	check(queue.active_qte != null, "a queued QTE starts at once")
	queue.active_qte._finish(QTEData.Result.FAILURE)
	check(results == [QTEData.Result.FAILURE], "the queued QTE reports its result once")
	await process_frame
	check(queue.active_qte == null, "the queue is free after the QTE")

	# Endings follow the friend count.
	check(day.determine_ending() == "Few Friends", "one friend gives Few Friends, got %s" % day.determine_ending())
	recruitment.friends.clear()
	check(day.determine_ending() == "No Friends", "no friends gives No Friends")

	print("test_gameplay_smoke: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
