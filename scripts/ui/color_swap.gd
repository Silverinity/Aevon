extends CanvasLayer
## Swaps red and blue on screen, for displays that show them the wrong way round.
## Toggle from the main menu or with F9. The choice is remembered.

const SETTINGS_PATH := "user://settings.cfg"

var _filter := ColorRect.new()


func _ready() -> void:
	layer = 128 # above the menu and the map fade
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;

void fragment() {
	COLOR = vec4(texture(screen_texture, SCREEN_UV).bgr, 1.0);
}
"""
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	_filter.material = shader_material
	_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_filter)
	_filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var config := ConfigFile.new()
	config.load(SETTINGS_PATH) # a missing file just leaves the default
	_filter.visible = bool(config.get_value("display", "swap_red_blue", false))


func is_swapped() -> bool:
	return _filter.visible


func toggle() -> void:
	_filter.visible = not _filter.visible
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("display", "swap_red_blue", _filter.visible)
	config.save(SETTINGS_PATH)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		toggle()
