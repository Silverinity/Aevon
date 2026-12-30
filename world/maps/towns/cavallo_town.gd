extends Node2D
## Cavallo Town's first playable terrain blockout.
## 60 x 45 cells, 32 px per cell. Palette colours are sampled by eye
## from assets/tilesets/cavallo_town/master_pallete.jpeg.

const MAP_WIDTH := 60
const MAP_HEIGHT := 45
const TILE_SIZE := 32

const GRASS := Color("#6fbd45")
const GRASS_LIGHT := Color("#8bcf55")
const GRASS_DARK := Color("#4b963b")
const SAND := Color("#ead39a")
const SAND_LIGHT := Color("#f4e3b5")
const SAND_DARK := Color("#d6bb7c")
const SHALLOW := Color("#48c5bd")
const SHALLOW_LIGHT := Color("#73d8cb")
const DEEP_WATER := Color("#347fbd")
const DEEP_LIGHT := Color("#4c9bd0")
const DIRT := Color("#b68a55")
const DIRT_LIGHT := Color("#d0a56b")
const STONE := Color("#99938a")
const STONE_LIGHT := Color("#b9b1a3")
const ROCK := Color("#81776a")
const ROCK_LIGHT := Color("#a29480")

var _blocked := {}

func _ready() -> void:
	_build_collision()
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player != null:
		var camera := player.get_node_or_null("Camera2D") as Camera2D
		if camera != null:
			apply_camera_limits(camera)
	queue_redraw()

func apply_camera_limits(camera: Camera2D) -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = MAP_WIDTH * TILE_SIZE
	camera.limit_bottom = MAP_HEIGHT * TILE_SIZE
	camera.reset_smoothing()

func _draw() -> void:
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			_draw_terrain_cell(x, y)
	_draw_paths()
	_draw_cliffs()
	_draw_harbour()
	_draw_vegetation()

