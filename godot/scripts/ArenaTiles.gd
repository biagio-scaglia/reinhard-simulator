extends TileMapLayer
## Builds the gothic-fantasy arena TileSet from res://assets/tiles/arena_tileset.png
## and lays out the background walls, pillars, banners, torches, and stone floor.

const TILESET_TEX_PATH := "res://assets/tiles/arena_tileset.png"
const TILE_SIZE := 64

# Tile atlas coordinates (x, y) in the 8x4 grid (see tools/gen_tiles.py)
const ATLAS_COLS := 8
const ATLAS_ROWS := 4
const T_FLOOR_A := Vector2i(0, 0)
const T_FLOOR_B := Vector2i(1, 0)
const T_FLOOR_GOLD := Vector2i(2, 0)
const T_FOUND_A := Vector2i(3, 0)
const T_FOUND_B := Vector2i(4, 0)
const T_WALL_A := Vector2i(5, 0)
const T_WALL_B := Vector2i(6, 0)
const T_WALL_CRACK := Vector2i(7, 0)
const T_PILLAR_TOP := Vector2i(0, 1)
const T_PILLAR_MID := Vector2i(1, 1)
const T_PILLAR_BASE := Vector2i(2, 1)
const T_BALUSTRADE := Vector2i(3, 1)
const T_CORNICE := Vector2i(4, 1)
const T_TORCH := Vector2i(5, 1)
const T_WALL_MOSS := Vector2i(6, 1)
const T_VAULT := Vector2i(7, 1)
const T_WIN_TL := Vector2i(0, 2)
const T_WIN_TR := Vector2i(1, 2)
const T_BANNER_TOP := Vector2i(2, 2)
const T_FOUND_TOP := Vector2i(4, 2)
const T_PLAQUE := Vector2i(5, 2)
const T_WIN_BL := Vector2i(0, 3)
const T_WIN_BR := Vector2i(1, 3)
const T_BANNER_BOT := Vector2i(2, 3)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate = Color(0.88, 0.90, 0.98, 1.0)
	_setup_tileset()
	_build_arena()
	_spawn_window_moonlight()
	_spawn_torch_glows()
	_spawn_courtyard_depth_gradients()


func _spawn_torch_glows() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 0.72, 0.30, 0.42),
		Color(1.0, 0.48, 0.14, 0.16),
		Color(0.9, 0.30, 0.08, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill = GradientTexture2D.FILL_RADIAL
	grad_tex.fill_from = Vector2(0.5, 0.5)
	grad_tex.fill_to = Vector2(0.5, 0.0)
	grad_tex.width = 192
	grad_tex.height = 192

	for tx in [4, 9, 14, 19]:
		var holder := Node2D.new()
		holder.position = Vector2(tx * TILE_SIZE + 32, 4 * TILE_SIZE + 24)
		add_child(holder)

		var glow := Sprite2D.new()
		glow.texture = grad_tex
		glow.material = add_mat
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		holder.add_child(glow)

		var embers := CPUParticles2D.new()
		embers.position = Vector2(0, -6)
		embers.amount = 6
		embers.lifetime = 1.1
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(6, 4)
		embers.direction = Vector2(0, -1)
		embers.spread = 28.0
		embers.gravity = Vector2(0, -18)
		embers.initial_velocity_min = 12.0
		embers.initial_velocity_max = 26.0
		embers.scale_amount_min = 1.5
		embers.scale_amount_max = 3.0
		embers.color = Color(1.0, 0.75, 0.28, 0.75)
		holder.add_child(embers)

		var tween := create_tween().set_loops()
		tween.tween_property(glow, "scale", Vector2(1.12, 1.12), randf_range(0.4, 0.65))
		tween.tween_property(glow, "scale", Vector2(0.92, 0.92), randf_range(0.4, 0.65))


func _spawn_window_moonlight() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for wx in [2, 7, 12, 17]:
		var beam := Polygon2D.new()
		beam.material = add_mat
		var x0 := float(wx * TILE_SIZE + 10)
		var x1 := float((wx + 1) * TILE_SIZE + 54)
		var y_top := float(3 * TILE_SIZE + 12)
		var y_bot := float(8 * TILE_SIZE + 6)
		beam.polygon = PackedVector2Array([
			Vector2(x0, y_top),
			Vector2(x1, y_top),
			Vector2(x1 + 58.0, y_bot),
			Vector2(x0 + 18.0, y_bot),
		])
		beam.vertex_colors = PackedColorArray([
			Color(0.32, 0.50, 0.92, 0.11),
			Color(0.32, 0.50, 0.92, 0.11),
			Color(0.24, 0.42, 0.85, 0.0),
			Color(0.24, 0.42, 0.85, 0.0),
		])
		add_child(beam)


func _spawn_courtyard_depth_gradients() -> void:
	# Soft shadow under the upper cornice and along the lower foundation
	var top_shadow := Polygon2D.new()
	top_shadow.polygon = PackedVector2Array([
		Vector2(-64, 2 * TILE_SIZE),
		Vector2(1408, 2 * TILE_SIZE),
		Vector2(1408, 3 * TILE_SIZE + 24),
		Vector2(-64, 3 * TILE_SIZE + 24),
	])
	top_shadow.vertex_colors = PackedColorArray([
		Color(0.02, 0.02, 0.06, 0.55),
		Color(0.02, 0.02, 0.06, 0.55),
		Color(0.02, 0.02, 0.06, 0.0),
		Color(0.02, 0.02, 0.06, 0.0),
	])
	add_child(top_shadow)

	var bot_shadow := Polygon2D.new()
	bot_shadow.polygon = PackedVector2Array([
		Vector2(-64, 9 * TILE_SIZE),
		Vector2(1408, 9 * TILE_SIZE),
		Vector2(1408, 13 * TILE_SIZE),
		Vector2(-64, 13 * TILE_SIZE),
	])
	bot_shadow.vertex_colors = PackedColorArray([
		Color(0.02, 0.02, 0.05, 0.0),
		Color(0.02, 0.02, 0.05, 0.0),
		Color(0.02, 0.02, 0.05, 0.65),
		Color(0.02, 0.02, 0.05, 0.65),
	])
	add_child(bot_shadow)


func _setup_tileset() -> void:
	var tex := load(TILESET_TEX_PATH) as Texture2D
	if tex == null:
		push_error("ArenaTiles: Could not load " + TILESET_TEX_PATH)
		return

	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)

	for gy in range(ATLAS_ROWS):
		for gx in range(ATLAS_COLS):
			source.create_tile(Vector2i(gx, gy))

	ts.add_source(source, 0)
	tile_set = ts


