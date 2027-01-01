extends CanvasLayer
## Title screen shown over the game until Play is pressed.

const BACKGROUND := preload("res://assets/maps/regions/toria/towns/cavallo_town/base.png")

const CharacterCreator := preload("res://scripts/ui/character_creator.gd")
const Style := preload("res://scripts/ui/ui_style.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")

@export var color_swap_path: NodePath

var _swap_button: Button

@onready var _color_swap: CanvasLayer = get_node(color_swap_path)


func _ready() -> void:
	layer = 50
	_set_player_active(false)

	var picture := TextureRect.new()
	picture.texture = BACKGROUND
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_add_full_screen(picture)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.1, 0.55)
	_add_full_screen(shade)

	var centre := CenterContainer.new()
	_add_full_screen(centre)

	var card := PanelContainer.new()
	var card_style := Style.box(Style.PANEL, Color.TRANSPARENT, 0, 2)
	card_style.border_width_top = 6
	card_style.border_color = Style.BLUE
	card_style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", card_style)
	centre.add_child(card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)

	var title := Label.new()
	title.text = "AEVON"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Style.font())
	title.add_theme_font_size_override("font_size", 44)
	column.add_child(title)

	var play := _make_button("Play", column)
	play.pressed.connect(_on_play)

	var customise := _make_button("Customise character", column)
	customise.pressed.connect(_on_customise.bind(customise, centre))

	_swap_button = _make_button("", column)
	_swap_button.pressed.connect(_on_swap)
	_update_swap_text()

	play.grab_focus()


func _add_full_screen(control: Control) -> void:
	add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _make_button(text: String, parent: Control) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220, 32)
	Style.style_button(button, 11)
	parent.add_child(button)
	return button


func _on_play() -> void:
	SaveManager.load_progress()
	get_parent().add_child(PauseMenu.new())
	_set_player_active(true)
	queue_free()


func _on_customise(opener: Button, menu: Control) -> void:
	# Hide the menu so keyboard focus stays inside the picker.
	menu.visible = false
	var creator := CharacterCreator.new()
	_add_full_screen(creator)
	creator.closed.connect(func() -> void:
		menu.visible = true
		opener.grab_focus()
	)


func _on_swap() -> void:
	_color_swap.toggle()
	_update_swap_text()


func _update_swap_text() -> void:
	_swap_button.text = "Swap red/blue: %s" % ("On" if _color_swap.is_swapped() else "Off")


func _set_player_active(active: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_physics_process(active)
