class_name EnemyBase
extends Node2D
## Anti-stress animated enemy with 4x4 spritesheet state machine
## (Row 0: Idle, Row 1: Move/Wobble, Row 2: Hit, Row 3: Death),
## HP bar with damage trail, knockback, hit flash, and floating damage numbers.

signal defeated(enemy: EnemyBase)

enum EnemyType { DUMMY, SLIME, CULTIST, KNIGHT }
enum AnimState { IDLE, MOVE, HIT, DEATH }

const ENEMY_CONFIG := {
	EnemyType.DUMMY: {
		"name": "Training Dummy",
		"tex": "res://assets/sprites/enemies/dummy_sheet.png",
		"hp": 600,
		"speed": 0.0,
		"offset_y": -70.0,
		"hp_y": -152.0,
		"spark": Color(0.98, 0.85, 0.42),
	},
	EnemyType.SLIME: {
		"name": "Mana Slime",
		"tex": "res://assets/sprites/enemies/slime_sheet.png",
		"hp": 140,
		"speed": 75.0,
		"offset_y": -44.0,
		"hp_y": -104.0,
		"spark": Color(0.45, 0.85, 1.0),
	},
	EnemyType.CULTIST: {
		"name": "Witch Cultist",
		"tex": "res://assets/sprites/enemies/cultist_sheet.png",
		"hp": 220,
		"speed": 58.0,
		"offset_y": -70.0,
		"hp_y": -152.0,
		"spark": Color(0.9, 0.42, 0.98),
	},
	EnemyType.KNIGHT: {
		"name": "Royal Knight",
		"tex": "res://assets/sprites/enemies/knight_sheet.png",
		"hp": 320,
		"speed": 65.0,
		"offset_y": -70.0,
		"hp_y": -158.0,
		"spark": Color(0.85, 0.92, 1.0),
	},
}

const DAMAGE_NUMBER_SCENE := preload("res://scenes/ui/DamageNumber.tscn")
const HIT_FLASH_SHADER := preload("res://assets/shaders/hit_flash.gdshader")

@export var enemy_type: EnemyType = EnemyType.DUMMY

@onready var sprite: Sprite2D = $Sprite2D
@onready var name_label: Label = $HPBarBG/NameLabel
@onready var hp_bg: ColorRect = $HPBarBG
@onready var hp_trail: ColorRect = $HPBarBG/HPBarTrail
@onready var hp_fill: ColorRect = $HPBarBG/HPBarFill
@onready var hit_sparks: CPUParticles2D = $HitSparks

var max_hp: int = 200
var hp: int = 200
var move_speed: float = 0.0
var target_node: Node2D = null

var _anim_state: AnimState = AnimState.IDLE
var _anim_frame: int = 0
var _anim_timer: float = 0.0
var _vel_x: float = 0.0
var _vel_y: float = 0.0
var _ground_y: float = 490.0
var _flash_timer: float = 0.0
var _flash_mat: ShaderMaterial = null
var _is_dead: bool = false

## Minimum horizontal spacing kept between living enemies so they do not stack.
const SEPARATION_DIST := 64.0


func _ready() -> void:
	_ground_y = position.y
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	sprite.material = _flash_mat
	configure(enemy_type)
	_play_spawn_in()


