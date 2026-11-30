class_name CombatVFX
extends RefCounted
## Lightweight procedural combat VFX helpers (slash arcs, impact rings, dust puffs).


static func spawn_slash_impact(parent: Node, world_pos: Vector2, facing_dir: float, heavy: bool, accent: Color) -> void:
	if parent == null:
		return

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# 1. Crisp diagonal slash crescent
	var slash := Polygon2D.new()
	slash.z_index = 25
	slash.global_position = world_pos
	slash.material = add_mat
	var base_ang := randf_range(-0.55, 0.55) + (0.25 if facing_dir > 0.0 else PI - 0.25)
	slash.rotation = base_ang
	var len_x := 76.0 if heavy else 48.0
	var thick_y := 13.0 if heavy else 8.0
	slash.polygon = PackedVector2Array([
		Vector2(-len_x, 0.0),
		Vector2(-len_x * 0.35, -thick_y),
		Vector2(len_x * 0.35, -thick_y * 0.85),
		Vector2(len_x, 0.0),
		Vector2(len_x * 0.35, thick_y * 0.35),
		Vector2(-len_x * 0.35, thick_y * 0.45),
	])
	slash.color = Color(1.0, 0.96, 0.82, 0.95) if heavy else Color(accent.r, accent.g, accent.b, 0.9)
	slash.scale = Vector2(0.55, 1.35)
	parent.add_child(slash)

	var t1 := slash.create_tween()
	t1.set_parallel(true)
	t1.tween_property(slash, "scale", Vector2(1.35, 0.35), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t1.tween_property(slash, "modulate:a", 0.0, 0.16)
	t1.chain().tween_callback(slash.queue_free)

	# 2. Central star-flash + expanding shockwave ring on heavy hits
	if heavy:
		spawn_ring(parent, world_pos, 18.0, 88.0, Color(1.0, 0.88, 0.45, 0.85), 0.24)


static func spawn_ring(parent: Node, world_pos: Vector2, start_radius: float, end_radius: float, col: Color, duration: float = 0.25) -> void:
	if parent == null:
		return
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var ring := Line2D.new()
	ring.z_index = 24
	ring.global_position = world_pos
	ring.material = add_mat
	ring.closed = true
	ring.width = 4.5
	ring.default_color = col
	var pts := PackedVector2Array()
	var segs := 24
	for i in range(segs):
		var a := float(i) * TAU / float(segs)
		pts.append(Vector2(cos(a) * start_radius, sin(a) * start_radius))
	ring.points = pts
	parent.add_child(ring)

	var end_scale := end_radius / maxf(start_radius, 1.0)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(end_scale, end_scale), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "width", 1.0, duration)
	tw.tween_property(ring, "modulate:a", 0.0, duration)
	tw.chain().tween_callback(ring.queue_free)


static func spawn_dust_puff(parent: Node, world_pos: Vector2, count: int = 8, spread_x: float = 34.0) -> void:
	if parent == null:
		return
	var dust := CPUParticles2D.new()
	dust.z_index = 5
	dust.global_position = world_pos
	dust.emitting = true
	dust.one_shot = true
	dust.explosiveness = 0.92
	dust.amount = count
	dust.lifetime = 0.35
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(spread_x * 0.5, 3.0)
	dust.direction = Vector2(0, -1)
	dust.spread = 75.0
	dust.gravity = Vector2(0, 120)
	dust.initial_velocity_min = 35.0
	dust.initial_velocity_max = 85.0
	dust.scale_amount_min = 4.0
	dust.scale_amount_max = 8.0
	dust.color = Color(0.76, 0.80, 0.92, 0.45)
	parent.add_child(dust)

	var tw := dust.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(dust.queue_free)


## Crescent sword trail for moves whose Spine VFX track is empty (attack1, skill1).
static func spawn_sword_arc(parent: Node, world_pos: Vector2, facing_dir: float) -> void:
	if parent == null:
		return
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var arc := Polygon2D.new()
	arc.z_index = 22
	arc.material = add_mat
	arc.global_position = world_pos + Vector2(facing_dir * 40.0, 0.0)
	arc.scale = Vector2(facing_dir, 1.0)
	# Crescent: outer arc forward, inner arc thinner, tapering at both tips.
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var segs := 14
	var outer := 118.0
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var a := lerpf(-1.15, 1.05, t)
		pts.append(Vector2(cos(a), sin(a)) * outer)
		cols.append(Color(1.0, 0.97, 0.88, 0.95 * sin(t * PI)))
	for i in range(segs, -1, -1):
		var t := float(i) / float(segs)
		var a := lerpf(-1.15, 1.05, t)
		var inner := outer - 26.0 * sin(t * PI)
		pts.append(Vector2(cos(a), sin(a)) * inner + Vector2(-10.0, 0.0))
		cols.append(Color(0.55, 0.75, 1.0, 0.0))
	arc.polygon = pts
	arc.vertex_colors = cols
	parent.add_child(arc)

	arc.rotation = -0.35 * facing_dir
	var tw := arc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "rotation", 0.25 * facing_dir, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "modulate:a", 0.0, 0.2).set_delay(0.04)
	tw.chain().tween_callback(arc.queue_free)


## Upward burst of glowing motes when an enemy is defeated.
static func spawn_death_burst(parent: Node, world_pos: Vector2, col: Color) -> void:
	if parent == null:
		return
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var p := CPUParticles2D.new()
	p.z_index = 23
	p.material = add_mat
	p.global_position = world_pos
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 26
	p.lifetime = 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(26.0, 40.0)
	p.direction = Vector2(0, -1)
	p.spread = 35.0
	p.gravity = Vector2(0, -60)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 140.0
	p.damping_min = 40.0
	p.damping_max = 80.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	ramp.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = ramp
	p.emitting = true
	parent.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(p.queue_free)
