extends Area2D
## Place this Area2D at a doorway or route exit.
## Assign a destination PackedScene and a matching Spawn_<id> marker.

@export var destination_map: PackedScene
## Use this instead of destination_map when two maps lead to each other.
@export_file("*.tscn") var destination_path: String = ""
@export var destination_spawn: StringName = &"default"

## Optional 4-frame door sprite. When set, the door opens and the player walks in.
@export var door_sprite: NodePath
@export_range(0.05, 1.0, 0.01) var open_duration: float = 0.25

var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if not door_sprite.is_empty():
		# A larger area, so the door starts opening as the player steps towards it.
		var area := RectangleShape2D.new()
		area.size = Vector2(24, 24)
		$CollisionShape2D.shape = area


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
	if not door_sprite.is_empty():
		await _enter_through_door(body)
	get_node("/root/SceneManager").transition_to_map(target, destination_spawn)


func _enter_through_door(player: Node2D) -> void:
	player.set_physics_process(false)
	var door := get_node(door_sprite) as Sprite2D
	var opening := create_tween()
	for frame in range(1, door.hframes):
		opening.tween_callback(door.set_frame.bind(frame))
		opening.tween_interval(open_duration / float(door.hframes - 1))
	await opening.finished
	await player.walk_into(global_position)
