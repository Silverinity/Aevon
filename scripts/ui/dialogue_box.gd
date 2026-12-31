extends CanvasLayer
## Text box at the bottom of the screen. The player cannot move while it is open.

signal _advanced
signal _answered(yes: bool)

var _label := Label.new()
var _choices := HBoxContainer.new()
var _yes := Button.new()
var _no := Button.new()
var _picture := TextureRect.new()


func _ready() -> void:
	layer = 60
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 250)
	panel.size = Vector2(608, 96)
	add_child(panel)

	var column := VBoxContainer.new()
	panel.add_child(column)

	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(590, 48)
	column.add_child(_label)

	column.add_child(_choices)
	_yes.text = "Yes"
	_no.text = "No"
	for button: Button in [_yes, _no]:
		button.custom_minimum_size = Vector2(90, 28)
		_choices.add_child(button)
	_yes.pressed.connect(func() -> void: _answered.emit(true))
	_no.pressed.connect(func() -> void: _answered.emit(false))
	_choices.visible = false

	_picture.position = Vector2(256, 90)
	_picture.size = Vector2(128, 128)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_picture)

	_set_player_active(false)


func _exit_tree() -> void:
	_set_player_active(true)


## Shows each line in turn, waiting for a key press after each one.
func say(lines: Array[String]) -> void:
	_choices.visible = false
	for line in lines:
		_label.text = line
		await _advanced


func ask(question: String, picture: Texture2D = null) -> bool:
	_label.text = question
	_picture.texture = picture
	_choices.visible = true
	_yes.grab_focus()
	var yes: bool = await _answered
	_choices.visible = false
	_picture.texture = null
	return yes


func close() -> void:
	queue_free()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if not _choices.visible:
		_advanced.emit()
	elif _no.has_focus():
		_answered.emit(false)
	else:
		_answered.emit(true)


func _set_player_active(active: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_physics_process(active)
