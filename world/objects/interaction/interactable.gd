extends StaticBody2D
## A solid one-tile object the player can face and interact with.

var action: Callable


func _init() -> void:
	add_to_group("interactable")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 28)
	shape.shape = rect
	add_child(shape)


func interact() -> void:
	if action.is_valid():
		action.call()
