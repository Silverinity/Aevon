extends RefCounted
## One creature is a plain Dictionary, so it can be saved as it is.
## These functions do the maths from the "Stats" and "Growth" tabs.

const Database := preload("res://scripts/data/database.gd")

const HP := 0
const ATTACK := 1
const DEFENSE := 2
const SP_ATTACK := 3
const SP_DEFENSE := 4
const SPEED := 5
const STAT_NAMES: Array[String] = ["HP", "Attack", "Defense", "Sp. Attack", "Sp. Defense", "Speed"]
const MAX_LEVEL := 100
const MAX_MOVES := 4

## Temperament: [raised stat, lowered stat]. An empty list changes nothing.
const TEMPERAMENTS := {
	"Hardy": [], "Lonely": [1, 2], "Adamant": [1, 3], "Naughty": [1, 4], "Brave": [1, 5],
	"Bold": [2, 1], "Docile": [], "Impish": [2, 3], "Lax": [2, 4], "Relaxed": [2, 5],
	"Modest": [3, 1], "Mild": [3, 2], "Bashful": [], "Rash": [3, 4], "Quiet": [3, 5],
	"Calm": [4, 1], "Gentle": [4, 2], "Careful": [4, 3], "Quirky": [], "Sassy": [4, 5],
	"Timid": [5, 1], "Hasty": [5, 2], "Jolly": [5, 3], "Naive": [5, 4], "Serious": [],
}


static func create(dex: int, level: int) -> Dictionary:
	var data := Database.species(dex)
	var ivs: Array = []
	for i in 6:
		ivs.append(randi_range(0, 31))
	var gender := ""
	var male := float(data["male"])
	if male >= 0.0:
		gender = "male" if randf() * 100.0 < male else "female"
	var aevon := {
		"dex": dex,
		"level": level,
		"exp": exp_for_level(str(data["growth"]), level),
		"ivs": ivs,
		"evs": [0, 0, 0, 0, 0, 0],
		"temperament": TEMPERAMENTS.keys().pick_random(),
		"ability": str((data["abilities"] as Array).pick_random()),
		"gender": gender,
		"bond": 70,
		"status": "",
		"status_turns": 0,
		"hp": 0,
		"moves": [],
	}
	# A new Aevon knows the last four moves it would have learned by now.
	for entry in data["learnset"]:
		if int(entry[0]) <= level and not knows(aevon, str(entry[1])):
			if aevon["moves"].size() >= MAX_MOVES:
				aevon["moves"].remove_at(0)
			aevon["moves"].append(new_move(str(entry[1])))
	aevon["hp"] = stat(aevon, HP)
	return aevon


static func new_move(move_name: String) -> Dictionary:
	var pp := int(Database.move(move_name)["pp"])
	return {"name": move_name, "pp": pp, "max_pp": pp}


static func knows(aevon: Dictionary, move_name: String) -> bool:
	for move in aevon["moves"]:
		if move["name"] == move_name:
			return true
	return false


static func species(aevon: Dictionary) -> Dictionary:
	return Database.species(int(aevon["dex"]))


static func display_name(aevon: Dictionary) -> String:
	return str(species(aevon)["name"])


static func types(aevon: Dictionary) -> Array:
	return species(aevon)["types"]


static func stat(aevon: Dictionary, index: int) -> int:
	var base := int(species(aevon)["base"][index])
	var level := int(aevon["level"])
	var core: int = (2 * base + int(aevon["ivs"][index]) + int(aevon["evs"][index]) / 4) * level / 100
	if index == HP:
		return core + level + 10
	var value: int = core + 5
	var temperament: Array = TEMPERAMENTS.get(str(aevon["temperament"]), [])
	if not temperament.is_empty():
		if int(temperament[0]) == index:
			value = value * 110 / 100
		elif int(temperament[1]) == index:
			value = value * 90 / 100
	return value


static func max_hp(aevon: Dictionary) -> int:
	return stat(aevon, HP)


