class_name Spine36Player
extends Node2D
## Lightweight pure-GDScript player for Spine 3.6.53 JSON + Atlas files
## without mesh deformations. Supports bone transforms, slot attachments,
## color/alpha timelines, additive blending, bezier/stepped curves, and events.

signal animation_finished(anim_name: String)
signal spine_event(event_name: String, int_val: int, float_val: float, string_val: String)

@export_file("*.json") var json_path: String = ""
@export_file("*.atlas") var atlas_path: String = ""
@export var default_animation: String = "idle"
@export var auto_play: bool = true
@export var time_scale: float = 1.0

var current_animation: String = ""
var is_looping: bool = true
var is_playing: bool = false
var current_time: float = 0.0
var current_duration: float = 0.0

var _atlas_regions: Dictionary = {} # region_name -> Dictionary
var _skeleton_data: Dictionary = {}
var _bones_setup: Dictionary = {} # bone_name -> Dictionary
var _bone_nodes: Dictionary = {} # bone_name -> Node2D
var _slots_setup: Array = []
var _slot_nodes: Dictionary = {} # slot_name -> Dictionary {holder: Node2D, sprite: Sprite2D}
var _skins: Dictionary = {}
var _animations: Dictionary = {}
var _anim_durations: Dictionary = {}
var _additive_material: CanvasItemMaterial = null
var _loaded: bool = false


func _ready() -> void:
	_additive_material = CanvasItemMaterial.new()
	_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if json_path != "" and atlas_path != "":
		load_spine(json_path, atlas_path)
		if auto_play and has_animation(default_animation):
			play(default_animation, true)


func load_spine(p_json_path: String, p_atlas_path: String) -> bool:
	_clear_skeleton()
	json_path = p_json_path
	atlas_path = p_atlas_path

	if not _parse_atlas(atlas_path):
		push_error("Spine36Player: Failed to parse atlas: " + atlas_path)
		return false

	var file := FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		push_error("Spine36Player: Failed to open JSON: " + json_path)
		return false

	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Spine36Player: Invalid JSON in: " + json_path)
		return false

	_skeleton_data = parsed
	_build_skeleton()
	_loaded = true
	return true


func has_animation(anim_name: String) -> bool:
	return _animations.has(anim_name)


func get_animation_names() -> PackedStringArray:
	var names := PackedStringArray()
	for k in _animations.keys():
		names.append(str(k))
	names.sort()
	return names


func get_bone_global_position(bone_name: String) -> Vector2:
	if _bone_nodes.has(bone_name):
		return (_bone_nodes[bone_name] as Node2D).global_position
	return global_position


## Displacement of a bone from its setup pose, in this node's parent space
## (accounts for the player's flip/scale). Used to extract root motion.
func get_bone_offset_from_setup(bone_name: String) -> Vector2:
	if not _bone_nodes.has(bone_name) or not _bones_setup.has(bone_name):
		return Vector2.ZERO
	var node := _bone_nodes[bone_name] as Node2D
	var bone_parent := node.get_parent() as Node2D
	var setup: Dictionary = _bones_setup[bone_name]
	var setup_local := Vector2(float(setup["x"]), -float(setup["y"]))
	var to_parent_space := get_transform() * _relative_transform(bone_parent)
	return to_parent_space * node.position - to_parent_space * setup_local


func _relative_transform(node: Node2D) -> Transform2D:
	var xf := Transform2D.IDENTITY
	var n: Node = node
	while n != null and n != self:
		xf = (n as Node2D).transform * xf
		n = n.get_parent()
	return xf


func get_animation_duration(anim_name: String) -> float:
	return float(_anim_durations.get(anim_name, 0.0))


## Sorted times of all events with the given name in an animation.
func get_event_times(anim_name: String, event_name: String) -> PackedFloat32Array:
	var times := PackedFloat32Array()
	var anim: Dictionary = _animations.get(anim_name, {})
	for ev in anim.get("events", []):
		if str(ev.get("name", "")) == event_name:
			times.append(float(ev.get("time", 0.0)))
	times.sort()
	return times


