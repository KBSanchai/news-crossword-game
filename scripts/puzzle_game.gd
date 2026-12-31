class_name PuzzleGame
extends RefCounted
## One puzzle being played: letters, hints, time and where the player is.
## It has no screen code; it only sends signals, and the screen reacts.

## Something visible changed.
signal changed
## Something worth saving changed.
signal progressed
signal word_solved(index: int)
signal word_wrong(index: int)
signal finished

## In clue-list order: all across clues, then all down clues.
var words: Array[Dictionary] = []
var letters: Dictionary = {}
## Squares whose letter came from a hint.
var hinted: Dictionary = {}
var hints: int = 0
var seconds: float = 0.0
var is_finished: bool = false
var cell: Vector2i
var word_index: int = 0

var _word_cells: Array[Array] = []
var _answers: Dictionary = {}
var _solved: Dictionary = {}


func _init(puzzle: Dictionary, progress: Dictionary = {}) -> void:
	words.assign(puzzle.words)
	words.sort_custom(_comes_first)
	for word: Dictionary in words:
		var cells: Array[Vector2i] = PuzzleRules.cells_of(word)
		_word_cells.append(cells)
		for i: int in cells.size():
			_answers[cells[i]] = word.answer[i]
	_restore(progress)
	select_word(_next_unsolved(-1))


func current_word() -> Dictionary:
	return words[word_index]


func current_cells() -> Array:
	return _word_cells[word_index]


func is_word_solved(index: int) -> bool:
	return _solved.has(index)


func solved_count() -> int:
	return _solved.size()


func score() -> int:
	return PuzzleRules.score(words, letters, hinted)


func has_hint(index: int) -> bool:
	return _word_cells[index].any(func(place: Vector2i) -> bool: return hinted.has(place))


## The topic to paint a square with, or "" while no solved word covers it.
func topic_at(place: Vector2i) -> String:
	for index: int in words_at(place):
		if is_word_solved(index):
			return words[index].topic
	return ""


## Ticks sit on a word's first square. Two words often share their last square,
## and then one tick could not say which of them is solved.
func has_tick(place: Vector2i) -> bool:
	for index: int in _solved:
		if _word_cells[index][0] == place:
			return true
	return false


## Solved words and hinted letters are known to be right, so they cannot be changed.
func is_locked(place: Vector2i) -> bool:
	return hinted.has(place) or topic_at(place) != ""


## Tapping the selected square again switches between its across and down words.
func tap(place: Vector2i) -> void:
	var options: Array[int] = words_at(place)
	if options.is_empty():
		return
	if place == cell and options.size() > 1:
		word_index = options[1] if word_index == options[0] else options[0]
	elif not word_index in options:
		# Keep the same direction if possible, because that is what the player was reading.
		var wanted: String = current_word().direction
		word_index = options[0]
		for option: int in options:
			if words[option].direction == wanted:
				word_index = option
	cell = place
	changed.emit()


## Starts at the first empty square, so the player can type straight away.
func select_word(index: int) -> void:
	word_index = posmod(index, words.size())
	cell = current_cells()[0]
	for wanted: Callable in [_is_empty, _is_open]:
		var options: Array = current_cells().filter(wanted)
		if not options.is_empty():
			cell = options[0]
			break
	changed.emit()


func next_word() -> void:
	select_word(word_index + 1)


func previous_word() -> void:
	select_word(word_index - 1)


## A locked square already holds the right letter, so typing there only moves on.
func type_letter(letter: String) -> void:
	if is_finished:
		return
	if is_locked(cell):
		cell = _next_cell()
		changed.emit()
		return
	letters[cell] = letter
	_after_new_letter()


## After typing, the current square is usually an empty one, so we step back and
## clear the last letter. A filled square is cleared in place, so that the
## replacement letter goes into the same square.
func backspace() -> void:
	if is_finished:
		return
	if not letters.has(cell) or is_locked(cell):
		var here: int = current_cells().find(cell)
		for i: int in range(here - 1, -1, -1):
			if _is_open(current_cells()[i]):
				cell = current_cells()[i]
				break
	if not is_locked(cell):
		letters.erase(cell)
	changed.emit()
	progressed.emit()


## Gives the current square's letter, or the first one still missing or wrong.
func use_hint() -> void:
	if is_finished:
		return
	if is_word_solved(word_index):
		select_word(_next_unsolved(word_index))
	if not _needs_help(cell):
		cell = current_cells().filter(_needs_help)[0]
	letters[cell] = _answers[cell]
	hinted[cell] = true
	hints += 1
	_after_new_letter()


