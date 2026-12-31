extends SceneTree
## Run with: godot --headless --path . -s res://tests/run_tests.gd
## Finishes with code 1 when a check fails, so other tools can notice.

const TEMP: String = "user://test_puzzles"

var passed: int = 0
var failed: int = 0
var good: Dictionary


func _initialize() -> void:
	good = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixture.json"))
	_test_numbering()
	_test_broken_puzzles()
	_test_loader()
	_test_selecting()
	_test_typing()
	_test_checking()
	_test_hints()
	_test_progress()
	_test_saving()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(what: String, actual: Variant, expected: Variant) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		print("FAIL %s: got %s, expected %s" % [what, actual, expected])


func _test_numbering() -> void:
	var words: Dictionary = PuzzleRules.find_words(good.grid)
	_check("word ids", words.keys(), ["1D", "2D", "3A", "4D", "5D", "6D", "7A", "8A"])
	_check("4D", words["4D"], {"direction": "down", "row": 3, "col": 3, "answer": "BUDGET"})
	var numbers: Dictionary = PuzzleRules.cell_numbers(good.grid)
	_check("number of 8A", numbers.get(Vector2i(3, 8)), 8)
	_check("3A starts inside 1D and is numbered", numbers.has(Vector2i(0, 2)), true)
	_check("middle cell has no number", numbers.has(Vector2i(1, 2)), false)
	# Two words starting in one square must share its number.
	var corner: Array = ["CAT######", "A########", "R########"]
	for i: int in 6:
		corner.append("#########")
	_check("shared number", PuzzleRules.find_words(corner).keys(), ["1A", "1D"])


func _test_broken_puzzles() -> void:
	_check("good puzzle", PuzzleRules.find_problem(good), "")
	for junk: Variant in [null, 5, "hello", [], {}]:
		_check("junk %s" % [junk], PuzzleRules.find_problem(junk) != "", true)
	_check_broken("short grid", func(p: Dictionary) -> void: p.grid.pop_back())
	_check_broken("grid row type", func(p: Dictionary) -> void: p.grid[0] = 7)
	_check_broken("small letters", func(p: Dictionary) -> void: p.grid[0] = "t#####W##")
	_check_broken("impossible date", func(p: Dictionary) -> void: p.news_date = "2026-02-30")
	_check_broken("missing word", func(p: Dictionary) -> void: p.words.pop_back())
	_check_broken("word type", func(p: Dictionary) -> void: p.words[0] = "TRAILER")
	_check_broken("wrong answer", func(p: Dictionary) -> void: p.words[0].answer = "TRAILED")
	_check_broken("wrong place", func(p: Dictionary) -> void: p.words[0].row = 2)
	_check_broken("half row", func(p: Dictionary) -> void: p.words[0].row = 1.5)
	_check_broken("repeated word", func(p: Dictionary) -> void: p.words[1] = p.words[0])
	_check_broken("no clue", func(p: Dictionary) -> void: p.words[0].erase("clue"))
	_check_broken("unknown topic", func(p: Dictionary) -> void: p.words[0].topic = "weather")
	_check_broken("unsafe link", func(p: Dictionary) -> void: p.words[0].source.url = "file:///C:/")
	_check_broken("no plays", func(p: Dictionary) -> void: p.erase("plays"))
	_check_broken("score too big", func(p: Dictionary) -> void: p.plays[0].words_solved = 9)


func _check_broken(what: String, damage: Callable) -> void:
	var copy: Dictionary = good.duplicate(true)
	damage.call(copy)
	_check(what + " is refused", PuzzleRules.find_problem(copy) != "", true)


func _test_loader() -> void:
	DirAccess.make_dir_recursive_absolute(TEMP)
	var older: Dictionary = good.duplicate(true)
	older.news_date = "2026-12-01"
	_write("a_old.json", JSON.stringify(older))
	_write("b_new.json", JSON.stringify(good))
	_write("c_cut_off.json", "{\"puzzle_id\": ")
	_write("d_empty.json", "")
	_write("notes.txt", "ignored")
	var result: Dictionary = PuzzleLoader.load_all(TEMP)
	_check("good files load", result.puzzles.size(), 2)
	_check("newest first", result.puzzles[0].news_date, "2026-12-30")
	_check("one message per broken file", result.errors.size(), 2)
	for file_name: String in DirAccess.get_files_at(TEMP):
		DirAccess.remove_absolute(TEMP.path_join(file_name))
	DirAccess.remove_absolute(TEMP)


