extends CanvasLayer
## Always-on display: area box, item hotbar, team strip and the button bar.
## Nothing here takes keyboard focus, so the arrow keys keep moving the player.

signal requested(what: String)
signal item_requested(item_name: String)

const Style := preload("res://scripts/ui/ui_style.gd")
const Icon := preload("res://scripts/ui/icon.gd")
const BagWindow := preload("res://scripts/ui/windows/bag_window.gd")
const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")
const Items := preload("res://scripts/data/items.gd")

const HOTBAR_SIZE := 6
const AREAS := {
	"CavalloTown": "Cavallo Town", "Route1": "Route 1", "HealingCenter": "Healing Center",
	"BlueHouse": "Blue House", "DarkHouse": "Professor's Lab", "PortOffice": "Port Office",
}
const BAR := [["bag", "B", "bag"], ["team", "P", "aevon"], ["box", "X", "box"],
	["codex", "N", "codex"], ["card", "C", "card"], ["menu", "M", "menu"]]

var _root := Control.new()
var _shown := ""
var _wait := 0.0


func _ready() -> void:
	layer = 20
	add_child(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_refresh()


func _process(delta: float) -> void:
	GameState.story_flags["play_seconds"] = float(GameState.get_story_flag("play_seconds", 0.0)) + delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_refresh()


## Usable bag items, in the order shown on the hotbar.
static func hotbar_items() -> Array:
	var names: Array = []
	for item_name in Party.bag():
		if Items.usable(str(item_name), false) and names.size() < HOTBAR_SIZE:
			names.append(item_name)
	return names


func _area() -> String:
	var world := get_tree().get_first_node_in_group("world_root")
	if world != null:
		for child in world.get_children():
			if AREAS.has(str(child.name)):
				return AREAS[str(child.name)]
	return "Toria"


## Rebuilds only when something on it has changed, so clicks are never lost.
func _refresh() -> void:
	var now := Time.get_time_dict_from_system()
	var clock := "%02d:%02d" % [int(now["hour"]), int(now["minute"])]
	var team := Party.members()
	var state := "%s %s %s" % [_area(), clock, str(Party.bag())]
	for aevon in team:
		state += " %d/%d/%d" % [int(aevon["dex"]), int(aevon["level"]), int(aevon["hp"])]
	if state == _shown:
		return
	_shown = state
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	_area_box(clock, team.size())
	_hotbar()
	_team_strip(team)
	_button_bar()


func _area_box(clock: String, count: int) -> void:
	Style.panel(_root, Rect2(4, 19, 108, 33), Color(Style.PANEL, 0.88), 2)
	Style.emblem(_root, Rect2(76, 18, 34, 34))
	Style.header(_root, Rect2(4, 4, 108, 15))
	Icon.add(_root, "pin", Rect2(8, 6, 11, 11), Color.WHITE)
	Style.label(_root, _area().to_upper(), Rect2(22, 4, 90, 15), 8, Color.WHITE)
	Icon.add(_root, "clock", Rect2(9, 23, 10, 10), Style.MUTED)
	Style.label(_root, clock, Rect2(23, 21, 80, 13), 8)
	Icon.add(_root, "aevon", Rect2(9, 37, 10, 10), Style.MUTED)
	Style.label(_root, "%d/%d" % [count, Party.MAX_PARTY], Rect2(23, 35, 80, 13), 8)


func _hotbar() -> void:
	var names := hotbar_items()
	var left := 320.0 - HOTBAR_SIZE * 13.0
	Style.panel(_root, Rect2(left - 3, 2, HOTBAR_SIZE * 26 + 4, 30), Color(Style.PANEL, 0.8), 2)
	for i in HOTBAR_SIZE:
		var slot := Style.button(_root, "", Rect2(left + i * 26, 5, 24, 24), _hotbar_pressed.bind(i))
		slot.focus_mode = Control.FOCUS_NONE
		Style.label(slot, str(i + 1), Rect2(2, 0, 10, 10), 6, Style.MUTED)
		if i < names.size():
			var icon := BagWindow.icon_for(str(names[i]))
			Icon.add(slot, icon[0], Rect2(4, 4, 16, 16), icon[1])
			slot.tooltip_text = "%s x%d" % [names[i], int(Party.bag()[names[i]])]


func _hotbar_pressed(index: int) -> void:
	var names := hotbar_items()
	if index < names.size():
		item_requested.emit(str(names[index]))


func _team_strip(team: Array) -> void:
	if team.is_empty():
		return
	Style.header(_root, Rect2(598, 60, 38, 14))
	Style.label(_root, "TEAM", Rect2(598, 60, 38, 14), 7, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	for i in team.size():
		var aevon: Dictionary = team[i]
		var slot := Style.button(_root, "", Rect2(600, 76 + i * 34, 34, 32), _bar_pressed.bind("team:%d" % i))
		slot.focus_mode = Control.FOCUS_NONE
		var face := Style.picture(slot, Database.sprite(int(aevon["dex"]), "front"), Rect2(3, -1, 28, 28))
		if int(aevon["hp"]) <= 0:
			face.modulate = Color(0.4, 0.4, 0.4)
		Style.label(slot, str(int(aevon["level"])), Rect2(2, 19, 30, 10), 6, Style.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		Style.hp_bar(slot, Rect2(2, 28, 30, 2), float(int(aevon["hp"])) / float(Aevon.max_hp(aevon)))
		if i == 0:
			Style.panel(slot, Rect2(0, 0, 2, 32), Style.BLUE)


func _button_bar() -> void:
	var left := 636.0 - BAR.size() * 31.0
	Style.panel(_root, Rect2(left - 3, 325, BAR.size() * 31 + 4, 33), Color(Style.PANEL, 0.8), 2)
	for i in BAR.size():
		var entry: Array = BAR[i]
		var slot := Style.button(_root, "", Rect2(left + i * 31, 328, 29, 27), _bar_pressed.bind(str(entry[0])))
		slot.focus_mode = Control.FOCUS_NONE
		slot.tooltip_text = "%s (%s)" % [str(entry[0]).capitalize(), entry[1]]
		Icon.add(slot, str(entry[2]), Rect2(7, 4, 15, 15))
		Style.label(slot, str(entry[1]), Rect2(0, 17, 29, 10), 6, Style.MUTED, HORIZONTAL_ALIGNMENT_CENTER)


func _bar_pressed(what: String) -> void:
	requested.emit(what)
