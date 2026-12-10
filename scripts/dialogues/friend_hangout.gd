extends CanvasLayer


signal hangout_finished


const DIALOGUE_BALLOON_SCENE: PackedScene = preload("res://scenes/dialogue/balloon/balloon.tscn")


var friend_data: FriendData


func setup(friend: FriendData) -> void:
	friend_data = friend


func _ready() -> void:
	var balloon: CanvasLayer = DIALOGUE_BALLOON_SCENE.instantiate()
	balloon.set("auto_start", false)
	balloon.set("dialogue_resource", friend_data.get("hangout_dialogue"))
	balloon.set("friend_character_data", friend_data)
	balloon.set("allow_skip", false)
	add_child(balloon)

	balloon.call_deferred("start")
	await balloon.tree_exited

	hangout_finished.emit()
