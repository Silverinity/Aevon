extends RefCounted
## The battle rules from the "Toria Battle Mechanics" sheet. This file draws
## nothing: each call returns a list of events that the battle screen plays.
##
## Events: {"t": "msg", "text"}, {"t": "switch", "side", "snapshot"},
## {"t": "move", "side", "type", "contact"}, {"t": "hp", "side", "hp"},
## {"t": "status", "side", "status"}, {"t": "faint", "side"},
## {"t": "level", "level", "hp", "max", "exp"}, {"t": "exp", "exp"},
## {"t": "catch", "shakes", "success"}

const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")
const Items := preload("res://scripts/data/items.gd")

const PLAYER := 0
const FOE := 1
const STRUGGLE := "Struggle"
const STAGE_NAMES := {"atk": "Attack", "def": "Defense", "spa": "Sp. Attack", "spd": "Sp. Defense", "spe": "Speed", "acc": "accuracy", "eva": "evasion"}
const CRIT_CHANCE: Array[float] = [1.0 / 24.0, 1.0 / 8.0, 0.5, 1.0]

## What each effect text on the Moves tab does. "chance" rolls the move's effect chance.
const EFFECTS := {
	"No extra effect": {},
	"May make the target flinch": {"flinch": true, "chance": true},
	"Strikes first (priority +1)": {},
	"May lower Speed by 1": {"foe": {"spe": -1}, "chance": true},
	"High critical hit chance": {"crit": true},
	"User takes 1/3 of damage dealt": {"recoil": true},
	"May lower accuracy by 1": {"foe": {"acc": -1}, "chance": true},
	"Lowers user's Sp. Attack by 2": {"self": {"spa": -2}},
	"May confuse the target": {"confuse": true, "chance": true},
	"May burn the target": {"status": "burn", "chance": true},
	"May lower Sp. Defense by 1": {"foe": {"spd": -1}, "chance": true},
	"May lower Defense by 1": {"foe": {"def": -1}, "chance": true},
	"User must rest next turn": {"recharge": true},
	"Restores 50% of max HP": {"heal": true},
	"May paralyse the target": {"status": "paralysis", "chance": true},
	"Lowers user's Defense and Sp. Defense by 1": {"self": {"def": -1, "spd": -1}},
	"Raises Speed by 2": {"self": {"spe": 2}},
	"Heals user by half the damage dealt": {"drain": true},
	"Raises Defense by 2": {"self": {"def": 2}},
	"May poison the target": {"status": "poison", "chance": true},
	"Puts the target to sleep": {"status": "sleep"},
	"Traps and chips the target for 4-5 turns": {"trap": true},
	"Raises Defense and Sp. Defense by 1": {"self": {"def": 1, "spd": 1}},
	"May freeze the target": {"status": "freeze", "chance": true},
	"Will lower Speed by 1": {"foe": {"spe": -1}},
	"Burns the target": {"status": "burn"},
	"Raises Attack and Speed by 1": {"self": {"atk": 1, "spe": 1}},
	"Lowers accuracy by 1": {"foe": {"acc": -1}},
	"May raise user's Sp. Attack by 1": {"self": {"spa": 1}, "chance": true},
	"Raises Sp. Attack and Sp. Defense by 1": {"self": {"spa": 1, "spd": 1}},
	"Paralyses the target": {"status": "paralysis"},
	"Lowers Speed by 2": {"foe": {"spe": -2}},
	"Blocks all damage this turn": {"protect": true},
	"Raises Attack and Sp. Attack by 1": {"self": {"atk": 1, "spa": 1}},
	"Raises Sp. Attack by 2": {"self": {"spa": 2}},
	"May raise user's Speed by 1": {"self": {"spe": 1}, "chance": true},
	"Confuses the target": {"confuse": true},
	"Badly poisons the target": {"status": "toxic"},
	"Raises Speed and Attack by 1": {"self": {"spe": 1, "atk": 1}},
	"Raises Attack by 2": {"self": {"atk": 2}},
	"Lowers Defense by 2": {"foe": {"def": -2}},
	"Lowers user's Speed by 1": {"self": {"spe": -1}},
	"Halves special damage for 5 turns": {"screen": true},
	"Lowers Attack and Sp. Attack by 1": {"foe": {"atk": -1, "spa": -1}},
	"Raises evasion by 1": {"self": {"eva": 1}},
	"User attacks 2-3 turns, then is confused": {"lock": true},
	"Lowers Attack by 2": {"foe": {"atk": -2}},
	"Lowers Sp. Defense by 2": {"foe": {"spd": -2}},
}

var is_trainer: bool = false
## "", "sun", "rain", "sandstorm" or "snow". Set by the area; none uses it yet.
var weather: String = ""
var night: bool = false
var over: bool = false
## "win", "lose", "ran" or "caught" once the battle is over.
var result: String = ""
## True when the player has to pick a replacement before the next turn.
var need_switch: bool = false
## [party index, move name] pairs waiting for the player to make room.
var pending_moves: Array = []
## Party indices that gained a level in this battle.
var leveled: Dictionary = {}

