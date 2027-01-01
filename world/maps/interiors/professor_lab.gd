extends "res://world/maps/interiors/placeholder_room.gd"
## The professor's lab, where the player chooses a first Aevon.

const Interactable := preload("res://world/objects/interaction/interactable.gd")
const DialogueBox := preload("res://scripts/ui/dialogue_box.gd")
const Party := preload("res://scripts/data/party.gd")
const Aevon := preload("res://scripts/data/aevon.gd")

const FLAG := "starter_aevon"
const STARTERS: Array[Dictionary] = [
	{"name": "Sprigkit", "type": "Grass", "sprite": preload("res://assets/sprites/aevons/sprigkit_front.png")},
	{"name": "Embercub", "type": "Fire", "sprite": preload("res://assets/sprites/aevons/embercub_front.png")},
	{"name": "Nereli", "type": "Water", "sprite": preload("res://assets/sprites/aevons/nereli_front.png")},
]
const PROFESSOR := preload("res://assets/sprites/npcs/professor_placeholder.png")
const TABLE := preload("res://assets/sprites/npcs/lab_table.png")

var _met_professor := false
var _starter_sprites: Array[Sprite2D] = []


func _ready() -> void:
	super()
	var professor := _add_object(Vector2i(2, 2), _talk_to_professor)
	_add_sprite(professor, PROFESSOR, Vector2(0, -16))

	var chosen := str(GameState.get_story_flag(FLAG, ""))
	for i in STARTERS.size():
		var table := _add_object(Vector2i(4 + i, 2), _inspect_table.bind(i))
		_add_sprite(table, TABLE, Vector2(0, 4))
		var creature := _add_sprite(table, STARTERS[i]["sprite"], Vector2(0, -10))
		creature.scale = Vector2(0.5, 0.5) # battle sprites are larger than a tile
		creature.visible = STARTERS[i]["name"] != chosen
		_starter_sprites.append(creature)


func _add_object(tile: Vector2i, action: Callable) -> Node2D:
	var object := Interactable.new()
	object.action = action
	object.position = Vector2(tile * TILE) + Vector2(TILE, TILE) / 2.0
	add_child(object)
	return object


func _add_sprite(parent: Node2D, texture: Texture2D, offset: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = offset
	parent.add_child(sprite)
	return sprite


func _open_dialogue() -> DialogueBox:
	var box := DialogueBox.new()
	add_child(box)
	return box


func _talk_to_professor() -> void:
	var box := _open_dialogue()
	var chosen := str(GameState.get_story_flag(FLAG, ""))
	if chosen.is_empty():
		_met_professor = true
		await box.say([
			"Professor Olmo: Three young Aevons, one Tamer. Choose with your heart.",
		])
	else:
		await box.say(["Professor Olmo: The Codex is empty. Fill it for me."])
		await _give_cores(box)
	box.close()


## Assistant Pippa's gift, once.
func _give_cores(box: DialogueBox) -> void:
	if GameState.get_story_flag("got_first_cores"):
		return
	GameState.set_story_flag("got_first_cores")
	Party.add_item("Aevon Core", 5)
	Party.add_item("Vitality Potion", 3)
	await box.say([
		"Pippa: The Professor forgets everything, so I carry the Cores.",
		"You received 5 Aevon Cores and 3 Vitality Potions!",
		"Pippa: Weaken a wild Aevon before you try Binding.",
	])
	SaveManager.save_game()


func _inspect_table(index: int) -> void:
	var starter := STARTERS[index]
	var chosen := str(GameState.get_story_flag(FLAG, ""))
	var box := _open_dialogue()
	if starter["name"] == chosen:
		await box.say(["The table is empty."])
	elif not chosen.is_empty():
		await box.say(["Professor Olmo: You already have your partner."])
	elif not _met_professor:
		await box.say(["Professor Olmo: Hold on! Come and talk to me first."])
	else:
		var question := "Do you want %s, the %s Aevon?" % [starter["name"], starter["type"]]
		if await box.ask(question, starter["sprite"]):
			GameState.set_story_flag(FLAG, starter["name"])
			_starter_sprites[index].visible = false
			Party.members() # creates the starter from the Aevodex
			await box.say(["You received %s!" % starter["name"]])
			await _give_cores(box)
	box.close()