func _write(file_name: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(TEMP.path_join(file_name), FileAccess.WRITE)
	file.store_string(text)


func _test_selecting() -> void:
	var game: PuzzleGame = PuzzleGame.new(good)
	_check("clue order", game.words.map(func(w: Dictionary) -> String: return w.id),
			["3A", "7A", "8A", "1D", "2D", "4D", "5D", "6D"])
	_check("starts on first clue", game.current_word().id, "3A")
	game.tap(Vector2i(1, 0))
	_check("tapping a gap does nothing", game.cell, Vector2i(0, 2))
	game.tap(Vector2i(0, 2))
	_check("second tap switches to down", game.current_word().id, "1D")
	game.tap(Vector2i(0, 2))
	_check("third tap switches back", game.current_word().id, "3A")
	game.tap(Vector2i(2, 2))
	_check("first tap on a crossing keeps the word", game.current_word().id, "3A")
	game.tap(Vector2i(6, 1))
	_check("tap selects another word", game.current_word().id, "2D")
	game.tap(Vector2i(6, 1))
	_check("a square with one word cannot switch", game.current_word().id, "2D")
	game.select_word(0)
	game.previous_word()
	_check("previous wraps to the last clue", game.current_word().id, "6D")
	game.next_word()
	_check("next wraps to the first clue", game.current_word().id, "3A")
	game.select_word(4)
	game.move(Vector2i.LEFT)
	_check("arrow jumps over gaps", game.cell, Vector2i(0, 0))
	game.move(Vector2i.LEFT)
	_check("arrow stops at the edge", game.cell, Vector2i(0, 0))


func _test_typing() -> void:
	var game: PuzzleGame = PuzzleGame.new(good)
	game.type_letter("A")
	_check("letter is stored", game.letters, {Vector2i(0, 2): "A"})
	_check("moves on", game.cell, Vector2i(1, 2))
	game.select_word(3)
	_check("crossing letter is shared", game.letters.get(PuzzleRules.cells_of(game.current_word())[2]), "A")
	game.type_letter("T")
	game.type_letter("R")
	_check("skips a filled square", game.cell, Vector2i(0, 3))
	game.backspace()
	_check("backspace moves back and clears", [game.cell, game.letters.has(Vector2i(0, 2))], [Vector2i(0, 2), false])
	for letter: String in "AILEX":
		game.type_letter(letter)
	_check("stays on the last square", game.cell, Vector2i(0, 6))
	game.backspace()
	game.type_letter("Y")
	_check("last letter can be replaced", [game.letters[Vector2i(0, 5)], game.letters[Vector2i(0, 6)]], ["E", "Y"])
	game.tap(Vector2i(0, 0))
	game.type_letter("B")
	_check("a full word can be typed over", game.cell, Vector2i(0, 1))
	game = PuzzleGame.new(good)
	game.backspace()
	_check("backspace on an empty first square is safe", game.cell, Vector2i(0, 2))
	game.tap(Vector2i(4, 2))
	game.type_letter("M")
	_check("returns to skipped squares", game.cell, Vector2i(0, 2))


func _type_word(game: PuzzleGame, index: int, text: String) -> void:
	game.tap(PuzzleRules.cells_of(game.words[index])[0])
	game.select_word(index)
	game.cell = PuzzleRules.cells_of(game.words[index])[0]
	for letter: String in text:
		if game.word_index == index:
			game.type_letter(letter)


## Types only the letters that are still missing, as a player would.
func _fill_word(game: PuzzleGame, index: int) -> void:
	var cells: Array[Vector2i] = PuzzleRules.cells_of(game.words[index])
	for i: int in cells.size():
		if not game.letters.has(cells[i]):
			game.select_word(index)
			game.type_letter(game.words[index].answer[i])


## Counts signals, because the screen relies on each arriving exactly once.
func _listen(game: PuzzleGame) -> Dictionary:
	var heard: Dictionary = {"solved": [], "wrong": [], "finished": 0}
	# Not "game" itself: a game holding a function that holds the game is never freed.
	var words: Array[Dictionary] = game.words
	game.word_solved.connect(func(i: int) -> void: heard.solved.append(words[i].id))
	game.word_wrong.connect(func(i: int) -> void: heard.wrong.append(words[i].id))
	game.finished.connect(func() -> void: heard.finished += 1)
	return heard


func _test_checking() -> void:
	var game: PuzzleGame = PuzzleGame.new(good)
	var heard: Dictionary = _listen(game)
	_type_word(game, 0, "ALBUS")
	_check("wrong word is reported", [heard.solved, heard.wrong], [[], ["3A"]])
	_check("wrong word can still be edited", game.is_locked(Vector2i(4, 2)), false)
	game.type_letter("M")
	_check("right word is solved", [heard.solved, game.solved_count()], [["3A"], 1])
	_check("moves to the next unsolved clue", game.current_word().id, "7A")
	_check("painted by topic", [game.topic_at(Vector2i(1, 2)), game.topic_at(Vector2i(1, 5))], ["entertainment", ""])
	_check("tick on the first square only", [game.has_tick(Vector2i(0, 2)), game.has_tick(Vector2i(4, 2))], [true, false])
	game.tap(Vector2i(1, 2))
	game.type_letter("Z")
	game.tap(Vector2i(1, 2))
	game.backspace()
	_check("solved letters are locked", game.letters[Vector2i(1, 2)], "L")
	# 1 Down crosses the locked A of ALBUM.
	_type_word(game, 3, "TR")
	_check("typing skips the locked crossing", game.cell, Vector2i(0, 3))
	game.backspace()
	_check("backspace skips it too", [game.cell, game.letters.has(Vector2i(0, 1)), game.letters[Vector2i(0, 2)]], [Vector2i(0, 1), false, "A"])
	for i: int in game.words.size():
		if not game.is_word_solved(i):
			_fill_word(game, i)
	_check("all words solved", [game.solved_count(), game.is_finished, heard.finished], [8, true, 1])
	_check("each word solved once", heard.solved.size(), 8)
	_check("full score", game.score(), 8)
	game.type_letter("Q")
	game.backspace()
	game.use_hint()
	game.finish_early()
	_check("nothing changes after the end", [game.hints, heard.finished, game.score()], [0, 1, 8])

	# WICKET and ACTOR share the T: one letter can finish both words.
	game = PuzzleGame.new(good)
	heard = _listen(game)
	for i: int in [1, 4]:
		var cells: Array[Vector2i] = PuzzleRules.cells_of(game.words[i])
		for n: int in cells.size():
			if cells[n] != Vector2i(6, 5):
				game.letters[cells[n]] = game.words[i].answer[n]
	game.tap(Vector2i(6, 5))
	game.type_letter("T")
	_check("one letter solves two words", heard.solved, ["7A", "2D"])


func _test_hints() -> void:
	var game: PuzzleGame = PuzzleGame.new(good)
	game.use_hint()
	_check("hint gives the current letter", [game.letters, game.hints, game.cell], [{Vector2i(0, 2): "A"}, 1, Vector2i(1, 2)])
	game.tap(Vector2i(0, 2))
	game.type_letter("Z")
	_check("hinted letter is locked", game.letters[Vector2i(0, 2)], "A")
	_type_word(game, 0, "ALBUM")
	_check("hinted word is solved but not scored", [game.solved_count(), game.score()], [1, 0])
	game.select_word(0)
	game.use_hint()
	_check("on a solved word, helps the next one", [game.hints, game.current_word().id], [2, "7A"])
	game = PuzzleGame.new(good)
	_type_word(game, 0, "XLBUM")
	game.tap(Vector2i(2, 2))
	game.use_hint()
	_check("hint repairs a wrong letter", [game.letters[Vector2i(0, 2)], game.is_word_solved(0)], ["A", true])
	game = PuzzleGame.new(good)
	var presses: int = 0
	while not game.is_finished and presses < 100:
		game.use_hint()
		presses += 1
	_check("hints alone can finish", [game.solved_count(), game.score(), presses], [8, 0, game.letters.size()])


func _test_progress() -> void:
	var game: PuzzleGame = PuzzleGame.new(good)
	game.use_hint()
	_type_word(game, 0, "ALBUM")
	game.type_letter("Q")
	game.seconds = 75.5
	# Through text and back, because that is what a real save does.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.to_progress()))
	var again: PuzzleGame = PuzzleGame.new(good, saved)
	_check("letters return", again.letters, game.letters)
	_check("hints, time and solved words return", [again.hinted, again.hints, again.seconds, again.solved_count(), again.is_finished],
			[game.hinted, 1, 75.5, 1, false])
	_check("starts on an unsolved clue", again.current_word().id, "7A")
	game.finish_early()
	_check("finishing early is remembered", PuzzleGame.new(good, game.to_progress()).is_finished, true)
	var junk: Dictionary = {"letters": {"0,2": 5, "1,2": "ab", "99,99": "A", "x": "B", "2,2": "b"},
			"hinted": [3, "50,50"], "hints": "many", "seconds": -4, "finished": "yes"}
	again = PuzzleGame.new(good, junk)
	_check("a damaged save is ignored safely", [again.letters, again.hints, again.seconds, again.is_finished], [{}, 0, 0.0, false])
	_check("time text", [Wording.time(9.9), Wording.time(462), Wording.time(3725)], ["0:09", "7:42", "1:02:05"])


func _test_saving() -> void:
	SaveStore.path = "user://unit_test_progress.json"
	_check("no save yet", SaveStore.read(good), {})
	var other: Dictionary = good.duplicate(true)
	other.grid[0] = "S#####W##"
	SaveStore.write(good, {"hints": 1})
	SaveStore.write(other, {"hints": 2})
	SaveStore.write(good, {"hints": 3})
	_check("saves replace and stay separate", [SaveStore.read(good).hints, SaveStore.read(other).hints], [3.0, 2.0])
	_check("no draft left behind", FileAccess.file_exists(SaveStore.path + ".new"), false)
	var file: FileAccess = FileAccess.open(SaveStore.path, FileAccess.WRITE)
	file.store_string("{ cut off")
	file.close()
	_check("a broken save file means a fresh start", SaveStore.read(good), {})
	DirAccess.remove_absolute(SaveStore.path)
