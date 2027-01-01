extends RefCounted
## Using a bag item on one of your Aevons, in or out of battle. Cores are handled
## by the battle engine.

const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")


static func needs_move(item_name: String) -> bool:
	return str(Database.item(item_name).get("use", "")) == "pp"


static func usable(item_name: String, in_battle: bool) -> bool:
	var use := str(Database.item(item_name).get("use", ""))
	if use == "core":
		return in_battle
	if use == "level" or use == "evolve":
		return not in_battle
	return not use.is_empty()


## Applies the item and takes it out of the bag. Returns what happened, or ""
## if it would have had no effect. confused is only true for a confused battler.
static func apply(item_name: String, aevon: Dictionary, move_index: int = 0, confused: bool = false) -> String:
	var data := Database.item(item_name)
	var who := Aevon.display_name(aevon)
	var hp := int(aevon["hp"])
	var full := Aevon.max_hp(aevon)
	var status := str(aevon["status"])
	var text := ""
	match str(data.get("use", "")):
		"heal":
			if hp > 0 and hp < full:
				aevon["hp"] = mini(full, hp + int(data["value"]))
				text = "%s regained health." % who
		"restore":
			if hp > 0 and (hp < full or not status.is_empty() or confused):
				aevon["hp"] = full
				aevon["status"] = ""
				text = "%s was fully restored." % who
		"revive":
			if hp <= 0:
				aevon["hp"] = maxi(1, full * int(data["value"]) / 100)
				aevon["status"] = ""
				text = "%s was revived!" % who
		"cure":
			var cures := str(data["value"])
			var poisoned := cures == "poison" and status == "toxic"
			if hp > 0 and cures != "confusion" and (cures == status or poisoned or (cures == "all" and not status.is_empty())):
				aevon["status"] = ""
				text = "%s was cured." % who
			elif hp > 0 and confused and (cures == "confusion" or cures == "all"):
				text = "%s is no longer confused." % who
		"pp":
			var move: Dictionary = aevon["moves"][move_index]
			if int(move["pp"]) < int(move["max_pp"]):
				move["pp"] = mini(int(move["max_pp"]), int(move["pp"]) + int(data["value"]))
				text = "%s's %s regained PP." % [who, move["name"]]
		"pp_all":
			for move in aevon["moves"]:
				if int(move["pp"]) < int(move["max_pp"]):
					move["pp"] = mini(int(move["max_pp"]), int(move["pp"]) + int(data["value"]))
					text = "%s's moves regained PP." % who
	if not text.is_empty():
		Party.add_item(item_name, -1)
	return text