static func exp_for_level(growth: String, level: int) -> int:
	if level <= 1:
		return 0
	var cube := level * level * level
	match growth:
		"Fast":
			return cube * 4 / 5
		"Medium Slow":
			return maxi(0, cube * 6 / 5 - 15 * level * level + 100 * level - 140)
		"Slow":
			return cube * 5 / 4
	return cube


## How far through the current level, from 0 to 1.
static func exp_ratio(aevon: Dictionary) -> float:
	var level := int(aevon["level"])
	if level >= MAX_LEVEL:
		return 1.0
	var growth := str(species(aevon)["growth"])
	var low := exp_for_level(growth, level)
	var high := exp_for_level(growth, level + 1)
	return clampf(float(int(aevon["exp"]) - low) / float(maxi(1, high - low)), 0.0, 1.0)


## Raises the level by one. Returns the moves the Aevon can learn at the new level.
static func level_up(aevon: Dictionary) -> Array[String]:
	var old_max := max_hp(aevon)
	aevon["level"] = int(aevon["level"]) + 1
	if int(aevon["hp"]) > 0:
		aevon["hp"] = int(aevon["hp"]) + max_hp(aevon) - old_max
	var found: Array[String] = []
	for entry in species(aevon)["learnset"]:
		if int(entry[0]) == int(aevon["level"]) and not knows(aevon, str(entry[1])):
			found.append(str(entry[1]))
	return found


## Training values earned for defeating this Aevon: [stat index, points].
static func ev_yield(defeated: Dictionary) -> Array[int]:
	var data := species(defeated)
	var best := 0
	for i in range(1, 6):
		if int(data["base"][i]) > int(data["base"][best]):
			best = i
	var points := 2
	match str(data["stage"]):
		"First":
			points = 1
		"Final":
			points = 3
	var result: Array[int] = [best, points]
	return result


static func add_evs(aevon: Dictionary, index: int, points: int) -> void:
	var total := 0
	for value in aevon["evs"]:
		total += int(value)
	var room := mini(510 - total, 252 - int(aevon["evs"][index]))
	var old_max := max_hp(aevon)
	aevon["evs"][index] = int(aevon["evs"][index]) + clampi(points, 0, maxi(0, room))
	if int(aevon["hp"]) > 0:
		aevon["hp"] = int(aevon["hp"]) + max_hp(aevon) - old_max


## The species this Aevon can evolve into now, or 0. Pass an item name when using one.
static func evolution_target(aevon: Dictionary, item_name: String = "") -> int:
	var data := species(aevon)
	if (data["evolves_to"] as Array).is_empty():
		return 0
	var target := int(data["evolves_to"][0])
	var ready := false
	match str(data["evo_method"]):
		"Level":
			ready = item_name.is_empty() and int(aevon["level"]) >= int(data["evo_level"])
		"Friendship":
			ready = item_name.is_empty() and int(aevon["bond"]) >= 220
		"Item":
			ready = item_name == str(data["evo_item"])
	return target if ready else 0


static func evolve(aevon: Dictionary, target: int) -> void:
	var old_max := max_hp(aevon)
	var old := species(aevon)
	var slot: int = (old["abilities"] as Array).find(aevon["ability"])
	var hidden: bool = aevon["ability"] == old["hidden"]
	aevon["dex"] = target
	var now := species(aevon)
	if hidden and not str(now["hidden"]).is_empty():
		aevon["ability"] = str(now["hidden"])
	else:
		var list: Array = now["abilities"]
		aevon["ability"] = str(list[clampi(slot, 0, list.size() - 1)])
	if int(aevon["hp"]) > 0:
		aevon["hp"] = int(aevon["hp"]) + max_hp(aevon) - old_max


static func heal(aevon: Dictionary) -> void:
	aevon["hp"] = max_hp(aevon)
	aevon["status"] = ""
	aevon["status_turns"] = 0
	for move in aevon["moves"]:
		move["pp"] = int(move["max_pp"])
