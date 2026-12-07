
extends PanelContainer

signal buy_requested(friend_data: FriendData)

const MEMBER_SLOTS := 4
const PRESS_SCALE := Vector2(0.96, 0.96)

@onready var group_name_label: Label = $VBoxContainer/MarginContainer/GroupNameLabel
@onready var members_container: HBoxContainer = $VBoxContainer/HBoxContainer/MembersContainer
@onready var befriend_button: Button = $VBoxContainer/HBoxContainer/BefriendContainer/BefriendButton
@onready var price_label: Label = $VBoxContainer/HBoxContainer/BefriendContainer/PriceLabel

var group_data: FriendGroupData

var member_slots: Array[VBoxContainer] = []


func _ready() -> void:
	for i in range(MEMBER_SLOTS):
		var slot: VBoxContainer = members_container.get_node("Member" + str(i + 1))
		member_slots.append(slot)

	befriend_button.pressed.connect(_on_befriend_pressed)
	befriend_button.button_down.connect(_scale_button.bind(PRESS_SCALE))
	befriend_button.button_up.connect(_scale_button.bind(Vector2.ONE))


func setup(data: FriendGroupData) -> void:
	group_data = data

	group_name_label.text = group_data.group_name
	price_label.text = NumberFormatter.format_number(group_data.group_recruitment_cost) + " SB"

	for i in range(MEMBER_SLOTS):
		var slot := member_slots[i]

		if i < group_data.members.size():
			var member: FriendData = group_data.members[i]

			slot.visible = true
			slot.get_node("MemberIcon").texture = member.sprite
			var first_name: String = member.friend_name.get_slice(" ", 0)
			slot.get_node("MemberName").text = first_name
		else:
			slot.visible = false


func set_buyable(can_buy: bool) -> void:
	befriend_button.disabled = not can_buy

	if can_buy:
		var style := befriend_button.get_theme_stylebox("normal").duplicate()
		style.bg_color = Color("#D8B4FE")
		befriend_button.add_theme_stylebox_override("normal", style)
	else:
		befriend_button.remove_theme_stylebox_override("normal")


func _on_befriend_pressed() -> void:
	if group_data == null or group_data.members.is_empty():
		return

	# Any group member can initiate recruitment.
	buy_requested.emit(group_data.members[0])


func _scale_button(target: Vector2) -> void:
	befriend_button.pivot_offset = befriend_button.size / 2.0
	create_tween().tween_property(befriend_button, "scale", target, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
