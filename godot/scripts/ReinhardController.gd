class_name ReinhardController
extends Node2D
## Controls Reinhard's body skeleton (108437112), synchronized VFX (10843ef),
## horizontal walking, jumping, and ground shadow.

signal camera_shake_requested(intensity: float)
signal hit_triggered(world_pos: Vector2)
signal spine_event_logged(source: String, event_name: String, payload: String)
signal action_changed(anim_name: String)
signal facing_changed(facing_right: bool)

const VFX_MAP := {
	"attack1": "1-ataack1",
	"skill1": "1-skill1",
	"skill2": "1-skill2",
	"skill3": "1-skill3",
	"skill5": "2-skill5",
	"cast": "item",
}

const ACTION_ANIMS := ["attack1", "skill1", "skill2", "skill3", "skill5", "cast", "back", "in", "in2", "damage"]

## Spine bone that carries the root motion (body displacement) of each action.
const ROOT_MOTION_BONE := "MAIN"
## Actions that can always interrupt the current one (dodge cancel).
const CANCEL_ANYTIME := ["back"]

const MOVE_STATS := {
	"attack1": {"damage": 45, "radius": 200.0, "heavy": false},
	"skill1": {"damage": 65, "radius": 280.0, "heavy": false},
	"skill2": {"damage": 95, "radius": 360.0, "heavy": true},
	"skill3": {"damage": 55, "radius": 440.0, "heavy": true},
	"skill5": {"damage": 140, "radius": 560.0, "heavy": true},
}

const SFX_FILES := {
	"cri_se_swish_middlesword": "res://assets/audio/sword_swish.wav",
	"cri_se_battle_skill_swish": "res://assets/audio/skill_swish.wav",
	"cri_se_battle_skill_shot": "res://assets/audio/skill_shot.wav",
	"cri_se_battle_033_explosion_element_01": "res://assets/audio/explosion.wav",
	"cri_se_battle_skill_explosion_02": "res://assets/audio/skill_explosion.wav",
	"cri_se_battle_darkness_explosion": "res://assets/audio/darkness_explosion.wav",
	"cri_se_battle_skill_dash_ef": "res://assets/audio/skill_dash.wav",
	"cri_se_battle_monster_hit": "res://assets/audio/hit_hard.wav",
	"cri_se_battle_teleport": "res://assets/audio/teleport.wav",
	"cri_se_battle_landing": "res://assets/audio/landing.wav",
	"cri_se_battle_sword_sheathe_01": "res://assets/audio/sheathe.wav",
	"se_battle_hands_hit": "res://assets/audio/hit.wav",
	"se_battle_swordslash_heavy": "res://assets/audio/hit_slash_heavy.wav",
	"se_battle_hard_hit": "res://assets/audio/hit_hard.wav",
	"se_battle_explosion_short": "res://assets/audio/skill_explosion.wav",
	"cast_chime": "res://assets/audio/cast_chime.wav",
	"summon": "res://assets/audio/summon.wav",
	"footstep": "res://assets/audio/footstep.wav",
	"hit": "res://assets/audio/hit.wav",
	"jump": "res://assets/audio/jump.wav",
	"land": "res://assets/audio/landing.wav",
}

@export var move_speed: float = 380.0
@export var jump_velocity: float = -680.0
@export var gravity: float = 1800.0
@export var arena_min_x: float = 80.0
@export var arena_max_x: float = 1200.0
@export var loop_actions: bool = false
@export var playback_speed: float = 1.0:
	set(value):
		playback_speed = value
		if body_player:
			body_player.time_scale = value
		if vfx_player:
			vfx_player.time_scale = value

@onready var body_player: Spine36Player = $Body
@onready var vfx_player: Spine36Player = $VFX
@onready var shadow: Polygon2D = $Shadow

var _ground_y: float = 490.0
var _velocity_y: float = 0.0
var _is_grounded: bool = true
var _is_busy: bool = false
var _facing_right: bool = false
var _walk_bob_time: float = 0.0
var _step_accum: float = 0.0
var _current_hit_sound: String = "hit"
var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var sfx_muted: bool = false
var touch_move_dir: float = 0.0
var _buffered_action: String = ""
var _cancel_time: float = 0.0
var _last_hit_times: Dictionary = {}


func _ready() -> void:
	_ground_y = position.y
	_init_audio()
	body_player.time_scale = playback_speed
	vfx_player.time_scale = playback_speed
	body_player.animation_finished.connect(_on_body_animation_finished)
	body_player.spine_event.connect(_on_body_spine_event)
	vfx_player.spine_event.connect(_on_vfx_spine_event)
	_last_hit_times = _collect_last_hit_times()


