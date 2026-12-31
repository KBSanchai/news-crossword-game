class_name HangingSign
extends PanelContainer
## A wooden sign. It swings when tapped.

signal tapped


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		TouchEffects.swing(self, 4.0)
		Sounds.play("tap")
		tapped.emit()
