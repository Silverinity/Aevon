extends Control
## The faint ringed emblem in the corner of panels.


func _draw() -> void:
	var centre := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	var colour := Color(1, 1, 1, 0.045)
	draw_arc(centre, radius * 0.88, 0.0, TAU, 48, colour, radius * 0.22)
	draw_arc(centre, radius * 0.38, 0.0, TAU, 32, colour, radius * 0.14)
	var tip := radius * 0.17
	draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -tip), centre + Vector2(tip, 0),
		centre + Vector2(0, tip), centre + Vector2(-tip, 0)]), colour)