func _physics_process(delta: float) -> void:
	if _buffered_action != "" and _is_busy and _can_cancel_into(_buffered_action):
		play_action(_buffered_action)

	var dir: float = clampf(Input.get_axis("move_left", "move_right") + touch_move_dir, -1.0, 1.0)

	if dir != 0.0 and not _is_busy:
		position.x = clampf(position.x + dir * move_speed * delta * playback_speed, arena_min_x, arena_max_x)
		var want_right := dir > 0.0
		if want_right != _facing_right:
			set_facing_right(want_right)
		if _is_grounded:
			_walk_bob_time += delta * 14.0 * playback_speed
			_step_accum += delta * playback_speed
			if _step_accum >= 0.24:
				_step_accum = 0.0
				_play_sfx("footstep", -11.0)
				CombatVFX.spawn_dust_puff(get_parent(), global_position, 3, 14.0)
			body_player.position.y = -absf(sin(_walk_bob_time)) * 8.0
			body_player.rotation = lerpf(body_player.rotation, dir * 0.055, clampf(delta * 14.0, 0.0, 1.0))
			if body_player.current_animation != "front":
				_set_body_only("front", true)
	elif _is_grounded and not _is_busy:
		_walk_bob_time = 0.0
		_step_accum = 0.18
		body_player.position.y = 0.0
		body_player.rotation = lerpf(body_player.rotation, 0.0, clampf(delta * 14.0, 0.0, 1.0))
		if body_player.current_animation != "idle":
			_set_body_only("idle", true)
	else:
		body_player.rotation = lerpf(body_player.rotation, 0.0, clampf(delta * 16.0, 0.0, 1.0))

	# Smoothly return body squash-and-stretch to rest scale
	var target_sx: float = -1.0 if _facing_right else 1.0
	body_player.scale.x = lerpf(body_player.scale.x, target_sx, clampf(delta * 14.0, 0.0, 1.0))
	body_player.scale.y = lerpf(body_player.scale.y, 1.0, clampf(delta * 14.0, 0.0, 1.0))

	# Jump physics
	if not _is_grounded:
		_velocity_y += gravity * delta
		position.y += _velocity_y * delta
		if position.y >= _ground_y:
			position.y = _ground_y
			_velocity_y = 0.0
			_is_grounded = true
			body_player.position.y = 0.0
			body_player.scale = Vector2(target_sx * 1.12, 0.88)
			CombatVFX.spawn_dust_puff(get_parent(), global_position, 9, 44.0)
			_play_sfx("land", -4.0)
			if not _is_busy:
				_set_body_only("idle", true)

	# Keep shadow pinned to the ground and scaled with height
	var height_above_ground: float = maxf(0.0, _ground_y - position.y)
	shadow.position.y = height_above_ground
	var shadow_scale: float = clampf(1.0 - height_above_ground / 420.0, 0.35, 1.0)
	shadow.scale = Vector2(shadow_scale, shadow_scale)


func jump() -> void:
	if not _is_grounded:
		return
	_is_grounded = false
	_velocity_y = jump_velocity
	body_player.position.y = 0.0
	var sx: float = -1.0 if _facing_right else 1.0
	body_player.scale = Vector2(sx * 0.88, 1.14)
	CombatVFX.spawn_dust_puff(get_parent(), global_position, 7, 30.0)
	_play_sfx("jump", -3.0)
	if not _is_busy:
		_set_body_only("front", true)


## Requests an action from player input. While another action is running the
## request is buffered and fires as soon as the current move can be cancelled
## (after its last Hit), so mashing never swallows hits.
func request_action(anim_name: String) -> void:
	if not body_player.has_animation(anim_name):
		return
	if _is_busy and not _can_cancel_into(anim_name):
		_buffered_action = anim_name
		return
	play_action(anim_name)


func _can_cancel_into(anim_name: String) -> bool:
	if anim_name in CANCEL_ANYTIME and body_player.current_animation != anim_name:
		return true
	return body_player.current_time >= _cancel_time


func play_action(anim_name: String, force_loop: Variant = null) -> void:
	if not body_player.has_animation(anim_name):
		return
	_buffered_action = ""
	_commit_root_motion()
	var should_loop: bool = (anim_name == "idle" or anim_name == "front") if force_loop == null else bool(force_loop)
	_is_busy = anim_name in ACTION_ANIMS
	_cancel_time = float(_last_hit_times.get(anim_name, body_player.get_animation_duration(anim_name))) + 0.05
	body_player.position.y = 0.0
	body_player.play(anim_name, should_loop, true)
	action_changed.emit(anim_name)

	var vfx_name: String = VFX_MAP.get(anim_name, "empty")
	if vfx_player.has_animation(vfx_name):
		vfx_player.position.x = 0.0
		vfx_player.play(vfx_name, should_loop and vfx_name != "empty", true)
	if anim_name == "back":
		CombatVFX.spawn_ring(get_parent(), global_position + Vector2(0, -64), 16.0, 68.0, Color(0.65, 0.88, 1.0, 0.75), 0.22)
	elif anim_name == "skill5":
		CombatVFX.spawn_ring(get_parent(), global_position + Vector2(0, -64), 24.0, 145.0, Color(1.0, 0.88, 0.45, 0.85), 0.35)


