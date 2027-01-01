extends "res://scripts/ui/window.gd"
## The Aevon Codex: everything seen so far. Caught Aevons show their full entry.

const Database := preload("res://scripts/data/database.gd")
const Party := preload("res://scripts/data/party.gd")

const STAT_SHORT: Array[String] = ["HP", "ATK", "DEF", "SPA", "SPD", "SPE"]

var _detail := Control.new()


func open() -> void:
	build("Aevon Codex", Vector2(440, 268))
	var seen: Array[int] = []
	var caught := 0
	for key in Party.codex():
		seen.append(int(key))
		if int(Party.codex()[key]) == 2:
			caught += 1
	seen.sort()
	Style.label(body, "SEEN %d    CAUGHT %d" % [seen.size(), caught], Rect2(10, 4, 140, 16), 8, Style.BLUE)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 22)
	scroll.size = Vector2(150, 216)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	scroll.add_child(rows)
	body.add_child(_detail)

	if seen.is_empty():
		Style.label(body, "Nothing recorded yet.", Rect2(168, 100, 260, 20), 10, Style.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	for i in seen.size():
		var dex := seen[i]
		var row := Button.new()
		Style.style_button(row, 8)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size = Vector2(140, 20)
		row.text = " %03d  %s" % [dex, Database.species(dex)["name"]]
		row.focus_entered.connect(_show_entry.bind(dex))
		row.pressed.connect(_show_entry.bind(dex))
		rows.add_child(row)
		if Party.is_caught(dex):
			Icon.add(row, "aevon", Rect2(124, 4, 12, 12), Color("#e8584c"))
		if i == 0:
			row.grab_focus()


func _show_entry(dex: int) -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	var data := Database.species(dex)
	Style.panel(_detail, Rect2(166, 6, 266, 232), Style.TILE)
	Style.picture(_detail, Database.sprite(dex, "front"), Rect2(170, 10, 104, 104))
	Style.label(_detail, str(data["name"]).to_upper(), Rect2(280, 14, 146, 18), 11)
	Style.label(_detail, str(data["classification"]), Rect2(280, 32, 146, 14), 8, Style.MUTED)
	var x := 280.0
	for type in data["types"]:
		Style.chip(_detail, str(type), Vector2(x, 52))
		x += 52.0
	if not Party.is_caught(dex):
		Style.paragraph(_detail, "Catch this Aevon to fill in its entry.", Rect2(176, 124, 246, 40), 9, Style.MUTED)
		return
	Style.label(_detail, "%.1f m    %.1f kg" % [float(data["height"]), float(data["weight"])], Rect2(280, 72, 146, 14), 8, Style.MUTED)
	Style.paragraph(_detail, str(data["description"]), Rect2(176, 118, 246, 46), 8)
	for i in 6:
		var y := 168.0 + i * 11.0
		var value := int(data["base"][i])
		Style.label(_detail, STAT_SHORT[i], Rect2(176, y, 30, 11), 7, Style.MUTED)
		Style.label(_detail, str(value), Rect2(208, y, 24, 11), 7)
		Style.bar(_detail, Rect2(236, y + 4, 184, 3), value / 160.0)
