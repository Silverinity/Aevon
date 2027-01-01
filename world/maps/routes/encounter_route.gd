extends "res://world/systems/map_controller.gd"
## A route where stepping through tall grass can start a wild encounter.

const BattleScreen := preload("res://scripts/battle/battle_screen.gd")
const Database := preload("res://scripts/data/database.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")

const CARE_CENTRE := "res://world/maps/interiors/healing_center.tscn"

## Chance of an encounter for each step taken in tall grass.
@export_range(0.0, 1.0, 0.01) var encounter_chance: float = 0.12
## Steps after a battle during which nothing can appear.
@export var calm_steps: int = 3
## Row name on the Aevodex "Encounters" tab.
@export var location: String = "Route 1"

var _calm_left: int = 0
var _battle: CanvasLayer

@onready var _ground: TileMapLayer = $Ground


## Asked by the player controller before hopping down.
func is_ledge(at: Vector2) -> bool:
	var data := _ground.get_cell_tile_data(_ground.local_to_map(_ground.to_local(at)))
	return data != null and bool(data.get_custom_data("ledge"))


func _ready() -> void:
	add_to_group("ledge_map")
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.connect("movement_changed", _on_player_movement_changed)


func _on_player_movement_changed(is_moving: bool) -> void:
	# Only look once a step has finished.
	if is_moving or is_instance_valid(_battle):
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var cell := _ground.local_to_map(_ground.to_local(player.global_position))
	var data := _ground.get_cell_tile_data(cell)
	if data == null or not data.get_custom_data("encounter"):
		return
	if _calm_left > 0:
		_calm_left -= 1
		return
	if randf() < encounter_chance:
		_start_battle()


## Picks from the walking encounters of this location, weighted by their rate.
func _roll_wild() -> Dictionary:
	var hour: int = Time.get_time_dict_from_system()["hour"]
	var period := "Night" if hour >= 20 or hour < 6 else "Day"
	var rows: Array = []
	var total := 0.0
	for row in Database.encounters(location):
		if row["method"] == "Walking" and (row["time"] == "Any" or row["time"] == period):
			rows.append(row)
			total += float(row["rate"])
	var roll := randf() * total
	for row in rows:
		roll -= float(row["rate"])
		if roll <= 0.0:
			return Aevon.create(int(row["dex"]), randi_range(int(row["min"]), int(row["max"])))
	return {}


func _start_battle() -> void:
	var wild := _roll_wild()
	if wild.is_empty():
		return
	_calm_left = calm_steps
	_battle = BattleScreen.new()
	_battle.wild = wild
	_battle.finished.connect(_on_battle_finished)
	add_child(_battle)


func _on_battle_finished(result: String) -> void:
	if result == "lose":
		Party.heal_all()
		SceneManager.transition_to_map(load(CARE_CENTRE) as PackedScene, &"default")
	# Deferred, so a lost battle is saved after the move to the care centre starts.
	SaveManager.save_game.call_deferred()
