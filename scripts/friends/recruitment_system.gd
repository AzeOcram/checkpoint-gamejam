
extends Node

signal friend_recruited(friend_node: FriendNode)

const FRIEND_RECRUITMENT_QTE_SCENE = preload("res://scenes/qte/friend_recruitment_qte.tscn")
const FRIEND_SCENE = preload("res://scenes/friends/friend.tscn")

var available_friends: Array[FriendData] = []
var available_groups: Array[FriendGroupData] = []
var friends: Array[FriendNode] = []
var recruitment_in_progress: bool = false

@onready var social_battery_system = get_node("../SocialBatterySystem")
@onready var qte_manager = get_node("../FriendQTEManager")
@onready var qte_queue_manager: QTEQueueManager = get_node("../QTEQueueManager")


func _ready() -> void:
	load_friend_data()
	print("========== RECRUITMENT SYSTEM READY ==========")
	print("QTE Manager: ", qte_manager)
	if qte_manager == null:
		push_error("FriendQTEManager NOT FOUND!")

	call_deferred("_restore_recruited_friends")


func load_friend_data() -> void:
	available_friends.clear()
	available_groups.clear()

	var collection := load("res://resources/friends/collection.tres") as FriendCollection

	if collection == null:
		push_error("Failed to load FriendCollection!")
		return

	available_friends = collection.friends.duplicate()
	available_groups = collection.groups.duplicate()

	print("========== FRIEND DATA DIAGNOSTICS ==========")
	print("Total friends loaded: ", available_friends.size())
	print("Total friend groups loaded: ", available_groups.size())

	for friend_data in available_friends:
		print("[LOADED] ", friend_data.friend_name)

	print("=============================================")


func get_friend_group(friend_data: FriendData) -> FriendGroupData:
	for group_data in available_groups:
		if group_data.members.has(friend_data):
			return group_data

	return null


func get_recruitment_cost(friend_data: FriendData) -> int:
	if friend_data == null:
		return 0

	var group_data := get_friend_group(friend_data)
	if group_data != null:
		return group_data.group_recruitment_cost

	return friend_data.recruitment_cost


func get_unmet_prerequisites(friend_data: FriendData) -> Array[FriendData]:
	var unmet_prerequisites: Array[FriendData] = []

	if friend_data == null:
		return unmet_prerequisites

	if friend_data.prerequisite_gender == FriendData.PrerequisiteGender.MALE and Player.gender != Player.Gender.MALE:
		return unmet_prerequisites

	if friend_data.prerequisite_gender == FriendData.PrerequisiteGender.FEMALE and Player.gender != Player.Gender.FEMALE:
		return unmet_prerequisites

	for prerequisite_path in friend_data.prerequisite_paths:
		var prerequisite: FriendData

		for available_friend in available_friends:
			if available_friend.resource_path == prerequisite_path:
				prerequisite = available_friend
				break

		if prerequisite == null or not prerequisite.unlocked:
			unmet_prerequisites.append(prerequisite)

	return unmet_prerequisites


func has_met_prerequisites(friend_data: FriendData) -> bool:
	return get_unmet_prerequisites(friend_data).is_empty()


func can_recruit(friend_data: FriendData) -> bool:
	if friend_data == null:
		return false

	if friend_data.unlocked or recruitment_in_progress:
		return false

	var group_data := get_friend_group(friend_data)
	if group_data != null:
		for member in group_data.members:
			if member == null or member.unlocked:
				return false

		return social_battery_system.can_afford(group_data.group_recruitment_cost)

	if not has_met_prerequisites(friend_data):
		return false

	return social_battery_system.can_afford(friend_data.recruitment_cost)


func recruit_friend(friend_data: FriendData) -> FriendNode:
	if friend_data == null:
		return null

	if recruitment_in_progress:
		return null

	if not can_recruit(friend_data):
		return null

	recruitment_in_progress = true

	var qte_data := QTEData.new()
	qte_data.description = friend_data.recruitment_question
	qte_data.duration = friend_data.duration

	qte_queue_manager.enqueue_qte(
		FRIEND_RECRUITMENT_QTE_SCENE,
		qte_data,
		_on_recruitment_qte_finished.bind(friend_data),
		friend_data
	)

	return null


func _on_recruitment_qte_finished(result: QTEData.Result, friend_data: FriendData) -> void:
	recruitment_in_progress = false

	if friend_data == null or friend_data.unlocked:
		return

	var group_data := get_friend_group(friend_data)
	var cost := friend_data.recruitment_cost

	if group_data != null:
		cost = group_data.group_recruitment_cost

	if not social_battery_system.spend(cost):
		print("Not enough Social Battery to recruit ", friend_data.friend_name)
		return

	if result == QTEData.Result.FAILURE:
		friend_data.connection = 0
		friend_data.mood = max(
			friend_data.mood - friend_data.mood_loss,
			0
		)

	if group_data != null:
		for member in group_data.members:
			_complete_recruitment(member)
	else:
		_complete_recruitment(friend_data)


func _complete_recruitment(friend_data: FriendData) -> FriendNode:
	if friend_data == null or friend_data.unlocked:
		return null

	friend_data.unlocked = true

	if not Player.recruited_friends.has(friend_data):
		Player.recruited_friends.append(friend_data)

	var friend_instance := _spawn_friend_node(friend_data)
	friend_recruited.emit(friend_instance)
	print("RECRUITED: ", friend_data.friend_name, " | Initial connection: ", friend_data.connection)
	return friend_instance


# Creates the friend's node, lets it request QTEs, and adds it to the friends list.
func _spawn_friend_node(friend_data: FriendData) -> FriendNode:
	var friend_instance: FriendNode = FRIEND_SCENE.instantiate()

	if qte_manager:
		friend_instance.request_friend_qte.connect(qte_manager._on_friend_request_qte)

	add_child(friend_instance)
	friend_instance.setup(friend_data)
	friends.append(friend_instance)

	return friend_instance


func get_friends_amount() -> int:
	return friends.size()


func _restore_recruited_friends() -> void:
	for friend_data in Player.recruited_friends:
		if friend_data == null:
			continue

		friend_data.unlocked = true
		_spawn_friend_node(friend_data)

		print("RESTORED: ", friend_data.friend_name)
