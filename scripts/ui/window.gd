extends CanvasLayer
## Base for the menu windows: a dimmed screen, a framed panel and a blue header
## with tabs and a close button. Screens finish by emitting done(result).

signal done(result: Variant)

const Style := preload("res://scripts/ui/ui_style.gd")
const Icon := preload("res://scripts/ui/icon.gd")

const HEADER := 22.0

var frame: Control
## Everything under the header. Cleared and rebuilt when a tab changes.
var body: Control

var _header: Control
var _tabs := Control.new()


func build(title: String, window_size: Vector2) -> void:
	layer = 55
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	frame = Control.new()
	frame.position = ((Vector2(640, 360) - window_size) / 2.0).floor()
	frame.size = window_size
	dim.add_child(frame)
	Style.panel(frame, Rect2(Vector2.ZERO, window_size), Style.PANEL, 2)
	var side := minf(window_size.y - HEADER, 190.0)
	Style.emblem(frame, Rect2(window_size - Vector2(side, side), Vector2(side, side)))
	_header = Style.header(frame, Rect2(0, 0, window_size.x, HEADER))
	_tabs.size = _header.size
	_header.add_child(_tabs)
	Style.label(frame, title.to_upper(), Rect2(window_size.x - 190, 0, 162, HEADER), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	var close := Style.button(frame, "", Rect2(window_size.x - 21, 2, 18, 18), finish.bind(null))
	Icon.add(close, "close", Rect2(3, 3, 12, 12))

	body = Control.new()
	body.position = Vector2(0, HEADER)
	body.size = window_size - Vector2(0, HEADER)
	frame.add_child(body)
	_animate_in()


## A quick fade and rise when the window appears.
func _animate_in() -> void:
	var rest := frame.position.y
	frame.position.y = rest + 10.0
	frame.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(frame, "position:y", rest, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(frame, "modulate:a", 1.0, 0.12)


## tabs: [text, ...]. The chosen one is drawn darker, joined to the body.
func set_tabs(tabs: Array, current: int, action: Callable) -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	for i in tabs.size():
		var tab := Style.button(_tabs, str(tabs[i]).to_upper(), Rect2(2 + i * 54, 3, 52, 19), action.bind(i), 8)
		var idle := Color(Style.PANEL, 1.0) if i == current else Color(0, 0, 0, 0)
		tab.add_theme_stylebox_override("normal", Style.box(idle))


func clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()


func finish(result: Variant) -> void:
	done.emit(result)
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish(null)
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and frame.is_ancestor_of(focused) and not focused.disabled:
			focused.pressed.emit()
