extends RefCounted
## Read-only game data generated from the Toria spreadsheets (res://data).
## JSON numbers load as floats, so wrap them in int() where whole numbers matter.

static var _cache: Dictionary = {}


static func _table(path: String) -> Dictionary:
	if not _cache.has(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + path))
		if not parsed is Dictionary:
			push_error("Database: could not read res://data/" + path)
			parsed = {}
		_cache[path] = parsed
	return _cache[path]


static func species(dex: int) -> Dictionary:
	return _table("aevons/species.json")[str(dex)]


static func move(move_name: String) -> Dictionary:
	return _table("techniques/moves.json")[move_name]


static func ability_text(ability_name: String) -> String:
	return str(_table("traits/abilities.json").get(ability_name, ""))


static func effectiveness(move_type: String, target_types: Array) -> float:
	var row: Dictionary = _table("progression/type_chart.json").get(move_type, {})
	var total := 1.0
	for type in target_types:
		total *= float(row.get(type, 1.0))
	return total


static func encounters(location: String) -> Array:
	return _table("encounters/encounters.json").get(location, [])


static func item(item_name: String) -> Dictionary:
	return _table("items/items.json").get(item_name, {})


## side is "front" or "back". Aevons without art get a plain shape in their type's colour.
static func sprite(dex: int, side: String) -> Texture2D:
	var data := species(dex)
	var art := str(data["sprite"])
	if art.is_empty():
		var type := str(data["types"][0]).to_lower()
		return load("res://assets/sprites/aevons/placeholders/%s_%s.png" % [type, side]) as Texture2D
	return load("res://assets/sprites/aevons/%s_%s.png" % [art, side]) as Texture2D


## The front sprite trimmed to the Aevon itself, for small icons.
static func face(dex: int) -> Texture2D:
	var full := sprite(dex, "front")
	var image := full.get_image()
	if image.is_compressed():
		image.decompress()
	var cropped := AtlasTexture.new()
	cropped.atlas = full
	cropped.region = Rect2(image.get_used_rect())
	return cropped
