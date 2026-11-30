extends Node2D
## Main anti-stress arena for Reinhard Simulator (Mobile Touch + Desktop).

const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"
const ENEMY_SCENE := preload("res://scenes/enemies/EnemyBase.tscn")

@onready var reinhard: ReinhardController = $Arena/Reinhard
@onready var enemies_root: Node2D = $Arena/Enemies
@onready var camera: Camera2D = $Camera2D
@onready var hud: Control = $HUD/Root
@onready var combo_label: Label = $HUD/Root/TopLeft/VBox/ComboLabel
@onready var total_hits_label: Label = $HUD/Root/TopLeft/VBox/TotalHitsLabel
@onready var defeated_label: Label = $HUD/Root/TopLeft/VBox/DefeatedLabel
@onready var touch_controls: Control = $HUD/Root/TouchControls
@onready var desktop_hint: Label = $HUD/Root/DesktopHint
@onready var pause_overlay: Control = $HUD/Root/PauseOverlay
@onready var options_menu: Control = $HUD/Root/OptionsMenu

var _shake_strength: float = 0.0
var _camera_base_pos: Vector2 = Vector2.ZERO
var _combo: int = 0
var _combo_timer: float = 0.0
var _total_hits: int = 0
var _defeated_count: int = 0
var _hitstop_timer: float = 0.0
var _skill_badges: Dictionary = {}
var _impact_flash: ColorRect = null
var _best_combo: int = 0
var _heavy_fx_cooldown: float = 0.0
var _spawn_generation: int = 0

const CRIT_CHANCE := 0.12
const CRIT_MULT := 1.6
## Minimum real-time gap between heavy hit-stops / screen flashes, so multi-hit
## skills (skill3 lands ~20 hits) do not strobe the screen.
const HEAVY_FX_INTERVAL := 0.22
const COMBO_TIERS := [[50, "LEGENDARY!", Color(1.0, 0.45, 0.35)], [25, "SWORD SAINT!", Color(1.0, 0.82, 0.35)],
		[12, "GREAT!", Color(0.75, 0.9, 1.0)], [5, "NICE!", Color(0.9, 0.92, 1.0)]]
## Skill bar captions: name + keyboard key.
const SKILL_CAPTIONS := {
	"attack1": "SLASH",
	"skill1": "GALE",
	"skill2": "REND",
	"skill3": "HEAVEN",
	"skill5": "SWORD\nSAINT",
	"cast": "CAST",
}

## Multitouch pad: touch index -> Button currently held by that finger.
var _touch_held: Dictionary = {}
var _pad_buttons: Array[Button] = []
var _pad_actions: Dictionary = {}
var _btn_left: Button = null
var _btn_right: Button = null

var cinematics: Cinematics = null
var _last_tier_banner: int = 0
var _combo_big: Label = null
var _combo_tier: Label = null
var _combo_box: VBoxContainer = null


