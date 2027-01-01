extends RefCounted
## One look for every menu: dark slate panels, bright blue headers, spaced text.

const BLUE := Color("#2ba3e0")
const BLUE_DARK := Color("#2678b8")
const PANEL := Color(0.105, 0.145, 0.18, 0.95)
const TILE := Color(0.165, 0.22, 0.265, 0.95)
const TILE_EDGE := Color(0.25, 0.33, 0.39)
const TEXT := Color("#e4ebf0")
const MUTED := Color("#8fa3b2")
const TYPE_COLOURS := {
	"Neutral": Color("#8c8c7c"), "Fire": Color("#e8641c"), "Water": Color("#3c84dc"), "Grass": Color("#58a83c"),
	"Thunder": Color("#c89c10"), "Frost": Color("#4cacc4"), "Wind": Color("#7c8cd0"), "Earth": Color("#a87c40"),
	"Venom": Color("#8c44a8"), "Bug": Color("#849c20"), "Brawl": Color("#a83c34"), "Psychic": Color("#d84880"),
	"Spirit": Color("#685098"), "Dragon": Color("#5840c0"), "Stone": Color("#887858"),
}

const Emblem := preload("res://scripts/ui/emblem.gd")

static var _font: FontVariation


static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = ThemeDB.fallback_font
		_font.variation_embolden = 0.5
		_font.spacing_glyph = 1
	return _font


static func box(colour: Color, edge: Color = Color.TRANSPARENT, edge_width: int = 0, bottom: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.border_color = edge
	style.set_border_width_all(edge_width)
	style.set_corner_radius_all(2)
	if bottom > 0:
		style.border_width_bottom = bottom
		if edge_width == 0:
			style.border_color = BLUE
	return style


## A flat rectangle. bottom adds the thin blue line under a panel.
static func panel(parent: Node, rect: Rect2, colour: Color = PANEL, bottom: int = 0) -> Panel:
	var node := Panel.new()
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := box(colour, Color.TRANSPARENT, 0, bottom)
	# Panels with the blue underline float above the game.
	if bottom > 0:
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 4
		style.shadow_offset = Vector2(0, 2)
	node.add_theme_stylebox_override("panel", style)
	parent.add_child(node)
	return node


## The blue title strip, darker on the left and brighter on the right.
static func header(parent: Node, rect: Rect2) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, BLUE_DARK)
	gradient.set_color(1, Color("#35b4ee"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 4
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)
	panel(node, Rect2(0, 0, rect.size.x, 1), Color(1, 1, 1, 0.25))
	return node


static func emblem(parent: Node, rect: Rect2) -> void:
	var node := Emblem.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)


## Blue while healthy, amber below half and red when nearly down.
static func hp_bar(parent: Node, rect: Rect2, ratio: float) -> void:
	var colour := BLUE
	if ratio <= 0.2:
		colour = Color("#e8483c")
	elif ratio <= 0.5:
		colour = Color("#f0b429")
	bar(parent, rect, ratio, colour)


static func label(parent: Node, text: String, rect: Rect2, font_size: int = 9, colour: Color = TEXT,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var node := Label.new()
	node.add_theme_font_override("font", font())
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", colour)
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.clip_text = true
	node.text = text
	# Order matters: a size set before the node is in the tree is measured with
	# the large default font, which makes the box too tall and shifts the text.
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node


## Like label, but the text wraps and starts at the top.
static func paragraph(parent: Node, text: String, rect: Rect2, font_size: int = 9, colour: Color = TEXT) -> Label:
	var node := label(parent, text, rect, font_size, colour)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_constant_override("line_spacing", 0)
	node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	node.size = rect.size
	return node


static func style_button(target: Button, font_size: int = 9) -> void:
	target.add_theme_font_override("font", font())
	target.add_theme_font_size_override("font_size", font_size)
	target.add_theme_color_override("font_color", TEXT)
	target.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
	for state: String in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
		target.add_theme_color_override(state, Color.WHITE)
	target.add_theme_stylebox_override("normal", box(TILE, TILE_EDGE, 1))
	target.add_theme_stylebox_override("disabled", box(Color(TILE, 0.5)))
	target.add_theme_stylebox_override("hover", box(BLUE_DARK, BLUE, 1))
	target.add_theme_stylebox_override("pressed", box(BLUE, BLUE, 1))
	target.add_theme_stylebox_override("focus", box(Color(BLUE, 0.25), Color("#7fd4ff"), 1))


static func button(parent: Node, text: String, rect: Rect2, action: Callable, font_size: int = 9) -> Button:
	var node := Button.new()
	style_button(node, font_size)
	node.clip_text = true
	node.text = text
	node.pressed.connect(action)
	parent.add_child(node)
	node.custom_minimum_size = rect.size
	node.position = rect.position
	node.size = rect.size
	return node


static func chip(parent: Node, type_name: String, at: Vector2) -> void:
	panel(parent, Rect2(at, Vector2(48, 12)), TYPE_COLOURS.get(type_name, BLUE_DARK))
	label(parent, type_name.to_upper(), Rect2(at - Vector2(0, 1), Vector2(48, 13)), 7, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


static func bar(parent: Node, rect: Rect2, ratio: float, colour: Color = BLUE) -> void:
	panel(parent, rect, Color(0, 0, 0, 0.5))
	panel(parent, Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), colour)


static func picture(parent: Node, texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)
	return node
