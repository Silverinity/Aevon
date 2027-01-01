extends "res://scripts/ui/window.gd"
## Your Aevons: a list on the left, the summary of the chosen one on the right.
## Finishes with {"front": index, "tab": tab} to reorder, or null.

const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")

var selected: int = 0
var tab: int = 0


func open() -> void:
	build("Aevon summary", Vector2(452, 272))
	_show_tab(tab)


func _show_tab(index: int) -> void:
	tab = index
	set_tabs(["Info", "Stats", "Moves"], tab, _show_tab)
	_refresh()


func _select(index: int) -> void:
	selected = index
	_refresh()


func _refresh() -> void:
	clear_body()
	var list := Party.members()
	if list.is_empty():
		Style.label(body, "You have no Aevon yet. Visit Professor Olmo.", Rect2(0, 100, 452, 20), 10, Style.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		return
	selected = clampi(selected, 0, list.size() - 1)
	var current: Button
	for i in list.size():
		var aevon: Dictionary = list[i]
		var row := Style.button(body, "", Rect2(6, 6 + i * 40, 104, 37), _select.bind(i))
		if i == selected:
			row.add_theme_stylebox_override("normal", Style.box(Style.BLUE_DARK, Style.BLUE, 1))
			current = row
		Style.picture(row, Database.face(int(aevon["dex"])), Rect2(3, 3, 32, 31))
		Style.label(row, Aevon.display_name(aevon), Rect2(39, 3, 64, 13), 8)
		Style.label(row, "Lv%d" % int(aevon["level"]), Rect2(39, 16, 40, 12), 7, Style.MUTED)
		Style.hp_bar(row, Rect2(39, 30, 58, 3), float(int(aevon["hp"])) / float(Aevon.max_hp(aevon)))
	current.grab_focus()

	var chosen: Dictionary = list[selected]
	match tab:
		0:
			_info(chosen)
		1:
			_stats(chosen)
		2:
			_moves(chosen)
	_picture_card(chosen)


func _row(y: float, title: String, value: String) -> void:
	Icon.add(body, "arrow", Rect2(116, y + 6, 7, 7), Style.BLUE)
	Style.label(body, title, Rect2(126, y, 60, 19), 8, Style.MUTED)
	Style.panel(body, Rect2(186, y, 126, 19), Style.TILE)
	Style.label(body, value, Rect2(192, y, 118, 19), 8)


func _info(aevon: Dictionary) -> void:
	var growth := str(Aevon.species(aevon)["growth"])
	var next := Aevon.exp_for_level(growth, int(aevon["level"]) + 1) - int(aevon["exp"])
	_row(6, "Codex No.", "%03d" % int(aevon["dex"]))
	_row(27, "Nature", str(aevon["temperament"]))
	_row(48, "Gender", str(aevon["gender"]).capitalize() if not str(aevon["gender"]).is_empty() else "None")
	_row(69, "Bond", str(int(aevon["bond"])))
	_row(90, "XP", str(int(aevon["exp"])))
	_row(111, "To next Lv", str(maxi(0, next)) if int(aevon["level"]) < Aevon.MAX_LEVEL else "-")
	Style.bar(body, Rect2(118, 134, 194, 3), Aevon.exp_ratio(aevon))
	Style.label(body, str(aevon["ability"]).to_upper(), Rect2(118, 146, 194, 14), 9, Style.BLUE)
	Style.paragraph(body, Database.ability_text(str(aevon["ability"])), Rect2(118, 162, 194, 60), 8, Style.MUTED)


func _stats(aevon: Dictionary) -> void:
	for i in 6:
		var y := 6.0 + i * 36.0
		var value := Aevon.stat(aevon, i)
		var text := "%d/%d" % [int(aevon["hp"]), value] if i == Aevon.HP else str(value)
		_row(y, Aevon.STAT_NAMES[i], text)
		Style.bar(body, Rect2(186, y + 21, 126, 2), value / 200.0)
		Style.label(body, "IV %d   EV %d" % [int(aevon["ivs"][i]), int(aevon["evs"][i])], Rect2(186, y + 23, 126, 11), 7, Style.MUTED)


func _moves(aevon: Dictionary) -> void:
	var y := 6.0
	for move in aevon["moves"]:
		var data := Database.move(str(move["name"]))
		Style.panel(body, Rect2(118, y, 194, 52), Style.TILE)
		Style.label(body, str(move["name"]), Rect2(124, y + 2, 120, 16), 9)
		Style.label(body, "PP %d/%d" % [int(move["pp"]), int(move["max_pp"])], Rect2(240, y + 2, 66, 16), 8, Style.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		Style.chip(body, str(data["type"]), Vector2(124, y + 20))
		var power := str(int(data["power"])) if int(data["power"]) > 0 else "-"
		var accuracy := str(int(data["accuracy"])) if int(data["accuracy"]) > 0 else "-"
		Style.label(body, str(data["category"]), Rect2(178, y + 19, 60, 14), 8, Style.MUTED)
		Style.label(body, "Pow %s  Acc %s" % [power, accuracy], Rect2(124, y + 35, 182, 14), 8, Style.MUTED)
		y += 56.0


func _picture_card(aevon: Dictionary) -> void:
	Style.panel(body, Rect2(320, 6, 126, 238), Color(0.06, 0.08, 0.1, 0.9))
	Style.emblem(body, Rect2(326, 30, 114, 114))
	Style.panel(body, Rect2(348, 137, 70, 5), Color(0, 0, 0, 0.4))
	Style.label(body, Aevon.display_name(aevon).to_upper(), Rect2(326, 8, 80, 16), 9)
	Style.label(body, "LVL %d" % int(aevon["level"]), Rect2(396, 8, 46, 16), 8, Style.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.picture(body, Database.sprite(int(aevon["dex"]), "front"), Rect2(323, 28, 120, 120))
	var x := 326.0
	for type in Aevon.types(aevon):
		Style.chip(body, str(type), Vector2(x, 154))
		x += 52.0
	var status := str(aevon["status"]).to_upper() if int(aevon["hp"]) > 0 else "FAINTED"
	Style.label(body, status, Rect2(326, 170, 114, 14), 8, Color("#f0b429"))
	var full := Aevon.max_hp(aevon)
	Style.label(body, "HP", Rect2(326, 186, 40, 14), 8, Style.MUTED)
	Style.label(body, "%d/%d" % [int(aevon["hp"]), full], Rect2(366, 186, 74, 14), 8, Style.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	Style.hp_bar(body, Rect2(326, 202, 114, 4), float(int(aevon["hp"])) / float(full))
	if selected > 0:
		Style.button(body, "MOVE TO FRONT", Rect2(326, 214, 114, 22), _front, 8)


func _front() -> void:
	finish({"front": selected, "tab": tab})
