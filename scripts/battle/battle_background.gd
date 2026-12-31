extends Control
## Placeholder forest clearing, drawn in code until real battle art exists.


func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7 # the same forest every battle
	draw_rect(Rect2(0, 0, 640, 360), Color("#1d2440"))

	# Distant, then nearer tree trunks.
	for layer in 2:
		var trunk := Color("#2b2a3c") if layer == 0 else Color("#4a2f2c")
		for i in 9:
			var x := i * 78.0 + random.randf_range(-20, 20) + layer * 36.0
			var width := random.randf_range(10, 16) + layer * 8.0
			draw_rect(Rect2(x, 0, width, 150 + layer * 14), trunk)
			draw_rect(Rect2(x + 2, 0, 3, 150 + layer * 14), trunk.lightened(0.12))

	# Canopy.
	for i in 70:
		var at := Vector2(random.randf_range(0, 640), random.randf_range(-20, 46))
		var leaf := Color("#1f4a30").lerp(Color("#3f7a36"), random.randf())
		draw_circle(at, random.randf_range(14, 30), leaf)

	# Ground, lighter towards the middle of the clearing.
	draw_rect(Rect2(0, 148, 640, 212), Color("#2c6e3c"))
	_ellipse(Vector2(330, 245), Vector2(340, 100), Color("#35874a"))
	_ellipse(Vector2(330, 240), Vector2(240, 70), Color("#3f9c4e"))

	# Undergrowth along the tree line and grass tufts.
	for i in 55:
		var bush := Vector2(random.randf_range(0, 640), random.randf_range(142, 160))
		draw_circle(bush, random.randf_range(7, 15), Color("#245c34").lerp(Color("#3d8a40"), random.randf()))
	for i in 150:
		var tuft := Vector2(random.randf_range(0, 640), random.randf_range(168, 356))
		var blade := Color("#58b458") if random.randf() > 0.5 else Color("#28623a")
		draw_line(tuft, tuft + Vector2(-3, -6), blade, 1.0)
		draw_line(tuft, tuft + Vector2(0, -8), blade, 1.0)
		draw_line(tuft, tuft + Vector2(3, -6), blade, 1.0)


func _ellipse(centre: Vector2, radius: Vector2, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 48:
		var angle := TAU * float(i) / 48.0
		points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(points, colour)
