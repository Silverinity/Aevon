extends CharacterBody2D
## Four-direction, tile-step overworld controller.
## Movement is deliberately cardinal: diagonal input is ignored.

signal facing_changed(direction: Vector2)
signal movement_changed(is_moving: bool)

@export_range(8, 64, 1) var tile_size: int = 32
@export_range(0.05, 0.5, 0.01) var step_duration: float = 0.12

var facing_direction: Vector2 = Vector2.DOWN

var _is_moving: bool = false
var _move_direction: Vector2 = Vector2.ZERO
var _step_origin: Vector2 = Vector2.ZERO
var _step_progress: float = 0.0
var _step_speed: float = 0.0


func _ready() -> void:
	add_to_group("player")
	_ensure_input_actions()
	_step_speed = float(tile_size) / maxf(step_duration, 0.01)


func _physics_process(delta: float) -> void:
	if not _is_moving:
		var requested_direction := _get_requested_direction()
		if requested_direction != Vector2.ZERO:
			_begin_step(requested_direction)
		return

	var remaining_distance := float(tile_size) - _step_progress
	var distance_this_frame := minf(_step_speed * delta, remaining_distance)
	var collision := move_and_collide(_move_direction * distance_this_frame)

	if collision != null:
		# Return to the last tile centre rather than leaving the player
		# fractionally displaced against a wall.
		global_position = _step_origin
		_finish_step()
		return

	_step_progress += distance_this_frame
	if _step_progress >= float(tile_size) - 0.001:
		global_position = _step_origin + (_move_direction * float(tile_size))
		_finish_step()


func _begin_step(direction: Vector2) -> void:
	_move_direction = direction
	_step_origin = global_position
	_step_progress = 0.0
	_is_moving = true

	if facing_direction != direction:
		facing_direction = direction
		facing_changed.emit(facing_direction)

	movement_changed.emit(true)


func _finish_step() -> void:
	_is_moving = false
	_move_direction = Vector2.ZERO
	_step_progress = 0.0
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


func _ensure_input_actions() -> void:
	var bindings := {
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT]
	}

	for action_name in bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)

		for keycode in bindings[action_name]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.action_has_event(action_name, event):
				InputMap.action_add_event(action_name, event)
