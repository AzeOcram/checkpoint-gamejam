extends Sprite2D
class_name CharacterShadow


# Floor shadow cast by the window light. DayLighting drives strength and length.
var get_texture_source: Callable
var feet: Dictionary = {}


static func create(source: Callable) -> CharacterShadow:
	var shadow := CharacterShadow.new()
	shadow.get_texture_source = source
	shadow.centered = false
	return shadow


func _process(_delta: float) -> void:
	# The source returns [texture, feet_position, scale].
	var info: Array = get_texture_source.call()
	texture = info[0]

	if texture == null:
		return

	if not feet.has(texture):
		var used := texture.get_image().get_used_rect()
		feet[texture] = Vector2(used.get_center().x, used.end.y)

	offset = -feet[texture]
	var draw_scale: Vector2 = info[2]
	# Flip onto the floor, leaning away from the nearest window.
	var lean: float = DayLighting.get_lean(get_parent().global_position.x + info[1].x)
	transform = Transform2D(
		Vector2(draw_scale.x, 0.0),
		Vector2(-lean, -DayLighting.shadow_length) * draw_scale.y,
		info[1]
	)
	self_modulate = Color(0.08, 0.05, 0.12, DayLighting.shadow_alpha)
