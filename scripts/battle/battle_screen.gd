extends CanvasLayer
## The wild battle screen: scene, health boxes, command menu and message line.

const Species := preload("res://scripts/battle/aevon_species.gd")
const Background := preload("res://scripts/battle/battle_background.gd")
const NameBox := preload("res://scripts/battle/battle_name_box.gd")
const MenuButtonScript := preload("res://scripts/battle/battle_menu_button.gd")

const LEVEL := 5
const MAX_HP := 22
const ENEMY_FEET := Vector2(430, 196)
const OWN_FEET := Vector2(188, 300)
const ENEMY_SCALE := 1.5
const OWN_SCALE := 2.0
const MENU_X := 512.0

var wild_id: String = "nereli"
## Empty when the player has not chosen a starter yet.
var partner_id: String = ""

var _root := Control.new()
var _stage := Node2D.new()
var _enemy_side := Node2D.new()
var _own_side := Node2D.new()
var _enemy_sprite: Sprite2D
var _own_sprite: Sprite2D
var _enemy_box: NameBox
var _own_box: NameBox
var _message := Label.new()
var _menu: Array[Button] = []
var _font := FontVariation.new()

var _enemy_hp := MAX_HP
var _own_hp := MAX_HP
var _skip := false
var _clock := 0.0


func _ready() -> void:
	layer = 60
	_set_player_active(false)
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.7
	_font.spacing_glyph = 1

	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := Background.new()
	_root.add_child(background)

	_root.add_child(_stage)
	_stage.add_child(_enemy_side)
	_stage.add_child(_own_side)
	_enemy_sprite = _add_aevon(_enemy_side, wild_id, "front", ENEMY_FEET, ENEMY_SCALE, 50.0)
	if not partner_id.is_empty():
		_own_sprite = _add_aevon(_own_side, partner_id, "back", OWN_FEET, OWN_SCALE, 80.0)

	_add_bottom_shade()
	_enemy_box = _add_name_box(wild_id, Vector2(468, 42), Vector2(160, 42), false)
	if not partner_id.is_empty():
		_own_box = _add_name_box(partner_id, Vector2(24, 232), Vector2(164, 43), true)

	_message.position = Vector2(96, 326)
	_message.size = Vector2(408, 28)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 13)
	_message.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_root.add_child(_message)

	_run_intro()


func _process(delta: float) -> void:
	_clock += delta
	# A slow one pixel "breathing" bob, like the Black and White battles.
	if _enemy_sprite != null:
		_enemy_sprite.offset.y = roundf(sin(_clock * 3.0) * 0.6)
	if _own_sprite != null:
		_own_sprite.offset.y = roundf(sin(_clock * 3.0 + 1.6) * 0.6)


# --- Building the screen -----------------------------------------------------

func _add_aevon(side: Node2D, id: String, view: String, feet: Vector2, factor: float, shadow_width: float) -> Sprite2D:
	var shadow := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 32:
		var angle := TAU * float(i) / 32.0
		points.append(Vector2(cos(angle) * shadow_width, sin(angle) * shadow_width * 0.2))
	shadow.polygon = points
	shadow.position = feet
	shadow.color = Color(0, 0.08, 0.04, 0.35)
	side.add_child(shadow)

	var sprite := Sprite2D.new()
	sprite.texture = Species.sprite(id, view)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(factor, factor)
	# The sprites stand at row 94 of their 96 pixel canvas.
	sprite.position = feet - Vector2(0, 46) * factor
	side.add_child(sprite)
	return sprite


func _add_name_box(id: String, at: Vector2, box_size: Vector2, own: bool) -> NameBox:
	var box := NameBox.new()
	box.title = Species.display_name(id)
	box.level = LEVEL
	box.max_hp = MAX_HP
	box.shown_hp = MAX_HP
	box.own = own
	box.font = _font
	box.position = at
	box.size = box_size
	_root.add_child(box)
	return box


func _add_bottom_shade() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0))
	gradient.set_color(1, Color(0, 0, 0, 0.85))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = Vector2(0, 290)
	shade.size = Vector2(640, 70)
	_root.add_child(shade)


# --- Menus -------------------------------------------------------------------

