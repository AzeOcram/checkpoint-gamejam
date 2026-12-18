extends PanelContainer
class_name FriendCard


signal buy_requested(friend_data: FriendData)


const MAX_MOOD := 100
const MAX_CONNECTION := 100
# Ordered from lowest mood up, the first threshold the mood is under picks the icon.
const MOOD_ICONS := [
	[25, preload("res://assets/art/moods/Angry.PNG")],
	[50, preload("res://assets/art/moods/Sad.PNG")],
	[75, preload("res://assets/art/moods/Neutral.PNG")],
]
const MOOD_ICON_MAX := preload("res://assets/art/moods/Happy.PNG")
const NAME_FONT_SIZE := 7
const MIN_NAME_FONT_SIZE := 4
const LOCKED_SHADE := Color(0.35, 0.35, 0.35, 1.0)
const GROUP_INFO_TEXT := Color("#68459A")
const PREREQUISITE_INFO_TEXT := Color("#A34A3A")
const PRESS_SCALE := Vector2(0.96, 0.96)
const CRISIS_BORDER := Color("#C0264A")
const CRISIS_BG := Color(1.0, 0.9, 0.92, 1.0)
const CRISIS_TEXT := Color("#C0264A")


@onready var identity: VBoxContainer = $HBoxContainer/Identity
@onready var portrait: TextureRect = $HBoxContainer/Identity/PortraitBox/Portrait
@onready var mood_icon: TextureRect = $HBoxContainer/Identity/PortraitBox/MoodIcon
@onready var name_label: Label = $HBoxContainer/Identity/NameLabel
@onready var mood_label: Label = $HBoxContainer/Stats/MoodLabel
@onready var mood_bar: ProgressBar = $HBoxContainer/Stats/MoodBar
@onready var connection_bar: ProgressBar = $HBoxContainer/Stats/ConnectionBar
@onready var sb_label: Label = $HBoxContainer/Stats/SBLabel
@onready var sb_bar: ProgressBar = $HBoxContainer/Stats/SBBar
@onready var stats: VBoxContainer = $HBoxContainer/Stats
@onready var buy_button: Button = $HBoxContainer/BuyButton


var data: FriendData
var recruitment_system
var recruitment_info_label: Label
var _normal_style: StyleBox
var _crisis_style: StyleBoxFlat
var _in_crisis: bool = false


func _ready() -> void:
	_normal_style = get_theme_stylebox(&"panel")
	_crisis_style = _normal_style.duplicate() as StyleBoxFlat
	_crisis_style.border_color = CRISIS_BORDER
	_crisis_style.bg_color = CRISIS_BG
	_crisis_style.set_border_width_all(2)

	recruitment_info_label = Label.new()
	recruitment_info_label.name = "RecruitmentInfoLabel"
	recruitment_info_label.add_theme_font_size_override(&"font_size", 6)
	recruitment_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recruitment_info_label.visible = false
	stats.add_child(recruitment_info_label)


func setup(friend_data: FriendData, system) -> void:
	data = friend_data
	recruitment_system = system
	portrait.texture = data.sprite
	name_label.text = data.friend_name.get_slice(" ", 0)
	fit_name_font()
	mood_bar.max_value = MAX_MOOD
	connection_bar.max_value = MAX_CONNECTION
	sb_label.text = "SB Generation +" + str(data.social_battery_generation)

	var locked := is_locked()
	var shade := LOCKED_SHADE if locked else Color.WHITE
	identity.modulate = shade
	stats.modulate = Color.WHITE
	buy_button.visible = locked
	mood_icon.visible = not locked

	# Bars mean nothing until bought: keep only the SB line.
	for node: Control in [mood_bar, connection_bar, sb_bar, $HBoxContainer/Stats/MoodLabel, $HBoxContainer/Stats/ConnectionLabel]:
		node.visible = not locked

	if locked:
		var recruitment_cost: int = recruitment_system.get_recruitment_cost(data)
		buy_button.text = "Befriend\n" + NumberFormatter.format_number(recruitment_cost) + " SB"
		buy_button.set_meta(&"sfx_press", &"")
		buy_button.set_meta(&"sfx_blocked", &"cant_afford")
		if not buy_button.pressed.is_connected(_on_buy_pressed):
			buy_button.pressed.connect(_on_buy_pressed)
			buy_button.button_down.connect(_scale_button.bind(PRESS_SCALE))
			buy_button.button_up.connect(_scale_button.bind(Vector2.ONE))

	update_recruitment_info()
	refresh()


