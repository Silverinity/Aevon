extends Control
## Small flat icons drawn in code, on a 16 x 16 grid.

var kind: String = ""
var tint: Color = Color("#e4ebf0")


static func add(parent: Node, icon_kind: String, rect: Rect2, colour: Color = Color("#e4ebf0")) -> Control:
	var icon: Control = (load("res://scripts/ui/icon.gd") as GDScript).new()
	icon.set("kind", icon_kind)
	icon.set("tint", colour)
	icon.position = rect.position
	icon.size = rect.size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / 16.0)
	var c := tint
	var dark := Color(0.08, 0.11, 0.14)
	match kind:
		"bag":
			draw_rect(Rect2(3, 6, 10, 8), c)
			draw_arc(Vector2(8, 6), 3.0, PI, TAU, 10, c, 1.5)
			draw_rect(Rect2(6, 9, 4, 2), dark)
		"aevon", "core":
			draw_circle(Vector2(8, 8), 6.0, c)
			draw_rect(Rect2(2, 7.2, 12, 1.6), dark)
			draw_circle(Vector2(8, 8), 2.4, dark)
			draw_circle(Vector2(8, 8), 1.3, c)
		"box":
			draw_rect(Rect2(2, 5, 12, 9), c)
			draw_rect(Rect2(1, 2, 14, 3), c)
			draw_rect(Rect2(6, 7, 4, 2), dark)
		"codex":
			draw_rect(Rect2(3, 2, 10, 12), c)
			draw_rect(Rect2(5, 2, 1, 12), dark)
			draw_circle(Vector2(9.5, 7), 2.0, dark)
		"card":
			draw_rect(Rect2(1, 3, 14, 10), c)
			draw_rect(Rect2(3, 5, 4, 5), dark)
			draw_rect(Rect2(9, 6, 4, 1.4), dark)
			draw_rect(Rect2(9, 9, 4, 1.4), dark)
		"pin":
			draw_circle(Vector2(8, 6), 4.5, c)
			draw_colored_polygon(PackedVector2Array([Vector2(4, 8), Vector2(12, 8), Vector2(8, 15)]), c)
			draw_circle(Vector2(8, 6), 1.8, dark)
		"clock":
			draw_arc(Vector2(8, 8), 6.0, 0.0, TAU, 24, c, 1.6)
			draw_line(Vector2(8, 8), Vector2(8, 4), c, 1.6)
			draw_line(Vector2(8, 8), Vector2(11, 9.5), c, 1.6)
		"arrow":
			draw_colored_polygon(PackedVector2Array([Vector2(5, 3), Vector2(12, 8), Vector2(5, 13)]), c)
		"menu":
			for y: int in [3, 7, 11]:
				draw_rect(Rect2(3, y, 10, 2), c)
		"close":
			draw_line(Vector2(4, 4), Vector2(12, 12), c, 1.8)
			draw_line(Vector2(12, 4), Vector2(4, 12), c, 1.8)
		"potion":
			draw_rect(Rect2(6, 2, 4, 2), c)
			draw_rect(Rect2(6.5, 4, 3, 2), c)
			draw_circle(Vector2(8, 10), 4.5, c)
			draw_rect(Rect2(5.5, 9, 5, 2), dark)
		"revive":
			draw_colored_polygon(PackedVector2Array([Vector2(8, 1), Vector2(14, 8), Vector2(8, 15), Vector2(2, 8)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(8, 4), Vector2(11, 8), Vector2(8, 12), Vector2(5, 8)]), Color(1, 1, 1, 0.5))
		"pp":
			draw_circle(Vector2(8, 10), 4.5, c)
			draw_colored_polygon(PackedVector2Array([Vector2(8, 1), Vector2(12.2, 8.5), Vector2(3.8, 8.5)]), c)
		"candy":
			draw_circle(Vector2(8, 8), 4.5, c)
			draw_colored_polygon(PackedVector2Array([Vector2(3.5, 8), Vector2(0, 4), Vector2(0, 12)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(12.5, 8), Vector2(16, 4), Vector2(16, 12)]), c)
		"shell":
			draw_circle(Vector2(8, 9), 6.0, c)
			for x: int in [4, 8, 12]:
				draw_line(Vector2(8, 14), Vector2(x, 4), dark, 1.0)
