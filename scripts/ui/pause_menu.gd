extends Node
## Press M or Escape while walking to see your Aevons, bag, box and Codex.

const ChoiceList := preload("res://scripts/ui/choice_list.gd")
const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")
const Items := preload("res://scripts/data/items.gd")

var _open := false


func _unhandled_input(event: InputEvent) -> void:
	if _open or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode != KEY_M and event.physical_keycode != KEY_ESCAPE:
		return
	var player := get_tree().get_first_node_in_group("player")
	# Physics is off in battles, dialogue and map changes; wait for the step to end.
	if player == null or not player.is_physics_processing() or player.get("_is_moving"):
		return
	get_viewport().set_input_as_handled()
	_open = true
	player.set_physics_process(false)
	await _main_menu()
	player.set_physics_process(true)
	_open = false


func _choose(title: String, options: Array, disabled: Array = []) -> int:
	var list := ChoiceList.new()
	add_child(list)
	return await list.choose(title, options, disabled)


func _main_menu() -> void:
	while true:
		var choice: int = await _choose("Menu", ["Aevons", "Bag", "Box", "Aevon Codex", "Save"])
		match choice:
			0:
				await _party_menu()
			1:
				await _bag_menu()
			2:
				await _box_menu()
			3:
				await _codex()
			4:
				var saved: bool = SaveManager.save_game() == OK
				await _choose("Game saved." if saved else "Saving failed.", [])
			_:
				return


func _member_texts() -> Array:
	var texts: Array = []
	for aevon in Party.members():
		texts.append(Party.describe(aevon))
	return texts


func _party_menu() -> void:
	while true:
		var list := Party.members()
		var picked: int = await _choose("Your Aevons" if not list.is_empty() else "You have no Aevon yet.", _member_texts())
		if picked < 0:
			return
		var action: int = await _choose(Party.summary(list[picked]), ["Move to the front"])
		if action == 0:
			var aevon: Dictionary = list.pop_at(picked)
			list.push_front(aevon)


func _bag_menu() -> void:
	while true:
		var names: Array = Party.bag().keys()
		var texts: Array = []
		for item_name in names:
			texts.append("%s  x%d" % [item_name, int(Party.bag()[item_name])])
		var picked: int = await _choose("Bag" if not names.is_empty() else "Your bag is empty.", texts)
		if picked < 0:
			return
		await _use_item(str(names[picked]))


func _use_item(item_name: String) -> void:
	var description := "%s: %s" % [item_name, Database.item(item_name).get("description", "")]
	if not Items.usable(item_name, false):
		await _choose(description + "\nIt can only be used in battle.", [])
		return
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


func _box_menu() -> void:
	while true:
		var stored := Party.box()
		var texts: Array = []
		for aevon in stored:
			texts.append(Party.describe(aevon))
		var picked: int = await _choose("Box" if not stored.is_empty() else "The box is empty.", texts)
		if picked < 0:
			return
		var list := Party.members()
		if list.size() < Party.MAX_PARTY:
			list.append(stored.pop_at(picked))
			continue
		var swap: int = await _choose("Your party is full. Swap with which Aevon?", _member_texts())
		if swap >= 0:
			var incoming: Dictionary = stored[picked]
			stored[picked] = list[swap]
			list[swap] = incoming


func _codex() -> void:
	var seen: Array[int] = []
	var caught := 0
	for key in Party.codex():
		seen.append(int(key))
		if int(Party.codex()[key]) == 2:
			caught += 1
	seen.sort()
	var lines: Array = []
	for dex in seen:
		var data := Database.species(dex)
		var mark := "caught" if Party.is_caught(dex) else "seen"
		lines.append("No. %03d  %s  (%s)  %s" % [dex, data["name"], "/".join(PackedStringArray(data["types"])), mark])
	while true:
		var picked: int = await _choose("Aevon Codex: %d seen, %d caught" % [seen.size(), caught], lines)
		if picked < 0:
			return
		var data := Database.species(seen[picked])
		await _choose("%s, %s\n%s" % [data["name"], data["classification"], data["description"]], [])
