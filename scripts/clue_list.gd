class_name ClueList
extends PanelContainer
## The full list of clues. It opens over the grid, because a phone screen has no
## room for the grid, keyboard and all eight clues together.

signal clue_chosen(index: int)
signal finish_chosen

const TICK: Texture2D = preload("res://art/tick.png")
const FINISH_TEXT: String = "Finish early"
const CONFIRM_TEXT: String = "Finish and show all answers?"

var rows: Array[Button] = []


func _ready() -> void:
	%CloseButton.pressed.connect(hide)
	%FinishButton.pressed.connect(_finish)


func show_clues(words: Array[Dictionary]) -> void:
	for child: Node in %Rows.get_children():
		child.queue_free()
	rows.clear()
	var heading: String = ""
	for i: int in words.size():
		if words[i].direction != heading:
			heading = words[i].direction
			var label: Label = Label.new()
			label.text = heading.capitalize()
			label.add_theme_font_size_override("font_size", 48)
			%Rows.add_child(label)
		_add_row(i, words[i])


func open(game: PuzzleGame) -> void:
	for i: int in rows.size():
		rows[i].set_pressed_no_signal(i == game.word_index)
		rows[i].icon = TICK if game.is_word_solved(i) else null
	%FinishButton.text = FINISH_TEXT
	show()


func _add_row(index: int, word: Dictionary) -> void:
	var row: Button = Button.new()
	row.text = "%d.  %s (%d)" % [word.id.to_int(), word.clue, word.answer.length()]
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.custom_minimum_size.y = 144.0
	row.focus_mode = Control.FOCUS_NONE
	row.toggle_mode = true
	row.theme_type_variation = "ClueRow"
	# Lets a finger drag that begins on a clue scroll the list.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.pressed.connect(_choose.bind(index))
	%Rows.add_child(row)
	rows.append(row)


func _choose(index: int) -> void:
	hide()
	clue_chosen.emit(index)


## Finishing shows every answer and cannot be undone, so it takes two presses.
func _finish() -> void:
	if %FinishButton.text == FINISH_TEXT:
		%FinishButton.text = CONFIRM_TEXT
		return
	hide()
	finish_chosen.emit()
