extends CanvasLayer
## The wild battle screen: scene, health boxes, command menu and message line.

const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")
const Items := preload("res://scripts/data/items.gd")
const BattleEngine := preload("res://scripts/battle/battle_engine.gd")
const ChoiceList := preload("res://scripts/ui/choice_list.gd")
const Background := preload("res://scripts/battle/battle_background.gd")
const NameBox := preload("res://scripts/battle/battle_name_box.gd")
const MenuButtonScript := preload("res://scripts/battle/battle_menu_button.gd")

const ENEMY_FEET := Vector2(430, 196)
const OWN_FEET := Vector2(188, 300)
const ENEMY_SCALE := 1.5
const OWN_SCALE := 2.0
const MENU_X := 512.0
const MOVE_MENU_X := 470.0
const TYPE_COLOURS := {
	"Neutral": Color("#e8e8e8"), "Fire": Color("#ff8a30"), "Water": Color("#4aa8f0"), "Grass": Color("#8ed048"),
	"Thunder": Color("#ffd838"), "Frost": Color("#a0e4f4"), "Wind": Color("#b4c0f4"), "Earth": Color("#d0a860"),
	"Venom": Color("#b064d0"), "Bug": Color("#b0c830"), "Brawl": Color("#d8503c"), "Psychic": Color("#f46ca4"),
	"Spirit": Color("#8870c0"), "Dragon": Color("#7058e8"), "Stone": Color("#b8a480"),
}

## Emitted when the screen closes: "win", "lose", "ran" or "caught".
signal finished(result: String)

## The wild Aevon, made with Aevon.create().
var wild: Dictionary = {}

var _engine := BattleEngine.new()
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
var _result := "ran"

var _skip := false
var _choosing := false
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
	_enemy_sprite = _add_aevon(_enemy_side, "front", ENEMY_FEET, ENEMY_SCALE, 50.0)
	_own_sprite = _add_aevon(_own_side, "back", OWN_FEET, OWN_SCALE, 80.0)

	_add_bottom_shade()
	_enemy_box = _add_name_box(Vector2(468, 42), Vector2(160, 42), false)
	_own_box = _add_name_box(Vector2(24, 232), Vector2(164, 45), true)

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

func _add_aevon(side: Node2D, view: String, feet: Vector2, factor: float, shadow_width: float) -> Sprite2D:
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
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(factor, factor)
	# The sprites stand at row 94 of their 96 pixel canvas.
	sprite.position = feet - Vector2(0, 46) * factor
	sprite.set_meta("home", sprite.position)
	side.add_child(sprite)
	return sprite


func _add_name_box(at: Vector2, box_size: Vector2, own: bool) -> NameBox:
	var box := NameBox.new()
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

