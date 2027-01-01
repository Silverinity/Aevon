extends Node
## Owns the HUD and opens the menu windows, from their keys or the HUD buttons.

const UiWindow := preload("res://scripts/ui/window.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const ChoiceList := preload("res://scripts/ui/choice_list.gd")
const TeamWindow := preload("res://scripts/ui/windows/team_window.gd")
const BagWindow := preload("res://scripts/ui/windows/bag_window.gd")
const BoxWindow := preload("res://scripts/ui/windows/box_window.gd")
const CodexWindow := preload("res://scripts/ui/windows/codex_window.gd")
const CardWindow := preload("res://scripts/ui/windows/card_window.gd")
const MenuWindow := preload("res://scripts/ui/windows/menu_window.gd")
const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")
const Items := preload("res://scripts/data/items.gd")

const KEYS := {KEY_M: "menu", KEY_ESCAPE: "menu", KEY_B: "bag", KEY_P: "team", KEY_X: "box", KEY_N: "codex", KEY_C: "card"}

var _open := false


func _ready() -> void:
	var hud := Hud.new()
	add_child(hud)
	hud.requested.connect(_run)
	hud.item_requested.connect(_run_item)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if KEYS.has(key):
		get_viewport().set_input_as_handled()
		_run(str(KEYS[key]))
	elif key >= KEY_1 and key < KEY_1 + Hud.HOTBAR_SIZE:
		var names := Hud.hotbar_items()
		if key - KEY_1 < names.size():
			get_viewport().set_input_as_handled()
			_run_item(str(names[key - KEY_1]))


## Stops the player while a window is open. False if something else is going on.
func _begin() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	# Physics is off in battles, dialogue and map changes; wait for a step to end.
	if _open or player == null or not player.is_physics_processing() or player.get("_is_moving"):
		return false
	_open = true
	player.set_physics_process(false)
	return true


func _end() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_physics_process(true)
	_open = false


## what is "menu", "team", "team:2", "bag", "box", "codex" or "card".
func _run(what: String) -> void:
	if not _begin():
		return
	if what == "menu":
		# Closing a screen returns to the menu; closing the menu ends.
		while true:
			var entry: Variant = await _show(MenuWindow.new())
			if entry == null:
				break
			if str(entry) == "save":
				var saved: bool = SaveManager.save_game() == OK
				await _choose("Game saved." if saved else "Saving failed.", [])
			else:
				await _screen(str(entry))
	else:
		await _screen(what)
	_end()


func _run_item(item_name: String) -> void:
	if not _begin():
		return
	await _use_item(item_name)
	_end()


func _show(window: UiWindow) -> Variant:
	add_child(window)
	window.call("open")
	var result: Variant = await window.done
	return result


func _screen(what: String) -> void:
	if what.begins_with("team"):
		await _team(int(what.get_slice(":", 1)) if ":" in what else 0)
	elif what == "bag":
		await _bag()
	elif what == "box":
		await _box()
	elif what == "codex":
		await _show(CodexWindow.new())
	elif what == "card":
		await _show(CardWindow.new())


func _team(selected: int) -> void:
	var tab := 0
	while true:
		var window := TeamWindow.new()
		window.selected = selected
		window.tab = tab
		var result: Variant = await _show(window)
		if result == null:
			return
		var list := Party.members()
		list.push_front(list.pop_at(int(result["front"])))
		selected = 0
		tab = int(result["tab"])


func _bag() -> void:
	var tab := 0
	while true:
		var window := BagWindow.new()
		window.tab = tab
		var result: Variant = await _show(window)
		if result == null:
			return
		tab = int(result["tab"])
		await _use_item(str(result["item"]))


func _box() -> void:
	while true:
		var result: Variant = await _show(BoxWindow.new())
		if result == null:
			return
		var picked := int(result)
		var stored := Party.box()
		var list := Party.members()
		if list.size() < Party.MAX_PARTY:
			list.append(stored.pop_at(picked))
			continue
		var swap: int = await _choose("Your team is full. Swap with which Aevon?", _member_texts())
		if swap >= 0:
			var incoming: Dictionary = stored[picked]
			stored[picked] = list[swap]
			list[swap] = incoming


func _choose(title: String, options: Array, disabled: Array = []) -> int:
	var list := ChoiceList.new()
	add_child(list)
	return await list.choose(title, options, disabled)


func _member_texts() -> Array:
	var texts: Array = []
	for aevon in Party.members():
		texts.append(Party.describe(aevon))
	return texts


func _use_item(item_name: String) -> void:
	var description := "%s: %s" % [item_name, Database.item(item_name).get("description", "")]
	var target: int = await _choose(description + "\nUse on which Aevon?", _member_texts())
	if target < 0:
		return
	var aevon: Dictionary = Party.members()[target]
	var use := str(Database.item(item_name)["use"])
	var text := ""
	if use == "level":
		if int(aevon["level"]) < Aevon.MAX_LEVEL:
			Party.add_item(item_name, -1)
			var found := Aevon.level_up(aevon)
			aevon["exp"] = Aevon.exp_for_level(str(Aevon.species(aevon)["growth"]), int(aevon["level"]))
			text = "%s grew to level %d!" % [Aevon.display_name(aevon), int(aevon["level"])]
			for move_name in found:
				await _offer_move(aevon, move_name)
			text += await _try_evolve(aevon, "")
	elif use == "evolve":
		text = await _try_evolve(aevon, item_name)
		if not text.is_empty():
			Party.add_item(item_name, -1)
	else:
		var slot := 0
		if Items.needs_move(item_name):
			var moves: Array = []
			for move in aevon["moves"]:
				moves.append("%s  %d/%d" % [move["name"], int(move["pp"]), int(move["max_pp"])])
			slot = await _choose("Which move?", moves)
			if slot < 0:
				return
		text = Items.apply(item_name, aevon, slot)
	await _choose(text if not text.is_empty() else "It would have no effect.", [])


func _try_evolve(aevon: Dictionary, item_name: String) -> String:
	var target := Aevon.evolution_target(aevon, item_name)
	if target == 0:
		return ""
	var old_name := Aevon.display_name(aevon)
	Aevon.evolve(aevon, target)
	Party.register(target, true)
	for entry in Aevon.species(aevon)["learnset"]:
		if int(entry[0]) == int(aevon["level"]):
			await _offer_move(aevon, str(entry[1]))
	return "\n%s evolved into %s!" % [old_name, Aevon.display_name(aevon)]


func _offer_move(aevon: Dictionary, move_name: String) -> void:
	if Aevon.knows(aevon, move_name):
		return
	if aevon["moves"].size() < Aevon.MAX_MOVES:
		aevon["moves"].append(Aevon.new_move(move_name))
		await _choose("%s learned %s!" % [Aevon.display_name(aevon), move_name], [])
		return
	var options: Array = []
	for move in aevon["moves"]:
		options.append("Forget %s" % move["name"])
	var slot: int = await _choose("%s wants to learn %s. Back keeps the old moves." % [Aevon.display_name(aevon), move_name], options)
	if slot >= 0:
		aevon["moves"][slot] = Aevon.new_move(move_name)
