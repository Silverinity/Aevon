extends CanvasLayer
## A wild encounter. There are no moves yet, so the only choice is to run.

const Species := preload("res://scripts/battle/aevon_species.gd")

signal _advanced

var wild_id: String = "nereli"
## Empty when the player has not chosen a starter yet.
var partner_id: String = ""

var _message := Label.new()
var _run := Button.new()
var _ready_to_run := false


func _ready() -> void:
	layer = 60
	_set_player_active(false)

	var screen := Control.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_add_block(screen, Rect2(0, 0, 640, 170), Color("#a8d8f0"))
	_add_block(screen, Rect2(0, 170, 640, 190), Color("#b8dc90"))

	var enemy_side := Control.new()
	screen.add_child(enemy_side)
	_add_platform(enemy_side, Vector2(470, 200))
	_add_aevon(enemy_side, Species.sprite(wild_id, "front"), Vector2(374, 22))
	_add_name_plate(enemy_side, Species.display_name(wild_id), Vector2(32, 36))

	var own_side := Control.new()
	screen.add_child(own_side)
	_add_platform(own_side, Vector2(160, 272))
	if not partner_id.is_empty():
		_add_aevon(own_side, Species.sprite(partner_id, "back"), Vector2(64, 92))
		_add_name_plate(own_side, Species.display_name(partner_id), Vector2(424, 222))

	var panel := PanelContainer.new()
	panel.position = Vector2(0, 280)
	panel.size = Vector2(640, 80)
	screen.add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_message)
	_run.text = "Run"
	_run.custom_minimum_size = Vector2(150, 48)
	_run.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_run.visible = false
	_run.pressed.connect(_on_run)
	row.add_child(_run)

	_play_intro(enemy_side, own_side)


func _play_intro(enemy_side: Control, own_side: Control) -> void:
	_message.text = "A wild %s appeared!" % Species.display_name(wild_id)
	enemy_side.position.x = -640
	own_side.position.x = 640

	var flash := ColorRect.new()
	flash.color = Color.BLACK
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Blink to black a few times, then slide both sides in.
	var tween := create_tween()
	for i in 3:
		tween.tween_property(flash, "color:a", 0.0, 0.08)
		tween.tween_property(flash, "color:a", 1.0, 0.08)
	tween.tween_property(flash, "color:a", 0.0, 0.2)
	tween.tween_property(enemy_side, "position:x", 0.0, 0.5)
	tween.parallel().tween_property(own_side, "position:x", 0.0, 0.5)
	await tween.finished
	flash.queue_free()

	await _advanced
	if partner_id.is_empty():
		_message.text = "You have no Aevon yet! Get away!"
	else:
		_message.text = "What will %s do?" % Species.display_name(partner_id)
	_ready_to_run = true
	_run.visible = true
	_run.grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _ready_to_run:
		_advanced.emit()
		return
	if not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _ready_to_run:
		_on_run()
	else:
		_advanced.emit()


func _on_run() -> void:
	if not _ready_to_run:
		return
	_ready_to_run = false
	_run.visible = false
	_message.text = "Got away safely!"
	await get_tree().create_timer(0.7).timeout
	queue_free()


func _exit_tree() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.call("halt")
	_set_player_active(true)


func _set_player_active(active: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_physics_process(active)


func _add_block(parent: Control, area: Rect2, colour: Color) -> void:
	var block := ColorRect.new()
	block.position = area.position
	block.size = area.size
	block.color = colour
	parent.add_child(block)


func _add_platform(parent: Control, centre: Vector2) -> void:
	var platform := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 32:
		var angle := TAU * float(i) / 32.0
		points.append(Vector2(cos(angle) * 120.0, sin(angle) * 22.0))
	platform.polygon = points
	platform.position = centre
	platform.color = Color("#8cbc68")
	parent.add_child(platform)


## The 96px sprites are shown at double size.
func _add_aevon(parent: Control, texture: Texture2D, corner: Vector2) -> void:
	var picture := Sprite2D.new()
	picture.texture = texture
	picture.centered = false
	picture.position = corner
	picture.scale = Vector2(2, 2)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(picture)


func _add_name_plate(parent: Control, text: String, corner: Vector2) -> void:
	var plate := PanelContainer.new()
	plate.position = corner
	plate.custom_minimum_size = Vector2(180, 32)
	parent.add_child(plate)
	var label := Label.new()
	label.text = text
	plate.add_child(label)