## The player chose to stop and see the answers.
func finish_early() -> void:
	if not is_finished:
		_finish()


## Arrow keys jump over gaps and turn the selection to match the arrow.
func move(step: Vector2i) -> void:
	var place: Vector2i = cell + step
	while Rect2i(0, 0, PuzzleRules.SIZE, PuzzleRules.SIZE).has_point(place):
		var options: Array[int] = words_at(place)
		if not options.is_empty():
			var wanted: String = "across" if step.x != 0 else "down"
			word_index = options[0]
			for option: int in options:
				if words[option].direction == wanted:
					word_index = option
			cell = place
			changed.emit()
			return
		place += step


## Only what cannot be worked out again. Solved words are found from the letters.
func to_progress() -> Dictionary:
	var saved_letters: Dictionary = {}
	for place: Vector2i in letters:
		saved_letters["%d,%d" % [place.x, place.y]] = letters[place]
	return {
		"letters": saved_letters,
		"hinted": hinted.keys().map(func(place: Vector2i) -> String: return "%d,%d" % [place.x, place.y]),
		"hints": hints,
		"seconds": seconds,
		"finished": is_finished,
	}


## A save file can be damaged or edited, so anything that does not fit is skipped.
func _restore(progress: Dictionary) -> void:
	var saved_letters: Variant = progress.get("letters")
	var saved_hints: Variant = progress.get("hinted")
	for place: Vector2i in _answers:
		var key: String = "%d,%d" % [place.x, place.y]
		if saved_letters is Dictionary:
			var letter: Variant = saved_letters.get(key)
			if letter is String and letter.length() == 1 and letter >= "A" and letter <= "Z":
				letters[place] = letter
		if saved_hints is Array and key in saved_hints:
			hinted[place] = true
			letters[place] = _answers[place]
	hints = maxi(_number(progress.get("hints")) as int, hinted.size())
	seconds = maxf(_number(progress.get("seconds")), 0.0)
	for i: int in words.size():
		if PuzzleRules.is_solved(words[i], letters):
			_solved[i] = true
	var early: Variant = progress.get("finished")
	is_finished = _solved.size() == words.size() or (early is bool and early)


func _number(value: Variant) -> float:
	return float(value) if (value is float or value is int) and is_finite(value) else 0.0


## One letter can complete two words at once, so every word through it is checked.
func _after_new_letter() -> void:
	var solved_now: Array[int] = []
	var wrong_now: Array[int] = []
	for index: int in words_at(cell):
		if is_word_solved(index) or not PuzzleRules.is_full(words[index], letters):
			continue
		if PuzzleRules.is_solved(words[index], letters):
			_solved[index] = true
			solved_now.append(index)
		else:
			wrong_now.append(index)
	var complete: bool = _solved.size() == words.size()
	if is_word_solved(word_index) and not complete:
		select_word(_next_unsolved(word_index))
	else:
		cell = _next_cell()
		changed.emit()
	for index: int in solved_now:
		word_solved.emit(index)
	for index: int in wrong_now:
		word_wrong.emit(index)
	if complete:
		_finish()
	else:
		progressed.emit()


func _finish() -> void:
	is_finished = true
	progressed.emit()
	finished.emit()


## Looks ahead first, then back at squares that were skipped. In a full word it
## moves to the next square that can be changed, so a wrong word can be typed over.
func _next_cell() -> Vector2i:
	var cells: Array = current_cells()
	var here: int = cells.find(cell)
	for i: int in range(1, cells.size()):
		var place: Vector2i = cells[(here + i) % cells.size()]
		if _is_empty(place):
			return place
	for i: int in range(here + 1, cells.size()):
		if _is_open(cells[i]):
			return cells[i]
	return cell


func _next_unsolved(after: int) -> int:
	for i: int in range(1, words.size() + 1):
		var index: int = posmod(after + i, words.size())
		if not is_word_solved(index):
			return index
	return posmod(after + 1, words.size())


func _is_empty(place: Vector2i) -> bool:
	return not letters.has(place)


func _is_open(place: Vector2i) -> bool:
	return not is_locked(place)


func _needs_help(place: Vector2i) -> bool:
	return letters.get(place, "") != _answers[place]


func words_at(place: Vector2i) -> Array[int]:
	var found: Array[int] = []
	for i: int in words.size():
		if place in _word_cells[i]:
			found.append(i)
	return found


func _comes_first(a: Dictionary, b: Dictionary) -> bool:
	if a.direction != b.direction:
		return a.direction == "across"
	return a.id.to_int() < b.id.to_int()
