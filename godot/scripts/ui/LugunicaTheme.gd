class_name LugunicaTheme
extends RefCounted
## Programmatic Royal Lugunica UI Theme (midnight indigo, royal crimson, antique gold).

static var _cached_theme: Theme = null
static var _title_font: Font = null
static var _body_font: Font = null

const CINZEL_PATH := "res://assets/fonts/Cinzel.ttf"
const BODY_PATH := "res://assets/fonts/AlegreyaSans-Bold.ttf"


## Cinzel (Bold weight): titles, buttons, numbers. Falls back to the body font for
## glyphs Cinzel lacks (e.g. arrows).
static func title_font() -> Font:
	if _title_font == null:
		var fv := FontVariation.new()
		fv.base_font = load(CINZEL_PATH)
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
		fv.fallbacks = [body_font()]
		_title_font = fv
	return _title_font


## Alegreya Sans Bold: readable body text on small phone screens.
static func body_font() -> Font:
	if _body_font == null:
		_body_font = load(BODY_PATH)
	return _body_font


## Applies the title font to a label/button.
static func use_title_font(c: Control) -> void:
	c.add_theme_font_override("font", title_font())


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 18
	t.set_font("font", "Button", title_font())
	t.set_font("font", "CheckButton", body_font())

	# Panels: deep midnight indigo + antique gold border + soft drop shadow
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.068, 0.075, 0.138, 0.94)
	panel_sb.border_color = Color(0.85, 0.69, 0.34, 0.95)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(8)
	panel_sb.shadow_color = Color(0.01, 0.01, 0.03, 0.55)
	panel_sb.shadow_size = 8
	panel_sb.shadow_offset = Vector2(0, 4)
	panel_sb.content_margin_left = 12
	panel_sb.content_margin_right = 12
	panel_sb.content_margin_top = 10
	panel_sb.content_margin_bottom = 10
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	# Buttons: beveled royal indigo + gold trim
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.125, 0.145, 0.26, 0.96)
	btn_normal.border_color = Color(0.55, 0.45, 0.25, 0.9)
	btn_normal.set_border_width_all(2)
	btn_normal.border_width_bottom = 3
	btn_normal.set_corner_radius_all(6)
	btn_normal.shadow_color = Color(0.01, 0.01, 0.03, 0.35)
	btn_normal.shadow_size = 4
	btn_normal.shadow_offset = Vector2(0, 2)
	btn_normal.content_margin_left = 14
	btn_normal.content_margin_right = 14
	btn_normal.content_margin_top = 7
	btn_normal.content_margin_bottom = 7
	# Slanted "royal blade" silhouette with an inner gold edge glow.
	btn_normal.skew = Vector2(0.16, 0.0)
	btn_normal.border_blend = false
	btn_normal.anti_aliasing = true
	btn_normal.expand_margin_left = 2
	btn_normal.expand_margin_right = 2
	t.set_stylebox("normal", "Button", btn_normal)

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.19, 0.23, 0.40, 1.0)
	btn_hover.border_color = Color(0.96, 0.82, 0.44, 1.0)
	btn_hover.shadow_color = Color(0.95, 0.72, 0.3, 0.35)
	btn_hover.shadow_size = 8
	btn_hover.shadow_offset = Vector2.ZERO
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("focus", "Button", btn_hover)

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color(0.42, 0.14, 0.24, 1.0)
	btn_pressed.border_color = Color(1.0, 0.88, 0.52, 1.0)
	btn_pressed.border_width_bottom = 2
	btn_pressed.shadow_color = Color(0.9, 0.25, 0.3, 0.45)
	btn_pressed.shadow_size = 10
	btn_pressed.shadow_offset = Vector2.ZERO
	t.set_stylebox("pressed", "Button", btn_pressed)

	# HSeparator: subtle gold filigree rule
	var sep_sb := StyleBoxLine.new()
	sep_sb.color = Color(0.84, 0.68, 0.34, 0.45)
	sep_sb.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep_sb)

	# HSlider: midnight track + gold fill
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.09, 0.10, 0.18, 1.0)
	slider_bg.border_color = Color(0.45, 0.38, 0.22, 0.7)
	slider_bg.set_border_width_all(1)
	slider_bg.set_corner_radius_all(4)
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", slider_bg)

	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = Color(0.85, 0.69, 0.34, 0.95)
	slider_fill.set_corner_radius_all(4)
	t.set_stylebox("grabber_area", "HSlider", slider_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)

	# Typography colors
	t.set_color("font_color", "Button", Color(0.93, 0.94, 0.98))
	t.set_color("font_outline_color", "Button", Color(0.03, 0.03, 0.07))
	t.set_constant("outline_size", "Button", 3)
	t.set_color("font_focus_color", "Button", Color(1.0, 0.93, 0.68))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.93, 0.68))
	t.set_color("font_pressed_color", "Button", Color(1.0, 1.0, 1.0))
	t.set_color("font_color", "Label", Color(0.90, 0.92, 0.97))
	t.set_color("font_color", "CheckButton", Color(0.90, 0.92, 0.97))
	t.set_color("font_hover_color", "CheckButton", Color(1.0, 0.93, 0.68))

	_cached_theme = t
	return _cached_theme
