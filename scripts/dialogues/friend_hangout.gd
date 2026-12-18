extends CanvasLayer


const DIALOGUE_BALLOON_SCENE: PackedScene = preload("res://scenes/dialogue/balloon/balloon.tscn")
const MAIN_SCENE_PATH: String = "res://scenes/main/main.tscn"


var friend_data: FriendData


func _ready() -> void:
	friend_data = Player.pending_hangout_friend

	if not is_instance_valid(friend_data):
		push_error("Friend Hangout opened without a selected friend.")
		call_deferred("_return_to_main")
		return

	var dialogue_resource = friend_data.get("hangout_dialogue")

	if not is_instance_valid(dialogue_resource):
		push_error("No hangout dialogue is assigned to " + friend_data.friend_name + ".")
		call_deferred("_return_to_main")
		return

	var balloon: CanvasLayer = DIALOGUE_BALLOON_SCENE.instantiate()
	balloon.set("auto_start", false)
	balloon.set("dialogue_resource", dialogue_resource)
	balloon.set("friend_character_data", friend_data)
	balloon.set("allow_skip", false)
	add_child(balloon)

	balloon.call_deferred("start")
	await balloon.tree_exited

	if not Player.completed_hangouts.has(friend_data):
		friend_data.connection = mini(friend_data.connection + 50, FriendData.MAX_STAT)
		FriendQTEManager.check_luck_reward(friend_data)
		Player.completed_hangouts.append(friend_data)

	Player.pending_hangout_friend = null
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _return_to_main() -> void:
	Player.pending_hangout_friend = null
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)
