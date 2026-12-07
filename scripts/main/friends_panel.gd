extends PanelContainer


# Nodes
const FRIEND_CARD_SCENE := preload("res://scenes/main/friend_card.tscn")
const FRIEND_GROUP_CARD_SCENE := preload("res://scenes/friends/friend_group_card.tscn")

@onready var friend_list: GridContainer = $Pad/VBoxContainer/ScrollContainer/FriendList
@onready var friend_count_label: Label = $Pad/VBoxContainer/Header/HBoxContainer/FriendCountLabel
@onready var close_button: TextureButton = $Pad/VBoxContainer/Header/HBoxContainer/CloseButton
@onready var my_friends_tab: Button = $Pad/VBoxContainer/Header/HBoxContainer/MyFriendsTab
@onready var friend_group_tab: Button = $Pad/VBoxContainer/Header/HBoxContainer/FriendGroupTab
@onready var group_list: VBoxContainer = $Pad/VBoxContainer/GroupScrollContainer/GroupList

const CLOSE_NORMAL_SCALE := Vector2.ONE
const CLOSE_HOVER_SCALE := Vector2(1.3, 1.3)


# Reference to the Recruitment System.
@onready var recruitment_system = $"../../Systems/RecruitmentSystem"
@onready var social_battery_system = $"../../Systems/SocialBatterySystem"


var close_tween: Tween


func _ready() -> void:
	add_to_group(&"blocks_tap")
	close_button.set_meta(&"sfx_press", &"menu_close")
	close_button.pressed.connect(_on_close_pressed)
	close_button.mouse_entered.connect(_scale_close_button.bind(CLOSE_HOVER_SCALE))
	close_button.mouse_exited.connect(_scale_close_button.bind(CLOSE_NORMAL_SCALE))
	recruitment_system.friend_recruited.connect(_on_friend_recruited)

	call_deferred("update_ui")
	my_friends_tab.pressed.connect(_on_my_friends_tab_pressed)
	friend_group_tab.pressed.connect(_on_friend_group_tab_pressed)


func update_ui() -> void:
	update_friend_count()
	update_friend_list()
	update_group_list()
	update_group_buyability()


func update_friend_count() -> void:
	var current: int = recruitment_system.friends.size()

	friend_count_label.text = "Friends: " + str(current) + "/" + str(recruitment_system.available_friends.size())


func update_friend_list() -> void:
	for child in friend_list.get_children():
		child.queue_free()

	var all: Array[FriendData] = recruitment_system.available_friends.duplicate()
	all.sort_custom(_price_ascending)

	for friend_data in all:
		var card: FriendCard = FRIEND_CARD_SCENE.instantiate()

		friend_list.add_child(card)
		card.setup(friend_data, recruitment_system)
		card.buy_requested.connect(_on_buy_requested)


func _price_ascending(a: FriendData, b: FriendData) -> bool:
	var a_cost: int = recruitment_system.get_recruitment_cost(a)
	var b_cost: int = recruitment_system.get_recruitment_cost(b)

	if a_cost != b_cost:
		return a_cost < b_cost

	if a.social_battery_generation != b.social_battery_generation:
		return a.social_battery_generation < b.social_battery_generation

	return a.friend_name < b.friend_name


func _process(_delta: float) -> void:
	if not visible:
		return

	var progress: float = social_battery_system.generation_progress_bar.value

	for card: FriendCard in friend_list.get_children():
		if card.is_locked():
			card.set_buyable(recruitment_system.can_recruit(card.data))
		else:
			card.refresh(progress)
	
	update_group_buyability()


func _on_friend_recruited(friend: FriendNode) -> void:
	update_friend_count()

	for card: FriendCard in friend_list.get_children():
		if card.data == friend.data:
			card.setup(friend.data, recruitment_system)


func _on_buy_requested(friend_data: FriendData) -> void:
	if not recruitment_system.can_recruit(friend_data):
		SFX.play(&"cant_afford")
		return

	recruitment_system.recruit_friend(friend_data)
	hide()


func _on_close_pressed() -> void:
	hide()


func _scale_close_button(target: Vector2) -> void:
	close_button.pivot_offset = close_button.size / 2.0

	if close_tween:
		close_tween.kill()

	close_tween = create_tween()
	close_tween.tween_property(close_button, "scale", target, 0.08)

func _on_my_friends_tab_pressed() -> void:
	$Pad/VBoxContainer/ScrollContainer.show()
	$Pad/VBoxContainer/GroupScrollContainer.hide()


func _on_friend_group_tab_pressed() -> void:
	$Pad/VBoxContainer/ScrollContainer.hide()
	$Pad/VBoxContainer/GroupScrollContainer.show()

func update_group_list() -> void:
	for child in group_list.get_children():
		child.queue_free()

	for group_data: FriendGroupData in recruitment_system.available_groups:
		var card = FRIEND_GROUP_CARD_SCENE.instantiate()

		group_list.add_child(card)
		card.setup(group_data)
		card.buy_requested.connect(_on_buy_requested)


func update_group_buyability() -> void:
	for card in group_list.get_children():
		if card.group_data != null and not card.group_data.members.is_empty():
			var first_member: FriendData = card.group_data.members[0]
			card.set_buyable(recruitment_system.can_recruit(first_member))
