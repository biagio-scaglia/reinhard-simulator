class_name Cinematics
extends CanvasLayer
## Cinematic overlays for the arena: intro cutscene (letterbox, camera push-in,
## Reinhard's entrance in a pillar of light, title card), the Sword Saint ultimate
## cut-in, and generic slide-in banners. Everything is built from code.

signal intro_finished

const GOLD := Color(1.0, 0.86, 0.48)
const GOLD_DIM := Color(0.85, 0.69, 0.34)
const BAR_H := 92.0

var _bar_top: ColorRect
var _bar_bot: ColorRect
var _skip_hint: Label
var _intro_tween: Tween = null
var _intro_running := false
var _main: Node = null


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_bar_top = _make_bar(true)
	_bar_bot = _make_bar(false)


func _make_bar(top: bool) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = Color(0.0, 0.0, 0.02, 1.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = Vector2(1280, BAR_H)
	bar.position = Vector2(0, -BAR_H if top else 720)
	add_child(bar)
	# thin gold rule on the inner edge
	var rule := ColorRect.new()
	rule.color = Color(GOLD_DIM, 0.8)
	rule.size = Vector2(1280, 2)
	rule.position = Vector2(0, BAR_H - 2 if top else 0)
	bar.add_child(rule)
	return bar


func is_playing_intro() -> bool:
	return _intro_running


# ------------------------------------------------------------------ intro
## main must expose `camera` and `_camera_base_pos`; reinhard is the controller.
func play_intro(main: Node, reinhard: ReinhardController) -> void:
	_main = main
	_intro_running = true
	var cam: Camera2D = main.camera
	var base_pos: Vector2 = main._camera_base_pos
	var focus := Vector2(reinhard.global_position.x, reinhard.global_position.y - 120.0)

	reinhard.visible = false
	cam.zoom = Vector2(1.45, 1.45)
	main._camera_base_pos = focus

	_skip_hint = _label("Tap to skip", 14, Color(1, 1, 1, 0.55))
	_skip_hint.add_theme_font_override("font", LugunicaTheme.body_font())
	_skip_hint.position = Vector2(1280 - 160, 720 - BAR_H + 34)
	_skip_hint.modulate.a = 0.0

	var tw := create_tween()
	_intro_tween = tw
	tw.set_parallel(true)
	tw.tween_property(_bar_top, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bar_bot, "position:y", 720.0 - BAR_H, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_skip_hint, "modulate:a", 1.0, 0.6).set_delay(0.6)
	tw.chain().tween_interval(0.25)
	# Reinhard's entrance animation: he materialises at ~1.03 s of "in".
	tw.chain().tween_callback(func():
		reinhard.visible = true
		reinhard.play_action("in")
	)
	tw.tween_callback(_light_pillar.bind(main, reinhard)).set_delay(0.95)
	# Slow push-out to the full courtyard while the title card plays.
	tw.chain().tween_interval(1.0)
	tw.chain().tween_callback(_title_card)
	tw.tween_property(cam, "zoom", Vector2.ONE, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(main, "_camera_base_pos", base_pos, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_interval(0.5)
	tw.chain().tween_callback(_end_intro)


func skip_intro() -> void:
	if not _intro_running:
		return
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	for c in get_children():
		if c != _bar_top and c != _bar_bot:
			c.queue_free()
	var reinhard: ReinhardController = _main.reinhard
	reinhard.visible = true
	_main.camera.zoom = Vector2.ONE
	_main._camera_base_pos = Vector2(640, 360)
	_end_intro()


func _end_intro() -> void:
	if not _intro_running:
		return
	_intro_running = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_bar_top, "position:y", -BAR_H, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_bar_bot, "position:y", 720.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if is_instance_valid(_skip_hint):
		tw.tween_property(_skip_hint, "modulate:a", 0.0, 0.2)
		tw.chain().tween_callback(_skip_hint.queue_free)
	intro_finished.emit()
	banner("THE DUEL BEGINS", "Lugunica Royal Courtyard", 1.6)


func _light_pillar(main: Node, reinhard: ReinhardController) -> void:
	var parent: Node = reinhard.get_parent()
	var pos := reinhard.global_position
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var beam := Polygon2D.new()
	beam.material = add_mat
	beam.z_index = 30
	beam.polygon = PackedVector2Array([Vector2(-46, -720), Vector2(46, -720), Vector2(30, 0), Vector2(-30, 0)])
	beam.vertex_colors = PackedColorArray([Color(1, 0.95, 0.75, 0.0), Color(1, 0.95, 0.75, 0.0),
		Color(1, 0.92, 0.65, 0.85), Color(1, 0.92, 0.65, 0.85)])
	beam.position = pos
	beam.scale = Vector2(0.15, 1.0)
	parent.add_child(beam)
	var tw := beam.create_tween()
	tw.tween_property(beam, "scale:x", 1.25, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(beam, "scale:x", 0.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(beam.queue_free)

	CombatVFX.spawn_ring(parent, pos + Vector2(0, -6), 20.0, 190.0, Color(1.0, 0.9, 0.55, 0.9), 0.5)
	CombatVFX.spawn_ring(parent, pos + Vector2(0, -70), 10.0, 120.0, Color(0.75, 0.9, 1.0, 0.8), 0.4)
	CombatVFX.spawn_dust_puff(parent, pos, 16, 110.0)
	CombatVFX.spawn_death_burst(parent, pos + Vector2(0, -60), Color(1.0, 0.85, 0.45))
	if main.has_method("request_shake"):
		main.request_shake(14.0)
	_flash(Color(1.0, 0.96, 0.85), 0.35, 0.4)


func _title_card() -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(1280, 720)
	add_child(root)

	# diagonal crimson band behind the name
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([Vector2(0, 150), Vector2(1280, 110), Vector2(1280, 220), Vector2(0, 260)])
	band.vertex_colors = PackedColorArray([Color(0.45, 0.06, 0.12, 0.0), Color(0.45, 0.06, 0.12, 0.85),
		Color(0.25, 0.03, 0.08, 0.85), Color(0.25, 0.03, 0.08, 0.0)])
	root.add_child(band)

	var line_top := ColorRect.new()
	line_top.color = GOLD
	line_top.size = Vector2(0, 2)
	line_top.position = Vector2(140, 132)
	root.add_child(line_top)
	var line_bot := ColorRect.new()
	line_bot.color = GOLD
	line_bot.size = Vector2(0, 2)
	line_bot.position = Vector2(140, 236)
	root.add_child(line_bot)

	var name_lbl := _label("REINHARD VAN ASTREA", 52, GOLD, root)
	name_lbl.position = Vector2(140, 142)
	name_lbl.add_theme_constant_override("outline_size", 10)
	name_lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.05))
	name_lbl.add_theme_color_override("font_shadow_color", Color(0.9, 0.35, 0.2, 0.5))
	name_lbl.add_theme_constant_override("shadow_offset_x", 4)
	name_lbl.add_theme_constant_override("shadow_offset_y", 4)
	var sub_lbl := _label("—  THE SWORD SAINT  —", 20, Color(0.92, 0.94, 1.0), root)
	sub_lbl.position = Vector2(146, 206)

	root.modulate.a = 0.0
	name_lbl.position.x -= 80
	sub_lbl.position.x += 80
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, 0.3)
	tw.tween_property(name_lbl, "position:x", 140.0, 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(sub_lbl, "position:x", 146.0, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(line_top, "size:x", 640.0, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(line_bot, "size:x", 520.0, 0.8).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.5)
	tw.chain().tween_property(root, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(root.queue_free)


# ------------------------------------------------------------------ ultimate cut-in
func ult_cutin(title: String = "SWORD SAINT'S JUDGMENT") -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(1280, 720)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.45)
	dim.size = Vector2(1280, 720)
	root.add_child(dim)

	# slanted band that sweeps across the screen
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([Vector2(-200, 300), Vector2(1480, 250), Vector2(1480, 400), Vector2(-200, 450)])
	band.color = Color(0.06, 0.07, 0.14, 0.95)
	root.add_child(band)
	var edge := Polygon2D.new()
	edge.polygon = PackedVector2Array([Vector2(-200, 296), Vector2(1480, 246), Vector2(1480, 252), Vector2(-200, 302)])
	edge.color = GOLD
	root.add_child(edge)
	var edge2 := Polygon2D.new()
	edge2.polygon = PackedVector2Array([Vector2(-200, 448), Vector2(1480, 398), Vector2(1480, 404), Vector2(-200, 454)])
	edge2.color = Color(0.85, 0.2, 0.25)
	root.add_child(edge2)

	# speed lines
	for i in range(16):
		var ln := ColorRect.new()
		ln.color = Color(1, 1, 1, randf_range(0.15, 0.45))
		ln.size = Vector2(randf_range(120, 380), 2)
		ln.position = Vector2(randf_range(-200, 1280), randf_range(270, 420))
		ln.rotation = -0.03
		root.add_child(ln)
		var lt := ln.create_tween()
		lt.tween_property(ln, "position:x", ln.position.x - 900.0, 0.9)

	var name_lbl := _label("REINHARD", 26, Color(0.75, 0.88, 1.0), root)
	name_lbl.position = Vector2(220, 296)
	name_lbl.rotation = -0.03
	var title_lbl := _label(title, 50, GOLD, root)
	title_lbl.position = Vector2(210, 328)
	title_lbl.rotation = -0.03
	title_lbl.add_theme_constant_override("outline_size", 10)
	title_lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.03, 0.05))

	root.position.x = 1280.0
	var tw := root.create_tween()
	tw.tween_property(root, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(title_lbl, "position:x", 250.0, 0.9)
	tw.tween_interval(0.55)
	tw.tween_property(root, "position:x", -1280.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)
	_flash(Color(1.0, 0.95, 0.8), 0.25, 0.25)


# ------------------------------------------------------------------ banners
## Slide-in banner across the upper middle of the screen.
func banner(title: String, subtitle: String = "", hold: float = 1.2, col: Color = GOLD) -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(1280, 720)
	add_child(root)

	var plate := Polygon2D.new()
	plate.polygon = PackedVector2Array([Vector2(240, 150), Vector2(1040, 150), Vector2(1000, 228), Vector2(280, 228)])
	plate.color = Color(0.05, 0.06, 0.12, 0.82)
	root.add_child(plate)
	for y in [150.0, 226.0]:
		var rule := ColorRect.new()
		rule.color = col
		rule.size = Vector2(720, 2)
		rule.position = Vector2(280, y)
		root.add_child(rule)

	var t := _label(title, 34, col, root)
	t.size = Vector2(1280, 50)
	t.position = Vector2(0, 156)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", 8)
	t.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.08))
	if subtitle != "":
		var s := _label(subtitle, 15, Color(0.85, 0.88, 0.98), root)
		s.size = Vector2(1280, 24)
		s.position = Vector2(0, 198)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	root.modulate.a = 0.0
	root.scale = Vector2(1.0, 0.2)
	root.pivot_offset = Vector2(640, 190)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, 0.18)
	tw.tween_property(root, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(root, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(root.queue_free)


# ------------------------------------------------------------------ helpers
func _label(text: String, size: int, col: Color, parent: Node = null) -> Label:
	var l := Label.new()
	LugunicaTheme.use_title_font(l)
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.08))
	l.add_theme_constant_override("outline_size", 5)
	(parent if parent else self).add_child(l)
	return l


func _flash(col: Color, alpha: float, duration: float) -> void:
	var f := ColorRect.new()
	f.color = Color(col, alpha)
	f.size = Vector2(1280, 720)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.0, duration)
	tw.tween_callback(f.queue_free)
