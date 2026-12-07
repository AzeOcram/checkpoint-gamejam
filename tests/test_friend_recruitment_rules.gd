extends SceneTree

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func find_friend(recruitment: Node, friend_name: String) -> FriendData:
	for friend_data: FriendData in recruitment.available_friends:
		if friend_data.friend_name == friend_name:
			return friend_data

	return null


func _initialize() -> void:
	var main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	var recruitment = main.get_node("Systems/RecruitmentSystem")
	var robin := find_friend(recruitment, "Robin Tolentino")
	var dayana := find_friend(recruitment, "Dayana Florez")
	var zei := find_friend(recruitment, "Zei Pascual")
	var ray := find_friend(recruitment, "Ray Marquez Jr.")

	check(recruitment.available_groups.size() == 4, "four friend groups load")
	check(recruitment.get_unmet_prerequisites(robin).size() == 1, "Robin starts locked without Dayana")
	dayana.unlocked = true
	check(recruitment.has_met_prerequisites(robin), "Robin unlocks after Dayana is recruited")
	dayana.unlocked = false

	Player.gender = Player.Gender.MALE
	zei.unlocked = false
	ray.unlocked = false
	check(not recruitment.has_met_prerequisites(zei), "Zei requires Ray for the male character")
	check(recruitment.has_met_prerequisites(ray), "Ray has no prerequisite for the male character")
	ray.unlocked = true
	check(recruitment.has_met_prerequisites(zei), "Zei unlocks after Ray for the male character")

	Player.gender = Player.Gender.FEMALE
	zei.unlocked = false
	ray.unlocked = false
	check(recruitment.has_met_prerequisites(zei), "Zei has no prerequisite for the female character")
	check(not recruitment.has_met_prerequisites(ray), "Ray requires Zei for the female character")
	zei.unlocked = true
	check(recruitment.has_met_prerequisites(ray), "Ray unlocks after Zei for the female character")

	Player.restart()
	Player.social_battery = 20000

	var group: FriendGroupData = recruitment.available_groups[0]
	var selected_member: FriendData = group.members[0]
	var starting_battery: int = Player.social_battery

	check(group.members.size() == 4, "Boys at the Back contains four members")
	check(selected_member.recruitment_cost == 0, "group members have no individual recruitment cost")
	check(recruitment.get_recruitment_cost(selected_member) == group.group_recruitment_cost, "group member uses the group recruitment price")
	check(recruitment.can_recruit(selected_member), "group can be recruited when its full price is affordable")

	recruitment._on_recruitment_qte_finished(QTEData.Result.SUCCESS, selected_member)

	check(Player.social_battery == starting_battery - group.group_recruitment_cost, "group price is charged exactly once")
	check(Player.recruited_friends.size() == group.members.size(), "all group members are added to recruited friends")
	for member in group.members:
		check(member.unlocked, member.friend_name + " is recruited with the group")
	check(not find_friend(recruitment, "Robin Tolentino").unlocked, "group recruitment does not trigger unrelated unlocks")

	Player.restart()
	main.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