func _set_body_only(anim_name: String, loop: bool) -> void:
	if not body_player.has_animation(anim_name):
		return
	_commit_root_motion()
	body_player.play(anim_name, loop, true)
	action_changed.emit(anim_name)


func set_facing_right(facing_right: bool) -> void:
	_facing_right = facing_right
	# Reinhard's Spine sprites face left by default; scale.x = -1 flips to face right.
	var sx: float = -1.0 if facing_right else 1.0
	body_player.scale.x = sx
	vfx_player.scale.x = sx
	facing_changed.emit(facing_right)


## The Spine actions move the MAIN bone (root motion) instead of the node: when an
## action ends or is interrupted, bake that displacement into the node position so
## Reinhard does not snap back to where the move started.
func _commit_root_motion() -> void:
	if body_player.current_animation not in ACTION_ANIMS:
		return
	var offset_x := body_player.get_bone_offset_from_setup(ROOT_MOTION_BONE).x
	if absf(offset_x) < 0.5:
		return
	var new_x := clampf(position.x + offset_x, arena_min_x, arena_max_x)
	var applied := new_x - position.x
	position.x = new_x
	# Keep a still-running VFX animation anchored in the world.
	vfx_player.position.x -= applied


## World position of Reinhard's body on the ground line, root motion included.
func get_body_world_position() -> Vector2:
	return Vector2(global_position.x + body_player.get_bone_offset_from_setup(ROOT_MOTION_BONE).x, global_position.y)


func _collect_last_hit_times() -> Dictionary:
	var result := {}
	for anim_name in body_player.get_animation_names():
		var times := body_player.get_event_times(anim_name, "Hit")
		if not times.is_empty():
			result[anim_name] = times[times.size() - 1]
	return result


func get_facing_dir() -> float:
	return 1.0 if _facing_right else -1.0


func get_current_move_stats() -> Dictionary:
	return MOVE_STATS.get(body_player.current_animation, {"damage": 40, "radius": 200.0, "heavy": false})


func get_body_animations() -> PackedStringArray:
	return body_player.get_animation_names()


func get_vfx_animations() -> PackedStringArray:
	return vfx_player.get_animation_names()


func _on_body_animation_finished(anim_name: String) -> void:
	if not loop_actions and anim_name != "idle":
		_is_busy = false
		if _buffered_action != "":
			play_action(_buffered_action)
			return
		if _is_grounded:
			play_action("idle", true)
		else:
			_set_body_only("front", true)


func _on_body_spine_event(event_name: String, int_val: int, float_val: float, string_val: String) -> void:
	var payload := string_val
	if int_val != 0:
		payload += " int=%d" % int_val
	if float_val != 0.0:
		payload += " float=%.2f" % float_val
	spine_event_logged.emit("Body", event_name, payload.strip_edges())

	if event_name == "Event2" and string_val == "shakeGround":
		camera_shake_requested.emit(maxf(float_val, 0.25))
	elif event_name == "Hit":
		_play_sfx(_current_hit_sound, -2.0)
		hit_triggered.emit(body_player.get_bone_global_position("DAMAGEAREA"))
	elif event_name in ["Sound1", "Sound2"]:
		_play_sfx(string_val, -4.0)
	elif event_name == "Sound3":
		if string_val.begins_with("setHitSound(") and string_val.ends_with(")"):
			_current_hit_sound = string_val.substr(12, string_val.length() - 13)
		else:
			_play_sfx(string_val, -4.0)
	elif event_name == "Voice" and string_val == "cri_843_voice_item":
		_play_sfx("cast_chime", -5.0)
	elif event_name == "Event" and "summon" in string_val:
		_play_sfx("summon", -5.0)


func _init_audio() -> void:
	for key in SFX_FILES.keys():
		var stream := load(SFX_FILES[key])
		if stream is AudioStream:
			_sfx_cache[key] = stream
	for _i in range(6):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_sfx_players.append(player)


func _play_sfx(sfx_key: String, volume_db: float = 0.0) -> void:
	if sfx_muted or SimSettings.sfx_muted or not _sfx_cache.has(sfx_key) or _sfx_players.is_empty():
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	player.stream = _sfx_cache[sfx_key]
	player.volume_db = volume_db + SimSettings.get_sfx_db()
	player.pitch_scale = randf_range(0.95, 1.05)
	player.play()


func _on_vfx_spine_event(event_name: String, _int_val: int, float_val: float, string_val: String) -> void:
	var payload := string_val
	if float_val != 0.0:
		payload += " float=%.2f" % float_val
	spine_event_logged.emit("VFX", event_name, payload.strip_edges())
