extends CharacterBody2D
## Four-direction, tile-step overworld controller.
## Movement is deliberately cardinal: diagonal input is ignored.

const Appearance := preload("res://scripts/systems/appearance.gd")

signal facing_changed(direction: Vector2)
signal movement_changed(is_moving: bool)

@export_range(8, 64, 1) var tile_size: int = 32
@export_range(0.05, 0.5, 0.01) var step_duration: float = 16.0 / 60.0 # exactly 2 px per physics tick
## A tap shorter than this turns the player without taking a step.
@export_range(0.0, 0.3, 0.01) var turn_delay: float = 0.1

var facing_direction: Vector2 = Vector2.DOWN

var _is_moving: bool = false
var _move_direction: Vector2 = Vector2.ZERO
var _step_origin: Vector2 = Vector2.ZERO
var _step_progress: float = 0.0
var _step_speed: float = 0.0
var _turn_timer: float = 0.0
var _was_walking: bool = false
var _left_foot: bool = false
var _step_length: float = 32.0
var _hopping: bool = false
var _sprite_rest: Vector2 = Vector2.ZERO

# Sheet layout: 4 frames per row; rows are down, left, right, up.
const ROWS := {Vector2.DOWN: 0, Vector2.LEFT: 1, Vector2.RIGHT: 2, Vector2.UP: 3}

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("player")
	_sprite_rest = _sprite.position
	_ensure_input_actions()
	_step_speed = float(tile_size) / maxf(step_duration, 0.01)
	snap_to_tile()
	load_appearance()
	_update_sprite()


## Applies the character and outfit chosen in the menu.
func load_appearance() -> void:
	_sprite.texture = load(Appearance.sheet_path(Appearance.load_character(), Appearance.load_outfit()))


func snap_to_tile() -> void:
	var tile := Vector2(tile_size, tile_size)
	global_position = (global_position / tile).floor() * tile + tile / 2.0


## Scripted walk used by doors; the player disappears once inside.
func walk_into(target: Vector2) -> void:
	_sprite.frame = int(ROWS[facing_direction]) * 4 + 1
	var walk := create_tween()
	walk.tween_property(self, "global_position", target, step_duration)
	await walk.finished
	visible = false


## Cancels any step in progress, for example after changing map.
func halt() -> void:
	_is_moving = false
	_was_walking = false
	_move_direction = Vector2.ZERO
	_step_progress = 0.0
	_turn_timer = 0.0
	_hopping = false
	_sprite.position = _sprite_rest
	_update_sprite()


func _physics_process(delta: float) -> void:
	if not _is_moving:
		var requested_direction := _get_requested_direction()
		if requested_direction == Vector2.ZERO:
			_was_walking = false
			_turn_timer = 0.0
		elif requested_direction != facing_direction and not _was_walking:
			set_facing_direction(requested_direction)
			_turn_timer = turn_delay
		elif _turn_timer > 0.0:
			_turn_timer -= delta
		else:
			_begin_step(requested_direction)
		if not _is_moving:
			_update_sprite()
			return

	_step_progress = minf(_step_progress + _step_speed * delta, _step_length)
	global_position = _step_origin + _move_direction * _step_progress
	if _hopping:
		# Only the picture rises, so the position stays on the ground for sorting.
		_sprite.position = _sprite_rest + Vector2(0, -sin(PI * _step_progress / _step_length) * 14.0)
	if _step_progress >= _step_length - 0.001:
		global_position = _step_origin + _move_direction * _step_length
		_finish_step()
	_update_sprite()


func _unhandled_input(event: InputEvent) -> void:
	# Physics is switched off in menus, dialogue and map changes.
	if _is_moving or not is_physics_processing() or not event.is_action_pressed("interact"):
		return
	var faced := global_position + facing_direction * float(tile_size)
	for object: Node2D in get_tree().get_nodes_in_group("interactable"):
		if object.global_position.distance_to(faced) < 4.0:
			get_viewport().set_input_as_handled()
			object.call("interact")
			return


func _begin_step(direction: Vector2) -> void:
	if facing_direction != direction:
		set_facing_direction(direction)

	# A ledge can only be hopped over from above; from any other side it is a wall.
	var hop := direction == Vector2.DOWN and _is_ledge(global_position + direction * float(tile_size))
	# Check the whole destination tile first, so the player never stops between tiles.
	if not hop and test_move(global_transform, direction * float(tile_size)):
		_was_walking = false
		return
	_hopping = hop
	_step_length = float(tile_size) * (2.0 if hop else 1.0)

	_move_direction = direction
	_step_origin = global_position
	_step_progress = 0.0
	_is_moving = true
	_left_foot = not _left_foot
	movement_changed.emit(true)


func _is_ledge(at: Vector2) -> bool:
	var map := get_tree().get_first_node_in_group("ledge_map")
	return map != null and map.call("is_ledge", at)


func _update_sprite() -> void:
	var column := 0
	if _is_moving and _step_progress < float(tile_size) * 0.6:
		column = 1 if _left_foot else 3
	_sprite.frame = int(ROWS[facing_direction]) * 4 + column


func _finish_step() -> void:
	_is_moving = false
	_move_direction = Vector2.ZERO
	_step_progress = 0.0
	_was_walking = true
	_hopping = false
	_sprite.position = _sprite_rest
	movement_changed.emit(false)


func _get_requested_direction() -> Vector2:
	# A fixed priority makes simultaneous key presses deterministic.
	if Input.is_action_pressed("move_up"):
		return Vector2.UP
	if Input.is_action_pressed("move_down"):
		return Vector2.DOWN
	if Input.is_action_pressed("move_left"):
		return Vector2.LEFT
	if Input.is_action_pressed("move_right"):
		return Vector2.RIGHT
	return Vector2.ZERO


func get_facing_direction() -> Vector2:
	return facing_direction


func set_facing_direction(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return

	var cardinal_direction := Vector2.ZERO
	if absf(direction.x) > absf(direction.y):
		cardinal_direction = Vector2(signf(direction.x), 0.0)
	else:
		cardinal_direction = Vector2(0.0, signf(direction.y))

	facing_direction = cardinal_direction
	facing_changed.emit(facing_direction)
	if is_node_ready():
		_update_sprite()


func _ensure_input_actions() -> void:
	var bindings := {
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"interact": [KEY_E, KEY_Z, KEY_SPACE, KEY_ENTER]
	}

	for action_name in bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)

		for keycode in bindings[action_name]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.action_has_event(action_name, event):
				InputMap.action_add_event(action_name, event)
