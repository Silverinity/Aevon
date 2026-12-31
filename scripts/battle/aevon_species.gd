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


static func display_name(id: String) -> String:
	return str(SPECIES[id]["name"]) if SPECIES.has(id) else id


## side is "front" or "back".
static func sprite(id: String, side: String) -> Texture2D:
	return load("res://assets/sprites/aevons/%s_%s.png" % [id, side]) as Texture2D
