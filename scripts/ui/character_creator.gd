extends Control
## Character and outfit picker shown from the main menu.

signal closed

const Style := preload("res://scripts/ui/ui_style.gd")
const Appearance := preload("res://scripts/systems/appearance.gd")

var _character: String
var _outfit: int
var _sheet := AtlasTexture.new()
var _character_button: Button
var _outfit_label: Label
var _time := 0.0


func _ready() -> void:
	_character = Appearance.load_character()
	_outfit = Appearance.load_outfit()

	var backdrop := ColorRect.new()
	backdrop.color = Color(Style.PANEL, 0.98)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var centre := CenterContainer.new()
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	centre.add_child(column)

	var preview := TextureRect.new()
	preview.texture = _sheet
	preview.custom_minimum_size = Appearance.FRAME_SIZE * 3.0
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(preview)

	_character_button = _button("", column)
	_character_button.pressed.connect(_next_character)

	var row := HBoxContainer.new()
	column.add_child(row)
	_button("<", row, 40).pressed.connect(_step_outfit.bind(-1))
	_outfit_label = Label.new()
	_outfit_label.custom_minimum_size = Vector2(172, 0)
	_outfit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outfit_label.add_theme_font_override("font", Style.font())
	_outfit_label.add_theme_font_size_override("font_size", 10)
	row.add_child(_outfit_label)
	_button(">", row, 40).pressed.connect(_step_outfit.bind(1))

	var done := _button("Done", column)
	done.pressed.connect(_on_done)

	_refresh()
	_character_button.grab_focus()


func _process(delta: float) -> void:
	# Walk on the spot, turning to the next side every two seconds.
	_time += delta
	var rows := [0, 1, 3, 2] # down, left, up, right
	var row: int = rows[int(_time / 2.0) % 4]
	var column := int(_time / 0.18) % 4
	_sheet.region = Rect2(Vector2(column, row) * Appearance.FRAME_SIZE, Appearance.FRAME_SIZE)


func _button(text: String, parent: Control, width: float = 220.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 28)
	Style.style_button(button, 10)
	parent.add_child(button)
	return button


func _next_character() -> void:
	var index := Appearance.CHARACTERS.find(_character)
	_character = Appearance.CHARACTERS[(index + 1) % Appearance.CHARACTERS.size()]
	_refresh()


func _step_outfit(step: int) -> void:
	_outfit = posmod(_outfit + step, Appearance.OUTFITS.size())
	_refresh()


func _refresh() -> void:
	_sheet.atlas = load(Appearance.sheet_path(_character, _outfit))
	_character_button.text = "Character: %s" % _character.capitalize()
	_outfit_label.text = "%d/%d  %s" % [_outfit + 1, Appearance.OUTFITS.size(), Appearance.OUTFITS[_outfit]]


func _on_done() -> void:
	Appearance.save_choice(_character, _outfit)
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.load_appearance()
	closed.emit()
	queue_free()
