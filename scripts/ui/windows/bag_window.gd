extends "res://scripts/ui/window.gd"
## The bag: category tabs, a grid of items and a description.
## Finishes with {"item": name, "tab": tab} when Use is pressed, or null.

const Database := preload("res://scripts/data/database.gd")
const Party := preload("res://scripts/data/party.gd")
const Items := preload("res://scripts/data/items.gd")

const TABS: Array[String] = ["All", "Healing", "Cures", "Cores", "Other"]
const CATEGORIES := {"Healing": "Healing", "Cures": "Status Cures", "Cores": "Aevon Cores", "Other": "Ascension"}

var tab: int = 0

var _detail: Control


func open() -> void:
	build("Bag", Vector2(420, 240))
	_show_tab(tab)


static func icon_for(item_name: String) -> Array:
	var use := str(Database.item(item_name).get("use", ""))
	match use:
		"core":
			var colour := Color.from_hsv(fposmod(float(item_name.hash() % 100) / 100.0, 1.0), 0.55, 0.95)
			return ["core", Color("#e8584c") if item_name == "Aevon Core" else colour]
		"revive":
			return ["revive", Color("#f0c048")]
		"pp", "pp_all":
			return ["pp", Color("#a884f0")]
		"level":
			return ["candy", Color("#f08cc0")]
		"evolve":
			return ["shell", Color("#b8d8e8")]
		"cure":
			return ["potion", Color("#70d090")]
	return ["potion", Color("#58c0f0")]


func _show_tab(index: int) -> void:
	tab = index
	set_tabs(TABS, tab, _show_tab)
	clear_body()
	_detail = Control.new()
	body.add_child(_detail)

	var names: Array = []
	for item_name in Party.bag():
		if tab == 0 or Database.item(str(item_name)).get("category", "") == CATEGORIES[TABS[tab]]:
			names.append(item_name)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 8)
	scroll.size = Vector2(248, 202)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 6
	scroll.add_child(grid)

	if names.is_empty():
		Style.label(body, "Nothing here yet.", Rect2(8, 90, 248, 20), 9, Style.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	for i in names.size():
		var item_name := str(names[i])
		var tile := Button.new()
		Style.style_button(tile)
		tile.custom_minimum_size = Vector2(36, 36)
		tile.focus_entered.connect(_describe.bind(item_name))
		tile.pressed.connect(_choose_item.bind(item_name))
		grid.add_child(tile)
		var icon := icon_for(item_name)
		Icon.add(tile, icon[0], Rect2(8, 3, 20, 20), icon[1])
		Style.label(tile, "x%d" % int(Party.bag()[item_name]), Rect2(0, 23, 34, 12), 7, Style.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		if i == 0:
			tile.grab_focus()


func _choose_item(item_name: String) -> void:
	var use := _describe_item(item_name)
	if not use.disabled:
		use.grab_focus()


func _describe(item_name: String) -> void:
	_describe_item(item_name)


## Fills the panel on the right and returns its Use button.
func _describe_item(item_name: String) -> Button:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	Style.panel(_detail, Rect2(264, 8, 148, 202), Style.TILE)
	var icon := icon_for(item_name)
	Icon.add(_detail, icon[0], Rect2(322, 18, 32, 32), icon[1])
	Style.paragraph(_detail, item_name.to_upper(), Rect2(272, 58, 132, 28), 9, Style.BLUE)
	Style.paragraph(_detail, str(Database.item(item_name).get("description", "")), Rect2(272, 90, 132, 78), 8)
	var usable := Items.usable(item_name, false)
	var use := Style.button(_detail, "USE" if usable else "BATTLE ONLY", Rect2(272, 178, 132, 24), _use.bind(item_name))
	use.disabled = not usable
	return use


func _use(item_name: String) -> void:
	finish({"item": item_name, "tab": tab})
