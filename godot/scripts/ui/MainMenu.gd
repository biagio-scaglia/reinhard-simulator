extends Control
## Start Menu for Reinhard Simulator with live animated Reinhard preview:
## god-ray backdrop, entrance animation and a rotating showcase of his skills.

const ARENA_SCENE := "res://scenes/Main.tscn"
const SHOWCASE_SKILLS := ["attack1", "skill1", "skill2", "skill5", "cast"]

@onready var play_btn: Button = $LeftPanel/Margin/VBox/PlayButton
@onready var options_btn: Button = $LeftPanel/Margin/VBox/OptionsButton
@onready var quit_btn: Button = $LeftPanel/Margin/VBox/QuitButton
@onready var options_menu: Control = $OptionsMenu
@onready var title_lbl: Label = $LeftPanel/Margin/VBox/Title
@onready var showcase: ReinhardController = $ShowcaseReinhard

var _rays: Node2D = null
var _showcase_index := 0
var _showcase_home_x := 0.0


func _ready() -> void:
	SimSettings.load_once()
	theme = LugunicaTheme.get_theme()
	MusicManager.ensure_playing(get_tree(), "menu")
	options_menu.visible = false
	options_menu.closed.connect(_on_options_closed)
	play_btn.pressed.connect(_on_play_pressed)
	options_btn.pressed.connect(_on_options_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	if OS.has_feature("mobile") or OS.has_feature("web"):
		quit_btn.visible = false  # Android handles leaving the app itself
	play_btn.grab_focus()
	ButtonFX.decorate(self)

	LugunicaTheme.use_title_font(title_lbl)
	_build_god_rays()
	_add_emblem()
	_animate_title()
	_start_showcase()


func _notification(what: int) -> void:
	# Android back button: close options, otherwise leave the app.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if options_menu.visible:
			options_menu.visible = false
			_on_options_closed()
		else:
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and options_menu.visible:
		options_menu.visible = false
		_on_options_closed()
		get_viewport().set_input_as_handled()


func _build_god_rays() -> void:
	_rays = Node2D.new()
	_rays.position = showcase.position + Vector2(0, -150)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in range(10):
		var ray := Polygon2D.new()
		ray.material = add_mat
		var a := float(i) / 10.0 * TAU
		var w := randf_range(0.06, 0.14)
		var length := randf_range(420.0, 620.0)
		ray.polygon = PackedVector2Array([Vector2.ZERO,
			Vector2(cos(a - w), sin(a - w)) * length, Vector2(cos(a + w), sin(a + w)) * length])
		ray.vertex_colors = PackedColorArray([Color(1.0, 0.9, 0.6, 0.12), Color(1.0, 0.85, 0.5, 0.0), Color(1.0, 0.85, 0.5, 0.0)])
		_rays.add_child(ray)
	# soft halo
	var halo := Polygon2D.new()
	halo.material = add_mat
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.append(Vector2.ZERO)
	cols.append(Color(1.0, 0.92, 0.7, 0.28))
	for i in range(33):
		var a := float(i) / 32.0 * TAU
		pts.append(Vector2(cos(a), sin(a)) * 230.0)
		cols.append(Color(1.0, 0.85, 0.5, 0.0))
	var idx := PackedInt32Array()
	for i in range(1, 33):
		idx.append_array([0, i, i + 1])
	halo.polygon = pts
	halo.vertex_colors = cols
	halo.polygons = [idx]
	_rays.add_child(halo)
	add_child(_rays)
	move_child(_rays, showcase.get_index())  # behind Reinhard
	var tw := _rays.create_tween().set_loops()
	tw.tween_property(_rays, "rotation", TAU, 60.0).from(0.0)


## Winged-sword crest floating above the menu panel like a seal.
func _add_emblem() -> void:
	var panel: Control = $LeftPanel
	var emblem := TextureRect.new()
	emblem.texture = load("res://assets/ui/emblem.svg")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.size = Vector2(170, 170)
	add_child(emblem)
	await get_tree().process_frame  # panel rect is final after the first layout pass
	var rect := panel.get_global_rect()
	emblem.position = Vector2(rect.get_center().x - 85.0, rect.position.y - 128.0)
	var tw := emblem.create_tween().set_loops()
	tw.tween_property(emblem, "position:y", emblem.position.y - 6.0, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(emblem, "position:y", emblem.position.y, 1.8).set_trans(Tween.TRANS_SINE)


func _animate_title() -> void:
	title_lbl.pivot_offset = title_lbl.size * 0.5
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.95, 0.55, 0.2, 0.45))
	title_lbl.add_theme_constant_override("shadow_offset_x", 0)
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	var tw := title_lbl.create_tween().set_loops()
	tw.tween_property(title_lbl, "modulate", Color(1.15, 1.08, 0.9), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(title_lbl, "modulate", Color.WHITE, 1.6).set_trans(Tween.TRANS_SINE)


func _start_showcase() -> void:
	_showcase_home_x = showcase.position.x
	showcase.sfx_muted = true  # keep the menu calm: music only
	showcase.play_action("in")
	var timer := Timer.new()
	timer.wait_time = 5.5
	timer.autostart = true
	timer.timeout.connect(_next_showcase_move)
	add_child(timer)


func _next_showcase_move() -> void:
	if options_menu.visible:
		return
	# Root motion moves him around: walk him back home before each demo.
	showcase.position.x = _showcase_home_x
	showcase.request_action(SHOWCASE_SKILLS[_showcase_index % SHOWCASE_SKILLS.size()])
	_showcase_index += 1


func _on_play_pressed() -> void:
	SceneFader.change_scene(get_tree(), ARENA_SCENE)


func _on_options_pressed() -> void:
	options_menu.visible = true


func _on_options_closed() -> void:
	play_btn.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
