extends "res://world/systems/map_controller.gd"
## Cavallo Town. Art, collision and spawn points live in cavallo_town.tscn.


func _ready() -> void:
	# The starting map is placed in main.tscn without SceneManager,
	# so it sets the camera limits itself.
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var camera := player.get_node_or_null("Camera2D") as Camera2D
		if camera != null:
			apply_camera_limits(camera)
