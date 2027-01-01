extends Node
## Small ConfigFile-based save layer. Save files are stored in user://.


func save_game(slot: int = 0) -> Error:
	var config := ConfigFile.new()
	var game_state := get_node_or_null("/root/GameState")

	if game_state == null:
		push_error("SaveManager: GameState autoload was not found.")
		return ERR_UNCONFIGURED

	config.set_value("game", "state", game_state.get_save_data())

	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		config.set_value("player", "position", player.global_position)
		if player.has_method("get_facing_direction"):
			config.set_value("player", "facing", player.get_facing_direction())

	var error := config.save(_get_save_path(slot))
	if error != OK:
		push_error("SaveManager: Could not write save file. Error: %s" % error)

	return error


func load_game(slot: int = 0) -> Error:
	var config := ConfigFile.new()
	var error := config.load(_get_save_path(slot))
	if error != OK:
		return error

	var game_state := get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("SaveManager: GameState autoload was not found.")
		return ERR_UNCONFIGURED

	var saved_state: Variant = config.get_value("game", "state", {})
	if saved_state is Dictionary:
		game_state.load_save_data(saved_state)

	# Call load_game after the player and its map have been created.
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var saved_position: Variant = config.get_value("player", "position", player.global_position)
		if saved_position is Vector2:
			player.global_position = saved_position

		var saved_facing: Variant = config.get_value("player", "facing", Vector2.DOWN)
		if saved_facing is Vector2 and player.has_method("set_facing_direction"):
			player.set_facing_direction(saved_facing)

	return OK


## Restores party, bag and story flags but leaves the player where they start.
func load_progress(slot: int = 0) -> void:
	var config := ConfigFile.new()
	if config.load(_get_save_path(slot)) != OK:
		return
	var saved_state: Variant = config.get_value("game", "state", {})
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null and saved_state is Dictionary:
		game_state.story_flags = (saved_state.get("story_flags", {}) as Dictionary).duplicate(true)


func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(_get_save_path(slot))


func _get_save_path(slot: int) -> String:
	return "user://save_%d.cfg" % maxi(slot, 0)