func _build_arena() -> void:
	clear()
	# Position so row 8 starts at y = 490 (Reinhard's ground plane)
	position = Vector2(0, 490 - 8 * TILE_SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1857  # fixed layout: same courtyard every run

	var cols := 22
	for x in range(-1, cols):
		set_cell(Vector2i(x, 0), 0, T_VAULT)
		set_cell(Vector2i(x, 1), 0, T_CORNICE)
		for y in range(2, 7):
			var roll := rng.randf()
			var wall := T_WALL_A if roll < 0.5 else T_WALL_B
			if roll > 0.93:
				wall = T_WALL_CRACK
			if y == 6 and rng.randf() < 0.22:
				wall = T_WALL_MOSS
			set_cell(Vector2i(x, y), 0, wall)
		set_cell(Vector2i(x, 7), 0, T_BALUSTRADE)
		var floor_tile := T_FLOOR_A if x % 2 == 0 else T_FLOOR_B
		if x % 5 == 2:
			floor_tile = T_FLOOR_GOLD
		set_cell(Vector2i(x, 8), 0, floor_tile)
		set_cell(Vector2i(x, 9), 0, T_FOUND_TOP)
		for y in range(10, 13):
			set_cell(Vector2i(x, y), 0, T_FOUND_A if (x + y) % 3 else T_FOUND_B)

	# Pillars frame each bay
	for px in [0, 5, 10, 15, 20]:
		set_cell(Vector2i(px, 2), 0, T_PILLAR_TOP)
		for py in range(3, 7):
			set_cell(Vector2i(px, py), 0, T_PILLAR_MID)
		set_cell(Vector2i(px, 7), 0, T_PILLAR_BASE)

	# Arched windows (2x2), royal banners (1x2), torches
	for wx in [2, 7, 12, 17]:
		set_cell(Vector2i(wx, 3), 0, T_WIN_TL)
		set_cell(Vector2i(wx + 1, 3), 0, T_WIN_TR)
		set_cell(Vector2i(wx, 4), 0, T_WIN_BL)
		set_cell(Vector2i(wx + 1, 4), 0, T_WIN_BR)

	for bx in [6, 11, 16]:
		set_cell(Vector2i(bx, 3), 0, T_BANNER_TOP)
		set_cell(Vector2i(bx, 4), 0, T_BANNER_BOT)

	for tx in [4, 9, 14, 19]:
		set_cell(Vector2i(tx, 4), 0, T_TORCH)

	for qx in [1, 21]:
		set_cell(Vector2i(qx, 5), 0, T_PLAQUE)