## entries: [text, icon, action, enabled]
func _show_menu(entries: Array, x: float = MENU_X) -> void:
	_clear_menu()
	var y := 354.0 - entries.size() * 29.0
	for i in entries.size():
		var entry: Array = entries[i]
		var button := MenuButtonScript.new()
		button.text = entry[0]
		button.icon_name = entry[1]
		button.disabled = not entry[3]
		button.add_theme_font_override("font", _font)
		button.clip_text = true
		button.custom_minimum_size = Vector2(640.0 - x, 27)
		button.position = Vector2(660, y + i * 29.0)
		button.pressed.connect(entry[2])
		_root.add_child(button)
		# Sized once in the tree, so long move names are measured with the small font.
		button.size = button.custom_minimum_size
		_menu.append(button)
		var slide := button.create_tween()
		slide.tween_interval(i * 0.05)
		slide.tween_property(button, "position:x", x, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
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
	if Party.first_healthy() < 0:
		_message.text = "You have no Aevon that can fight! Get away!"
		_message.visible_ratio = 1.0
		_show_menu([["RUN", "run", _run_without_party, true]])
		return
	if not _engine.forced_move().is_empty():
		_take_turn({"kind": "move", "name": _engine.forced_move()})
		return
	_message.text = "What will %s do?" % Aevon.display_name(_engine.active(BattleEngine.PLAYER))
	_message.visible_ratio = 1.0
	_show_menu([
		["FIGHT", "fight", _show_moves, true],
		["BAG", "bag", _open_bag, true],
		["AEVON", "aevon", _open_party, _engine.can_switch()],
		["RUN", "run", _take_turn.bind({"kind": "run"}), _engine.can_run()],
	])


func _show_moves() -> void:
	var entries: Array = []
	var any_pp := false
	for move in _engine.active(BattleEngine.PLAYER)["moves"]:
		var pp := int(move["pp"])
		any_pp = any_pp or pp > 0
		var text := "%s  %d/%d" % [str(move["name"]).to_upper(), pp, int(move["max_pp"])]
		entries.append([text, "move", _take_turn.bind({"kind": "move", "name": move["name"]}), pp > 0])
	if not any_pp:
		_take_turn({"kind": "move", "name": BattleEngine.STRUGGLE})
		return
	entries.append(["BACK", "back", _show_commands, true])
	_show_menu(entries, MOVE_MENU_X)


func _choose(title: String, options: Array, disabled: Array = []) -> int:
	var list := ChoiceList.new()
	add_child(list)
	_choosing = true
	var picked: int = await list.choose(title, options, disabled)
	_choosing = false
	return picked


func _open_bag() -> void:
	_clear_menu()
	var names: Array = []
	var texts: Array = []
	for item_name in Party.bag():
		if Items.usable(item_name, true):
			names.append(item_name)
			texts.append("%s  x%d" % [item_name, int(Party.bag()[item_name])])
	var picked: int = await _choose("Bag" if not names.is_empty() else "Bag (nothing to use)", texts)
	if picked < 0:
		_show_commands()
		return
	var chosen: String = names[picked]
	var action := {"kind": "item", "name": chosen}
	if str(Database.item(chosen)["use"]) != "core":
		var target: int = await _pick_member("Use %s on which Aevon?" % chosen, false)
		if target < 0:
			_show_commands()
			return
		action["index"] = target
		if Items.needs_move(chosen):
			var moves: Array = []
			for move in Party.members()[target]["moves"]:
				moves.append("%s  %d/%d" % [move["name"], int(move["pp"]), int(move["max_pp"])])
			var slot: int = await _choose("Which move?", moves)
			if slot < 0:
				_show_commands()
				return
			action["move"] = slot
	_take_turn(action)


## Returns a party index or -1. When switching, fainted and active ones are greyed out.
func _pick_member(title: String, switching: bool) -> int:
	var texts: Array = []
	var disabled: Array = []
	var list := Party.members()
	for i in list.size():
		texts.append(Party.describe(list[i]))
		disabled.append(switching and (int(list[i]["hp"]) <= 0 or i == _engine.active_index()))
	return await _choose(title, texts, disabled)


func _open_party() -> void:
	_clear_menu()
	var picked: int = await _pick_member("Switch to which Aevon?", true)
	if picked < 0:
		_show_commands()
		return
	_take_turn({"kind": "switch", "index": picked})


# --- Flow --------------------------------------------------------------------

func _run_intro() -> void:
	_message.text = ""
	_enemy_side.position.x = -520
	_own_side.position.x = 520
	_enemy_box.position.x = 660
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

	if Party.first_healthy() < 0:
		_show_aevon(BattleEngine.FOE, {"dex": wild["dex"], "name": Aevon.display_name(wild), "level": wild["level"],
			"hp": wild["hp"], "max": Aevon.max_hp(wild), "status": ""})
		await _slide(_enemy_side, 0.0, 0.7).finished
		_slide(_enemy_box, 468.0, 0.3)
		await _say("A wild %s appeared!" % Aevon.display_name(wild))
	else:
		await _play(_engine.start(Party.members(), [wild]))
	_show_commands()


func _take_turn(action: Dictionary) -> void:
	_clear_menu()
	await _play(_engine.run_turn(action))
	while _engine.need_switch and not _engine.over:
		var picked: int = await _pick_member("Send out which Aevon?", true)
		if picked >= 0:
			await _play(_engine.send_out(picked))
	if not _engine.over:
		_show_commands()
		return
	_result = _engine.result
	await _after_battle()
	await _leave()


## Moves that did not fit, then evolutions.
func _after_battle() -> void:
	var list := Party.members()
	for entry in _engine.pending_moves:
		await _offer_move(list[entry[0]], str(entry[1]))
	if _result == "lose":
		await _say("You have no Aevon left that can fight!")
		await _say("You hurried back to the care centre.")
		return
	for index in _engine.leveled:
		var aevon: Dictionary = list[index]
		var target := Aevon.evolution_target(aevon)
		if target == 0 or int(aevon["hp"]) <= 0:
			continue
		var old_name := Aevon.display_name(aevon)
		await _say("What? %s is evolving!" % old_name)
		var new_level: int = aevon["level"]
		Aevon.evolve(aevon, target)
		Party.register(target, true)
		if index == _engine.active_index():
			_own_sprite.texture = Database.sprite(target, "back")
			_own_box.title = Aevon.display_name(aevon)
			_own_box.queue_redraw()
		await _say("%s evolved into %s!" % [old_name, Aevon.display_name(aevon)])
		for learn in Aevon.species(aevon)["learnset"]:
			if int(learn[0]) == new_level and not Aevon.knows(aevon, str(learn[1])):
				await _offer_move(aevon, str(learn[1]))


func _offer_move(aevon: Dictionary, move_name: String) -> void:
	if Aevon.knows(aevon, move_name):
		return
	var who := Aevon.display_name(aevon)
	if aevon["moves"].size() < Aevon.MAX_MOVES:
		aevon["moves"].append(Aevon.new_move(move_name))
		await _say("%s learned %s!" % [who, move_name])
		return
	var options: Array = []
	for move in aevon["moves"]:
		options.append("Forget %s" % move["name"])
	var data := Database.move(move_name)
	var title := "%s wants to learn %s (%s, %s, power %d, accuracy %d). Back keeps the old moves." % [
		who, move_name, data["type"], data["category"], int(data["power"]), int(data["accuracy"])]
	var slot: int = await _choose(title, options)
	if slot >= 0:
		aevon["moves"][slot] = Aevon.new_move(move_name)
		await _say("%s learned %s!" % [who, move_name])


func _run_without_party() -> void:
	_clear_menu()
	await _say("Got away safely!", 0.3)
	await _leave()


# --- Playing the engine's events ---------------------------------------------

func _sprite_of(side: int) -> Sprite2D:
	return _own_sprite if side == BattleEngine.PLAYER else _enemy_sprite


func _box_of(side: int) -> NameBox:
	return _own_box if side == BattleEngine.PLAYER else _enemy_box


func _play(events: Array[Dictionary]) -> void:
	for event in events:
		match str(event["t"]):
			"msg":
				await _say(event["text"])
			"switch":
				await _enter(int(event["side"]), event["snapshot"])
			"move":
				await _attack(int(event["side"]), str(event["type"]), bool(event["contact"]), bool(event["self"]))
			"hp":
				await _set_hp(int(event["side"]), int(event["hp"]))
			"status":
				_box_of(int(event["side"])).status = str(event["status"])
			"faint":
				await _faint(_sprite_of(int(event["side"])))
			"level":
				_own_box.level = int(event["level"])
				_own_box.max_hp = int(event["max"])
				_own_box.shown_hp = float(event["hp"])
				_own_box.exp_ratio = 0.0
			"exp":
				var fill := create_tween()
				fill.tween_property(_own_box, "exp_ratio", float(event["exp"]), 0.5)
				await fill.finished
			"catch":
				await _catch_animation(int(event["shakes"]), bool(event["success"]))


func _show_aevon(side: int, snapshot: Dictionary) -> void:
	var sprite := _sprite_of(side)
	sprite.texture = Database.sprite(int(snapshot["dex"]), "back" if side == BattleEngine.PLAYER else "front")
	sprite.position = sprite.get_meta("home")
	sprite.modulate = Color.WHITE
	sprite.visible = true
	var box := _box_of(side)
	box.title = str(snapshot["name"])
	box.level = int(snapshot["level"])
	box.max_hp = int(snapshot["max"])
	box.shown_hp = float(snapshot["hp"])
	box.status = str(snapshot["status"])
	box.exp_ratio = float(snapshot.get("exp", 0.0))


func _enter(side: int, snapshot: Dictionary) -> void:
	_show_aevon(side, snapshot)
	var node := _own_side if side == BattleEngine.PLAYER else _enemy_side
	node.position.x = 520.0 if side == BattleEngine.PLAYER else -520.0
	await _slide(node, 0.0, 0.55).finished
	_slide(_box_of(side), 24.0 if side == BattleEngine.PLAYER else 468.0, 0.3)


func _set_hp(side: int, hp: int) -> void:
	var box := _box_of(side)
	var drain := create_tween()
	drain.tween_property(box, "shown_hp", float(hp), 0.5)
	await drain.finished


func _attack(side: int, type: String, contact: bool, on_self: bool) -> void:
	var user := _sprite_of(side)
	var target := _sprite_of(1 - side)
	var colour: Color = TYPE_COLOURS.get(type, Color.WHITE)
	if on_self:
		_burst(user.position, colour)
		await get_tree().create_timer(0.35).timeout
		return
	var home: Vector2 = user.get_meta("home")

	# Lunge towards the target.
	var lunge := create_tween()
	lunge.tween_property(user, "position", home + (target.position - home).normalized() * 34.0, 0.13)
	lunge.tween_property(user, "position", home, 0.18)

	if contact:
		await lunge.finished
	else:
		await _projectiles(user.position, target.position, colour)
	_burst(target.position, colour)

	# Shake and blink the one that was hit.
	var rest: Vector2 = target.get_meta("home")
	var hit := create_tween()
	for i in 4:
		hit.tween_property(target, "position", rest + Vector2(7 if i % 2 == 0 else -7, 0), 0.04)
		hit.parallel().tween_property(target, "modulate:a", 0.15 if i % 2 == 0 else 1.0, 0.04)
	hit.tween_property(target, "position", rest, 0.04)
	await hit.finished


## The Core flies over, the Aevon vanishes into it and it shakes.
func _catch_animation(shakes: int, success: bool) -> void:
	var core := _dot(Color("#e04848"), 9.0)
	var cap := _dot(Color.WHITE, 4.0)
	_stage.remove_child(cap)
	core.add_child(cap)
	core.position = OWN_FEET
	var home: Vector2 = _enemy_sprite.get_meta("home")
	var flight := create_tween()
	flight.tween_property(core, "position", home + Vector2(0, -50), 0.25).set_ease(Tween.EASE_OUT)
	flight.tween_property(core, "position", home, 0.2).set_ease(Tween.EASE_IN)
	await flight.finished
	_enemy_sprite.visible = false
	_burst(home, Color("#ff8080"))
	var drop := create_tween()
	drop.tween_property(core, "position", ENEMY_FEET + Vector2(0, -8), 0.3).set_trans(Tween.TRANS_BOUNCE)
	await drop.finished
	for i in shakes:
		await get_tree().create_timer(0.35).timeout
		var shake := create_tween()
		shake.tween_property(core, "rotation", 0.5, 0.08)
		shake.tween_property(core, "rotation", -0.5, 0.16)
		shake.tween_property(core, "rotation", 0.0, 0.08)
		await shake.finished
	await get_tree().create_timer(0.35).timeout
	if not success:
		_burst(core.position, Color.WHITE)
		core.queue_free()
		_enemy_sprite.visible = true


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


func _faint(sprite: Sprite2D) -> void:
	var fall := create_tween()
	fall.tween_property(sprite, "position:y", sprite.position.y + 60.0, 0.45).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(sprite, "modulate:a", 0.0, 0.45)
	await fall.finished


func _leave() -> void:
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.25)
	await tween.finished
	finished.emit(_result)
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
	# An open list handles its own input, including mouse clicks.
	if _choosing:
		return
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
	# After a loss the move to the care centre hands control back.
	if _result == "lose":
		return
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.call("halt")
	_set_player_active(true)


func _set_player_active(active: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.set_physics_process(active)
