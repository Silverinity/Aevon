extends CanvasLayer
## Text box at the bottom of the screen. The player cannot move while it is open.

signal _advanced
signal _answered(yes: bool)

const Style := preload("res://scripts/ui/ui_style.gd")
const Icon := preload("res://scripts/ui/icon.gd")

var _label := Label.new()
var _choices := HBoxContainer.new()
var _yes := Button.new()
var _no := Button.new()
var _picture := TextureRect.new()
var _tag: Panel
var _speaker: Label
var _next: Control
var _typing: Tween


func _ready() -> void:
	layer = 60
	_tag = Style.panel(self, Rect2(96, 258, 150, 16), Style.BLUE)
	_speaker = Style.label(self, "", Rect2(104, 258, 138, 16), 8, Color.WHITE)
	Style.panel(self, Rect2(96, 274, 448, 70), Style.PANEL, 2)

	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_override("font", Style.font())
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Style.TEXT)
	add_child(_label)
	_label.position = Vector2(108, 282)
	_label.size = Vector2(424, 56)

	# A small marker bobs while the box waits for a key press.
	_next = Icon.add(self, "arrow", Rect2(526, 330, 9, 9), Style.BLUE)
	_next.pivot_offset = Vector2(4.5, 4.5)
	_next.rotation = PI / 2.0
	var bob := _next.create_tween().set_loops()
	bob.tween_property(_next, "position:y", 333.0, 0.35)
	bob.tween_property(_next, "position:y", 330.0, 0.35)

	_choices.position = Vector2(404, 244)
	_choices.add_theme_constant_override("separation", 4)
	add_child(_choices)
	_yes.text = "YES"
	_no.text = "NO"
	for button: Button in [_yes, _no]:
		Style.style_button(button)
		button.custom_minimum_size = Vector2(68, 24)
		_choices.add_child(button)
	_yes.pressed.connect(func() -> void: _answered.emit(true))
	_no.pressed.connect(func() -> void: _answered.emit(false))
	_choices.visible = false

	_picture.position = Vector2(256, 100)
	_picture.size = Vector2(128, 128)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_picture)

	_set_player_active(false)


## "Nurse Anna: Hello" puts the name on the blue tag.
func _show_line(line: String) -> void:
	var speaker := ""
	var text := line
	var split := line.find(": ")
	if split > 0 and split < 24:
		speaker = line.substr(0, split)
		text = line.substr(split + 2)
	_speaker.text = speaker.to_upper()
	_speaker.visible = not speaker.is_empty()
	_tag.visible = not speaker.is_empty()
	_label.text = text
	# Type the line out.
	if _typing != null:
		_typing.kill()
	_label.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(_label, "visible_ratio", 1.0, maxf(0.1, text.length() * 0.015))


func _exit_tree() -> void:
	_set_player_active(true)


## Shows each line in turn, waiting for a key press after each one.
func say(lines: Array[String]) -> void:
	_choices.visible = false
	for line in lines:
		_next.visible = true
		_show_line(line)
		await _advanced


func ask(question: String, picture: Texture2D = null) -> bool:
	_next.visible = false
	_show_line(question)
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
		# The first press finishes the typing, the next one moves on.
		if _label.visible_ratio < 1.0:
			_typing.kill()
			_label.visible_ratio = 1.0
		else:
			_advanced.emit()
	elif _no.has_focus():
		_answered.emit(false)
	else:
		_answered.emit(true)


func _set_player_active(active: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_physics_process(active)
