extends Button
## One entry of the battle menu: dark bar, blue when selected, with a small icon.

var icon_name: String = ""


func _init() -> void:
	custom_minimum_size = Vector2(128, 27)
	size = custom_minimum_size
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_font_size_override("font_size", 10)
	add_theme_color_override("font_color", Color("#d5dde3"))
	add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
	for state: String in ["font_focus_color", "font_hover_color", "font_pressed_color"]:
		add_theme_color_override(state, Color.WHITE)

	var idle := _bar(Color(0.07, 0.1, 0.13, 0.88))
	var selected := _bar_gradient(Color("#2f7fc9"), Color("#2fb0ea"))
	add_theme_stylebox_override("normal", idle)
	add_theme_stylebox_override("disabled", idle)
	add_theme_stylebox_override("hover", selected)
	add_theme_stylebox_override("pressed", selected)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	focus_entered.connect(_highlight.bind(true, selected, idle))
	focus_exited.connect(_highlight.bind(false, selected, idle))
	mouse_entered.connect(func() -> void:
		if not disabled:
			grab_focus()
	)


func _highlight(on: bool, selected: StyleBox, idle: StyleBox) -> void:
	add_theme_stylebox_override("normal", selected if on else idle)
	queue_redraw()


func _bar(colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_width_bottom = 1
	box.border_color = Color("#2fa8e6")
	box.content_margin_left = 30
	return box


func _bar_gradient(left: Color, right: Color) -> StyleBoxTexture:
	var gradient := Gradient.new()
	gradient.set_color(0, left)
	gradient.set_color(1, right)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 27
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.content_margin_left = 30
	return box


func _draw() -> void:
	var c := Vector2(15, size.y / 2.0)
	var colour := Color.WHITE if not disabled else Color(1, 1, 1, 0.3)
	match icon_name:
		"fight":
			draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), colour, 1.5)
			draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), colour, 1.5)
			draw_line(c + Vector2(-6, 2), c + Vector2(-2, 6), colour, 1.5)
			draw_line(c + Vector2(6, 2), c + Vector2(2, 6), colour, 1.5)
		"bag":
			draw_rect(Rect2(c + Vector2(-5, -2), Vector2(10, 8)), colour)
			draw_arc(c + Vector2(0, -2), 3.5, PI, TAU, 10, colour, 1.5)
		"aevon":
			draw_arc(c, 5.5, 0, TAU, 20, colour, 1.5)
			draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), colour, 1.5)
			draw_circle(c, 2, colour)
		"run":
			draw_circle(c + Vector2(2, -5), 2, colour)
			draw_polyline(PackedVector2Array([c + Vector2(1, -3), c + Vector2(-1, 1), c + Vector2(3, 3), c + Vector2(2, 7)]), colour, 1.5)
			draw_line(c + Vector2(-1, 1), c + Vector2(-5, 5), colour, 1.5)
			draw_line(c + Vector2(0, -2), c + Vector2(5, 0), colour, 1.5)
		"back":
			draw_polyline(PackedVector2Array([c + Vector2(2, -5), c + Vector2(-3, 0), c + Vector2(2, 5)]), colour, 1.5)
		"move":
			draw_circle(c, 4, colour)
