class_name LetterKeyboard
extends VBoxContainer
## The on-screen keyboard. Made from normal buttons, so the phone's own keyboard
## never opens and covers the grid.

signal letter_pressed(letter: String)
signal backspace_pressed

const ROWS: Array[String] = ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
const BACKSPACE: String = "Delete"
# 48dp on a 360dp-wide phone is 144 of our units; this leaves a little extra.
const KEY_HEIGHT: float = 150.0

var keys: Dictionary = {}


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	for letters: String in ROWS:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		add_child(row)
		# Shorter rows are padded at the sides, so every letter key has the same width.
		var spare: float = (ROWS[0].length() - letters.length()) / 2.0
		var last: bool = letters == ROWS[-1]
		_add_space(row, spare)
		for letter: String in letters:
			_add_key(row, letter, 1.0)
		if last:
			_add_key(row, BACKSPACE, spare)
		else:
			_add_space(row, spare)


func _add_key(row: HBoxContainer, text: String, width: float) -> void:
	var key: Button = Button.new()
	key.text = text
	key.theme_type_variation = "DeleteButton" if text == BACKSPACE else "KeyButton"
	key.custom_minimum_size.y = KEY_HEIGHT
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key.size_flags_stretch_ratio = width
	# Focus would let the space bar or arrows press a key by accident.
	key.focus_mode = Control.FOCUS_NONE
	# Reacting to the touch, not the release, makes typing feel instant.
	key.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	key.clip_text = true
	key.pressed.connect(_press.bind(text))
	row.add_child(key)
	keys[text] = key


func _add_space(row: HBoxContainer, width: float) -> void:
	if width <= 0.0:
		return
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.size_flags_stretch_ratio = width
	row.add_child(space)


func _press(text: String) -> void:
	if text == BACKSPACE:
		backspace_pressed.emit()
	else:
		letter_pressed.emit(text)
