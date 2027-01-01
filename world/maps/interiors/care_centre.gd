extends "res://world/maps/interiors/placeholder_room.gd"
## The care centre: talk to the nurse to restore the whole party.

const Interactable := preload("res://world/objects/interaction/interactable.gd")
const DialogueBox := preload("res://scripts/ui/dialogue_box.gd")
const Party := preload("res://scripts/data/party.gd")
const NURSE := preload("res://assets/sprites/npcs/professor_placeholder.png")


func _ready() -> void:
	super()
	var nurse := Interactable.new()
	nurse.action = _talk
	nurse.position = Vector2(4 * TILE, 2 * TILE) + Vector2(TILE, TILE) / 2.0
	add_child(nurse)
	var sprite := Sprite2D.new()
	sprite.texture = NURSE
	sprite.position = Vector2(0, -16)
	# Tinted so she does not look like the professor until she has her own art.
	sprite.modulate = Color(1.0, 0.72, 0.8)
	nurse.add_child(sprite)


func _talk() -> void:
	var box := DialogueBox.new()
	add_child(box)
	if Party.members().is_empty():
		await box.say(["Nurse Anna: Come back once you have an Aevon of your own."])
	else:
		await box.say(["Nurse Anna: Rest them here a moment."])
		Party.heal_all()
		SaveManager.save_game()
		await box.say(["Nurse Anna: All better. Look at those bright eyes."])
	box.close()