var _sides: Array[Dictionary] = []
var _events: Array[Dictionary] = []
var _participants: Dictionary = {}
var _turn: int = 0
var _run_attempts: int = 0


# --- Public ------------------------------------------------------------------

func start(player_party: Array, foe_party: Array, trainer: bool = false) -> Array[Dictionary]:
	is_trainer = trainer
	var hour: int = Time.get_time_dict_from_system()["hour"]
	night = hour >= 20 or hour < 6
	_sides = [
		{"party": player_party, "active": 0, "stages": {}, "vol": {}, "screen": 0},
		{"party": foe_party, "active": 0, "stages": {}, "vol": {}, "screen": 0},
	]
	for i in player_party.size():
		if int(player_party[i]["hp"]) > 0:
			_sides[PLAYER]["active"] = i
			break
	_events = []
	_enter(FOE)
	var foe_name := Aevon.display_name(active(FOE))
	_msg("A wild %s appeared!" % foe_name if not trainer else "The foe sent out %s!" % foe_name)
	Party.register(int(active(FOE)["dex"]), false)
	_enter(PLAYER)
	_msg("Go, %s!" % Aevon.display_name(active(PLAYER)))
	_participants = {int(_sides[PLAYER]["active"]): true}
	# Entry abilities, fastest first.
	var order := [PLAYER, FOE] if _speed(PLAYER) >= _speed(FOE) else [FOE, PLAYER]
	for side: int in order:
		_entry_ability(side)
	return _events


func active(side: int) -> Dictionary:
	return _sides[side]["party"][_sides[side]["active"]]


func active_index() -> int:
	return int(_sides[PLAYER]["active"])


func is_confused() -> bool:
	return int(_sides[PLAYER]["vol"]["confusion"]) >= 0


func can_switch() -> bool:
	return int(_sides[PLAYER]["vol"]["trap"]) <= 0 or "Spirit" in Aevon.types(active(PLAYER))


func can_run() -> bool:
	return int(_sides[PLAYER]["vol"]["trap"]) <= 0


## A move the player is forced to use (resting or locked in), or "".
func forced_move() -> String:
	var vol: Dictionary = _sides[PLAYER]["vol"]
	if vol["recharge"]:
		return STRUGGLE # never carried out: resting is checked first
	return str(vol["locked"])


## action is {"kind": "move", "name"}, {"kind": "switch", "index"},
## {"kind": "item", "name", "index", "move"} or {"kind": "run"}.
func run_turn(action: Dictionary) -> Array[Dictionary]:
	_events = []
	if over:
		return _events
	_turn += 1
	for side in 2:
		_sides[side]["vol"]["acted"] = false
		_sides[side]["vol"]["protected"] = false

	var player_move := ""
	match str(action["kind"]):
		"run":
			if _try_run():
				return _events
		"switch":
			_switch_to(PLAYER, int(action["index"]))
		"item":
			_use_item(str(action["name"]), int(action.get("index", 0)), int(action.get("move", 0)))
			if over:
				return _events
		"move":
			player_move = str(action["name"])
	if player_move.is_empty():
		_sides[PLAYER]["vol"]["acted"] = true

	var foe_move := _choose_foe_move()
	var order: Array = [FOE]
	if not player_move.is_empty():
		var mine := _priority(PLAYER, player_move)
		var theirs := _priority(FOE, foe_move)
		var my_speed := _speed(PLAYER)
		var their_speed := _speed(FOE)
		var first := mine > theirs
		if mine == theirs:
			first = my_speed > their_speed or (my_speed == their_speed and randf() < 0.5)
		order = [PLAYER, FOE] if first else [FOE, PLAYER]

	for side in order:
		if over:
			break
		if int(active(side)["hp"]) > 0:
			_act(side, player_move if side == PLAYER else foe_move)
		_check_end()

	if not over:
		_end_turn()
		_check_end()
	if not over:
		_replace_fainted()
	return _events


## Sends in the replacement after a faint.
func send_out(index: int) -> Array[Dictionary]:
	_events = []
	need_switch = false
	_switch_to(PLAYER, index)
	return _events


# --- Entering and leaving ----------------------------------------------------

