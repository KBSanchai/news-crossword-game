class_name PlayScreen
extends MarginContainer
## Connects taps and keys to the game, shows its state, and saves it.

signal closed
signal finished

const ARROWS: Dictionary = {
	KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN,
}
# Letters are saved at once; this only limits how much playing time can be lost.
const SAVE_EVERY: float = 15.0

var game: PuzzleGame

var _puzzle: Dictionary
var _shown_word: int = -1
var _since_save: float = 0.0


func _ready() -> void:
	%Grid.cell_tapped.connect(_tap)
	%Keyboard.letter_pressed.connect(_type)
	%Keyboard.backspace_pressed.connect(_delete)
	%PreviousButton.pressed.connect(func() -> void: game.previous_word())
	%NextButton.pressed.connect(func() -> void: game.next_word())
	%HintButton.pressed.connect(_hint)
	%HomeButton.pressed.connect(func() -> void: closed.emit())
	%CluesButton.pressed.connect(func() -> void: %ClueList.open(game))
	%ClueList.clue_chosen.connect(func(index: int) -> void: game.select_word(index))
	%ClueList.finish_chosen.connect(func() -> void: game.finish_early())


func start(puzzle: Dictionary) -> void:
	_puzzle = puzzle
	game = PuzzleGame.new(puzzle, SaveStore.read(puzzle))
	_shown_word = game.word_index
	game.changed.connect(_refresh)
	game.progressed.connect(save)
	game.word_solved.connect(_on_word_solved)
	game.word_wrong.connect(_on_word_wrong)
	game.finished.connect(finished.emit)
	%DateLabel.text = Wording.date(puzzle.news_date)
	%TestBadge.visible = Wording.is_test(puzzle)
	%ClueList.hide()
	%Grid.show_puzzle(puzzle)
	%ClueList.show_clues(game.words)
	_refresh()


func save() -> void:
	_since_save = 0.0
	if game != null:
		SaveStore.write(_puzzle, game.to_progress())


func _process(delta: float) -> void:
	if game == null or game.is_finished or not is_visible_in_tree():
		return
	# A sleeping phone or hidden browser tab reports one huge step when it wakes.
	game.seconds += minf(delta, 0.25)
	_since_save += delta
	if _since_save > SAVE_EVERY:
		save()


## The last chance to save before a phone closes the app or the window shuts.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if game != null and not game.is_finished and is_visible_in_tree():
			save()


## A real keyboard on a computer.
func _unhandled_key_input(event: InputEvent) -> void:
	if game == null or not event.pressed or not is_visible_in_tree():
		return
	# Leave shortcuts such as Ctrl+R to the browser or the computer.
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	if _use_key(event):
		get_viewport().set_input_as_handled()


func _use_key(event: InputEventKey) -> bool:
	# Escape means "go back" on every screen, so Main handles it.
	if event.keycode == KEY_ESCAPE:
		return false
	if %ClueList.visible:
		return true
	if event.keycode in ARROWS:
		game.move(ARROWS[event.keycode])
	elif event.keycode == KEY_BACKSPACE:
		_delete()
	elif event.keycode == KEY_TAB and event.shift_pressed:
		game.previous_word()
	elif event.keycode == KEY_TAB:
		game.next_word()
	elif event.keycode == KEY_SPACE:
		game.tap(game.cell)
	else:
		# The typed character, not the key's position, so every keyboard layout works.
		var letter: String = char(event.unicode).to_upper()
		if letter.length() != 1 or letter < "A" or letter > "Z":
			return false
		# A held-down key should not fill the whole word.
		if not event.echo:
			_type(letter)
	return true


## Returns true if there was something to close here first.
func go_back() -> bool:
	if %ClueList.visible:
		%ClueList.hide()
		return true
	return false


func _tap(place: Vector2i) -> void:
	if not game.words_at(place).is_empty():
		Sounds.play("tap")
	game.tap(place)


func _type(letter: String) -> void:
	Sounds.play("letter")
	game.type_letter(letter)


func _delete() -> void:
	Sounds.play("delete")
	game.backspace()


func _hint() -> void:
	Sounds.play("hint")
	game.use_hint()


func _on_word_solved(index: int) -> void:
	%Grid.wave(PuzzleRules.cells_of(game.words[index]))
	# The last word gets the longer finishing tune instead.
	if game.solved_count() < game.words.size():
		Sounds.play("solved")


func _on_word_wrong(index: int) -> void:
	%Grid.shake(PuzzleRules.cells_of(game.words[index]))
	Sounds.play("wrong")


func _refresh() -> void:
	%Grid.refresh(game)
	var word: Dictionary = game.current_word()
	%ClueLabel.text = "%d %s (%d)%s\n%s" % [word.id.to_int(), word.direction.capitalize(),
			word.answer.length(), ", solved" if game.is_word_solved(game.word_index) else "", word.clue]
	# A nudge draws the eye to the new clue, but not on every letter typed.
	if game.word_index != _shown_word:
		_shown_word = game.word_index
		TouchEffects.swing(%ClueBar, 1.2)
