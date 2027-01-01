extends "res://scripts/ui/window.gd"
## The main menu while walking. Finishes with the chosen entry, or null.

const ENTRIES := [["team", "Aevons", "aevon"], ["bag", "Bag", "bag"], ["box", "Box", "box"],
	["codex", "Codex", "codex"], ["card", "Tamer card", "card"], ["save", "Save", "menu"]]


func open() -> void:
	build("Menu", Vector2(212, 200))
	for i in ENTRIES.size():
		var entry: Array = ENTRIES[i]
		var row := Style.button(body, "        " + str(entry[1]).to_upper(), Rect2(8, 7 + i * 28, 196, 25), finish.bind(entry[0]))
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Icon.add(row, str(entry[2]), Rect2(9, 5, 15, 15))
		if i == 0:
			row.grab_focus()