func _enter(side: int) -> void:
	_sides[side]["stages"] = {"atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0, "acc": 0, "eva": 0}
	_sides[side]["vol"] = {
		"confusion": -1, "flinch": false, "recharge": false, "protected": false, "protect_chain": 0,
		"trap": 0, "locked": "", "lock_turns": 0, "toxic": 0, "flame": false, "fresh": true,
		"acted": true, "gone": false,
	}
	var aevon := active(side)
	_events.append({"t": "switch", "side": side, "snapshot": {
		"dex": int(aevon["dex"]), "name": Aevon.display_name(aevon), "level": int(aevon["level"]),
		"hp": int(aevon["hp"]), "max": Aevon.max_hp(aevon), "status": str(aevon["status"]),
		"exp": Aevon.exp_ratio(aevon),
	}})


func _switch_to(side: int, index: int) -> void:
	var old := active(side)
	if int(old["hp"]) > 0:
		if old["ability"] == "Regrowth":
			old["hp"] = mini(Aevon.max_hp(old), int(old["hp"]) + Aevon.max_hp(old) / 3)
		_msg("%s, come back!" % Aevon.display_name(old))
	# Trapping ends when the one who set it leaves.
	_sides[1 - side]["vol"]["trap"] = 0
	_sides[side]["active"] = index
	_enter(side)
	if side == PLAYER:
		_participants[index] = true
		_msg("Go, %s!" % Aevon.display_name(active(side)))
	else:
		_participants = {active_index(): true}
		Party.register(int(active(side)["dex"]), false)
		_msg("The foe sent out %s!" % Aevon.display_name(active(side)))
	_entry_ability(side)


func _entry_ability(side: int) -> void:
	var other := 1 - side
	if int(active(side)["hp"]) <= 0 or int(active(other)["hp"]) <= 0:
		return
	match str(active(side)["ability"]):
		"Intimidating Presence":
			_msg("%s's Intimidating Presence!" % _name(side))
			_change_stage(other, "atk", -1, side)
		"Ancient Resonance":
			var stages: Dictionary = _sides[other]["stages"]
			for key in stages:
				stages[key] = mini(0, int(stages[key]))
			_msg("%s's Ancient Resonance removed the foe's boosts!" % _name(side))
		"Foresight":
			var best := ""
			var power := -1
			for move in active(other)["moves"]:
				var value := int(Database.move(str(move["name"]))["power"])
				if value > power:
					power = value
					best = str(move["name"])
			if not best.is_empty():
				_msg("%s foresaw %s!" % [_name(side), best])


# --- Choosing and ordering ---------------------------------------------------

func _choose_foe_move() -> String:
	var vol: Dictionary = _sides[FOE]["vol"]
	if not str(vol["locked"]).is_empty():
		return str(vol["locked"])
	var options: Array[String] = []
	for move in active(FOE)["moves"]:
		if int(move["pp"]) > 0:
			options.append(str(move["name"]))
	if options.is_empty():
		return STRUGGLE
	return options.pick_random()


func _move_data(move_name: String) -> Dictionary:
	if move_name == STRUGGLE:
		return {"type": "", "category": "Physical", "power": 50, "accuracy": 0, "priority": 0, "target": "Foe", "effect": "No extra effect", "chance": 0}
	return Database.move(move_name)


func _priority(side: int, move_name: String) -> int:
	var data := _move_data(move_name)
	var value := int(data["priority"])
	if data["category"] == "Status" and _has(side, "Gale Rider"):
		value += 1
	return value


static func _stage_multiplier(stage: int, base: float) -> float:
	return (base + stage) / base if stage >= 0 else base / (base - stage)


func _speed(side: int) -> int:
	var aevon := active(side)
	var value := floorf(Aevon.stat(aevon, Aevon.SPEED) * _stage_multiplier(int(_sides[side]["stages"]["spe"]), 2.0) + 0.0001)
	var status := str(aevon["status"])
	if _has(side, "Quick Feet"):
		if not status.is_empty():
			value *= 1.5
	elif status == "paralysis":
		value *= 0.5
	if (weather == "sun" and _has(side, "Sun Drinker")) or (weather == "rain" and _has(side, "Rain Runner")):
		value *= 2.0
	return floori(value + 0.0001)


# --- Using a move ------------------------------------------------------------

## The "Pre-move check": recharge, sleep, freeze, flinch, confusion, paralysis.
func _can_act(side: int) -> bool:
	var aevon := active(side)
	var vol: Dictionary = _sides[side]["vol"]
	var who := _name(side)
	if vol["recharge"]:
		vol["recharge"] = false
		_msg("%s must rest!" % who)
		return false
	if aevon["status"] == "sleep":
		if int(aevon["status_turns"]) > 0:
			aevon["status_turns"] = int(aevon["status_turns"]) - 1
			_msg("%s is fast asleep." % who)
			return false
		_set_status(side, "")
		_msg("%s woke up!" % who)
	if aevon["status"] == "freeze":
		if randf() >= 0.2:
			_msg("%s is frozen solid!" % who)
			return false
		_set_status(side, "")
		_msg("%s thawed out!" % who)
	if vol["flinch"]:
		vol["flinch"] = false
		_msg("%s flinched!" % who)
		return false
	if int(vol["confusion"]) == 0:
		vol["confusion"] = -1
		_msg("%s snapped out of confusion!" % who)
	elif int(vol["confusion"]) > 0:
		vol["confusion"] = int(vol["confusion"]) - 1
		_msg("%s is confused!" % who)
		if randf() < 0.33:
			_hit_itself(side)
			return false
	if aevon["status"] == "paralysis" and randf() < 0.25:
		_msg("%s is paralysed! It can't move!" % who)
		return false
	return true


func _act(side: int, move_name: String) -> void:
	var vol: Dictionary = _sides[side]["vol"]
	vol["acted"] = true
	if not _can_act(side):
		_break_lock(side)
		vol["protect_chain"] = 0
		return

	var user := active(side)
	var target_side := 1 - side
	var data := _move_data(move_name)
	var effect: Dictionary = EFFECTS.get(str(data["effect"]), {})

	# PP is spent once, not again on the turns a move stays locked in.
	if move_name != STRUGGLE and str(vol["locked"]) != move_name:
		for move in user["moves"]:
			if move["name"] == move_name:
				move["pp"] = maxi(0, int(move["pp"]) - 1)

	_msg("%s used %s!" % [_name(side), move_name])

	if effect.has("protect"):
		if randi() % int(pow(3, int(vol["protect_chain"]))) == 0:
			vol["protected"] = true
			vol["protect_chain"] = int(vol["protect_chain"]) + 1
			_msg("%s braced itself!" % _name(side))
		else:
			vol["protect_chain"] = 0
			_msg("But it failed!")
		return
	vol["protect_chain"] = 0

	var damaging: bool = data["category"] != "Status"
	var move_event := {"t": "move", "side": side, "type": str(data["type"]), "contact": data["category"] == "Physical", "self": data["target"] == "Self"}

	if data["target"] == "Self":
		_events.append(move_event)
		_apply_effect(side, target_side, effect, data, true)
		return

	var target := active(target_side)
	if int(target["hp"]) <= 0:
		_msg("But there was no target...")
		_break_lock(side)
		return
	if not _hits(side, target_side, int(data["accuracy"])):
		_msg("%s's attack missed!" % _name(side))
		_break_lock(side)
		return
	_events.append(move_event)
	var target_vol: Dictionary = _sides[target_side]["vol"]
	if damaging and target_vol["protected"]:
		_msg("%s blocked it!" % _name(target_side))
		_break_lock(side)
		return
	if _absorbed(target_side, str(data["type"])):
		_break_lock(side)
		return

	if not damaging:
		_apply_effect(side, target_side, effect, data, true)
		return

	var affinity := 1.0
	if move_name != STRUGGLE:
		affinity = Database.effectiveness(str(data["type"]), Aevon.types(target))
	if affinity == 0.0:
		_msg("It doesn't affect %s..." % _name(target_side))
		_break_lock(side)
		return

	var critical := _roll_critical(side, target_side, effect.has("crit"))
	var damage := _damage(side, target_side, move_name, data, affinity, critical)
	var before := int(target["hp"])
	if damage >= before and before == Aevon.max_hp(target) and target["ability"] == "Bedrock":
		damage = before - 1
		_msg("%s held on with Bedrock!" % _name(target_side))
	var dealt := mini(damage, before)
	target_vol["fresh"] = false
	_change_hp(target_side, -dealt)
	if critical:
		_msg("A critical hit!")
	if affinity > 1.0:
		_msg("It was super effective!")
	elif affinity < 1.0:
		_msg("It's not very effective...")
	if data["type"] == "Fire" and target["status"] == "freeze" and int(target["hp"]) > 0:
		_set_status(target_side, "")
		_msg("%s thawed out!" % _name(target_side))

	_apply_effect(side, target_side, effect, data, false)
	if data["category"] == "Physical":
		_contact(side, target_side)

	if move_name == STRUGGLE:
		_change_hp(side, -maxi(1, Aevon.max_hp(user) / 4))
		_msg("%s is hurt by the struggle!" % _name(side))
	elif effect.has("recoil"):
		var recoil := dealt / 3
		_change_hp(side, -maxi(1, recoil))
		_msg("%s is hit by recoil!" % _name(side))
	if effect.has("drain") and int(user["hp"]) > 0 and int(user["hp"]) < Aevon.max_hp(user):
		var drained := dealt / 2
		_change_hp(side, maxi(1, drained))
		_msg("%s drained energy!" % _name(side))
	if effect.has("recharge"):
		vol["recharge"] = true
	if effect.has("lock"):
		if int(vol["lock_turns"]) == 0:
			vol["lock_turns"] = randi_range(2, 3)
			vol["locked"] = move_name
		vol["lock_turns"] = int(vol["lock_turns"]) - 1
		if int(vol["lock_turns"]) == 0:
			vol["locked"] = ""
			_confuse(side)

	var knocked_out := int(target["hp"]) <= 0
	_check_faint(target_side)
	if knocked_out and int(user["hp"]) > 0 and user["ability"] == "Dragon Pride":
		_change_stage(side, "atk", 1, side)
		_change_stage(side, "spa", 1, side)
	_check_faint(side)


func _break_lock(side: int) -> void:
	_sides[side]["vol"]["locked"] = ""
	_sides[side]["vol"]["lock_turns"] = 0


func _hits(side: int, target_side: int, accuracy: int) -> bool:
	if accuracy <= 0:
		return true
	var stage := clampi(int(_sides[side]["stages"]["acc"]) - int(_sides[target_side]["stages"]["eva"]), -6, 6)
	var chance := accuracy * _stage_multiplier(stage, 3.0)
	if night and _has(side, "Night Eyes"):
		chance *= 1.2
	if (weather == "sandstorm" and _has(target_side, "Sand Stalker")) or (weather == "snow" and _has(target_side, "Snow Cloak")):
		chance /= 1.2
	return randf() * 100.0 < chance


## Abilities that cancel a whole Affinity.
func _absorbed(side: int, type: String) -> bool:
	var aevon := active(side)
	var ability := str(aevon["ability"])
	if type == "Earth" and ability == "Updraft":
		_msg("%s floats above it with Updraft!" % _name(side))
	elif type == "Water" and ability == "Water Drinker":
		_msg("%s drank it in!" % _name(side))
		_change_hp(side, Aevon.max_hp(aevon) / 4)
	elif type == "Fire" and ability == "Flame Eater":
		_sides[side]["vol"]["flame"] = true
		_msg("%s ate the flames!" % _name(side))
	elif type == "Thunder" and ability == "Lightning Rod Horns":
		_msg("%s's horns drew the charge!" % _name(side))
		_change_stage(side, "spa", 1, side)
	else:
		return false
	return true


func _roll_critical(side: int, target_side: int, high: bool) -> bool:
	if _has(target_side, "Hard Shell"):
		return false
	var stage := 0
	if high:
		stage += 1
	if _has(side, "Sharp Talons"):
		stage += 1
	return randf() < CRIT_CHANCE[mini(stage, CRIT_CHANCE.size() - 1)]


static func _scale(value: int, factor: float) -> int:
	return floori(value * factor + 0.0001)


func _damage(side: int, target_side: int, move_name: String, data: Dictionary, affinity: float, critical: bool) -> int:
	var user := active(side)
	var target := active(target_side)
	var physical: bool = data["category"] == "Physical"
	var type := str(data["type"])
	var status := str(user["status"])

	var attack_stage := int(_sides[side]["stages"]["atk" if physical else "spa"])
	var defense_stage := int(_sides[target_side]["stages"]["def" if physical else "spd"])
	if critical:
		attack_stage = maxi(0, attack_stage)
		defense_stage = mini(0, defense_stage)
	var attack := _scale(Aevon.stat(user, Aevon.ATTACK if physical else Aevon.SP_ATTACK), _stage_multiplier(attack_stage, 2.0))
	var defense := _scale(Aevon.stat(target, Aevon.DEFENSE if physical else Aevon.SP_DEFENSE), _stage_multiplier(defense_stage, 2.0))
	if physical and not status.is_empty() and _has(side, "Fighting Spirit"):
		attack = _scale(attack, 1.5)
	if weather == "sandstorm" and not physical and "Stone" in Aevon.types(target):
		defense = _scale(defense, 1.5)
	if weather == "snow" and physical and "Frost" in Aevon.types(target):
		defense = _scale(defense, 1.5)

	var damage: int = (2 * int(user["level"]) / 5 + 2) * int(data["power"]) * attack / maxi(1, defense) / 50 + 2

	if (weather == "sun" and type == "Fire") or (weather == "rain" and type == "Water"):
		damage = _scale(damage, 1.5)
	elif (weather == "sun" and type == "Water") or (weather == "rain" and type == "Fire"):
		damage = _scale(damage, 0.5)
	if critical:
		damage = _scale(damage, 1.5)
	damage = damage * randi_range(85, 100) / 100
	if type in Aevon.types(user):
		damage = _scale(damage, 1.5)
	damage = _scale(damage, affinity)
	if physical and status == "burn" and not _has(side, "Fighting Spirit"):
		damage = _scale(damage, 0.5)
	damage = _scale(damage, _other_multiplier(side, target_side, move_name, data, critical))
	return maxi(1, damage)


func _other_multiplier(side: int, target_side: int, move_name: String, data: Dictionary, critical: bool) -> float:
	var user := active(side)
	var type := str(data["type"])
	var ability := str(user["ability"])
	var value := 1.0
	var pinch := {"Tidal Heart": "Water", "Ember Heart": "Fire", "Grove Heart": "Grass", "Swarm Instinct": "Bug"}
	if pinch.get(ability, "-") == type and int(user["hp"]) * 3 <= Aevon.max_hp(user):
		value *= 1.5
	if ability == "Iron Fists" and move_name in ["Snap Punch", "Hammer Fist", "Spirit Fist", "Palm Burst"]:
		value *= 1.2
	if ability == "Strong Jaws" and not move_name in ["Snap Punch", "Twig Snap"]:
		if "Bite" in move_name or "Fang" in move_name or "Snap" in move_name:
			value *= 1.5
	if type == "Fire" and _sides[side]["vol"]["flame"]:
		value *= 1.5
	if ability == "Resonant Bond" and int(user["bond"]) >= 220:
		value *= 1.2
	if ability == "World's Pulse" and type in Aevon.types(user):
		value *= 1.3
	if _has(target_side, "Thick Fleece") and (type == "Fire" or type == "Frost"):
		value *= 0.5
	if _has(target_side, "Wraith Form") and _sides[target_side]["vol"]["fresh"]:
		value *= 0.5
	if data["category"] == "Special" and int(_sides[target_side]["screen"]) > 0 and not critical:
		value *= 0.5
	return value


func _hit_itself(side: int) -> void:
	var aevon := active(side)
	var stages: Dictionary = _sides[side]["stages"]
	var attack := _scale(Aevon.stat(aevon, Aevon.ATTACK), _stage_multiplier(int(stages["atk"]), 2.0))
	var defense := _scale(Aevon.stat(aevon, Aevon.DEFENSE), _stage_multiplier(int(stages["def"]), 2.0))
	var damage: int = (2 * int(aevon["level"]) / 5 + 2) * 40 * attack / maxi(1, defense) / 50 + 2
	damage = damage * randi_range(85, 100) / 100
	_msg("It hurt itself in its confusion!")
	_change_hp(side, -maxi(1, damage))
	_check_faint(side)


# --- Effects -----------------------------------------------------------------

## report_failure is true for status moves, which should say when nothing happened.
func _apply_effect(side: int, target_side: int, effect: Dictionary, data: Dictionary, report_failure: bool) -> void:
	if effect.is_empty():
		return
	if effect.has("chance") and randf() * 100.0 >= float(data["chance"]):
		return
	var user := active(side)
	var target_alive := int(active(target_side)["hp"]) > 0
	if effect.has("self") and int(user["hp"]) > 0:
		for key in effect["self"]:
			_change_stage(side, key, int(effect["self"][key]), side)
	if effect.has("heal"):
		if int(user["hp"]) < Aevon.max_hp(user):
			_change_hp(side, Aevon.max_hp(user) / 2)
			_msg("%s restored its health!" % _name(side))
		else:
			_msg("But it failed!")
	if effect.has("screen"):
		_sides[side]["screen"] = 5
		_msg("A ward now softens special attacks!")
	if not target_alive:
		return
	if effect.has("foe"):
		for key in effect["foe"]:
			_change_stage(target_side, key, int(effect["foe"][key]), side)
	if effect.has("status"):
		_inflict(target_side, str(effect["status"]), report_failure)
	if effect.has("confuse"):
		_confuse(target_side, report_failure)
	if effect.has("flinch") and not _sides[target_side]["vol"]["acted"] and not _has(target_side, "Stout Heart"):
		_sides[target_side]["vol"]["flinch"] = true
	if effect.has("trap") and int(_sides[target_side]["vol"]["trap"]) == 0:
		_sides[target_side]["vol"]["trap"] = randi_range(4, 5)
		_msg("%s was trapped!" % _name(target_side))


func _contact(side: int, target_side: int) -> void:
	var user := active(side)
	if int(user["hp"]) <= 0:
		return
	match str(active(target_side)["ability"]):
		"Static Coat":
			if randf() < 0.3:
				_inflict(side, "paralysis")
		"Searing Skin":
			if randf() < 0.3:
				_inflict(side, "burn")
		"Toxic Barbs":
			if randf() < 0.3:
				_inflict(side, "poison")
		"Rimed Hide":
			if randf() < 0.1:
				_inflict(side, "freeze")
		"Rough Scales":
			_change_hp(side, -maxi(1, Aevon.max_hp(user) / 8))
			_msg("%s was hurt by Rough Scales!" % _name(side))


func _inflict(side: int, status: String, report_failure: bool = false) -> void:
	var aevon := active(side)
	if int(aevon["hp"]) <= 0:
		return
	var types := Aevon.types(aevon)
	var ability := str(aevon["ability"])
	var immune := false
	match status:
		"burn":
			immune = "Fire" in types
		"poison", "toxic":
			immune = "Venom" in types or ability == "Venom Proof"
		"paralysis":
			immune = "Thunder" in types
		"freeze":
			immune = "Frost" in types
		"sleep":
			immune = ability == "Wakeful"
	if immune or not str(aevon["status"]).is_empty():
		if report_failure:
			_msg("But it failed!")
		return
	_set_status(side, status)
	aevon["status_turns"] = randi_range(1, 3) if status == "sleep" else 0
	var texts := {
		"burn": "was burned!", "poison": "was poisoned!", "toxic": "was badly poisoned!",
		"paralysis": "was paralysed!", "sleep": "fell asleep!", "freeze": "was frozen!",
	}
	_msg("%s %s" % [_name(side), texts[status]])


func _confuse(side: int, report_failure: bool = false) -> void:
	var vol: Dictionary = _sides[side]["vol"]
	if int(active(side)["hp"]) <= 0:
		return
	if _has(side, "Clear Mind") or int(vol["confusion"]) >= 0:
		if report_failure:
			_msg("But it failed!")
		return
	vol["confusion"] = randi_range(2, 5)
	_msg("%s became confused!" % _name(side))


func _change_stage(side: int, key: String, amount: int, source_side: int) -> void:
	if amount < 0 and source_side != side and key == "acc" and _has(side, "Keen Eye"):
		_msg("%s's Keen Eye keeps its accuracy!" % _name(side))
		return
	var stages: Dictionary = _sides[side]["stages"]
	var now := clampi(int(stages[key]) + amount, -6, 6)
	if now == int(stages[key]):
		_msg("%s's %s can't go any %s!" % [_name(side), STAGE_NAMES[key], "higher" if amount > 0 else "lower"])
		return
	stages[key] = now
	var much := " sharply" if absi(amount) > 1 else ""
	_msg("%s's %s%s %s!" % [_name(side), STAGE_NAMES[key], much, "rose" if amount > 0 else "fell"])


# --- End of turn -------------------------------------------------------------

func _end_turn() -> void:
	var order := [PLAYER, FOE] if _speed(PLAYER) >= _speed(FOE) else [FOE, PLAYER]
	for side: int in order:
		var aevon := active(side)
		var vol: Dictionary = _sides[side]["vol"]
		vol["flinch"] = false
		if int(aevon["hp"]) <= 0:
			continue
		var full := Aevon.max_hp(aevon)
		var types := Aevon.types(aevon)
		if weather == "sandstorm" and not ("Stone" in types or "Earth" in types):
			_change_hp(side, -maxi(1, full / 16))
			_msg("%s is buffeted by the sandstorm!" % _name(side))
		if int(aevon["hp"]) > 0 and aevon["ability"] == "Fresh Molt" and not str(aevon["status"]).is_empty() and randf() < 0.3:
			_set_status(side, "")
			_msg("%s shed its ailment!" % _name(side))
		if int(aevon["hp"]) > 0:
			match str(aevon["status"]):
				"burn":
					_change_hp(side, -maxi(1, full / 16))
					_msg("%s is hurt by its burn!" % _name(side))
				"poison":
					_change_hp(side, -maxi(1, full / 8))
					_msg("%s is hurt by poison!" % _name(side))
				"toxic":
					vol["toxic"] = int(vol["toxic"]) + 1
					_change_hp(side, -maxi(1, full * int(vol["toxic"]) / 16))
					_msg("%s is hurt by poison!" % _name(side))
		if int(aevon["hp"]) > 0 and int(vol["trap"]) > 0:
			_change_hp(side, -maxi(1, full / 8))
			_msg("%s is hurt by the trap!" % _name(side))
			vol["trap"] = int(vol["trap"]) - 1
		_check_faint(side)
	for side: int in order:
		_sides[side]["screen"] = maxi(0, int(_sides[side]["screen"]) - 1)
		if int(active(side)["hp"]) > 0 and _has(side, "Fleet Start"):
			_change_stage(side, "spe", 1, side)


# --- Fainting, growth and the end of the battle -------------------------------

func _check_faint(side: int) -> void:
	var aevon := active(side)
	var vol: Dictionary = _sides[side]["vol"]
	if int(aevon["hp"]) > 0 or vol["gone"]:
		return
	vol["gone"] = true
	aevon["status"] = ""
	_sides[1 - side]["vol"]["trap"] = 0
	_events.append({"t": "faint", "side": side})
	_msg("%s fainted!" % _name(side))
	if side == FOE:
		_award_experience(aevon)


func _award_experience(defeated: Dictionary) -> void:
	var party: Array = _sides[PLAYER]["party"]
	var gain: int = int(Aevon.species(defeated)["base_exp"]) * int(defeated["level"]) / 7
	if is_trainer:
		gain = gain * 3 / 2
	var training := Aevon.ev_yield(defeated)
	for index: int in _participants:
		var aevon: Dictionary = party[index]
		if int(aevon["hp"]) <= 0:
			continue
		Aevon.add_evs(aevon, training[0], training[1])
		if int(aevon["level"]) >= Aevon.MAX_LEVEL:
			continue
		aevon["exp"] = int(aevon["exp"]) + gain
		_msg("%s gained %d Growth!" % [Aevon.display_name(aevon), gain])
		var growth := str(Aevon.species(aevon)["growth"])
		while int(aevon["level"]) < Aevon.MAX_LEVEL and int(aevon["exp"]) >= Aevon.exp_for_level(growth, int(aevon["level"]) + 1):
			var found := Aevon.level_up(aevon)
			leveled[index] = true
			if index == active_index():
				_events.append({"t": "level", "level": int(aevon["level"]), "hp": int(aevon["hp"]), "max": Aevon.max_hp(aevon)})
			_msg("%s grew to level %d!" % [Aevon.display_name(aevon), int(aevon["level"])])
			for move_name in found:
				if aevon["moves"].size() < Aevon.MAX_MOVES:
					aevon["moves"].append(Aevon.new_move(move_name))
					_msg("%s learned %s!" % [Aevon.display_name(aevon), move_name])
				else:
					pending_moves.append([index, move_name])
		if index == active_index():
			_events.append({"t": "exp", "exp": Aevon.exp_ratio(aevon)})


func _healthy(side: int) -> int:
	var party: Array = _sides[side]["party"]
	for i in party.size():
		if int(party[i]["hp"]) > 0:
			return i
	return -1


func _check_end() -> void:
	if over:
		return
	if _healthy(PLAYER) < 0:
		_finish("lose")
	elif _healthy(FOE) < 0:
		_finish("win")


func _replace_fainted() -> void:
	if int(active(FOE)["hp"]) <= 0:
		_switch_to(FOE, _healthy(FOE))
	if int(active(PLAYER)["hp"]) <= 0:
		need_switch = true


func _finish(how: String) -> void:
	over = true
	result = how


# --- Running, items and Binding ----------------------------------------------

func _try_run() -> bool:
	if is_trainer:
		_msg("You can't run from a Tamer battle!")
		return false
	_run_attempts += 1
	var mine := _speed(PLAYER)
	var theirs := maxi(1, _speed(FOE))
	var chance: int = mine * 128 / theirs + 30 * _run_attempts
	if mine > theirs or randi() % 256 < chance:
		_msg("Got away safely!")
		_finish("ran")
		return true
	_msg("You couldn't get away!")
	return false


func _use_item(item_name: String, index: int, move_index: int) -> void:
	var use := str(Database.item(item_name).get("use", ""))
	if use == "core":
		_throw_core(item_name)
		return
	var aevon: Dictionary = _sides[PLAYER]["party"][index]
	var is_active := index == active_index()
	var confused := is_active and is_confused()
	var text := Items.apply(item_name, aevon, move_index, confused)
	if text.is_empty():
		_msg("It had no effect.")
		return
	_msg("You used %s. %s" % [item_name, text])
	if is_active:
		var cured := str(Database.item(item_name).get("value", ""))
		if use == "restore" or (use == "cure" and (cured == "confusion" or cured == "all")):
			_sides[PLAYER]["vol"]["confusion"] = -1
		_events.append({"t": "hp", "side": PLAYER, "hp": int(aevon["hp"])})
		_events.append({"t": "status", "side": PLAYER, "status": str(aevon["status"])})


## The multipliers from the "Binding" tab.
func _core_multiplier(core: String, target: Dictionary) -> float:
	var types := Aevon.types(target)
	var data := Aevon.species(target)
	match core:
		"Advanced Aevon Core":
			return 1.5
		"Superior Aevon Core":
			return 2.0
		"Habitat Core":
			return 3.0 if ("Bug" in types or "Water" in types) else 1.0
		"Nocturnal Core":
			return 3.0 if night else 1.0
		"Quick Core":
			return 5.0 if _turn == 1 else 1.0
		"Endurance Core":
			return minf(1.0 + 0.3 * (_turn - 1), 4.0)
		"Familiar Core":
			return 3.5 if Party.is_caught(int(target["dex"])) else 1.0
		"Reinforced Core":
			var weight := float(data["weight"])
			return 2.0 if weight > 200.0 else (1.5 if weight > 100.0 else 1.0)
		"Initiate Core":
			return maxf((41 - int(target["level"])) / 10.0, 1.0)
	return 1.0


func _throw_core(core: String) -> void:
	if is_trainer:
		_msg("You can't bind another Tamer's Aevon!")
		return
	var target := active(FOE)
	Party.add_item(core, -1)
	_msg("You threw a %s!" % core)

	var full := Aevon.max_hp(target)
	var status_bonus := 1.0
	match str(target["status"]):
		"sleep", "freeze":
			status_bonus = 2.5
		"paralysis", "poison", "toxic", "burn":
			status_bonus = 1.5
	var value := floorf(float((3 * full - 2 * int(target["hp"])) * int(Aevon.species(target)["catch_rate"])) * _core_multiplier(core, target) / (3.0 * full) * status_bonus)
	var success := core == "Master Core" or value >= 255.0
	var shakes := 4 if success else 0
	if not success and value > 0.0:
		var limit := floori(65536.0 / pow(255.0 / value, 0.1875))
		while shakes < 4 and randi() % 65536 < limit:
			shakes += 1
		success = shakes == 4
	_events.append({"t": "catch", "shakes": mini(shakes, 3), "success": success})

	if not success:
		_msg("%s broke free!" % _name(FOE))
		return
	if core == "Restoration Core":
		Aevon.heal(target)
	var name_caught := Aevon.display_name(target)
	_msg("%s was bound!" % name_caught)
	if not Party.add_aevon(target):
		_msg("Your party is full. %s was sent to the box." % name_caught)
	_finish("caught")


# --- Small helpers -----------------------------------------------------------

func _has(side: int, ability: String) -> bool:
	return str(active(side)["ability"]) == ability


func _name(side: int) -> String:
	var text := Aevon.display_name(active(side))
	if side == PLAYER:
		return text
	return ("The foe's " if is_trainer else "The wild ") + text


func _msg(text: String) -> void:
	_events.append({"t": "msg", "text": text})


func _change_hp(side: int, amount: int) -> void:
	var aevon := active(side)
	aevon["hp"] = clampi(int(aevon["hp"]) + amount, 0, Aevon.max_hp(aevon))
	_events.append({"t": "hp", "side": side, "hp": int(aevon["hp"])})


func _set_status(side: int, status: String) -> void:
	active(side)["status"] = status
	_events.append({"t": "status", "side": side, "status": status})
