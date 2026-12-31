class_name PuzzleRules
extends RefCounted
## The rules of the crossword, with no screen code, so tests can check them
## without opening the game.

const SIZE: int = 9
const WORD_COUNT: int = 8
const MIN_LETTERS: int = 3
const EMPTY: String = "#"
const TOPICS: Array[String] = ["sports", "entertainment", "current_affairs", "other"]
# Vector2i is (column, row), so "across" moves along x and "down" along y.
const STEPS: Dictionary = {"across": Vector2i.RIGHT, "down": Vector2i.DOWN}


## Outside the grid counts as empty, so the edges need no special cases.
static func letter_at(grid: Array, cell: Vector2i) -> String:
	if cell.x < 0 or cell.y < 0 or cell.x >= SIZE or cell.y >= SIZE:
		return EMPTY
	return String(grid[cell.y])[cell.x]


## Works out every word from the grid alone. Comparing this with the file's own
## word list is how we catch a wrong number, place or answer.
static func find_words(grid: Array) -> Dictionary:
	var found: Dictionary = {}
	var number: int = 0
	for y: int in SIZE:
		for x: int in SIZE:
			var cell: Vector2i = Vector2i(x, y)
			if letter_at(grid, cell) == EMPTY:
				continue
			var starts: Array[String] = []
			for direction: String in STEPS:
				var step: Vector2i = STEPS[direction]
				if letter_at(grid, cell - step) == EMPTY and letter_at(grid, cell + step) != EMPTY:
					starts.append(direction)
			# One number per cell, even when an across and a down word both start here.
			if starts.is_empty():
				continue
			number += 1
			for direction: String in starts:
				var id: String = "%d%s" % [number, direction[0].to_upper()]
				found[id] = {
					"direction": direction,
					"row": y + 1,
					"col": x + 1,
					"answer": _read_word(grid, cell, STEPS[direction]),
				}
	return found


## The small number to print in each cell where a word starts.
static func cell_numbers(grid: Array) -> Dictionary:
	var numbers: Dictionary = {}
	var words: Dictionary = find_words(grid)
	for id: String in words:
		numbers[Vector2i(words[id].col - 1, words[id].row - 1)] = id.to_int()
	return numbers


## Every square a word covers, in reading order. Two words cross where these overlap.
static func cells_of(word: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	# The file counts from 1, the game counts from 0.
	var start: Vector2i = Vector2i(int(word.col) - 1, int(word.row) - 1)
	for i: int in word.answer.length():
		cells.append(start + STEPS[word.direction] * i)
	return cells


static func is_full(word: Dictionary, letters: Dictionary) -> bool:
	return cells_of(word).all(func(cell: Vector2i) -> bool: return letters.has(cell))


static func is_solved(word: Dictionary, letters: Dictionary) -> bool:
	var cells: Array[Vector2i] = cells_of(word)
	for i: int in cells.size():
		if letters.get(cells[i], "") != word.answer[i]:
			return false
	return true


## The player's score: solved words that contain no letter given by a hint.
static func score(words: Array[Dictionary], letters: Dictionary, hinted: Dictionary) -> int:
	var total: int = 0
	for word: Dictionary in words:
		var helped: bool = cells_of(word).any(func(cell: Vector2i) -> bool: return hinted.has(cell))
		if is_solved(word, letters) and not helped:
			total += 1
	return total


## Returns "" when the puzzle is playable, or a plain sentence saying what is wrong.
## Every type is checked before use, because a broken file can hold anything.
static func find_problem(data: Variant) -> String:
	if not data is Dictionary:
		return "it is not a puzzle"
	if not _has_text(data, "puzzle_id"):
		return "it has no puzzle id"
	if not _has_text(data, "news_date") or not is_date(data.news_date):
		return "its date is missing or wrong"
	if not _is_grid(data.get("grid")):
		return "its grid is not 9 rows of 9 letters"
	var problem: String = _words_problem(data)
	return problem if problem != "" else _plays_problem(data.get("plays"))


static func is_date(text: String) -> bool:
	var pattern: RegEx = RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}$")
	if pattern.search(text) == null:
		return false
	var month: int = text.substr(5, 2).to_int()
	var day: int = text.substr(8, 2).to_int()
	if month < 1 or month > 12 or day < 1:
		return false
	var days: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var year: int = text.left(4).to_int()
	if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0):
		days[1] = 29
	return day <= days[month - 1]


static func _read_word(grid: Array, start: Vector2i, step: Vector2i) -> String:
	var word: String = ""
	var cell: Vector2i = start
	while letter_at(grid, cell) != EMPTY:
		word += letter_at(grid, cell)
		cell += step
	return word


static func _is_grid(grid: Variant) -> bool:
	if not grid is Array or grid.size() != SIZE:
		return false
	var row_pattern: RegEx = RegEx.create_from_string("^[A-Z#]{9}$")
	for row: Variant in grid:
		if not row is String or row.length() != SIZE or row_pattern.search(row) == null:
			return false
	return true


static func _words_problem(data: Dictionary) -> String:
	var words: Variant = data.get("words")
	if not words is Array or words.size() != WORD_COUNT:
		return "it does not have exactly 8 words"
	var expected: Dictionary = find_words(data.grid)
	var ids: Dictionary = {}
	var answers: Dictionary = {}
	for word: Variant in words:
		if not word is Dictionary:
			return "one of its words is damaged"
		for key: String in ["id", "direction", "answer", "clue", "topic"]:
			if not _has_text(word, key):
				return "a word has no %s" % key
		if not _is_whole_number(word.get("row")) or not _is_whole_number(word.get("col")):
			return "word %s has no proper position" % word.id
		if word.answer.length() < MIN_LETTERS:
			return "word %s is too short" % word.id
		if not word.topic in TOPICS:
			return "word %s has an unknown topic" % word.id
		if not _is_source(word.get("source")):
			return "word %s has no proper news source" % word.id
		if ids.has(word.id) or answers.has(word.answer):
			return "it lists the same word twice"
		ids[word.id] = true
		answers[word.answer] = true
		var place: Dictionary = {
			"direction": word.direction,
			"row": int(word.row),
			"col": int(word.col),
			"answer": word.answer,
		}
		if expected.get(word.id) != place:
			return "word %s does not match the grid" % word.id
	if expected.size() != ids.size():
		return "the grid has a word with no clue"
	return ""


## Missing personas are allowed: Results will say "no data", never a made-up score.
static func _plays_problem(plays: Variant) -> String:
	if not plays is Array:
		return "it has no list of AI players"
	for play: Variant in plays:
		if not play is Dictionary or not _has_text(play, "persona"):
			return "an AI player's result is damaged"
		if not _is_whole_number(play.get("words_solved")):
			return "an AI player's score is damaged"
		if play.words_solved < 0 or play.words_solved > WORD_COUNT:
			return "an AI player's score is not between 0 and 8"
	return ""


## Results will open this link, so only normal web addresses are let through.
static func _is_source(source: Variant) -> bool:
	if not source is Dictionary:
		return false
	for key: String in ["title", "url", "published_date"]:
		if not _has_text(source, key):
			return false
	return source.url.begins_with("https://") or source.url.begins_with("http://")


static func _has_text(data: Dictionary, key: String) -> bool:
	return data.get(key) is String and data[key] != ""


## Godot reads every JSON number as a decimal, so 3 arrives as 3.0.
static func _is_whole_number(value: Variant) -> bool:
	return value is int or (value is float and is_equal_approx(value, roundf(value)))
