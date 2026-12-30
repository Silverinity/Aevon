extends Node
## Runtime state shared by scenes and gameplay systems.

signal current_map_changed(map_path: String)

var current_map_path: String = ""
var story_flags: Dictionary = {}


func set_current_map(map_path: String) -> void:
	if current_map_path == map_path:
		return

	current_map_path = map_path
	current_map_changed.emit(current_map_path)


func set_story_flag(flag_name: String, value: Variant = true) -> void:
	story_flags[flag_name] = value


func get_story_flag(flag_name: String, default_value: Variant = false) -> Variant:
	return story_flags.get(flag_name, default_value)


func get_save_data() -> Dictionary:
	return {
		"current_map_path": current_map_path,
		"story_flags": story_flags.duplicate(true)
	}


func load_save_data(data: Dictionary) -> void:
	set_current_map(str(data.get("current_map_path", "")))

	var loaded_flags: Variant = data.get("story_flags", {})
	if loaded_flags is Dictionary:
		story_flags = loaded_flags.duplicate(true)
	else:
		story_flags = {}
