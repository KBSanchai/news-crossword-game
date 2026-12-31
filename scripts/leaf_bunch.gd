class_name LeafBunch
extends TextureRect
## Leaves on a corner of the board. Purely for fun: a tap rustles them.

signal rustled


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		TouchEffects.rustle(self)
		TouchEffects.petals(get_parent(), get_global_transform() * (size / 2.0))
		Sounds.play("rustle")
		rustled.emit()
