extends "res://scripts/ui/window.gd"
## Aevons that did not fit in the team. Finishes with a box index, or null.

const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")


func open() -> void:
	build("Box", Vector2(380, 240))
	var stored := Party.box()
	Style.label(body, "%d stored. Choose one to take it into your team." % stored.size(), Rect2(10, 4, 360, 16), 8, Style.MUTED)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 24)
	scroll.size = Vector2(364, 186)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 6
	scroll.add_child(grid)

	if stored.is_empty():
		Style.label(body, "The box is empty.", Rect2(8, 100, 364, 20), 10, Style.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	for i in stored.size():
		var aevon: Dictionary = stored[i]
		var tile := Button.new()
		Style.style_button(tile)
		tile.custom_minimum_size = Vector2(56, 60)
		tile.tooltip_text = Party.describe(aevon)
		tile.pressed.connect(finish.bind(i))
		grid.add_child(tile)
		Style.picture(tile, Database.sprite(int(aevon["dex"]), "front"), Rect2(4, 0, 48, 48))
		Style.label(tile, "Lv%d" % int(aevon["level"]), Rect2(0, 47, 56, 12), 7, Style.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		if i == 0:
			tile.grab_focus()