func _show_menu(entries: Array) -> void:
	_clear_menu()
	var y := 354.0 - entries.size() * 29.0
	for i in entries.size():
		var entry: Array = entries[i] # text, icon, action, enabled
		var button := MenuButtonScript.new()
		button.text = entry[0]
		button.icon_name = entry[1]
		button.disabled = not entry[3]
		button.add_theme_font_override("font", _font)
		button.position = Vector2(660, y + i * 29.0)
		button.pressed.connect(entry[2])
		_root.add_child(button)
		_menu.append(button)
		var slide := button.create_tween()
		slide.tween_interval(i * 0.05)
		slide.tween_property(button, "position:x", MENU_X, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for button in _menu:
		if not button.disabled:
			button.grab_focus()
			break


func _clear_menu() -> void:
	for button in _menu:
		_root.remove_child(button)
		button.queue_free()
	_menu.clear()


func _show_commands() -> void:
	var has_partner := not partner_id.is_empty()
	_message.text = "What will %s do?" % Species.display_name(partner_id) if has_partner else "You have no Aevon yet! Get away!"
	_message.visible_ratio = 1.0
	_show_menu([
		["FIGHT", "fight", _show_moves, has_partner],
		["BAG", "bag", _explain.bind("Your bag is empty."), true],
		["AEVON", "aevon", _explain.bind("You have no other Aevon yet."), true],
		["RUN", "run", _run_away, true],
	])


func _show_moves() -> void:
	var entries: Array = []
	for move in Species.moves(partner_id):
		entries.append([str(move["name"]).to_upper(), "move", _take_turn.bind(move), true])
	entries.append(["BACK", "back", _show_commands, true])
	_show_menu(entries)


func _explain(text: String) -> void:
	_clear_menu()
	await _say(text)
	_show_commands()


# --- Flow --------------------------------------------------------------------

func _run_intro() -> void:
	_message.text = ""
	_enemy_side.position.x = -520
	_own_side.position.x = 520
	_enemy_box.position.x = 660
	if _own_box != null:
		_own_box.position.x = -200

	var flash := ColorRect.new()
	flash.color = Color.BLACK
	add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var blink := create_tween()
	for i in 3:
		blink.tween_property(flash, "color:a", 0.0, 0.08)
		blink.tween_property(flash, "color:a", 1.0, 0.08)
	blink.tween_property(flash, "color:a", 0.0, 0.25)
	await blink.finished
	flash.queue_free()

	_slide(_enemy_side, 0.0, 0.7)
	await _slide(_own_side, 0.0, 0.7).finished
	_slide(_enemy_box, 468.0, 0.3)
	await _say("A wild %s appeared!" % Species.display_name(wild_id))
	if _own_box != null:
		_slide(_own_box, 24.0, 0.3)
		await _say("Go, %s!" % Species.display_name(partner_id))
	_show_commands()


func _take_turn(move: Dictionary) -> void:
	_clear_menu()
	await _attack(true, move)
	if _enemy_hp <= 0:
		await _faint(_enemy_sprite, "The wild %s fainted!" % Species.display_name(wild_id))
		await _leave()
		return
	await _attack(false, Species.moves(wild_id).pick_random())
	if _own_hp <= 0:
		await _faint(_own_sprite, "%s fainted!" % Species.display_name(partner_id))
		await _say("You hurried away to safety!")
		await _leave()
		return
	_show_commands()


func _attack(by_player: bool, move: Dictionary) -> void:
	var user := _own_sprite if by_player else _enemy_sprite
	var target := _enemy_sprite if by_player else _own_sprite
	var target_id := wild_id if by_player else partner_id
	var target_box := _enemy_box if by_player else _own_box
	var user_name := Species.display_name(partner_id) if by_player else "The wild " + Species.display_name(wild_id)
	await _say("%s used %s!" % [user_name, move["name"]], 0.25)

	# Lunge towards the target.
	var home := user.position
	var lunge := create_tween()
	lunge.tween_property(user, "position", home + (target.position - home).normalized() * 34.0, 0.13)
	lunge.tween_property(user, "position", home, 0.18)

	if move["type"] != "normal":
		await _projectiles(user.position, target.position, Species.TYPE_COLOURS[move["type"]])
	else:
		await lunge.finished
	_burst(target.position, Species.TYPE_COLOURS[move["type"]])

	# Shake and blink the one that was hit.
	var rest := target.position
	var hit := create_tween()
	for i in 4:
		hit.tween_property(target, "position", rest + Vector2(7 if i % 2 == 0 else -7, 0), 0.04)
		hit.parallel().tween_property(target, "modulate:a", 0.15 if i % 2 == 0 else 1.0, 0.04)
	hit.tween_property(target, "position", rest, 0.04)
	await hit.finished

	var multiplier := Species.effectiveness(str(move["type"]), target_id)
	var damage := maxi(1, roundi(float(move["power"]) * multiplier) + randi_range(-1, 1))
	var hp := 0
	if by_player:
		_enemy_hp = maxi(0, _enemy_hp - damage)
		hp = _enemy_hp
	else:
		_own_hp = maxi(0, _own_hp - damage)
		hp = _own_hp
	var drain := create_tween()
	drain.tween_property(target_box, "shown_hp", float(hp), 0.6)
	await drain.finished

	if multiplier > 1.0:
		await _say("It was super effective!")
	elif multiplier < 1.0:
		await _say("It's not very effective...")


func _projectiles(from: Vector2, to: Vector2, colour: Color) -> void:
	for i in 10:
		var dot := _dot(colour, randf_range(3.0, 7.0))
		dot.position = from
		dot.visible = false
		var middle := from.lerp(to, 0.5) + Vector2(randf_range(-20, 20), randf_range(-55, -15))
		var flight := dot.create_tween()
		flight.tween_interval(i * 0.035)
		flight.tween_callback(dot.show)
		flight.tween_property(dot, "position", middle, 0.14)
		flight.tween_property(dot, "position", to + Vector2(randf_range(-14, 14), randf_range(-14, 14)), 0.14)
		flight.tween_callback(dot.queue_free)
	# Long enough for the last dot to arrive.
	await get_tree().create_timer(0.62).timeout


func _burst(at: Vector2, colour: Color) -> void:
	for i in 12:
		var dot := _dot(colour.lightened(0.3), 4.0)
		dot.position = at
		var away := Vector2.from_angle(TAU * i / 12.0) * randf_range(28, 52)
		var spread := dot.create_tween()
		spread.tween_property(dot, "position", at + away, 0.28)
		spread.parallel().tween_property(dot, "scale", Vector2.ZERO, 0.28)
		spread.tween_callback(dot.queue_free)


func _dot(colour: Color, radius: float) -> Polygon2D:
	var dot := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 8:
		points.append(Vector2.from_angle(TAU * i / 8.0) * radius)
	dot.polygon = points
	dot.color = colour
	_stage.add_child(dot)
	return dot


func _faint(sprite: Sprite2D, text: String) -> void:
	var fall := create_tween()
	fall.tween_property(sprite, "position:y", sprite.position.y + 60.0, 0.45).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(sprite, "modulate:a", 0.0, 0.45)
	await fall.finished
	await _say(text)


func _run_away() -> void:
	_clear_menu()
	if _own_sprite != null:
		_slide(_own_side, -520.0, 0.5)
	await _say("Got away safely!", 0.3)
	await _leave()


func _leave() -> void:
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.25)
	await tween.finished
	queue_free()


func _slide(node: Object, x: float, time: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(node, "position:x", x, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween


## Types the line out, holds it briefly, and lets a key or click hurry it along.
func _say(text: String, hold: float = 0.9) -> void:
	_message.text = text
	_message.visible_ratio = 0.0
	_skip = false
	var typing := maxf(text.length() * 0.018, 0.1)
	var elapsed := 0.0
	while elapsed < typing + hold:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if _skip:
			_skip = false
			if elapsed < typing:
				elapsed = typing
			else:
				break
		_message.visible_ratio = clampf(elapsed / typing, 0.0, 1.0)
	_message.visible_ratio = 1.0


func _input(event: InputEvent) -> void:
	var clicked: bool = event is InputEventMouseButton and event.pressed
	if _menu.is_empty():
		if clicked or event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			_skip = true
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and focused in _menu and not focused.disabled:
			focused.pressed.emit()


func _exit_tree() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.call("halt")
	_set_player_active(true)


func _set_player_active(active: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_physics_process(active)
