extends Control
class_name FriendMapNode


signal friend_clicked(friend_node: FriendMapNode)


@onready var texture_button: TextureButton = $TextureButton


const ALERT_COLOR := Color(1.0, 0.85, 0.2)
const ALERT_URGENT_COLOR := Color(1.0, 0.25, 0.2)
const ALERT_URGENT_SECONDS := 3.0
# Above every seat, below the friend info panel (z 100).
const ALERT_Z_INDEX := 90
# The map sits on a canvas layer below every panel, so alert visuals get their own layer above the panels and below the FriendWarning banner (60).
const ALERT_LAYER := 55
const HIDE_WHEN_PAUSED := preload("res://scripts/main/hide_when_paused.gd")
const MOOD_LOSS_ICON := preload("res://assets/art/moods/Sad.PNG")
const MOOD_LOSS_ICON_SIZE := Vector2(10, 10)
const MOOD_LOSS_TIME := 1.1
const CRISIS_COLOR := Color(0.85, 0.2, 0.5)
const CRISIS_POPUP_TIME := 0.9
const CRISIS_FONT_SIZE := 10
const TIME_PENALTY_COLOR := Color(1.0, 0.25, 0.2)
const POPUP_RISE := 14.0
# Popups spawned together stack upward instead of overlapping.
const POPUP_STACK_STEP := 11.0
# Tint kept on a friend while their mood is zero.
const CRISIS_TINT := Color(0.9, 0.4, 0.45, 1.0)
const SHAKE_OFFSET := 2.0
const SHAKE_STEP_TIME := 0.04

var data: FriendData
var alert_label: Label
var alert_layer: CanvasLayer
var shadow: CharacterShadow
var _active_popups: int = 0
var _shake_tween: Tween


func _ready() -> void:
	texture_button.pressed.connect(_on_pressed)

	alert_layer = CanvasLayer.new()
	alert_layer.set_script(HIDE_WHEN_PAUSED)
	alert_layer.layer = ALERT_LAYER
	add_child(alert_layer)

	alert_label = Label.new()
	alert_label.visible = false
	alert_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alert_label.add_theme_font_size_override(&"font_size", 8)
	alert_label.add_theme_constant_override(&"outline_size", 3)
	alert_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	alert_layer.add_child(alert_label)

	# First child, so it draws behind the character.
	shadow = CharacterShadow.create(_get_shadow_info)
	shadow.visible = false
	add_child(shadow)
	move_child(shadow, 0)


func setup(friend_data: FriendData) -> void:
	data = friend_data

	if data == null:
		return

	texture_button.texture_normal = data.sprite
	texture_button.size = data.sprite.get_size()
	# Only visible pixels are clickable.
	var mask := BitMap.new()
	mask.create_from_image_alpha(data.sprite.get_image())
	texture_button.texture_click_mask = mask

	update_appearance()
	start_animation()


func update_appearance() -> void:
	if data == null:
		return

	shadow.visible = data.unlocked

	if data.is_in_crisis():
		texture_button.modulate = CRISIS_TINT
	elif data.unlocked:
		texture_button.modulate = Color.WHITE
	else:
		texture_button.modulate = Color(0.35, 0.35, 0.35, 1.0)


# The button keeps the texture's own size, so feet are in texture pixels.
func _get_shadow_info() -> Array:
	var texture := texture_button.texture_normal

	if texture == null:
		return [null, Vector2.ZERO, Vector2.ONE]

	var used := texture.get_image().get_used_rect()
	var fit := texture_button.size / texture.get_size()
	var feet := Vector2(used.get_center().x, used.end.y) * fit
	return [texture, texture_button.position + feet, fit]


