@tool
extends Resource
class_name FriendCollection

@export var friends: Array[FriendData] = []
@export var groups: Array[FriendGroupData] = []


func update_collection() -> void:
	friends.clear()
	groups.clear()

	var dir := DirAccess.open("res://resources/friends")

	if dir == null:
		push_error("Could not open friends resource folder.")
		return

	dir.list_dir_begin()

	var file_name := dir.get_next()

	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var path := "res://resources/friends/" + file_name
			var friend_data := load(path) as FriendData

			if friend_data != null:
				friends.append(friend_data)

		file_name = dir.get_next()

	dir.list_dir_end()

	var group_dir := DirAccess.open("res://resources/friends/groups")

	if group_dir == null:
		push_error("Could not open friend groups resource folder.")
	else:
		group_dir.list_dir_begin()

		var group_file_name := group_dir.get_next()

		while group_file_name != "":
			if not group_dir.current_is_dir() and group_file_name.ends_with(".tres"):
				var group_path := "res://resources/friends/groups/" + group_file_name
				var group_data := load(group_path) as FriendGroupData

				if group_data != null:
					groups.append(group_data)

			group_file_name = group_dir.get_next()

		group_dir.list_dir_end()

	emit_changed()

	print("Friend collection updated! Found ", friends.size(), " friends and ", groups.size(), " groups.")

func reset_friends() -> void:
	for friend_data in friends:
		friend_data.unlocked = false
		friend_data.mood = FriendData.MAX_STAT
		friend_data.connection = 0
		friend_data.luck_bonus_claimed = false

		# Crisis penalties affect the live resource, so reload its authored timer values on Retry.
		if not friend_data.resource_path.is_empty():
			var original_friend_data := ResourceLoader.load(
				friend_data.resource_path,
				"",
				ResourceLoader.CACHE_MODE_IGNORE
			) as FriendData

			if original_friend_data != null:
				friend_data.friend_qte_timer_min = original_friend_data.friend_qte_timer_min
				friend_data.friend_qte_timer_max = original_friend_data.friend_qte_timer_max

	emit_changed()
