extends "res://world/systems/map_controller.gd"
## A route where stepping through tall grass can start a wild encounter.

const BattleScreen := preload("res://scripts/battle/battle_screen.gd")

## Chance of an encounter for each step taken in tall grass.
@export_range(0.0, 1.0, 0.01) var encounter_chance: float = 0.12
## Steps after a battle during which nothing can appear.
@export var calm_steps: int = 3
@export var wild_aevons: Array[String] = ["nereli", "embercub", "sprigkit"]

var _calm_left: int = 0
var _battle: CanvasLayer

@onready var _ground: TileMapLayer = $Ground


func _ready() -> void:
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


func _start_battle() -> void:
	_calm_left = calm_steps
	_battle = BattleScreen.new()
	_battle.wild_id = wild_aevons.pick_random()
	_battle.partner_id = str(GameState.get_story_flag("starter_aevon", "")).to_lower()
	add_child(_battle)
