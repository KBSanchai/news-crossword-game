class_name SoundButton
extends Button
## Turns all sounds on or off. Used on Home and while playing.

const ON: Texture2D = preload("res://art/sound_on.png")
const OFF: Texture2D = preload("res://art/sound_off.png")


func _ready() -> void:
	pressed.connect(_toggle)
	# The other screen's button may have changed the setting meanwhile.
	visibility_changed.connect(_show_state)
	_show_state()


func _toggle() -> void:
	Sounds.set_muted(not Sounds.muted)
	# Turning sound on answers with a sound, so the player hears that it works.
	Sounds.play("button")
	_show_state()


func _show_state() -> void:
	icon = OFF if Sounds.muted else ON
	tooltip_text = "Turn sound on" if Sounds.muted else "Turn sound off"
