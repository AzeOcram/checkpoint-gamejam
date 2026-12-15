extends SceneTree

# Headless check: recruited friends come back when Main loads, and new recruits are wired the same way. Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script tests/test_recruitment_restore.gd

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _initialize() -> void:
	var player = root.get_node("Player")
	var collection = load("res://resources/friends/collection.tres")
	var restored: FriendData = collection.friends[0]
	var recruit: FriendData = collection.friends[1]
	restored.unlocked = false
	recruit.unlocked = false
	player.recruited_friends.append(restored)

	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var recruitment = main.get_node("Systems/RecruitmentSystem")
	var manager = main.get_node("Systems/FriendQTEManager")
	main.get_node("Systems/EventQTESystem").timer.stop()

	# A friend recruited before the scene loaded is restored.
	check(recruitment.friends.size() == 1, "one friend is restored, got %d" % recruitment.friends.size())
	var back = recruitment.friends[0]
	check(back.data == restored, "the restored friend carries its data")
	check(restored.unlocked, "the restored friend is unlocked")
	check(back.get_parent() == recruitment, "the restored friend is a child of RecruitmentSystem")
	check(back.request_friend_qte.is_connected(manager._on_friend_request_qte), "the restored friend can request QTEs")
	check(not back.check_timer.is_stopped(), "the restored friend's mood timer is running")

	# A new recruit is set up the same way, and is remembered for the next scene.
	var recruited_signals := []
	recruitment.friend_recruited.connect(func(friend_node): recruited_signals.append(friend_node))
	var node = recruitment._complete_recruitment(recruit)
	check(node != null and node.data == recruit, "a new recruit returns its friend node")
	check(recruitment.friends.size() == 2 and recruitment.friends[1] == node, "a new recruit joins the friends list")
	check(node.get_parent() == recruitment, "a new recruit is a child of RecruitmentSystem")
	check(node.request_friend_qte.is_connected(manager._on_friend_request_qte), "a new recruit can request QTEs")
	check(not node.check_timer.is_stopped(), "a new recruit's mood timer is running")
	check(player.recruited_friends.has(recruit), "a new recruit is remembered by Player")
	check(recruited_signals == [node], "friend_recruited is emitted once with the new node")
	check(recruitment._complete_recruitment(recruit) == null, "an already unlocked friend is not recruited twice")

	print("test_recruitment_restore: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