func play(anim_name: String, loop: bool = false, restart: bool = true) -> void:
	if not _loaded or not _animations.has(anim_name):
		return
	if current_animation != anim_name or restart:
		current_time = 0.0
	current_animation = anim_name
	is_looping = loop
	is_playing = true
	current_duration = _anim_durations.get(anim_name, 0.0)
	_apply_animation(current_animation, current_time)


func stop() -> void:
	is_playing = false


func _process(delta: float) -> void:
	if not _loaded or not is_playing or current_animation == "":
		return

	var prev_time := current_time
	if current_duration <= 0.0:
		_apply_animation(current_animation, 0.0)
		if not is_looping:
			is_playing = false
			animation_finished.emit(current_animation)
		return

	current_time += delta * time_scale

	if is_looping:
		while current_time >= current_duration:
			_emit_events_in_range(current_animation, prev_time, current_duration + 0.0001)
			current_time -= current_duration
			prev_time = 0.0
		_emit_events_in_range(current_animation, prev_time, current_time)
	else:
		if current_time >= current_duration:
			_emit_events_in_range(current_animation, prev_time, current_duration + 0.0001)
			current_time = current_duration
			_apply_animation(current_animation, current_time)
			is_playing = false
			animation_finished.emit(current_animation)
			return
		_emit_events_in_range(current_animation, prev_time, current_time)

	_apply_animation(current_animation, current_time)


func _clear_skeleton() -> void:
	for child in get_children():
		child.queue_free()
	_atlas_regions.clear()
	_bones_setup.clear()
	_bone_nodes.clear()
	_slots_setup.clear()
	_slot_nodes.clear()
	_skins.clear()
	_animations.clear()
	_anim_durations.clear()
	_loaded = false


func _parse_atlas(p_atlas_path: String) -> bool:
	var file := FileAccess.open(p_atlas_path, FileAccess.READ)
	if file == null:
		return _parse_atlas_json(p_atlas_path.replace(".atlas", "_atlas.json"))

	var base_dir := p_atlas_path.get_base_dir()
	var lines := file.get_as_text().split("\n")
	var current_tex: Texture2D = null
	var current_region: String = ""
	var expect_page := true

	for raw_line in lines:
		var line := raw_line.strip_edges(false, true).replace("\r", "")
		if line.strip_edges() == "":
			expect_page = true
			current_region = ""
			continue

		if expect_page:
			var tex_path := base_dir.path_join(line.strip_edges())
			current_tex = load(tex_path)
			if current_tex == null:
				push_error("Spine36Player: Could not load atlas texture: " + tex_path)
				return false
			expect_page = false
			continue

		if not line.begins_with("  "):
			# Either page metadata (size:, format:, filter:, repeat:) or a new region name
			if ":" in line:
				continue
			current_region = line.strip_edges()
			_atlas_regions[current_region] = {
				"texture": current_tex,
				"rotate": false,
				"xy": Vector2.ZERO,
				"size": Vector2.ZERO,
				"orig": Vector2.ZERO,
				"offset": Vector2.ZERO,
			}
		elif current_region != "":
			var kv := line.strip_edges().split(":", true, 1)
			if kv.size() < 2:
				continue
			var key := kv[0].strip_edges()
			var val := kv[1].strip_edges()
			var reg: Dictionary = _atlas_regions[current_region]
			match key:
				"rotate":
					reg["rotate"] = (val == "true")
				"xy":
					reg["xy"] = _parse_vec2(val)
				"size":
					reg["size"] = _parse_vec2(val)
				"orig":
					reg["orig"] = _parse_vec2(val)
				"offset":
					reg["offset"] = _parse_vec2(val)

	# Prebuild AtlasTexture objects for fast swapping
	for reg_name in _atlas_regions.keys():
		var reg: Dictionary = _atlas_regions[reg_name]
		var sz: Vector2 = reg["size"]
		var xy: Vector2 = reg["xy"]
		var is_rot: bool = reg["rotate"]
		var atlas_tex := AtlasTexture.new()
		atlas_tex.atlas = reg["texture"]
		atlas_tex.region = Rect2(xy.x, xy.y, sz.y, sz.x) if is_rot else Rect2(xy.x, xy.y, sz.x, sz.y)
		reg["atlas_texture"] = atlas_tex

	return true


