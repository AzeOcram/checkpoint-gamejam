extends SceneTree

# Headless check for StatsSystem. Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script tests/test_stats_system.gd

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _initialize() -> void:
	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	var stats = main.get_node("Systems/StatsSystem")
	var energy = main.get_node("Systems/EnergySystem")
	var player = root.get_node("Player")

	# Starting values from the issue.
	check(player.energy_per_tap == 1, "energy_per_tap starts at 1")
	check(player.luck == 0, "luck starts at 0")
	check(player.max_hp == 3, "max_hp starts at 3")
	check(stats.get_level("luck") == 0, "luck level starts at 0")

	# Cost grows with the stat's own level; stats are independent.
	check(stats.get_cost("energy_per_tap") == 10, "energy_per_tap first cost is base cost 10")
	check(stats.get_cost("luck") == 25, "luck first cost is base cost 25")
	check(stats.get_cost("max_hp") == 50, "max_hp first cost is base cost 50")

	# Not enough energy: rejected, nothing changes.
	check(not stats.upgrade("energy_per_tap"), "upgrade rejected without energy")
	check(player.energy_per_tap == 1, "stat unchanged after rejection")

	# Enough energy: deducts and increases.
	energy.add(100)
	check(stats.upgrade("energy_per_tap"), "upgrade succeeds with energy")
	check(player.energy_per_tap == 2, "energy_per_tap 1 -> 2")
	check(energy.get_amount() == 90, "10 energy deducted")
	check(stats.get_cost("energy_per_tap") == 20, "cost rises with level")
	check(stats.get_cost("luck") == 25, "other stats' cost unaffected")

	# Max HP raises current HP too.
	energy.add(1000)
	check(stats.upgrade("max_hp"), "max_hp upgrade succeeds")
	check(player.max_hp == 4 and player.hp == 4, "max_hp and hp both rise")

	# Luck caps at 10 and refuses further upgrades without spending.
	energy.add(100000)
	for i in 10:
		check(stats.upgrade("luck"), "luck upgrade %d succeeds" % (i + 1))
	# Player.luck is a fraction: each shop level adds LUCK_UPGRADE_AMOUNT (2.5%).
	check(stats.get_level("luck") == 10, "luck reaches level 10")
	check(is_equal_approx(player.luck, 0.25), "luck reaches 0.25, got %s" % player.luck)
	check(stats.is_maxed("luck"), "Luck shop cap is reached at level 10")
	var energy_before_luck_cap = energy.get_amount()
	check(not stats.upgrade("luck"), "Luck upgrade is refused at level 10")
	check(energy.get_amount() == energy_before_luck_cap, "refused Luck upgrade does not spend Energy")
	check(is_equal_approx(player.luck, 0.25), "Luck never exceeds 25%")

	# The skip chance itself is covered by test_luck_skip.gd.

	# Every stat reaches its cap and no further.
	while stats.upgrade("energy_per_tap"):
		pass
	check(stats.is_maxed("energy_per_tap"), "energy_per_tap maxes out")
	while stats.upgrade("max_hp"):
		pass
	check(stats.is_maxed("max_hp"), "max_hp maxes out")

	# Shop UI: the Luck button follows Energy; buying shows total Luck as a percentage.
	var shop = main.get_node("UI/StatsShop")
	stats.restart()
	player.luck = 0.0
	player.energy = 0
	shop.update_ui()
	check(shop.luck_upgrade_button.disabled, "luck button disabled without energy")
	energy.add(25)
	check(not shop.luck_upgrade_button.disabled, "luck button enabled when affordable")
	shop.luck_upgrade_button.pressed.emit()
	check(is_equal_approx(player.luck, 0.025), "shop button buys luck")
	check(shop.luck_label.text == "2.5%", "shop luck label refreshes, got '%s'" % shop.luck_label.text)

	print("stats tests: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