func _ready() -> void:
	# Main must keep receiving input while paused (ESC to resume); the gameplay
	# nodes stay pausable explicitly.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for path in ["Arena", "AmbientMotes", "ArenaTiles", "Camera2D"]:
		var n := get_node_or_null(path)
		if n:
			n.process_mode = Node.PROCESS_MODE_PAUSABLE
	SimSettings.load_once()
	_best_combo = SimSettings.best_combo
	hud.theme = LugunicaTheme.get_theme()
	MusicManager.ensure_playing(get_tree(), "battle")
	_camera_base_pos = camera.position
	_create_vignette()
	_create_impact_flash()
	_create_combo_counter()
	pause_overlay.visible = false
	options_menu.visible = false
	_apply_touch_visibility()

	reinhard.camera_shake_requested.connect(_on_camera_shake_requested)
	reinhard.hit_triggered.connect(_on_hit_triggered)
	reinhard.action_changed.connect(_on_action_changed)
	options_menu.closed.connect(_on_options_closed)

	$HUD/Root/TopRight/SpawnDummyBtn.pressed.connect(func(): _spawn_enemy(EnemyBase.EnemyType.DUMMY, randf_range(220.0, 1060.0)))
	$HUD/Root/TopRight/SpawnSlimeBtn.pressed.connect(func(): _spawn_enemy(EnemyBase.EnemyType.SLIME, randf_range(160.0, 1120.0)))
	$HUD/Root/TopRight/SpawnCultistBtn.pressed.connect(func(): _spawn_enemy(EnemyBase.EnemyType.CULTIST, randf_range(160.0, 1120.0)))
	$HUD/Root/TopRight/SpawnKnightBtn.pressed.connect(func(): _spawn_enemy(EnemyBase.EnemyType.KNIGHT, randf_range(160.0, 1120.0)))
	$HUD/Root/TopRight/ClearBtn.pressed.connect(_clear_enemies)
	$HUD/Root/TopRight/PauseBtn.pressed.connect(_toggle_pause)

	$HUD/Root/PauseOverlay/Center/Panel/Margin/VBox/ResumeBtn.pressed.connect(_toggle_pause)
	$HUD/Root/PauseOverlay/Center/Panel/Margin/VBox/OptionsBtn.pressed.connect(_open_options)
	$HUD/Root/PauseOverlay/Center/Panel/Margin/VBox/MainMenuBtn.pressed.connect(_return_to_menu)

	# Virtual Mobile D-Pad
	var btn_left: Button = $HUD/Root/TouchControls/DPad/BtnLeft
	var btn_right: Button = $HUD/Root/TouchControls/DPad/BtnRight
	var btn_jump: Button = $HUD/Root/TouchControls/DPad/BtnJump
	var btn_dodge: Button = $HUD/Root/TouchControls/DPad/BtnDodge

	btn_left.button_down.connect(func(): reinhard.touch_move_dir = -1.0)
	btn_left.button_up.connect(func():
		if reinhard.touch_move_dir < 0.0:
			reinhard.touch_move_dir = 0.0
	)
	btn_right.button_down.connect(func(): reinhard.touch_move_dir = 1.0)
	btn_right.button_up.connect(func():
		if reinhard.touch_move_dir > 0.0:
			reinhard.touch_move_dir = 0.0
	)
	btn_jump.pressed.connect(func(): reinhard.jump())
	btn_dodge.pressed.connect(func(): reinhard.request_action("back"))

	# Virtual Action Pad (also works as clickable skill bar)
	_skill_badges = {
		"attack1": $HUD/Root/TouchControls/ActionPad/BtnAtk,
		"skill1": $HUD/Root/TouchControls/ActionPad/BtnS1,
		"skill2": $HUD/Root/TouchControls/ActionPad/BtnS2,
		"skill3": $HUD/Root/TouchControls/ActionPad/BtnS3,
		"skill5": $HUD/Root/TouchControls/ActionPad/BtnUlt,
		"cast": $HUD/Root/TouchControls/ActionPad/BtnCast,
	}
	for anim_key in _skill_badges.keys():
		var btn: Button = _skill_badges[anim_key]
		btn.pressed.connect(func(): reinhard.request_action(anim_key))
		btn.text = SKILL_CAPTIONS.get(anim_key, btn.text)
		btn.add_theme_font_size_override("font_size", 13 if anim_key != "attack1" else 16)

	# Round skill orbs with themed rings; the ultimate glows.
	var orb_colors := {
		"attack1": Color(1.0, 0.45, 0.35), "skill1": Color(0.45, 0.8, 1.0), "skill2": Color(0.55, 0.65, 1.0),
		"skill3": Color(0.75, 0.55, 1.0), "skill5": Color(1.0, 0.82, 0.35), "cast": Color(0.5, 1.0, 0.75),
	}
	for anim_key in _skill_badges.keys():
		var orb: Button = _skill_badges[anim_key]
		ButtonFX.style_skill_orb(orb, orb_colors[anim_key], anim_key in ["attack1", "skill5"])
	ButtonFX.pulse_glow(_skill_badges["skill5"])
	# Orb layout (ActionPad local coords): arc of skills around the big SLASH orb.
	var orb_layout := {
		"attack1": [Vector2(240, 76), 100.0], "skill5": [Vector2(250, -22), 84.0],
		"skill1": [Vector2(152, 100), 74.0], "skill2": [Vector2(156, 16), 74.0],
		"skill3": [Vector2(66, 100), 74.0], "cast": [Vector2(72, 16), 74.0],
	}
	for anim_key in orb_layout.keys():
		var o: Button = _skill_badges[anim_key]
		var side: float = orb_layout[anim_key][1]
		o.custom_minimum_size = Vector2(side, side)
		o.size = Vector2(side, side)
		o.position = orb_layout[anim_key][0]
	btn_jump.position = Vector2(46, -26)
	for dpad_btn in [btn_left, btn_right, btn_jump, btn_dodge]:
		ButtonFX.style_skill_orb(dpad_btn, Color(0.7, 0.78, 0.95))
	btn_left.text = "◀"
	btn_right.text = "▶"
	for arrow in [btn_left, btn_right]:
		arrow.add_theme_font_override("font", LugunicaTheme.body_font())
		arrow.add_theme_font_size_override("font_size", 44)
	ButtonFX.decorate(hud)

	# Pad buttons are driven by raw touches (see _input) so several fingers work at
	# once: Godot's Button only follows the single emulated mouse pointer.
	_pad_buttons = [btn_left, btn_right, btn_jump, btn_dodge]
	for b in _skill_badges.values():
		_pad_buttons.append(b)
	for b in _pad_buttons:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad_actions = {
		btn_jump: func(): reinhard.jump(),
		btn_dodge: func(): reinhard.request_action("back"),
	}
	for anim_key in _skill_badges.keys():
		_pad_actions[_skill_badges[anim_key]] = reinhard.request_action.bind(anim_key)
	_btn_left = btn_left
	_btn_right = btn_right

	# Gameplay buttons must never keep keyboard focus: Space is both "attack" and
	# ui_accept, so a focused "+ Slime" button would spawn a slime on every swing.
	for btn in find_children("*", "Button", true, false):
		if not pause_overlay.is_ancestor_of(btn) and not options_menu.is_ancestor_of(btn):
			(btn as Button).focus_mode = Control.FOCUS_NONE

	_update_stats_ui()

	# Intro cutscene; the opponents enter once it ends (or is skipped).
	cinematics = Cinematics.new()
	add_child(cinematics)
	cinematics.intro_finished.connect(_spawn_initial_lineup, CONNECT_ONE_SHOT)
	hud.visible = false
	cinematics.intro_finished.connect(func(): _fade_in_hud(), CONNECT_ONE_SHOT)
	cinematics.play_intro(self, reinhard)


