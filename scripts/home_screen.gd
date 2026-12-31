class_name HomeScreen
extends PanelContainer
## The list of puzzles, newest first, with the player's progress on each.

signal puzzle_chosen(puzzle: Dictionary)


func show_puzzles(puzzles: Array[Dictionary], errors: Array[String]) -> void:
	for child: Node in %Cards.get_children():
		child.queue_free()
	for puzzle: Dictionary in puzzles:
		%Cards.add_child(_make_card(puzzle))
	var lines: Array[String] = errors.duplicate()
	if puzzles.is_empty():
		lines.append("No puzzles to play yet.")
	%Message.text = "\n".join(lines)
	%Message.visible = not lines.is_empty()


func _make_card(puzzle: Dictionary) -> Button:
	var game: PuzzleGame = PuzzleGame.new(puzzle, SaveStore.read(puzzle))
	var card: Button = Button.new()
	card.theme_type_variation = "ClueRow"
	card.custom_minimum_size.y = 290.0
	card.focus_mode = Control.FOCUS_NONE
	# Lets a finger drag that begins on a card scroll the list.
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.pressed.connect(func() -> void: puzzle_chosen.emit(puzzle))
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	card.add_child(column)
	_add_line(column, Wording.date(puzzle.news_date), 50)
	_add_line(column, _progress_text(game) + (" (test puzzle)" if Wording.is_test(puzzle) else ""), 36)
	var tiles: HBoxContainer = HBoxContainer.new()
	tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(tiles)
	for i: int in game.words.size():
		var solved: bool = game.is_word_solved(i)
		# An unsolved word stays a plain hole, so its topic is not given away.
		tiles.add_child(WordTile.create(game.words[i].topic, solved, 76.0, solved))
	return card


func _add_line(parent: Node, text: String, font_size: int) -> void:
	var line: Label = Label.new()
	line.text = text
	line.add_theme_font_size_override("font_size", font_size)
	parent.add_child(line)


func _progress_text(game: PuzzleGame) -> String:
	if game.is_finished:
		return "Finished, %d of 8 without a hint" % game.score()
	if game.letters.is_empty():
		return "Not started"
	return "%d of 8 words solved" % game.solved_count()