func show_alert(time_left: float) -> void:
	var pop_in := not alert_label.visible

	alert_label.text = "! %d" % ceili(time_left)
	alert_label.add_theme_color_override(
		&"font_color",
		ALERT_URGENT_COLOR if time_left <= ALERT_URGENT_SECONDS else ALERT_COLOR
	)
	alert_label.visible = true
	z_index = ALERT_Z_INDEX
	_follow_seat()
	alert_label.size = alert_label.get_minimum_size()
	alert_label.position = Vector2(
		(texture_button.size.x - alert_label.size.x) / 2.0 + texture_button.position.x,
		-alert_label.size.y
	)

	if pop_in:
		alert_label.pivot_offset = alert_label.size / 2.0
		alert_label.scale = Vector2.ZERO
		alert_label.modulate.a = 0.0
		var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(alert_label, "scale", Vector2.ONE, 0.2)
		tween.tween_property(alert_label, "modulate:a", 1.0, 0.15)


# Floating "-Mood" with a sad face, shown when an alert runs out unanswered.
func show_mood_loss() -> void:
	_spawn_popup("-Mood", ALERT_URGENT_COLOR, 8, MOOD_LOSS_TIME, MOOD_LOSS_ICON)


# Bigger "CRISIS!" popup plus a short shake, for a friend whose mood just hit zero.
func show_crisis() -> void:
	_spawn_popup("CRISIS!", CRISIS_COLOR, CRISIS_FONT_SIZE, CRISIS_POPUP_TIME)
	_shake()


# Floating "-5s" for a friend whose QTE timers just shrank.
func show_time_penalty(seconds: float) -> void:
	_spawn_popup("-%ds" % roundi(seconds), TIME_PENALTY_COLOR, 8, CRISIS_POPUP_TIME)


func _spawn_popup(text: String, color: Color, font_size: int, time: float, icon_texture: Texture2D = null) -> void:
	var popup := HBoxContainer.new()
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.add_theme_constant_override(&"separation", 1)
	popup.z_index = ALERT_Z_INDEX

	if icon_texture != null:
		var icon := TextureRect.new()
		icon.texture = icon_texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = MOOD_LOSS_ICON_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		popup.add_child(icon)

	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_constant_override(&"outline_size", 3)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_color_override(&"font_color", color)
	popup.add_child(label)

	_follow_seat()
	alert_layer.add_child(popup)
	popup.size = popup.get_minimum_size()

	var start := Vector2(
		(texture_button.size.x - popup.size.x) / 2.0 + texture_button.position.x,
		-popup.size.y - _active_popups * POPUP_STACK_STEP
	)
	popup.position = start
	_active_popups += 1

	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(popup, "position:y", start.y - POPUP_RISE, time)
	tween.tween_property(popup, "modulate:a", 0.0, time * 0.4).set_delay(time * 0.6)
	tween.chain().tween_callback(_free_popup.bind(popup))


func _free_popup(popup: Control) -> void:
	_active_popups = maxi(_active_popups - 1, 0)
	popup.queue_free()


func _shake() -> void:
	if _shake_tween != null:
		_shake_tween.kill()

	var rest_x := texture_button.position.x
	_shake_tween = create_tween()

	for offset: float in [SHAKE_OFFSET, -SHAKE_OFFSET, SHAKE_OFFSET, -SHAKE_OFFSET, 0.0]:
		_shake_tween.tween_property(texture_button, "position:x", rest_x + offset, SHAKE_STEP_TIME)


# The layer ignores its parent's transform, so line its origin up with the seat.
func _follow_seat() -> void:
	alert_layer.offset = get_global_transform_with_canvas().origin


func hide_alert() -> void:
	alert_label.visible = false
	z_index = 0


func start_animation() -> void:
	var showing_sprite_1 := true
	
	while true:
		await get_tree().create_timer(randf_range(1.0, 3.0)).timeout

		if data == null:
			return

		showing_sprite_1 = !showing_sprite_1

		if showing_sprite_1:
			texture_button.texture_normal = data.sprite
		else:
			texture_button.texture_normal = data.sprite2


func _on_pressed() -> void:
	print("CLICKED FRIEND: ", data.friend_name)
	friend_clicked.emit(self)
