extends CanvasLayer
## A list of buttons with a heading. Used by the bag, party and other menus.
## `var picked: int = await list.choose(title, options)` gives -1 for Back.

signal _picked(index: int)

const Style := preload("res://scripts/ui/ui_style.gd")

var _buttons: Array[Button] = []


func choose(title: String, options: Array, disabled: Array = []) -> int:
	layer = 70
	var centre := CenterContainer.new()
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	var style := Style.box(Style.PANEL, Color.TRANSPARENT, 0, 2)
	style.border_width_top = 14
	style.border_color = Style.BLUE
	style.set_content_margin_all(10)
	style.content_margin_top = 20
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)

	var heading := Label.new()
	heading.text = title
	heading.custom_minimum_size = Vector2(360, 0)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_override("font", Style.font())
	heading.add_theme_font_size_override("font_size", 10)
	heading.add_theme_color_override("font_color", Style.TEXT)
	column.add_child(heading)

	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(360, mini(options.size() + 1, 6) * 28)
	column.add_child(scroll)

	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)

	var texts := options.duplicate()
	texts.append("Back")
	for i in texts.size():
		var button := Button.new()
		button.text = str(texts[i])
		button.custom_minimum_size = Vector2(0, 24)
		Style.style_button(button)
		button.disabled = i < disabled.size() and bool(disabled[i])
		button.pressed.connect(_emit.bind(i if i < options.size() else -1))
		rows.add_child(button)
		_buttons.append(button)
	for button in _buttons:
		if not button.disabled:
			button.grab_focus()
			break

	var index: int = await _picked
	queue_free()
	return index


func _emit(index: int) -> void:
	_picked.emit(index)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_picked.emit(-1)
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and focused in _buttons and not focused.disabled:
			focused.pressed.emit()
