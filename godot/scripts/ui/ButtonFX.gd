class_name ButtonFX
extends RefCounted
## Button juice and skill-button styling shared by menus and HUD:
## hover/press scale pops and round "skill orb" styles with coloured rings.


## Adds hover / press scale animations to every Button under `root`.
static func decorate(root: Node) -> void:
	for node in root.find_children("*", "Button", true, false):
		var btn := node as Button
		if btn.has_meta("_fx"):
			continue
		btn.set_meta("_fx", true)
		btn.resized.connect(func(): btn.pivot_offset = btn.size * 0.5)
		btn.pivot_offset = btn.size * 0.5
		btn.mouse_entered.connect(func(): _pop(btn, 1.06, 0.12))
		btn.mouse_exited.connect(func(): _pop(btn, 1.0, 0.15))
		btn.focus_entered.connect(func(): _pop(btn, 1.05, 0.12))
		btn.focus_exited.connect(func(): _pop(btn, 1.0, 0.15))
		btn.button_down.connect(func(): _pop(btn, 0.92, 0.05))
		btn.button_up.connect(func(): _pop(btn, 1.04, 0.14, Tween.TRANS_BACK))


static func _pop(btn: Button, target: float, t: float, trans: int = Tween.TRANS_QUAD) -> void:
	if not btn.is_inside_tree():
		return
	var old: Tween = btn.get_meta("_fx_tween") if btn.has_meta("_fx_tween") else null
	if old and old.is_valid():
		old.kill()
	var tw := btn.create_tween()
	tw.tween_property(btn, "scale", Vector2(target, target), t).set_trans(trans).set_ease(Tween.EASE_OUT)
	btn.set_meta("_fx_tween", tw)


## Round skill orb: dark core, coloured ring, brighter ring on hover/press.
static func style_skill_orb(btn: Button, ring: Color, big: bool = false) -> void:
	var r := 60
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.06, 0.07, 0.13, 0.86)
	normal.border_color = Color(ring, 0.85)
	normal.set_border_width_all(4 if big else 3)
	normal.set_corner_radius_all(r)
	normal.shadow_color = Color(ring.r, ring.g, ring.b, 0.35)
	normal.shadow_size = 10 if big else 6
	normal.anti_aliasing = true
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.12, 0.14, 0.25, 0.92)
	hover.border_color = ring.lightened(0.35)
	hover.shadow_size = normal.shadow_size + 4
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(ring.r * 0.45, ring.g * 0.45, ring.b * 0.45, 0.95)
	pressed.border_color = Color(1, 1, 1, 1)
	pressed.shadow_size = normal.shadow_size + 8
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", ring.lightened(0.55))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.07))
	btn.add_theme_constant_override("outline_size", 4)
	# keep orbs perfectly round
	var side := maxf(btn.size.x, btn.size.y)
	btn.custom_minimum_size = Vector2(side, side)
	btn.size = Vector2(side, side)


## Slow glowing pulse on a styled orb (used for the ultimate).
static func pulse_glow(btn: Button) -> void:
	var sb := btn.get_theme_stylebox("normal") as StyleBoxFlat
	if sb == null:
		return
	var base := sb.shadow_size
	var tw := btn.create_tween().set_loops()
	tw.tween_method(func(v: float): sb.shadow_size = int(v), float(base), float(base + 10), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(v: float): sb.shadow_size = int(v), float(base + 10), float(base), 0.9).set_trans(Tween.TRANS_SINE)