func _spawn_initial_lineup() -> void:
	var lineup := [[EnemyBase.EnemyType.DUMMY, 280.0], [EnemyBase.EnemyType.SLIME, 860.0],
		[EnemyBase.EnemyType.CULTIST, 1000.0], [EnemyBase.EnemyType.KNIGHT, 1130.0]]
	for i in lineup.size():
		get_tree().create_timer(0.25 + i * 0.18, false).timeout.connect(func():
			_spawn_enemy(lineup[i][0], lineup[i][1])
		)


func _fade_in_hud() -> void:
	hud.visible = true
	hud.modulate.a = 0.0
	create_tween().tween_property(hud, "modulate:a", 1.0, 0.5)


func request_shake(amount: float) -> void:
	if SimSettings.screen_shake:
		_shake_strength = maxf(_shake_strength, amount)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_heavy_fx_cooldown -= delta / maxf(Engine.time_scale, 0.01)
	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta / maxf(Engine.time_scale, 0.01)
		if _hitstop_timer <= 0.0:
			Engine.time_scale = 1.0

	if _combo > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo = 0
			_last_tier_banner = 0
			_update_stats_ui()

	combo_label.scale = combo_label.scale.lerp(Vector2.ONE, clampf(delta * 12.0, 0.0, 1.0))
	if _combo_box:
		_combo_box.scale = _combo_box.scale.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))
		var target_a := 1.0 if _combo >= 2 else 0.0
		_combo_box.modulate.a = move_toward(_combo_box.modulate.a, target_a, delta * (8.0 if target_a > 0.0 else 2.5))

	if _shake_strength > 0.01 and SimSettings.screen_shake:
		_shake_strength = lerpf(_shake_strength, 0.0, clampf(delta * 10.0, 0.0, 1.0))
		camera.position = _camera_base_pos + Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		_shake_strength = 0.0
		camera.position = _camera_base_pos


