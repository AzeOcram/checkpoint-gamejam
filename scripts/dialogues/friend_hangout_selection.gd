extends CanvasLayer
class_name FriendHangoutSelection


const FRIEND_HANGOUT_SCENE: PackedScene = preload("res://scenes/dialogue/friend_hangout.tscn")
const MAIN_SCENE_PATH: String = "res://scenes/main/main.tscn"


@onready var friend_options: HBoxContainer = $Overlay/CenterContainer/PanelContainer/Content/FriendOptions
@onready var empty_label: Label = $Overlay/CenterContainer/PanelContainer/Content/EmptyLabel
@onready var go_home_button: Button = $Overlay/CenterContainer/PanelContainer/Content/GoHomeButton


func _ready() -> void:
	go_home_button.pressed.connect(_on_go_home_pressed)
	_setup_friend_options(_get_eligible_hangout_friends())


func _get_eligible_hangout_friends() -> Array[FriendData]:
	var eligible_friends: Array[FriendData] = []

	for friend in Player.recruited_friends:
		if not Player.completed_hangouts.has(friend):
			eligible_friends.append(friend)

	eligible_friends.shuffle()

	if eligible_friends.size() > 3:
		eligible_friends.resize(3)

	return eligible_friends


func _setup_friend_options(friends: Array[FriendData]) -> void:
	empty_label.visible = friends.is_empty()
	friend_options.visible = not friends.is_empty()

	for friend in friends:
		var friend_button := Button.new()
		friend_button.text = friend.friend_name.get_slice(" ", 0)
		friend_button.tooltip_text = friend.friend_name
		friend_button.custom_minimum_size = Vector2(76, 48)
		friend_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		friend_button.pressed.connect(_on_friend_pressed.bind(friend))
		friend_options.add_child(friend_button)


func _on_friend_pressed(friend_data: FriendData) -> void:
	Player.pending_hangout_friend = friend_data
	get_tree().change_scene_to_packed(FRIEND_HANGOUT_SCENE)


func _on_go_home_pressed() -> void:
	Player.pending_hangout_friend = null
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)
