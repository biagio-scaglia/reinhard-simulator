extends TileMapLayer
## Builds the gothic-fantasy arena TileSet from res://assets/tiles/arena_tileset.png
## and lays out the background walls, pillars, banners, torches, and stone floor.

const TILESET_TEX_PATH := "res://assets/tiles/arena_tileset.png"
const TILE_SIZE := 64

# Tile atlas coordinates (x, y) in the 6x2 grid
const T_FLOOR_A := Vector2i(0, 0)
const T_FLOOR_B := Vector2i(1, 0)
const T_FOUNDATION := Vector2i(2, 0)
const T_WALL := Vector2i(3, 0)
const T_PILLAR_MID := Vector2i(4, 0)
const T_PILLAR_TOP := Vector2i(5, 0)
const T_PILLAR_BASE := Vector2i(0, 1)
const T_BANNER := Vector2i(1, 1)
const T_BALUSTRADE := Vector2i(2, 1)
const T_WINDOW := Vector2i(3, 1)
const T_TORCH := Vector2i(4, 1)
const T_CORNICE := Vector2i(5, 1)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate = Color(0.84, 0.86, 0.96, 1.0)
	_setup_tileset()
	_build_arena()
	_spawn_torch_glows()


func _spawn_torch_glows() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for tx in [9, 14, 19]:
		var holder := Node2D.new()
		holder.position = Vector2(tx * TILE_SIZE + 32, 4 * TILE_SIZE + 24)
		add_child(holder)

		for ring in [[95.0, 0.035], [60.0, 0.055], [32.0, 0.08]]:
			var glow := Polygon2D.new()
			glow.material = add_mat
			glow.color = Color(1.0, 0.62, 0.22, float(ring[1]))
			var r := float(ring[0])
			var pts := PackedVector2Array()
			for i in range(20):
				var ang := float(i) * TAU / 20.0
				pts.append(Vector2(cos(ang) * r, sin(ang) * r))
			glow.polygon = pts
			holder.add_child(glow)

		var tween := create_tween().set_loops()
		tween.tween_property(holder, "scale", Vector2(1.1, 1.1), randf_range(0.45, 0.7))
		tween.tween_property(holder, "scale", Vector2(0.94, 0.94), randf_range(0.45, 0.7))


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

	for gy in range(2):
		for gx in range(6):
			source.create_tile(Vector2i(gx, gy))

	ts.add_source(source, 0)
	tile_set = ts


func _build_arena() -> void:
	clear()
	# Position so row 8 starts at y = 490 (Reinhard's ground plane)
	position = Vector2(0, 490 - 8 * TILE_SIZE)

	var cols := 22
	for x in range(-1, cols):
		# Top cornice
		set_cell(Vector2i(x, 0), 0, T_FOUNDATION)
		set_cell(Vector2i(x, 1), 0, T_CORNICE)

		# Background stone wall rows 2..7
		for y in range(2, 8):
			set_cell(Vector2i(x, y), 0, T_WALL)

		# Balustrade along the back of the arena floor
		set_cell(Vector2i(x, 7), 0, T_BALUSTRADE)

		# Arena floor & deep stone foundation
		var floor_tile := T_FLOOR_A if (x % 3 != 0) else T_FLOOR_B
		set_cell(Vector2i(x, 8), 0, floor_tile)
		for y in range(9, 13):
			set_cell(Vector2i(x, y), 0, T_FOUNDATION)

	# Gothic windows, banners, torches, and pillars
	var pillar_cols := [5, 10, 15, 20]
	for px in pillar_cols:
		set_cell(Vector2i(px, 2), 0, T_PILLAR_TOP)
		for py in range(3, 7):
			set_cell(Vector2i(px, py), 0, T_PILLAR_MID)
		set_cell(Vector2i(px, 7), 0, T_PILLAR_BASE)

	for wx in [7, 12, 17]:
		set_cell(Vector2i(wx, 3), 0, T_WINDOW)
		set_cell(Vector2i(wx + 1, 3), 0, T_WINDOW)

	for bx in [6, 11, 16]:
		set_cell(Vector2i(bx, 4), 0, T_BANNER)

	for tx in [9, 14, 19]:
		set_cell(Vector2i(tx, 4), 0, T_TORCH)
