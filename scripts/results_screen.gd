class_name ResultsScreen
extends PanelContainer
## My score beside the AI players', then every answer with its news story.

signal closed
signal story_chosen(url: String)

const PERSONAS: Dictionary = {
	"sports_fan": "Sports fan",
	"entertainment_fan": "Entertainment fan",
	"current_affairs_fan": "Current affairs fan",
}


var _is_complete: bool = false


func _ready() -> void:
	%BackButton.pressed.connect(closed.emit)
	%Sign.tapped.connect(func() -> void:
		if _is_complete:
			%Confetti.throw())
	# The pieces lie on the top of the page, so they leave as that scrolls away.
	%Scroll.get_v_scroll_bar().value_changed.connect(func(value: float) -> void:
		%Confetti.modulate.a = clampf(1.0 - value / 120.0, 0.0, 1.0))


func show_results(puzzle: Dictionary, game: PuzzleGame) -> void:
	_is_complete = game.solved_count() == game.words.size()
	%Confetti.clear()
	%Title.text = "Puzzle complete!" if _is_complete else "Good try!"
	%Summary.text = "%s\nTime %s, %s" % [Wording.date(puzzle.news_date), Wording.time(game.seconds), Wording.hints(game.hints)]
	%TestNote.visible = Wording.is_test(puzzle)
	for box: Node in [%Scores, %Words]:
		for child: Node in box.get_children():
			child.queue_free()
	_add_score("You", str(game.score()), "of 8 without a hint", "MyScore")
	for persona: String in PERSONAS:
		_add_persona(PERSONAS[persona], persona, puzzle.plays)
	for i: int in game.words.size():
		_add_word(game, i)
	%Scroll.scroll_vertical = 0


## Only for a puzzle that was finished just now, not each time results are opened.
func celebrate() -> void:
	%Confetti.throw()
	Sounds.play("finish")


## The number comes straight from the file. With no entry we say so, never guess.
func _add_persona(title: String, persona: String, plays: Array) -> void:
	for play: Dictionary in plays:
		if play.persona == persona:
			_add_score(title, str(int(play.words_solved)), "of 8 words", "Score")
			return
	_add_score(title, "-", "no data", "Score")


func _add_score(title: String, value: String, note: String, style: String) -> void:
	var card: PanelContainer = _make_card(style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = VBoxContainer.new()
	card.add_child(column)
	for part: Array in [[title, 30, 90.0], [value, 84, 0.0], [note, 30, 84.0]]:
		var label: Label = _make_label(part[0], part[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# Same height on every card, so the numbers line up.
		label.custom_minimum_size.y = part[2]
		column.add_child(label)
	%Scores.add_child(card)


func _add_word(game: PuzzleGame, index: int) -> void:
	var word: Dictionary = game.words[index]
	var solved: bool = game.is_word_solved(index)
	var card: PanelContainer = _make_card("Card")
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	row.add_child(WordTile.create(word.topic, solved, 84.0, true))
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	column.add_child(_make_label(word.answer, 44))
	var how: String = "Not solved"
	if solved:
		how = "Solved with a hint" if game.has_hint(index) else "Solved"
	column.add_child(_make_label(how, 30))
	column.add_child(_make_label(word.source.title, 32))
	var link: Button = Button.new()
	link.text = "Read story"
	link.custom_minimum_size = Vector2(240, 144)
	link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	link.focus_mode = Control.FOCUS_NONE
	link.mouse_filter = Control.MOUSE_FILTER_PASS
	link.add_theme_font_size_override("font_size", 36)
	link.pressed.connect(func() -> void: story_chosen.emit(word.source.url))
	row.add_child(link)
	%Words.add_child(card)


func _make_card(style: String) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = style
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	return card


func _make_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label
