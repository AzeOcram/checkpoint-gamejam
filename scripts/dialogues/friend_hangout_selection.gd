extends CanvasLayer
class_name FriendHangoutSelection


signal selection_finished(friend_data: FriendData)


@onready var friend_options: HBoxContainer = $Overlay/CenterContainer/PanelContainer/Content/FriendOptions
@onready var empty_label: Label = $Overlay/CenterContainer/PanelContainer/Content/EmptyLabel
@onready var go_home_button: Button = $Overlay/CenterContainer/PanelContainer/Content/GoHomeButton


func _ready() -> void:
	go_home_button.pressed.connect(_on_go_home_pressed)


func setup(friends: Array[FriendData]) -> void:
	empty_label.visible = friends.is_empty()

	for friend in friends:
		var friend_button := Button.new()
		friend_button.text = friend.friend_name.get_slice(" ", 0)
		friend_button.tooltip_text = friend.friend_name
		friend_button.custom_minimum_size = Vector2(76, 48)
		friend_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		friend_button.pressed.connect(_on_friend_pressed.bind(friend))
		friend_options.add_child(friend_button)


func _on_friend_pressed(friend_data: FriendData) -> void:
	selection_finished.emit(friend_data)


func _on_go_home_pressed() -> void:
	selection_finished.emit(null)