func _parse_atlas_json(p_json_atlas_path: String) -> bool:
	var file := FileAccess.open(p_json_atlas_path, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	var base_dir := p_json_atlas_path.get_base_dir()
	var tex_cache: Dictionary = {}

	for reg_name in data.keys():
		var item: Dictionary = data[reg_name]
		var page_name: String = str(item.get("page", ""))
		if not tex_cache.has(page_name):
			var tex := load(base_dir.path_join(page_name)) as Texture2D
			if tex == null:
				return false
			tex_cache[page_name] = tex

		var xy_arr: Array = item.get("xy", [0, 0])
		var sz_arr: Array = item.get("size", [0, 0])
		var orig_arr: Array = item.get("orig", [0, 0])
		var off_arr: Array = item.get("offset", [0, 0])
		var xy := Vector2(float(xy_arr[0]), float(xy_arr[1]))
		var sz := Vector2(float(sz_arr[0]), float(sz_arr[1]))
		var orig := Vector2(float(orig_arr[0]), float(orig_arr[1]))
		var off := Vector2(float(off_arr[0]), float(off_arr[1]))
		var is_rot := bool(item.get("rotate", false))

		var atlas_tex := AtlasTexture.new()
		atlas_tex.atlas = tex_cache[page_name]
		atlas_tex.region = Rect2(xy.x, xy.y, sz.y, sz.x) if is_rot else Rect2(xy.x, xy.y, sz.x, sz.y)

		_atlas_regions[str(reg_name)] = {
			"texture": tex_cache[page_name],
			"rotate": is_rot,
			"xy": xy,
			"size": sz,
			"orig": orig,
			"offset": off,
			"atlas_texture": atlas_tex,
		}
	return true


func _parse_vec2(val: String) -> Vector2:
	var parts := val.split(",")
	if parts.size() >= 2:
		return Vector2(float(parts[0].strip_edges()), float(parts[1].strip_edges()))
	return Vector2.ZERO


func _build_skeleton() -> void:
	var bones_arr: Array = _skeleton_data.get("bones", [])
	for b in bones_arr:
		var b_name: String = b.get("name", "")
		var parent_name: String = b.get("parent", "")
		var node := Node2D.new()
		node.name = "Bone_" + b_name
		var setup := {
			"x": float(b.get("x", 0.0)),
			"y": float(b.get("y", 0.0)),
			"rotation": float(b.get("rotation", 0.0)),
			"scaleX": float(b.get("scaleX", 1.0)),
			"scaleY": float(b.get("scaleY", 1.0)),
		}
		_bones_setup[b_name] = setup
		_bone_nodes[b_name] = node
		if parent_name != "" and _bone_nodes.has(parent_name):
			(_bone_nodes[parent_name] as Node2D).add_child(node)
		else:
			add_child(node)
		_apply_bone_transform(b_name, setup["x"], setup["y"], setup["rotation"], setup["scaleX"], setup["scaleY"])

	_slots_setup = _skeleton_data.get("slots", [])
	_skins = _skeleton_data.get("skins", {})
	var default_skin: Dictionary = _skins.get("default", {})

	for i in range(_slots_setup.size()):
		var s: Dictionary = _slots_setup[i]
		var s_name: String = s.get("name", "")
		var bone_name: String = s.get("bone", "root")
		var blend: String = s.get("blend", "normal")
		var def_att = s.get("attachment", null)
		var def_color_hex: String = s.get("color", "ffffffff")

		var holder := Node2D.new()
		holder.name = "Slot_" + s_name
		holder.z_index = i

		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if blend == "additive":
			sprite.material = _additive_material
		holder.add_child(sprite)

		if _bone_nodes.has(bone_name):
			(_bone_nodes[bone_name] as Node2D).add_child(holder)
		else:
			add_child(holder)

		_slot_nodes[s_name] = {
			"holder": holder,
			"sprite": sprite,
			"default_attachment": def_att if def_att != null else "",
			"default_color": _parse_color(def_color_hex),
			"skin_attachments": default_skin.get(s_name, {}),
		}
		_set_slot_attachment(s_name, def_att if def_att != null else "")
		holder.modulate = _parse_color(def_color_hex)

	_animations = _skeleton_data.get("animations", {})
	for anim_name in _animations.keys():
		_anim_durations[anim_name] = _compute_animation_duration(_animations[anim_name])


func _compute_animation_duration(anim: Dictionary) -> float:
	var max_t: float = 0.0
	var slots_tl: Dictionary = anim.get("slots", {})
	for s_name in slots_tl.keys():
		var s_data: Dictionary = slots_tl[s_name]
		for tl_name in s_data.keys():
			for kf in s_data[tl_name]:
				max_t = maxf(max_t, float(kf.get("time", 0.0)))

	var bones_tl: Dictionary = anim.get("bones", {})
	for b_name in bones_tl.keys():
		var b_data: Dictionary = bones_tl[b_name]
		for tl_name in b_data.keys():
			for kf in b_data[tl_name]:
				max_t = maxf(max_t, float(kf.get("time", 0.0)))

	var events_arr: Array = anim.get("events", [])
	for ev in events_arr:
		max_t = maxf(max_t, float(ev.get("time", 0.0)))

	return max_t


func _reset_to_setup_pose() -> void:
	for b_name in _bones_setup.keys():
		var s: Dictionary = _bones_setup[b_name]
		_apply_bone_transform(b_name, s["x"], s["y"], s["rotation"], s["scaleX"], s["scaleY"])

	for s_name in _slot_nodes.keys():
		var slot_info: Dictionary = _slot_nodes[s_name]
		_set_slot_attachment(s_name, slot_info["default_attachment"])
		(slot_info["holder"] as Node2D).modulate = slot_info["default_color"]


func _apply_animation(anim_name: String, t: float) -> void:
	_reset_to_setup_pose()
	var anim: Dictionary = _animations.get(anim_name, {})

	# 1. Bone timelines
	var bones_tl: Dictionary = anim.get("bones", {})
	for b_name in bones_tl.keys():
		if not _bones_setup.has(b_name):
			continue
		var setup: Dictionary = _bones_setup[b_name]
		var b_tl: Dictionary = bones_tl[b_name]

		var tx: float = setup["x"]
		var ty: float = setup["y"]
		if b_tl.has("translate"):
			var v := _sample_vec2_timeline(b_tl["translate"], t, 0.0, 0.0)
			tx += v.x
			ty += v.y

		var rot: float = setup["rotation"]
		if b_tl.has("rotate"):
			rot += _sample_rotate_timeline(b_tl["rotate"], t)

		var sx: float = setup["scaleX"]
		var sy: float = setup["scaleY"]
		if b_tl.has("scale"):
			var sc := _sample_vec2_timeline(b_tl["scale"], t, 1.0, 1.0)
			sx *= sc.x
			sy *= sc.y

		_apply_bone_transform(b_name, tx, ty, rot, sx, sy)

	# 2. Slot timelines
	var slots_tl: Dictionary = anim.get("slots", {})
	for s_name in slots_tl.keys():
		if not _slot_nodes.has(s_name):
			continue
		var s_tl: Dictionary = slots_tl[s_name]
		var slot_info: Dictionary = _slot_nodes[s_name]

		if s_tl.has("attachment"):
			var att_name := _sample_attachment_timeline(s_tl["attachment"], t, slot_info["default_attachment"])
			_set_slot_attachment(s_name, att_name)

		if s_tl.has("color"):
			var col := _sample_color_timeline(s_tl["color"], t, slot_info["default_color"])
			(slot_info["holder"] as Node2D).modulate = col


func _apply_bone_transform(b_name: String, x: float, y: float, rot_deg: float, sx: float, sy: float) -> void:
	var node: Node2D = _bone_nodes[b_name]
	node.position = Vector2(x, -y)
	node.rotation = -deg_to_rad(rot_deg)
	node.scale = Vector2(sx, sy)


func _set_slot_attachment(s_name: String, att_name: String) -> void:
	var slot_info: Dictionary = _slot_nodes[s_name]
	var holder: Node2D = slot_info["holder"]
	var sprite: Sprite2D = slot_info["sprite"]
	var skin_atts: Dictionary = slot_info["skin_attachments"]

	if att_name == "" or not skin_atts.has(att_name):
		sprite.visible = false
		return

	var att: Dictionary = skin_atts[att_name]
	if att.get("type", "region") == "boundingbox":
		sprite.visible = false
		return

	var reg_name: String = att.get("name", att_name)
	if not _atlas_regions.has(reg_name):
		sprite.visible = false
		return

	var reg: Dictionary = _atlas_regions[reg_name]
	sprite.texture = reg["atlas_texture"]
	sprite.visible = true

	# Attachment transform on holder
	var ax: float = float(att.get("x", 0.0))
	var ay: float = float(att.get("y", 0.0))
	var arot: float = float(att.get("rotation", 0.0))
	var asx: float = float(att.get("scaleX", 1.0))
	var asy: float = float(att.get("scaleY", 1.0))
	holder.position = Vector2(ax, -ay)
	holder.rotation = -deg_to_rad(arot)
	holder.scale = Vector2(asx, asy)

	# Atlas trim offset + rotation
	var sz: Vector2 = reg["size"]
	var orig: Vector2 = reg["orig"]
	var off: Vector2 = reg["offset"]
	var dx: float = off.x + sz.x * 0.5 - orig.x * 0.5
	var dy: float = off.y + sz.y * 0.5 - orig.y * 0.5
	sprite.position = Vector2(dx, -dy)
	sprite.rotation = PI * 0.5 if reg["rotate"] else 0.0


func _sample_attachment_timeline(kfs: Array, t: float, default_val: String) -> String:
	if kfs.is_empty() or t < float(kfs[0].get("time", 0.0)):
		return default_val
	var chosen: Dictionary = kfs[0]
	for kf in kfs:
		if float(kf.get("time", 0.0)) <= t:
			chosen = kf
		else:
			break
	var name_val = chosen.get("name", null)
	return "" if name_val == null else str(name_val)


func _sample_vec2_timeline(kfs: Array, t: float, def_x: float, def_y: float) -> Vector2:
	if kfs.is_empty():
		return Vector2(def_x, def_y)
	if t <= float(kfs[0].get("time", 0.0)):
		return Vector2(float(kfs[0].get("x", def_x)), float(kfs[0].get("y", def_y)))
	var last: Dictionary = kfs[kfs.size() - 1]
	if t >= float(last.get("time", 0.0)):
		return Vector2(float(last.get("x", def_x)), float(last.get("y", def_y)))

	for i in range(kfs.size() - 1):
		var k0: Dictionary = kfs[i]
		var k1: Dictionary = kfs[i + 1]
		var t0 := float(k0.get("time", 0.0))
		var t1 := float(k1.get("time", 0.0))
		if t >= t0 and t < t1:
			var p := _eval_curve(k0, t, t0, t1)
			var x0 := float(k0.get("x", def_x))
			var y0 := float(k0.get("y", def_y))
			var x1 := float(k1.get("x", def_x))
			var y1 := float(k1.get("y", def_y))
			return Vector2(lerpf(x0, x1, p), lerpf(y0, y1, p))
	return Vector2(def_x, def_y)


func _sample_rotate_timeline(kfs: Array, t: float) -> float:
	if kfs.is_empty():
		return 0.0
	if t <= float(kfs[0].get("time", 0.0)):
		return float(kfs[0].get("angle", 0.0))
	var last: Dictionary = kfs[kfs.size() - 1]
	if t >= float(last.get("time", 0.0)):
		return float(last.get("angle", 0.0))

	for i in range(kfs.size() - 1):
		var k0: Dictionary = kfs[i]
		var k1: Dictionary = kfs[i + 1]
		var t0 := float(k0.get("time", 0.0))
		var t1 := float(k1.get("time", 0.0))
		if t >= t0 and t < t1:
			var p := _eval_curve(k0, t, t0, t1)
			var a0 := float(k0.get("angle", 0.0))
			var a1 := float(k1.get("angle", 0.0))
			var diff := fmod(a1 - a0 + 540.0, 360.0) - 180.0
			return a0 + diff * p
	return 0.0


func _sample_color_timeline(kfs: Array, t: float, default_col: Color) -> Color:
	if kfs.is_empty():
		return default_col
	if t <= float(kfs[0].get("time", 0.0)):
		return _parse_color(kfs[0].get("color", "ffffffff"))
	var last: Dictionary = kfs[kfs.size() - 1]
	if t >= float(last.get("time", 0.0)):
		return _parse_color(last.get("color", "ffffffff"))

	for i in range(kfs.size() - 1):
		var k0: Dictionary = kfs[i]
		var k1: Dictionary = kfs[i + 1]
		var t0 := float(k0.get("time", 0.0))
		var t1 := float(k1.get("time", 0.0))
		if t >= t0 and t < t1:
			var p := _eval_curve(k0, t, t0, t1)
			var c0 := _parse_color(k0.get("color", "ffffffff"))
			var c1 := _parse_color(k1.get("color", "ffffffff"))
			return c0.lerp(c1, p)
	return default_col


func _eval_curve(kf: Dictionary, t: float, t0: float, t1: float) -> float:
	if t1 <= t0:
		return 0.0
	var linear := clampf((t - t0) / (t1 - t0), 0.0, 1.0)
	if not kf.has("curve"):
		return linear
	var curve = kf["curve"]
	if typeof(curve) == TYPE_STRING and curve == "stepped":
		return 0.0
	if typeof(curve) == TYPE_ARRAY and curve.size() >= 4:
		var cx1 := float(curve[0])
		var cy1 := float(curve[1])
		var cx2 := float(curve[2])
		var cy2 := float(curve[3])
		# Binary search parameter u where bezier_x(u) == linear
		var lo := 0.0
		var hi := 1.0
		var u := linear
		for _iter in range(8):
			u = (lo + hi) * 0.5
			var bx := _cubic_bezier(u, cx1, cx2)
			if bx < linear:
				lo = u
			else:
				hi = u
		return _cubic_bezier(u, cy1, cy2)
	return linear


func _cubic_bezier(u: float, p1: float, p2: float) -> float:
	var inv := 1.0 - u
	return 3.0 * inv * inv * u * p1 + 3.0 * inv * u * u * p2 + u * u * u


func _parse_color(hex: String) -> Color:
	if hex.length() == 8:
		var r := float(("0x" + hex.substr(0, 2)).hex_to_int()) / 255.0
		var g := float(("0x" + hex.substr(2, 2)).hex_to_int()) / 255.0
		var b := float(("0x" + hex.substr(4, 2)).hex_to_int()) / 255.0
		var a := float(("0x" + hex.substr(6, 2)).hex_to_int()) / 255.0
		return Color(r, g, b, a)
	return Color.WHITE


func _emit_events_in_range(anim_name: String, t_start: float, t_end: float) -> void:
	var anim: Dictionary = _animations.get(anim_name, {})
	var events_arr: Array = anim.get("events", [])
	for ev in events_arr:
		var et := float(ev.get("time", 0.0))
		if et >= t_start and et < t_end:
			spine_event.emit(
				str(ev.get("name", "")),
				int(ev.get("int", 0)),
				float(ev.get("float", 0.0)),
				str(ev.get("string", ""))
			)
