extends Control
class_name FriendInfoPanel


signal buy_requested(friend_data: FriendData)


const GROUP_INFO_TEXT := Color("#68459A")
const PREREQUISITE_INFO_TEXT := Color("#A34A3A")

var default_disabled_texture: Texture2D
@onready var portrait: Sprite2D = $Portrait

@onready var name_label: Label = $InfoContainer/NameLabel
@onready var description_label: Label = $InfoContainer/DescriptionLabel
@onready var generation_label: Label = $InfoContainer/GenerationLabel
@onready var luck_label: Label = $InfoContainer/LuckLabel
@onready var group_label: Label = $InfoContainer/GroupLabel
@onready var prerequisite_label: Label = $InfoContainer/PrerequisiteLabel

@onready var buy_button: TextureButton = $BuyButton
@onready var cost_label: Label = $CostLabel
@onready var close_button: TextureButton = $CloseButton


var data: FriendData
var recruitment_system: Node


func _ready() -> void:
	print("PANEL RECT: ", get_global_rect())
	print("PANEL SIZE: ", size)
	print("BUY RECT: ", buy_button.get_global_rect())
	print("BUY POSITION: ", buy_button.position)
	print("BUY SIZE: ", buy_button.size)
	add_to_group(&"blocks_tap")
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP
	buy_button.mouse_filter = Control.MOUSE_FILTER_STOP
	close_button.mouse_filter = Control.MOUSE_FILTER_STOP

	default_disabled_texture = buy_button.texture_disabled

	# The buy handler (friend_map.gd) plays purchase; disabled clicks play cant_afford.
	buy_button.set_meta(&"sfx_press", &"")
	buy_button.set_meta(&"sfx_blocked", &"cant_afford")
	close_button.set_meta(&"sfx_press", &"menu_close")
	buy_button.pressed.connect(_on_buy_pressed)
	close_button.pressed.connect(_on_close_pressed)

func setup(friend_data: FriendData, system: Node) -> void:
	data = friend_data
	recruitment_system = system

	if data == null:
		return

	portrait.texture = data.sprite

	name_label.text = data.friend_name
	description_label.text = data.desc

	generation_label.text = "Generation: +" + str(data.social_battery_generation) + " SB/sec"
	luck_label.text = "Luck: +" + str(data.luck * 100) + "%"

	var recruitment_cost: int = data.recruitment_cost
	if recruitment_system != null:
		recruitment_cost = recruitment_system.get_recruitment_cost(data)
	cost_label.text = NumberFormatter.format_number(recruitment_cost) + " SB"

	update_recruitment_info()

	if data.unlocked:
		buy_button.button_pressed = true
	else:
		buy_button.button_pressed = false


func update_recruitment_info() -> void:
	group_label.hide()
	prerequisite_label.hide()
	group_label.add_theme_color_override(&"font_color", GROUP_INFO_TEXT)
	prerequisite_label.add_theme_color_override(&"font_color", PREREQUISITE_INFO_TEXT)

	if data == null or recruitment_system == null or data.unlocked:
		return

	var group_data: FriendGroupData = recruitment_system.get_friend_group(data)
	if group_data != null:
		group_label.text = "Group: " + group_data.group_name + " (Recruit through Friend Group)"
		group_label.show()
		return

	var unmet_prerequisites: Array[FriendData] = recruitment_system.get_unmet_prerequisites(data)
	if unmet_prerequisites.is_empty():
		return

	var prerequisite_names: PackedStringArray = []
	for prerequisite in unmet_prerequisites:
		if prerequisite == null:
			prerequisite_names.append("Unknown friend")
		else:
			prerequisite_names.append(prerequisite.friend_name)

	prerequisite_label.text = "Requires: " + ", ".join(prerequisite_names)
	prerequisite_label.show()


func set_buyable(can_buy: bool) -> void:
	if data == null:
		return

	if data.unlocked:
		buy_button.button_pressed = true
		buy_button.disabled = true
		buy_button.texture_disabled = buy_button.texture_pressed
		return

	buy_button.button_pressed = false
	buy_button.texture_disabled = default_disabled_texture
	buy_button.disabled = not can_buy

func _on_buy_pressed() -> void:
	print("========== BEFRIEND BUTTON CLICKED ==========")

	if data == null:
		return

	if data.unlocked:
		return

	buy_requested.emit(data)


func _on_close_pressed() -> void:
	hide()