func _play_spawn_in() -> void:
	var base_spark: Color = ENEMY_CONFIG[enemy_type]["spark"]
	CombatVFX.spawn_ring(get_parent(), global_position + Vector2(0, -6), 10.0, 70.0, Color(base_spark, 0.8), 0.35)
	CombatVFX.spawn_dust_puff(get_parent(), global_position, 8, 50.0)
	modulate.a = 0.0
	sprite.scale = Vector2(0.6, 1.5)
	if _flash_mat:
		_flash_mat.set_shader_parameter("flash_amount", 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	tw.tween_method(func(v: float): if _flash_mat: _flash_mat.set_shader_parameter("flash_amount", v), 1.0, 0.0, 0.35)


func configure(p_type: EnemyType) -> void:
	enemy_type = p_type
	var cfg: Dictionary = ENEMY_CONFIG[enemy_type]
	max_hp = int(cfg["hp"])
	hp = max_hp
	move_speed = float(cfg["speed"])

	var tex := load(str(cfg["tex"])) as Texture2D
	if tex != null:
		sprite.texture = tex
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position.y = float(cfg["offset_y"])
	hp_bg.position.y = float(cfg["hp_y"])
	if name_label:
		name_label.text = str(cfg["name"])
	_set_anim_state(AnimState.IDLE)
	_update_hp_bar(true)


func _process(delta: float) -> void:
	_update_animation(delta)

	if _is_dead:
		return

	# Smooth HP trail catchup
	hp_trail.size.x = lerpf(hp_trail.size.x, hp_fill.size.x, clampf(delta * 6.0, 0.0, 1.0))

	# Gentle approach toward Reinhard (anti-stress: enemies never hurt you)
	var is_moving := false
	if move_speed > 0.0 and target_node != null and absf(_vel_x) < 25.0 and _anim_state != AnimState.HIT:
		var dx := target_node.position.x - position.x
		if absf(dx) > 95.0:
			var dir := signf(dx)
			position.x += dir * move_speed * delta
			sprite.flip_h = dir > 0.0
			is_moving = true

	if _anim_state != AnimState.HIT:
		_set_anim_state(AnimState.MOVE if is_moving else AnimState.IDLE)

	_apply_separation(delta)

	# Knockback & gravity
	if absf(_vel_x) > 1.0:
		position.x = clampf(position.x + _vel_x * delta, 70.0, 1210.0)
		_vel_x = lerpf(_vel_x, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	else:
		_vel_x = 0.0

	if position.y < _ground_y or _vel_y < 0.0:
		_vel_y += 1500.0 * delta
		position.y += _vel_y * delta
		if position.y >= _ground_y:
			position.y = _ground_y
			_vel_y = 0.0

	sprite.scale = sprite.scale.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_mat:
			_flash_mat.set_shader_parameter("flash_amount", clampf(_flash_timer / 0.10, 0.0, 1.0))
		if _flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
			if _flash_mat:
				_flash_mat.set_shader_parameter("flash_amount", 0.0)


func is_dead() -> bool:
	return _is_dead


func _apply_separation(delta: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var push := 0.0
	for other in parent.get_children():
		if other == self or not (other is EnemyBase) or (other as EnemyBase)._is_dead:
			continue
		var dx := position.x - (other as Node2D).position.x
		var adx := absf(dx)
		if adx < SEPARATION_DIST:
			# Deterministic tie-break when two enemies share the same x.
			var dir := signf(dx) if adx > 0.01 else (1.0 if get_index() > other.get_index() else -1.0)
			push += dir * (SEPARATION_DIST - adx)
	if push != 0.0:
		position.x = clampf(position.x + push * clampf(delta * 6.0, 0.0, 1.0), 70.0, 1210.0)


func take_hit(damage: int, knockback_dir: float, heavy: bool = false, crit: bool = false) -> void:
	if _is_dead:
		return

	hp = maxi(0, hp - damage)
	_update_hp_bar(false)

	if _flash_mat:
		_flash_mat.set_shader_parameter("flash_color", Color(1.0, 0.92, 0.55, 1.0) if heavy else Color(1.0, 0.97, 0.92, 1.0))
		_flash_mat.set_shader_parameter("flash_amount", 1.0 if heavy else 0.85)
	_flash_timer = 0.11 if heavy else 0.08
	sprite.scale = Vector2(1.26, 0.78) if heavy else Vector2(1.14, 0.88)
	_set_anim_state(AnimState.HIT, true)

	var base_spark: Color = ENEMY_CONFIG[enemy_type]["spark"]
	var impact_pos := global_position + Vector2(0.0, float(ENEMY_CONFIG[enemy_type]["offset_y"]))
	CombatVFX.spawn_slash_impact(get_parent(), impact_pos, knockback_dir, heavy, base_spark)

	if hit_sparks:
		hit_sparks.position.y = float(ENEMY_CONFIG[enemy_type]["offset_y"])
		hit_sparks.amount = 22 if heavy else 14
		hit_sparks.color = Color(1.0, 0.9, 0.45) if heavy else base_spark
		hit_sparks.restart()
		hit_sparks.emitting = true

	var kb_mult := 0.25 if enemy_type == EnemyType.DUMMY else 1.0
	_vel_x = knockback_dir * (400.0 if heavy else 220.0) * kb_mult
	if heavy and enemy_type != EnemyType.DUMMY:
		_vel_y = -230.0

	if SimSettings.damage_numbers:
		var popup := DAMAGE_NUMBER_SCENE.instantiate()
		get_parent().add_child(popup)
		popup.global_position = global_position + Vector2(randf_range(-22.0, 22.0), float(ENEMY_CONFIG[enemy_type]["hp_y"]) - 22.0)
		popup.setup(damage, heavy, crit)

	if hp <= 0:
		_die()


func _set_anim_state(new_state: AnimState, restart: bool = false) -> void:
	if _anim_state == new_state and not restart:
		return
	_anim_state = new_state
	_anim_frame = 0
	_anim_timer = 0.0
	sprite.frame = int(_anim_state) * 4


func _update_animation(delta: float) -> void:
	var fps := 14.0 if (_anim_state == AnimState.HIT or _anim_state == AnimState.DEATH) else 7.0
	_anim_timer += delta
	if _anim_timer < 1.0 / fps:
		return
	_anim_timer = 0.0
	_anim_frame += 1

	if _anim_frame >= 4:
		if _anim_state == AnimState.DEATH:
			_anim_frame = 3
		elif _anim_state == AnimState.HIT:
			_set_anim_state(AnimState.IDLE, true)
			return
		else:
			_anim_frame = 0

	sprite.frame = int(_anim_state) * 4 + _anim_frame


func _update_hp_bar(instant: bool) -> void:
	var ratio := clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	hp_fill.size.x = 60.0 * ratio
	if instant:
		hp_trail.size.x = hp_fill.size.x


func _die() -> void:
	_is_dead = true
	hp_bg.visible = false
	_set_anim_state(AnimState.DEATH, true)
	var base_spark: Color = ENEMY_CONFIG[enemy_type]["spark"]
	var death_pos := global_position + Vector2(0.0, float(ENEMY_CONFIG[enemy_type]["offset_y"]))
	CombatVFX.spawn_ring(get_parent(), death_pos, 14.0, 74.0, Color(base_spark.r, base_spark.g, base_spark.b, 0.85), 0.28)
	CombatVFX.spawn_death_burst(get_parent(), death_pos, base_spark)
	defeated.emit(self)
	# Flash white, then dissolve upward into motes.
	if _flash_mat:
		_flash_mat.set_shader_parameter("flash_color", Color(1.0, 1.0, 1.0, 1.0))
	var tween := create_tween()
	tween.tween_interval(0.32)
	tween.set_parallel(true)
	tween.tween_method(func(v: float): if _flash_mat: _flash_mat.set_shader_parameter("flash_amount", v), 0.0, 1.0, 0.18)
	tween.tween_property(sprite, "scale", Vector2(0.7, 1.25), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.22)
	tween.chain().tween_callback(queue_free)
