extends RefCounted
## The Aevons that exist so far. Sprites are named <id>_front.png and <id>_back.png.

const SPECIES := {
	"nereli": {"name": "Nereli", "type": "water"},
	"nerelune": {"name": "Nerelune", "type": "water"},
	"nerevia": {"name": "Nerevia", "type": "water"},
	"embercub": {"name": "Embercub", "type": "fire"},
	"pyroclaw": {"name": "Pyroclaw", "type": "fire"},
	"infernix": {"name": "Infernix", "type": "fire"},
	"sprigkit": {"name": "Sprigkit", "type": "grass"},
	"mossleap": {"name": "Mossleap", "type": "grass"},
	"verdantor": {"name": "Verdantor", "type": "grass"},
}


## Each type has one signature move next to the plain Tackle.
const TYPE_MOVES := {"water": "Water Jet", "fire": "Ember", "grass": "Vine Lash"}
const TYPE_COLOURS := {
	"normal": Color("#e8e8e8"),
	"water": Color("#4aa8f0"),
	"fire": Color("#ff8a30"),
	"grass": Color("#8ed048"),
}
## The type each type is strong against.
const STRONG_AGAINST := {"water": "fire", "fire": "grass", "grass": "water"}


static func moves(id: String) -> Array[Dictionary]:
	var type := str(SPECIES[id]["type"])
	var list: Array[Dictionary] = [
		{"name": "Tackle", "type": "normal", "power": 5},
		{"name": TYPE_MOVES[type], "type": type, "power": 6},
	]
	return list


static func effectiveness(move_type: String, target_id: String) -> float:
	var target := str(SPECIES[target_id]["type"])
	if STRONG_AGAINST.get(move_type, "") == target:
		return 2.0
	# A type move does little against its own type or the one that beats it.
	if move_type != "normal" and (move_type == target or STRONG_AGAINST.get(target, "") == move_type):
		return 0.5
	return 1.0


static func display_name(id: String) -> String:
	return str(SPECIES[id]["name"]) if SPECIES.has(id) else id


## side is "front" or "back".
static func sprite(id: String, side: String) -> Texture2D:
	return load("res://assets/sprites/aevons/%s_%s.png" % [id, side]) as Texture2D