func update_recruitment_info() -> void:
	recruitment_info_label.visible = false

	if not is_locked():
		return

	var group_data: FriendGroupData = recruitment_system.get_friend_group(data)
	if group_data != null:
		recruitment_info_label.text = "Group: " + group_data.group_name
		recruitment_info_label.add_theme_color_override(&"font_color", GROUP_INFO_TEXT)
		recruitment_info_label.visible = true
		return

	var unmet_prerequisites: Array[FriendData] = recruitment_system.get_unmet_prerequisites(data)
	var prerequisite_names: Array[String] = []

	for prerequisite in unmet_prerequisites:
		if prerequisite != null:
			prerequisite_names.append(prerequisite.friend_name.get_slice(" ", 0))

	if not prerequisite_names.is_empty():
		recruitment_info_label.text = "Requires: " + ", ".join(prerequisite_names)
		recruitment_info_label.add_theme_color_override(&"font_color", PREREQUISITE_INFO_TEXT)
		recruitment_info_label.visible = true

func is_locked() -> bool:
	return not data.unlocked


func set_buyable(can_buy: bool) -> void:
	buy_button.disabled = not can_buy

	if can_buy:
		var style := buy_button.get_theme_stylebox("normal").duplicate()
		style.bg_color = Color("#D8B4FE")
		buy_button.add_theme_stylebox_override("normal", style)
	else:
		buy_button.remove_theme_stylebox_override("normal")

func _on_buy_pressed() -> void:
	buy_requested.emit(data)


func _scale_button(target: Vector2) -> void:
	buy_button.pivot_offset = buy_button.size / 2.0
	create_tween().tween_property(buy_button, "scale", target, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# generation_progress is 0-100, the fill of the shared Social Battery cycle.
func refresh(generation_progress: float = 0.0) -> void:
	mood_bar.value = data.mood
	mood_icon.texture = mood_texture(data.mood)
	connection_bar.value = data.connection
	sb_label.text = "SB Generation +" + str(data.social_battery_generation)
	sb_bar.value = generation_progress
	_set_crisis(data.is_in_crisis())


# Permanent "In Crisis" look while the friend's mood is zero.
func _set_crisis(in_crisis: bool) -> void:
	if in_crisis == _in_crisis:
		return

	_in_crisis = in_crisis

	if in_crisis:
		mood_label.text = "In Crisis"
		mood_label.add_theme_color_override(&"font_color", CRISIS_TEXT)
		add_theme_stylebox_override(&"panel", _crisis_style)
	else:
		mood_label.text = "Mood"
		mood_label.remove_theme_color_override(&"font_color")
		add_theme_stylebox_override(&"panel", _normal_style)


# Shrinks long names so every card's Identity column stays the same width.
func fit_name_font() -> void:
	var font := name_label.get_theme_font(&"font")
	var size := NAME_FONT_SIZE

	while size > MIN_NAME_FONT_SIZE:
		var width := font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

		if width <= identity.custom_minimum_size.x:
			break

		size -= 1

	name_label.add_theme_font_size_override(&"font_size", size)


static func mood_texture(mood: int) -> Texture2D:
	for entry in MOOD_ICONS:
		if mood < entry[0]:
			return entry[1]

	return MOOD_ICON_MAX
