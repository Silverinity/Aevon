extends Control
## Name, level, health and status of one side. The player's box also shows HP
## numbers and the experience bar.

const BLUE := Color("#2fa8e6")

var title: String = ""
var level: int = 5
var max_hp: int = 22
var own: bool = false
var font: Font
var status: String = "":
	set(value):
		status = value
		queue_redraw()
## Progress to the next level, shown on the player's box only.
var exp_ratio: float = 0.0:
	set(value):
		exp_ratio = value
		queue_redraw()

const STATUS_TAGS := {
	"burn": ["BRN", Color("#e8682c")], "poison": ["PSN", Color("#9a4cc0")], "toxic": ["PSN", Color("#6c2a90")],
	"paralysis": ["PAR", Color("#c9a018")], "sleep": ["SLP", Color("#78808c")], "freeze": ["FRZ", Color("#4aa8d0")],
}

## Tweened after a hit, so the bar drains smoothly.
var shown_hp: float = 22.0:
	set(value):
		shown_hp = value
		queue_redraw()


func _draw() -> void:
	var width := size.x
	var ratio := clampf(shown_hp / float(max_hp), 0.0, 1.0)
	var bar := BLUE
	if ratio <= 0.2:
		bar = Color("#e8483c")
	elif ratio <= 0.5:
		bar = Color("#f0b429")

	draw_rect(Rect2(0, 0, width, 26), Color(0.07, 0.1, 0.13, 0.88))
	draw_string(font, Vector2(10, 17), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
	draw_string(font, Vector2(0, 17), "LVL %d" % level, HORIZONTAL_ALIGNMENT_RIGHT, width - 10, 10, Color("#d5dde3"))

	if STATUS_TAGS.has(status):
		var tag: Array = STATUS_TAGS[status]
		draw_rect(Rect2(width - 74, 8, 24, 12), tag[1])
		draw_string(font, Vector2(width - 74, 17), tag[0], HORIZONTAL_ALIGNMENT_CENTER, 24, 8, Color.WHITE)

	if own:
		draw_rect(Rect2(0, 0, width, 2), BLUE)
		draw_rect(Rect2(0, 43, width * exp_ratio, 2), Color("#58d0ff"))
		draw_rect(Rect2(0, 26, width, 17), Color(0.16, 0.2, 0.23, 0.92))
		draw_string(font, Vector2(0, 36), "%d/%d" % [ceili(shown_hp), max_hp], HORIZONTAL_ALIGNMENT_CENTER, width, 8, Color.WHITE)
		draw_rect(Rect2(8, 39, width - 16, 3), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(8, 39, (width - 16) * ratio, 3), bar)
	else:
		draw_rect(Rect2(0, 26, width, 3), Color(0.04, 0.06, 0.08, 0.9))
		draw_rect(Rect2(0, 26, width * ratio, 3), bar)
		# Team markers: a wild Aevon fights alone.
		for i in 6:
			var centre := Vector2(7 + i * 11, 36)
			if i == 0:
				draw_circle(centre, 4, Color.WHITE)
				draw_circle(centre + Vector2(0, -1), 3, Color("#e04848"))
				draw_rect(Rect2(centre.x - 4, centre.y - 0.5, 8, 1), Color("#202830"))
			else:
				draw_circle(centre, 3, Color(1, 1, 1, 0.25))
