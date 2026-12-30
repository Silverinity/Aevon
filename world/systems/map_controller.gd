extends Node2D
## Attach to each overworld map root to provide camera bounds.

@export var camera_bounds: Rect2 = Rect2(0, 0, 640, 360)


func apply_camera_limits(camera: Camera2D) -> void:
	var bounds_end := camera_bounds.position + camera_bounds.size

	camera.limit_left = floori(camera_bounds.position.x)
	camera.limit_top = floori(camera_bounds.position.y)
	camera.limit_right = ceili(bounds_end.x)
	camera.limit_bottom = ceili(bounds_end.y)
	camera.reset_smoothing()