func _draw_terrain_cell(x: int, y: int) -> void:
	var cell := Vector2i(x, y)
	var rect := Rect2(Vector2(x, y) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
	var coast := _coast_x(y)
	var colour := GRASS
	if x >= coast:
		colour = DEEP_WATER if x >= coast + 3 else SHALLOW
	elif x >= coast - 3:
		colour = SAND
	draw_rect(rect, colour)
	var seed_value := absi(hash(cell))
	if colour == GRASS:
		if seed_value % 7 == 0:
			draw_rect(Rect2(rect.position + Vector2(7, 8), Vector2(3, 2)), GRASS_LIGHT)
		if seed_value % 11 == 0:
			draw_rect(Rect2(rect.position + Vector2(21, 22), Vector2(2, 3)), GRASS_DARK)
	elif colour == SAND:
		if seed_value % 5 == 0:
			draw_rect(Rect2(rect.position + Vector2(8, 10), Vector2(3, 2)), SAND_LIGHT)
		if seed_value % 9 == 0:
			draw_rect(Rect2(rect.position + Vector2(22, 23), Vector2(2, 2)), SAND_DARK)
	else:
		if seed_value % 4 == 0:
			draw_rect(Rect2(rect.position + Vector2(5, 9), Vector2(8, 2)), SHALLOW_LIGHT if colour == SHALLOW else DEEP_LIGHT)
		if seed_value % 6 == 0:
			draw_rect(Rect2(rect.position + Vector2(20, 23), Vector2(5, 2)), SHALLOW_LIGHT if colour == SHALLOW else DEEP_LIGHT)

func _coast_x(y: int) -> int:
	# A gently irregular coast with a wider sandy inlet in the south.
	var bend := int(round(sin(float(y) * 0.16) * 2.0))
	var inlet := 5 if y >= 31 and y <= 39 else 0
	return 42 + bend - inlet

func _draw_paths() -> void:
	# Main footpath from the western entrance to the harbour.
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			var p := Vector2(x + 0.5, y + 0.5)
			var dirt_path := _near_segment(p, Vector2(2, 22), Vector2(17, 22), 1.35)
			dirt_path = dirt_path or _near_segment(p, Vector2(17, 22), Vector2(25, 26), 1.25)
			dirt_path = dirt_path or _near_segment(p, Vector2(25, 26), Vector2(34, 33), 1.25)
			var plaza := p.distance_to(Vector2(17, 22)) < 3.2
			var harbour_walk := _near_segment(p, Vector2(34, 33), Vector2(39, 33), 1.0)
			if dirt_path or plaza:
				var colour := STONE if plaza or harbour_walk else DIRT
				var pos := Vector2(x, y) * TILE_SIZE
				draw_rect(Rect2(pos, Vector2.ONE * TILE_SIZE), colour)
				draw_rect(Rect2(pos + Vector2(4, 5), Vector2(10, 3)), STONE_LIGHT if colour == STONE else DIRT_LIGHT)
				draw_rect(Rect2(pos + Vector2(19, 20), Vector2(7, 3)), STONE_LIGHT if colour == STONE else DIRT_LIGHT)

func _near_segment(point: Vector2, a: Vector2, b: Vector2, radius: float) -> bool:
	var ab := b - a
	var length_sq := ab.length_squared()
	var t := 0.0 if length_sq == 0.0 else clampf((point - a).dot(ab) / length_sq, 0.0, 1.0)
	return point.distance_to(a + ab * t) <= radius

func _draw_cliffs() -> void:
	# Rocky northern ridge and scattered coastal outcrops.
	for x in range(5, 17):
		var y := 5 + int(round(sin(float(x) * 0.55) * 1.2))
		var pos := Vector2(x * TILE_SIZE, y * TILE_SIZE)
		draw_rect(Rect2(pos, Vector2(TILE_SIZE, 8)), ROCK)
		draw_rect(Rect2(pos + Vector2(0, 8), Vector2(TILE_SIZE, 5)), ROCK_LIGHT)
		draw_rect(Rect2(pos + Vector2(4, 2), Vector2(12, 3)), SAND_DARK)
	# Rocks beside the beach.
	for cell in [Vector2i(37, 13), Vector2i(39, 17), Vector2i(36, 27), Vector2i(38, 38), Vector2i(33, 40)]:
		var p := Vector2(cell) * TILE_SIZE
		draw_rect(Rect2(p + Vector2(5, 13), Vector2(22, 13)), ROCK)
		draw_rect(Rect2(p + Vector2(9, 8), Vector2(14, 8)), ROCK_LIGHT)

func _draw_harbour() -> void:
	# Short wooden pier extending from the sandy inlet.
	for x in range(38, 43):
		var p := Vector2(x * TILE_SIZE, 33 * TILE_SIZE)
		draw_rect(Rect2(p, Vector2(TILE_SIZE, 20)), Color("#9b7049"))
		draw_rect(Rect2(p + Vector2(2, 4), Vector2(28, 2)), Color("#c39562"))
		draw_rect(Rect2(p + Vector2(2, 13), Vector2(28, 2)), Color("#76563e"))
	for x in [38, 42]:
		draw_rect(Rect2(Vector2(x * TILE_SIZE + 4, 33 * TILE_SIZE + 18), Vector2(5, 7)), Color("#674a36"))

func _draw_vegetation() -> void:
	# Deliberately sparse clusters keep the routes clear for walking.
	var bushes := [
		Vector2i(4, 10), Vector2i(8, 12), Vector2i(12, 8), Vector2i(23, 8),
		Vector2i(28, 12), Vector2i(7, 32), Vector2i(13, 35), Vector2i(25, 36),
		Vector2i(30, 18), Vector2i(32, 23), Vector2i(5, 28), Vector2i(21, 31)
	]
	for cell in bushes:
		var p := Vector2(cell) * TILE_SIZE
		draw_rect(Rect2(p + Vector2(7, 13), Vector2(18, 12)), GRASS_DARK)
		draw_rect(Rect2(p + Vector2(10, 7), Vector2(12, 13)), Color("#3f873e"))
		draw_rect(Rect2(p + Vector2(12, 9), Vector2(7, 7)), Color("#75b94b"))
	var flowers := [Vector2i(3, 16), Vector2i(10, 18), Vector2i(22, 13), Vector2i(29, 29), Vector2i(14, 30), Vector2i(6, 37)]
	for i in range(flowers.size()):
		var p := Vector2(flowers[i]) * TILE_SIZE + Vector2(15, 15)
		var petal := Color("#f5e8d0") if i % 2 == 0 else Color("#e88b83")
		draw_rect(Rect2(p + Vector2(-2, -2), Vector2(5, 5)), petal)
		draw_rect(Rect2(p, Vector2(2, 2)), Color("#e7bd55"))

func _build_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "TerrainCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	# Merge each row's blocked cells into one rectangle to keep physics light.
	for y in range(MAP_HEIGHT):
		var run_start := -1
		for x in range(MAP_WIDTH + 1):
			var blocked := x == MAP_WIDTH or _is_blocked_cell(x, y)
			if blocked and run_start == -1:
				run_start = x
			elif not blocked and run_start != -1:
				var width := x - run_start
				var shape_node := CollisionShape2D.new()
				var shape := RectangleShape2D.new()
				shape.size = Vector2(width * TILE_SIZE, TILE_SIZE)
				shape_node.shape = shape
				shape_node.position = Vector2((run_start + x) * 0.5 * TILE_SIZE, (y + 0.5) * TILE_SIZE)
				body.add_child(shape_node)
				run_start = -1

func _is_blocked_cell(x: int, y: int) -> bool:
	# The wooden pier is walkable even though it extends over the water.
	if y == 33 and x >= 38 and x <= 42:
		return false
	# Sea, the northern ridge, boulders and dense bushes block movement.
	if x >= _coast_x(y):
		return true
	if x >= 5 and x <= 16:
		var ridge_y := 5 + int(round(sin(float(x) * 0.55) * 1.2))
		if y == ridge_y or y == ridge_y + 1:
			return true
	var obstacles := [
		Vector2i(4, 10), Vector2i(8, 12), Vector2i(12, 8), Vector2i(23, 8),
		Vector2i(28, 12), Vector2i(7, 32), Vector2i(13, 35), Vector2i(25, 36),
		Vector2i(30, 18), Vector2i(32, 23), Vector2i(5, 28), Vector2i(21, 31),
		Vector2i(37, 13), Vector2i(39, 17), Vector2i(36, 27), Vector2i(38, 38), Vector2i(33, 40)
	]
	for obstacle in obstacles:
		if x == obstacle.x and y == obstacle.y:
			return true
	return false
