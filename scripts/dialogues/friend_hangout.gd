extends CanvasLayer


const DIALOGUE_BALLOON_SCENE: PackedScene = preload("res://scenes/dialogue/balloon/balloon.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")


var friend_data: FriendData


func _ready() -> void:
	friend_data = Player.pending_hangout_friend

	var balloon: CanvasLayer = DIALOGUE_BALLOON_SCENE.instantiate()
	balloon.set("auto_start", false)
	balloon.set("dialogue_resource", friend_data.get("hangout_dialogue"))
	balloon.set("friend_character_data", friend_data)
	balloon.set("allow_skip", false)
	add_child(balloon)

	balloon.call_deferred("start")
	await balloon.tree_exited

	friend_data.connection = mini(friend_data.connection + 50, 100)
	Player.completed_hangouts.append(friend_data)
	Player.pending_hangout_friend = null

	get_tree().change_scene_to_packed(MAIN_SCENE)
