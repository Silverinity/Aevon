extends Area2D
## Place this Area2D at a doorway or route exit.
## Assign a destination PackedScene and a matching Spawn_<id> marker.

@export var destination_map: PackedScene
@export var destination_spawn: StringName = &"default"

var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	if destination_map == null:
		push_error("MapTransition: Destination map is not assigned.")
		return

	_triggered = true
	get_node("/root/SceneManager").transition_to_map(destination_map, destination_spawn)