func _input(event: InputEvent) -> void:
	if get_tree().paused or (cinematics and cinematics.is_playing_intro()):
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			var btn := _pad_button_at(st.position)
			if btn:
				_touch_held[st.index] = btn
				_press_pad(btn)
				get_viewport().set_input_as_handled()
		elif _touch_held.has(st.index):
			_release_pad(_touch_held[st.index])
			_touch_held.erase(st.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		# Sliding a finger between ◀ and ▶ switches direction without lifting.
		var sd := event as InputEventScreenDrag
		if _touch_held.has(sd.index):
			var now := _pad_button_at(sd.position)
			var was: Button = _touch_held[sd.index]
			if now != was and (now == _btn_left or now == _btn_right):
				_release_pad(was)
				_touch_held[sd.index] = now
				_press_pad(now)


func _pad_button_at(screen_pos: Vector2) -> Button:
	var hud_pos: Vector2 = hud.get_global_transform_with_canvas().affine_inverse() * screen_pos
	for b in _pad_buttons:
		if b.is_visible_in_tree() and b.get_global_rect().grow(6.0).has_point(hud_pos):
			return b
	return null


func _press_pad(btn: Button) -> void:
	ButtonFX._pop(btn, 0.9, 0.05)
	btn.modulate = Color(1.3, 1.25, 1.1)
	if btn == _btn_left:
		reinhard.touch_move_dir = -1.0
	elif btn == _btn_right:
		reinhard.touch_move_dir = 1.0
	elif _pad_actions.has(btn):
		(_pad_actions[btn] as Callable).call()


func _release_pad(btn: Button) -> void:
	ButtonFX._pop(btn, 1.0, 0.12, Tween.TRANS_BACK)
	btn.modulate = Color.WHITE
	if (btn == _btn_left and reinhard.touch_move_dir < 0.0) or (btn == _btn_right and reinhard.touch_move_dir > 0.0):
		reinhard.touch_move_dir = 0.0


func _notification(what: int) -> void:
	# Android back button: close options -> toggle pause.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if options_menu.visible:
			options_menu.visible = false
			pause_overlay.visible = true
		elif cinematics and cinematics.is_playing_intro():
			cinematics.skip_intro()
		else:
			_toggle_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and not get_tree().paused and is_node_ready():
		# Phone call / app switch: pause automatically.
		if not (cinematics and cinematics.is_playing_intro()):
			_toggle_pause()


func _unhandled_input(event: InputEvent) -> void:
	if cinematics and cinematics.is_playing_intro():
		var is_press: bool = (event is InputEventKey and event.pressed and not event.echo) \
				or (event is InputEventScreenTouch and event.pressed) \
				or (event is InputEventMouseButton and event.pressed)
		if is_press:
			cinematics.skip_intro()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if options_menu.visible:
			options_menu.visible = false
			pause_overlay.visible = true
			_apply_touch_visibility()
		else:
			_toggle_pause()
		return

	if get_tree().paused:
		return

	if event.is_action_pressed("attack"):
		reinhard.request_action("attack1")
	elif event.is_action_pressed("skill_1"):
		reinhard.request_action("skill1")
	elif event.is_action_pressed("skill_2"):
		reinhard.request_action("skill2")
	elif event.is_action_pressed("skill_3"):
		reinhard.request_action("skill3")
	elif event.is_action_pressed("skill_5"):
		reinhard.request_action("skill5")
	elif event.is_action_pressed("cast_action"):
		reinhard.request_action("cast")
	elif event.is_action_pressed("jump"):
		reinhard.jump()
	elif event.is_action_pressed("backstep"):
		reinhard.request_action("back")


func _apply_touch_visibility() -> void:
	# Mobile-only game: the touch pad is always on, no keyboard hints.
	touch_controls.visible = true
	desktop_hint.visible = false


func _on_action_changed(anim_name: String) -> void:
	if anim_name == "skill5" and cinematics:
		cinematics.ult_cutin()
	for k in _skill_badges.keys():
		var btn: Button = _skill_badges[k]
		btn.modulate = Color(1.25, 1.15, 0.75) if k == anim_name else Color.WHITE


func _spawn_enemy(p_type: EnemyBase.EnemyType, x_pos: float) -> void:
	var enemy := ENEMY_SCENE.instantiate() as EnemyBase
	enemy.enemy_type = p_type
	enemy.position = Vector2(x_pos, 490.0)
	enemy.target_node = reinhard
	enemy.defeated.connect(_on_enemy_defeated)
	enemies_root.add_child(enemy)


func _clear_enemies() -> void:
	_spawn_generation += 1  # cancels pending auto-respawns
	for child in enemies_root.get_children():
		child.queue_free()


func _on_enemy_defeated(enemy: EnemyBase) -> void:
	_defeated_count += 1
	_update_stats_ui()
	if not SimSettings.auto_respawn:
		return
	var e_type := enemy.enemy_type
	var gen := _spawn_generation
	# process_always = false: the respawn countdown freezes while paused.
	get_tree().create_timer(1.2, false).timeout.connect(func():
		if is_inside_tree() and SimSettings.auto_respawn and gen == _spawn_generation:
			var side_x := randf_range(140.0, 420.0) if randf() < 0.5 else randf_range(860.0, 1140.0)
			_spawn_enemy(e_type, side_x)
	)


func _on_hit_triggered(hit_world_pos: Vector2) -> void:
	var stats := reinhard.get_current_move_stats()
	var base_dmg: int = int(stats["damage"])
	var radius: float = float(stats["radius"])
	var heavy: bool = bool(stats["heavy"])
	var body_x: float = reinhard.get_body_world_position().x
	var facing: float = reinhard.get_facing_dir()
	var hit_any := false
	var crit_any := false

	if not heavy:
		CombatVFX.spawn_sword_arc(reinhard.get_parent(), Vector2(body_x, reinhard.global_position.y - 70.0), facing)

	for child in enemies_root.get_children():
		if not (child is EnemyBase):
			continue
		var enemy := child as EnemyBase
		if enemy.is_dead():
			continue
		var rel_x := enemy.global_position.x - body_x
		var in_range := absf(enemy.global_position.x - hit_world_pos.x) <= radius
		if heavy:
			# Heavy skills are area attacks around Reinhard too.
			in_range = in_range or absf(rel_x) <= radius * 0.75
		elif signf(rel_x) == -facing and absf(rel_x) > 60.0:
			# Light slashes only connect in front of him.
			in_range = false
		if not in_range:
			continue
		var kb_dir := signf(rel_x)
		if kb_dir == 0.0:
			kb_dir = facing
		var crit := randf() < CRIT_CHANCE
		var dmg: int = base_dmg + randi_range(-5, 12)
		if crit:
			dmg = int(dmg * CRIT_MULT)
			crit_any = true
		enemy.take_hit(dmg, kb_dir, heavy, crit)
		hit_any = true
		_combo += 1
		_total_hits += 1

	if hit_any:
		_combo_timer = 2.8
		combo_label.scale = Vector2(1.22, 1.22)
		for t in COMBO_TIERS:
			var need := int(t[0])
			if need >= 12 and _combo >= need and _last_tier_banner < need:
				_last_tier_banner = need
				cinematics.banner(str(t[1]), "%d HIT COMBO" % _combo, 0.7, t[2])
				break
		if _combo > _best_combo:
			_best_combo = _combo
			SimSettings.best_combo = _best_combo
		_update_stats_ui()
		_punch_combo_counter()
		if (heavy or crit_any) and _heavy_fx_cooldown <= 0.0:
			_heavy_fx_cooldown = HEAVY_FX_INTERVAL
			_shake_strength = maxf(_shake_strength, 9.0)
			Engine.time_scale = 0.08
			_hitstop_timer = 0.045 if crit_any else 0.035
			_trigger_impact_flash()
		elif not heavy and Engine.time_scale >= 1.0:
			# Tiny hit-stop on light hits for weight.
			Engine.time_scale = 0.2
			_hitstop_timer = maxf(_hitstop_timer, 0.02)


func _update_stats_ui() -> void:
	combo_label.text = "Combo: %d" % _combo
	total_hits_label.text = "Total Hits: %d   Best: %d" % [_total_hits, _best_combo]
	if _combo_big and _combo > 0:
		_combo_big.text = str(_combo)
		_combo_tier.text = ""
		for t in COMBO_TIERS:
			if _combo >= int(t[0]):
				_combo_tier.text = str(t[1])
				_combo_tier.add_theme_color_override("font_color", t[2])
				break
	defeated_label.text = "Defeated: %d" % _defeated_count


func _on_camera_shake_requested(intensity: float) -> void:
	if SimSettings.screen_shake:
		_shake_strength = maxf(_shake_strength, intensity * 18.0)


func _toggle_pause() -> void:
	Engine.time_scale = 1.0
	_hitstop_timer = 0.0
	reinhard.touch_move_dir = 0.0
	for b in _touch_held.values():
		_release_pad(b)
	_touch_held.clear()
	var next_paused := not get_tree().paused
	get_tree().paused = next_paused
	pause_overlay.visible = next_paused


func _open_options() -> void:
	pause_overlay.visible = false
	options_menu.visible = true


func _on_options_closed() -> void:
	pause_overlay.visible = true
	_apply_touch_visibility()


func _create_impact_flash() -> void:
	_impact_flash = ColorRect.new()
	_impact_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_impact_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_flash.color = Color(1.0, 0.96, 0.85, 0.0)
	hud.add_child(_impact_flash)
	hud.move_child(_impact_flash, 0)


func _create_combo_counter() -> void:
	_combo_box = VBoxContainer.new()
	_combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_box.position = Vector2(1280 - 250, 150)
	_combo_box.size = Vector2(220, 150)
	_combo_box.pivot_offset = Vector2(110, 60)
	_combo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_combo_box.add_theme_constant_override("separation", -8)
	_combo_box.modulate.a = 0.0

	_combo_big = Label.new()
	LugunicaTheme.use_title_font(_combo_big)
	_combo_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_big.add_theme_font_size_override("font_size", 64)
	_combo_big.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	_combo_big.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.08))
	_combo_big.add_theme_constant_override("outline_size", 10)
	_combo_big.add_theme_color_override("font_shadow_color", Color(0.9, 0.3, 0.2, 0.55))
	_combo_big.add_theme_constant_override("shadow_offset_x", 3)
	_combo_big.add_theme_constant_override("shadow_offset_y", 4)
	_combo_box.add_child(_combo_big)

	var hits := Label.new()
	hits.text = "HITS"
	hits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hits.add_theme_font_size_override("font_size", 18)
	hits.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0))
	hits.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	hits.add_theme_constant_override("outline_size", 6)
	_combo_box.add_child(hits)

	_combo_tier = Label.new()
	LugunicaTheme.use_title_font(_combo_tier)
	_combo_tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_tier.add_theme_font_size_override("font_size", 22)
	_combo_tier.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.1))
	_combo_tier.add_theme_constant_override("outline_size", 7)
	_combo_box.add_child(_combo_tier)
	hud.add_child(_combo_box)
	hud.move_child(_combo_box, 2)


func _punch_combo_counter() -> void:
	if _combo_box:
		_combo_box.scale = Vector2(1.28, 1.28)
		_combo_box.rotation = randf_range(-0.05, 0.05)


func _create_vignette() -> void:
	var vignette := ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/vignette.gdshader")
	vignette.material = mat
	hud.add_child(vignette)
	hud.move_child(vignette, 0)


func _trigger_impact_flash() -> void:
	if _impact_flash == null:
		return
	_impact_flash.color.a = 0.14
	var tw := create_tween()
	tw.tween_property(_impact_flash, "color:a", 0.0, 0.14)


func _return_to_menu() -> void:
	SimSettings.save()
	Engine.time_scale = 1.0
	SceneFader.change_scene(get_tree(), MAIN_MENU_SCENE)
