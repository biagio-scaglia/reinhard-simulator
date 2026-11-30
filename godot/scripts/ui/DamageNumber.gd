extends Node2D
## Floating damage number popup with bouncy arc and fade.

@onready var label: Label = $Label

var _velocity: Vector2 = Vector2.ZERO
var _lifetime: float = 0.7
var _elapsed: float = 0.0


func setup(amount: int, is_heavy: bool = false, is_crit: bool = false) -> void:
	if label == null:
		label = get_node_or_null("Label") as Label
	if label == null:
		return
	label.text = str(amount)
	LugunicaTheme.use_title_font(label)
	if is_crit:
		label.text = "CRIT %d!" % amount
		label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.3))
		label.add_theme_font_size_override("font_size", 34)
		scale = Vector2(1.7, 1.7)
		_lifetime = 0.95
	elif is_heavy:
		label.text = "%d!" % amount
		label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
		label.add_theme_font_size_override("font_size", 30)
		scale = Vector2(1.45, 1.45)
	else:
		label.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
		label.add_theme_font_size_override("font_size", 21)
		scale = Vector2(1.18, 1.18)
	_velocity = Vector2(randf_range(-55.0, 55.0), randf_range(-225.0, -160.0))


func _process(delta: float) -> void:
	_elapsed += delta
	_velocity.y += 460.0 * delta
	position += _velocity * delta
	scale = scale.lerp(Vector2.ONE, clampf(delta * 10.0, 0.0, 1.0))

	if _elapsed >= _lifetime * 0.5:
		var fade_t := (_elapsed - _lifetime * 0.5) / (_lifetime * 0.5)
		modulate.a = clampf(1.0 - fade_t, 0.0, 1.0)

	if _elapsed >= _lifetime:
		queue_free()
