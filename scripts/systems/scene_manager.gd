extends Node
## Handles map replacement and a short fade between connected areas.

@export_range(0.0, 1.0, 0.01) var fade_duration: float = 0.18

var _is_transitioning: bool = false
var _current_map: Node2D
var _fade_rect: ColorRect


func _ready() -> void:
	var fade_layer := CanvasLayer.new()
	fade_layer.name = "TransitionLayer"
	fade_layer.layer = 100
	add_child(fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(_fade_rect)


func transition_to_map(map_scene: PackedScene, spawn_id: StringName = &"default") -> void:
	if _is_transitioning:
		return
	if map_scene == null:
		push_error("SceneManager: Destination map is not assigned.")
		return

	_is_transitioning = true
	var walker := get_tree().get_first_node_in_group("player")
	if walker != null:
		walker.set_physics_process(false)
	await _fade_to(1.0)

	var world_root := get_tree().get_first_node_in_group("world_root") as Node2D
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D

	if world_root == null or player == null:
		push_error("SceneManager: The main scene needs nodes in the 'world_root' and 'player' groups.")
		await _fade_to(0.0)
		_is_transitioning = false
		return

	var instance: Node = map_scene.instantiate()
	var next_map := instance as Node2D
	if next_map == null:
		instance.free()
		push_error("SceneManager: Destination map root must inherit Node2D.")
		player.set_physics_process(true)
		await _fade_to(0.0)
		_is_transitioning = false
		return

	# The first map is placed in main.tscn, so clear everything except the player.
	for child in world_root.get_children():
		if child != player:
			world_root.remove_child(child)
			child.queue_free()

	world_root.add_child(next_map)
	world_root.move_child(next_map, 0)
	_current_map = next_map

	var marker_name := "Spawn_" + String(spawn_id)
	var spawn_marker := next_map.find_child(marker_name, true, false) as Marker2D
	if spawn_marker != null:
		player.global_position = spawn_marker.global_position
	else:
		player.global_position = next_map.global_position
		push_warning("SceneManager: No Marker2D named '%s' was found. Player placed at map origin." % marker_name)

	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera != null and next_map.has_method("apply_camera_limits"):
		next_map.call("apply_camera_limits", camera)

	player.call("halt")
	player.visible = true

	var game_state := get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.set_current_map(map_scene.resource_path)

	await _fade_to(0.0)
	player.set_physics_process(true)
	_is_transitioning = false


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", clampf(alpha, 0.0, 1.0), fade_duration)
	await tween.finished
