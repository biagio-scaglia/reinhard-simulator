class_name LugunicaTheme
extends RefCounted
## Programmatic Royal Lugunica UI Theme (midnight indigo + gold trim).

static var _cached_theme: Theme = null


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t := Theme.new()

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.075, 0.082, 0.145, 0.92)
	panel_sb.border_color = Color(0.84, 0.68, 0.34, 0.95)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(6)
	panel_sb.content_margin_left = 10
	panel_sb.content_margin_right = 10
	panel_sb.content_margin_top = 8
	panel_sb.content_margin_bottom = 8
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.14, 0.16, 0.28, 0.95)
	btn_normal.border_color = Color(0.54, 0.45, 0.25, 0.85)
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(5)
	btn_normal.content_margin_left = 12
	btn_normal.content_margin_right = 12
	btn_normal.content_margin_top = 6
	btn_normal.content_margin_bottom = 6
	t.set_stylebox("normal", "Button", btn_normal)

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.22, 0.26, 0.44, 1.0)
	btn_hover.border_color = Color(0.95, 0.80, 0.42, 1.0)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("focus", "Button", btn_hover)

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color(0.42, 0.16, 0.26, 1.0)
	btn_pressed.border_color = Color(1.0, 0.86, 0.50, 1.0)
	t.set_stylebox("pressed", "Button", btn_pressed)

	t.set_color("font_color", "Button", Color(0.93, 0.94, 0.98))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.93, 0.68))
	t.set_color("font_pressed_color", "Button", Color(1.0, 1.0, 1.0))
	t.set_color("font_color", "Label", Color(0.90, 0.92, 0.97))

	_cached_theme = t
	return _cached_theme
