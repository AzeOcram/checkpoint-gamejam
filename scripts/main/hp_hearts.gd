extends Control
class_name HpHearts


# Row of hearts shown above the day plaque. Full hearts are HP left, grey hearts are HP lost.
# Losing HP (from any source) shakes the lost hearts, flashes them red and plays a sound.


const HEART_TEXTURE := preload("res://assets/ui/icons/HP heart.png")
const EMPTY_TEXTURE := preload("res://assets/ui/icons/Grey Heart.png")
# The textures are 20x18, so 10x9 is an exact half-size.
const HEART_SIZE := Vector2(10, 9)
const HEART_GAP := 1.0
const SHAKE_OFFSET := 1.5
const SHAKE_STEP_TIME := 0.04
const HIT_FLASH := Color(1.0, 0.3, 0.3, 1.0)
const FLASH_TIME := 0.35


var hearts: Array[TextureRect] = []
var last_hp: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	last_hp = Player.hp
	_rebuild()
	Player.hp_changed.connect(_on_hp_changed)


# Hearts are placed by hand, centered on this node's x, resting on its y.
func _rebuild() -> void:
	for heart in hearts:
		heart.queue_free()

	hearts.clear()

	var count: int = Player.max_hp
	var total_width: float = count * HEART_SIZE.x + maxi(count - 1, 0) * HEART_GAP

	for i in range(count):
		var heart := TextureRect.new()
		var rest_x: float = -total_width / 2.0 + i * (HEART_SIZE.x + HEART_GAP)

		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_SCALE
		heart.set_meta(&"rest_x", rest_x)
		add_child(heart)
		heart.size = HEART_SIZE
		heart.position = Vector2(rest_x, -HEART_SIZE.y)
		hearts.append(heart)

	_update_textures()


func _update_textures() -> void:
	for i in range(hearts.size()):
		hearts[i].texture = HEART_TEXTURE if i < Player.hp else EMPTY_TEXTURE


func _on_hp_changed() -> void:
	var old_hp: int = last_hp
	last_hp = Player.hp

	# Max HP upgrade: just redraw, no animation.
	if Player.max_hp != hearts.size():
		_rebuild()
		return

	_update_textures()

	if Player.hp >= old_hp:
		return

	SFX.play(&"hp_lost")

	for i in range(Player.hp, mini(old_hp, hearts.size())):
		_shake(hearts[i])


func _shake(heart: TextureRect) -> void:
	var rest_x: float = heart.get_meta(&"rest_x")
	var shake := heart.create_tween()

	for offset: float in [SHAKE_OFFSET, -SHAKE_OFFSET, SHAKE_OFFSET, -SHAKE_OFFSET, 0.0]:
		shake.tween_property(heart, "position:x", rest_x + offset, SHAKE_STEP_TIME)

	heart.create_tween().tween_property(heart, "modulate", Color.WHITE, FLASH_TIME).from(HIT_FLASH)
