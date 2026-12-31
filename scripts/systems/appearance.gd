extends RefCounted
## The player's chosen character and outfit, stored with the other settings.

const SETTINGS_PATH := "user://settings.cfg"
const CHARACTERS: Array[String] = ["male", "female"]
const OUTFITS: Array[String] = ["Ranger", "Street", "Night", "Frost", "Crimson"]
const FRAME_SIZE := Vector2(48, 60)


static func sheet_path(character: String, outfit: int) -> String:
	return "res://assets/sprites/trainers/%s_%d.png" % [character, outfit + 1]


static func load_character() -> String:
	var value := str(_config().get_value("character", "body", "male"))
	return value if value in CHARACTERS else "male"


static func load_outfit() -> int:
	return clampi(int(_config().get_value("character", "outfit", 0)), 0, OUTFITS.size() - 1)


static func save_choice(character: String, outfit: int) -> void:
	var config := _config()
	config.set_value("character", "body", character)
	config.set_value("character", "outfit", outfit)
	config.save(SETTINGS_PATH)


static func _config() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH) # a missing file just leaves the defaults
	return config
