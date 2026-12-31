extends "res://world/systems/map_controller.gd"
## Temporary interior: a plain floor with walls and an exit mat.

const TILE := 32
const SIZE := Vector2i(9, 7)
const EXIT := Vector2i(4, 6)

@export var title: String = "Room"


func _ready() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	for y in range(-1, SIZE.y + 1):
		for x in range(-1, SIZE.x + 1):
			# The top row is the back wall.
			if x < 0 or x >= SIZE.x or y < 1 or y >= SIZE.y:
				var shape := CollisionShape2D.new()
				var rect := RectangleShape2D.new()
				rect.size = Vector2(TILE, TILE)
				shape.shape = rect
				shape.position = Vector2(x, y) * TILE + Vector2(TILE, TILE) / 2.0
				body.add_child(shape)

	var label := Label.new()
	label.text = title
	label.position = Vector2(0, -28)
	label.size = Vector2(SIZE.x * TILE, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)


func _draw() -> void:
	draw_rect(Rect2(-640, -360, 1600, 960), Color.BLACK)
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			var colour := Color("#b98f62") if (x + y) % 2 == 0 else Color("#ad8357")
			if y == 0:
				colour = Color("#7d7590")
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), colour)
	draw_rect(Rect2(EXIT.x * TILE + 2, EXIT.y * TILE + 8, TILE - 4, TILE - 10), Color("#9c3b3b"))
