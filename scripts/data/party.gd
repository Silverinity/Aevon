extends RefCounted
## The player's Aevons, bag and Codex. Everything lives in GameState.story_flags,
## so it is part of the existing save data.

const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")

const MAX_PARTY := 6
const STARTER_DEX := {"Nereli": 1, "Embercub": 4, "Sprigkit": 7}


static func _stored(key: String, empty: Variant) -> Variant:
	var flags: Dictionary = GameState.story_flags
	if not flags.has(key):
		flags[key] = empty
	return flags[key]


static func members() -> Array:
	var list: Array = _stored("party", [])
	# A starter chosen before parties existed becomes the first member.
	var starter := str(GameState.get_story_flag("starter_aevon", ""))
	if list.is_empty() and STARTER_DEX.has(starter):
		list.append(Aevon.create(int(STARTER_DEX[starter]), 5))
		register(int(STARTER_DEX[starter]), true)
	return list


static func box() -> Array:
	return _stored("box", [])


static func bag() -> Dictionary:
	return _stored("bag", {})


## Codex entries: 1 means seen, 2 means caught.
static func codex() -> Dictionary:
	return _stored("codex", {})


static func register(dex: int, caught: bool) -> void:
	var entries := codex()
	var key := str(dex)
	entries[key] = maxi(int(entries.get(key, 0)), 2 if caught else 1)


static func is_caught(dex: int) -> bool:
	return int(codex().get(str(dex), 0)) == 2


static func add_item(item_name: String, amount: int) -> void:
	var items := bag()
	items[item_name] = int(items.get(item_name, 0)) + amount
	if int(items[item_name]) <= 0:
		items.erase(item_name)


## Returns true if it joined the party, false if it went to the box.
static func add_aevon(aevon: Dictionary) -> bool:
	register(int(aevon["dex"]), true)
	var list := members()
	if list.size() < MAX_PARTY:
		list.append(aevon)
		return true
	box().append(aevon)
	return false


static func first_healthy() -> int:
	var list := members()
	for i in list.size():
		if int(list[i]["hp"]) > 0:
			return i
	return -1


static func heal_all() -> void:
	for aevon in members():
		Aevon.heal(aevon)


static func describe(aevon: Dictionary) -> String:
	var text := "%s  Lv%d  HP %d/%d" % [Aevon.display_name(aevon), int(aevon["level"]), int(aevon["hp"]), Aevon.max_hp(aevon)]
	if int(aevon["hp"]) <= 0:
		text += "  FAINTED"
	elif not str(aevon["status"]).is_empty():
		text += "  " + str(aevon["status"]).to_upper()
	return text


static func summary(aevon: Dictionary) -> String:
	var lines: Array[String] = [describe(aevon)]
	lines.append("%s   %s nature   %s" % ["/".join(PackedStringArray(Aevon.types(aevon))), aevon["temperament"], aevon["gender"]])
	lines.append("%s: %s" % [aevon["ability"], Database.ability_text(str(aevon["ability"]))])
	var stats: Array[String] = []
	for i in range(1, 6):
		stats.append("%s %d" % [Aevon.STAT_NAMES[i], Aevon.stat(aevon, i)])
	lines.append("  ".join(PackedStringArray(stats)))
	var moves: Array[String] = []
	for move in aevon["moves"]:
		moves.append("%s %d/%d" % [move["name"], int(move["pp"]), int(move["max_pp"])])
	lines.append(", ".join(PackedStringArray(moves)))
	return "\n".join(PackedStringArray(lines))
