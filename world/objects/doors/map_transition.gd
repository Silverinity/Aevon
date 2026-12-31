extends Area2D
## Place this Area2D at a doorway or route exit.
## Assign a destination PackedScene and a matching Spawn_<id> marker.

@export var destination_map: PackedScene
## Use this instead of destination_map when two maps lead to each other.
@export_file("*.tscn") var destination_path: String = ""
@export var destination_spawn: StringName = &"default"

var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	var target := destination_map
	if target == null and not destination_path.is_empty():
		target = load(destination_path) as PackedScene
	if target == null:
		push_error("MapTransition: Destination map is not assigned.")
		return

	_triggered = true
	get_node("/root/SceneManager").transition_to_map(target, destination_spawn)
