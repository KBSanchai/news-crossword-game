extends SceneTree
## Opens the real game and presses it like a player would, then checks the result.
## Run with: godot --headless --path . -s res://tests/run_screen_tests.gd
## Without --headless, add "-- <folder>" to also save pictures there.

var passed: int = 0
var failed: int = 0
var main: Control
var play: PlayScreen
var fixture: Dictionary


func _initialize() -> void:
	root.size = Vector2i(1080, 1920)
	# Never touch the real save file.
	SaveStore.path = "user://screen_test_progress.json"
	Sounds.settings_path = "user://screen_test_settings.cfg"
	_forget_progress()
	fixture = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixture.json"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	play = main.get_node("%Play")
	main.open_puzzle(fixture)
	await _settle()
	await _test_taps()
	await _test_two_thumbs()
	await _test_real_keyboard()
	await _test_clue_list()
	await _test_reactions()
	_test_sizes()
	await _test_wave()
	await _test_mute()
	await _test_whole_game()
	await _test_finish_early()
	_forget_progress()
	# Let the last sound stop before the program does.
	main.queue_free()
	await create_timer(0.2).timeout
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(what: String, actual: Variant, expected: Variant) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		print("FAIL %s: got %s, expected %s" % [what, actual, expected])


func _settle() -> void:
	for i: int in 3:
		await process_frame


func _click(target: Control) -> void:
	await _click_at(target.get_global_rect().get_center())


func _click_at(where: Vector2) -> void:
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = where
		event.global_position = event.position
		root.push_input(event, true)
	await _settle()


func _type(code: Key, text: String = "", echo: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo
	event.unicode = 0 if text == "" else text.unicode_at(0)
	root.push_input(event, true)
	await _settle()


func _cell(x: int, y: int) -> CellView:
	return play.get_node("%Grid").cells[Vector2i(x, y)]


func _key(text: String) -> Button:
	return play.get_node("%Keyboard").keys[text]


func _test_taps() -> void:
	await _click(_cell(6, 0))
	_check("tap selects 2 Down", play.game.current_word().id, "2D")
	_check("clue bar shows it", play.get_node("%ClueLabel").text.begins_with("2 Down (6)"), true)
	_check("whole word is highlighted", [_cell(6, 0).in_word, _cell(6, 5).in_word, _cell(0, 0).in_word], [true, true, false])
	_check("current square is outlined", [_cell(6, 0).is_current, _cell(6, 1).is_current], [true, false])
	await _click(_key("W"))
	await _click(_key("I"))
	_check("keys fill the grid", [_cell(6, 0).letter, _cell(6, 1).letter], ["W", "I"])
	await _click(_key("Delete"))
	_check("delete key", [_cell(6, 1).letter, _cell(6, 1).is_current], ["", true])
	await _save_picture("typing")
	await _click(play.get_node("%NextButton"))
	_check("next clue button", play.game.current_word().id, "4D")
	var height: float = play.get_node("%Grid").size.y
	play.game.select_word(3)
	await _settle()
	_check("a three-line clue does not resize the grid", play.get_node("%Grid").size.y, height)
	play.game.select_word(5)
	await _click(play.get_node("%PreviousButton"))
	_check("previous clue button", play.game.current_word().id, "2D")


## Fast typists put the second thumb down before lifting the first. Each touch
## must give exactly one letter: none lost, none doubled.
func _test_two_thumbs() -> void:
	var typed: Array[String] = []
	var note: Callable = func(letter: String) -> void: typed.append(letter)
	var keyboard: LetterKeyboard = play.get_node("%Keyboard")
	keyboard.letter_pressed.connect(note)
	await _touch(0, "A", true)
	await _touch(1, "S", true)
	await _touch(0, "A", false)
	await _touch(0, "D", true)
	await _touch(1, "S", false)
	await _touch(0, "D", false)
	keyboard.letter_pressed.disconnect(note)
	_check("two thumbs", typed, ["A", "S", "D"])
	_check("two thumbs fill the grid", [_cell(6, 1).letter, _cell(6, 2).letter, _cell(6, 3).letter], ["A", "S", "D"])
	for i: int in 2:
		play.game.backspace()


## Goes through Input, like a real touch, so Godot's own touch handling is tested too.
func _touch(finger: int, letter: String, down: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = finger
	event.pressed = down
	event.position = root.get_final_transform() * _key(letter).get_global_rect().get_center()
	Input.parse_input_event(event)
	await _settle()


func _test_real_keyboard() -> void:
	await _type(KEY_BACKSPACE)
	_check("backspace key", _cell(6, 1).letter, "")
	await _type(KEY_Z, "z")
	await _type(KEY_Z, "z", true)
	_check("letter key, not repeated when held", [_cell(6, 1).letter, _cell(6, 2).letter], ["Z", ""])
	await _type(KEY_1, "1")
	_check("digits are ignored", _cell(6, 2).letter, "")
	await _type(KEY_TAB)
	_check("tab goes to the next clue", play.game.current_word().id, "4D")
	await _type(KEY_SPACE)
	_check("space switches direction", play.game.current_word().id, "3A")
	await _type(KEY_RIGHT)
	_check("arrow key moves", play.game.cell, Vector2i(3, 2))


func _test_clue_list() -> void:
	var list: ClueList = play.get_node("%ClueList")
	await _click(play.get_node("%CluesButton"))
	_check("clue list opens", list.visible, true)
	_check("no square shows through the list", list.z_index > _cell(6, 0).z_index + 1, true)
	await _save_picture("clues")
	await _type(KEY_A, "a")
	_check("no typing behind the list", play.game.letters.has(Vector2i(3, 2)), false)
	await _click(list.rows[7])
	_check("tapping a clue jumps to it", [list.visible, play.game.current_word().id], [false, "6D"])
	await _click(play.get_node("%CluesButton"))
	await _type(KEY_ESCAPE)
	_check("escape closes the list", list.visible, false)


## Reactions must play, never hold up typing, and leave everything straight again.
func _test_reactions() -> void:
	_forget_progress()
	main.open_puzzle(fixture)
	await _settle()
	for letter: String in "ALBUM":
		_key(letter).pressed.emit()
	_check("typing does not wait for animations", play.game.letters.size(), 5)
	_check("a new tile pops", _cell(0, 2).zoom > 1.0, true)
	var bunch: LeafBunch = play.get_node("%Leaves/TopLeft")
	var counts: Array[int] = [0]
	bunch.rustled.connect(func() -> void: counts[0] += 1)
	for i: int in 3:
		await _click_at(bunch.get_global_rect().position + Vector2(20, 20))
	_check("leaves rustle when tapped", counts[0], 3)
	await _click(play.get_node("%DateLabel"))
	_check("sign swings when tapped", play.get_node("%Sign").rotation != 0.0, true)
	await _click(play.get_node("%NextButton"))
	_check("clue bar nudges for a new clue", play.get_node("%ClueBar").rotation != 0.0, true)
	await _save_picture("reactions")
	await create_timer(0.4).timeout
	_check("all straight again within 0.4 seconds", [_cell(0, 2).zoom, bunch.rotation, bunch.scale,
			play.get_node("%Sign").rotation, play.get_node("%ClueBar").rotation], [1.0, 0.0, Vector2.ONE, 0.0, 0.0])
	await _click(_cell(0, 0))
	_check("leaves do not block the corner square", play.game.cell, Vector2i(0, 0))
	await _save_picture("resting")


## 48dp is 144 units on a 360dp-wide phone.
func _test_sizes() -> void:
	for button: Control in [play.get_node("%SoundButton"), play.get_node("%HomeButton"), play.get_node("%HintButton"), play.get_node("%CluesButton"), play.get_node("%PreviousButton"), play.get_node("%NextButton")]:
		_check("%s is big enough" % button.name, button.size.x >= 144 and button.size.y >= 144, true)
	print("letter key: %s, grid square: %s (units; 3 = 1dp)" % [_key("Q").size, _cell(0, 0).size])
	_check("keys are tall enough", _key("Q").size.y >= 144, true)
	_check("nothing is pushed off the screen", _key("M").get_global_rect().end.y <= root.get_visible_rect().size.y, true)


func _forget_progress() -> void:
	for path: String in [SaveStore.path, Sounds.settings_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _text_in(node: Node) -> String:
	var text: String = ""
	for label: Node in node.find_children("*", "Label", true, false):
		text += label.text + "|"
	return text


func _press_keys(text: String) -> void:
	for letter: String in text:
		await _click(_key(letter))


func _test_wave() -> void:
	_forget_progress()
	main.open_puzzle(fixture)
	await _settle()
	for letter: String in "ALBUM":
		_key(letter).pressed.emit()
	_check("solved sound", Sounds.last_played, "solved")
	await create_timer(0.1).timeout
	_check("the wave starts at the first letter", [_cell(0, 2)._shown_topic, _cell(4, 2)._shown_topic], ["entertainment", ""])
	await _save_picture("wave")
	_key("Q").pressed.emit()
	_check("typing works during the wave", play.game.letters.get(Vector2i(4, 5)), "Q")
	_check("typing does not hurry the wave", _cell(4, 2)._shown_topic, "")
	await create_timer(0.3).timeout
	_check("the wave ends within 0.4 seconds", [_cell(4, 2)._shown_topic, _cell(4, 2).hop, _cell(0, 2).hop], ["entertainment", 0.0, 0.0])


func _test_mute() -> void:
	var button: SoundButton = play.get_node("%SoundButton")
	await _click(_key("W"))
	_check("typing sound", Sounds.last_played, "letter")
	await _click(button)
	_check("mute button", [Sounds.muted, button.icon == SoundButton.OFF], [true, true])
	Sounds.last_played = ""
	await _click(_key("W"))
	await _click(play.get_node("%NextButton"))
	_check("nothing plays while muted", Sounds.last_played, "")
	var saved: ConfigFile = ConfigFile.new()
	saved.load(Sounds.settings_path)
	_check("mute is remembered", saved.get_value("sound", "muted"), true)
	await _click(play.get_node("%HomeButton"))
	var home_button: SoundButton = main.get_node("%Home").get_node("%SoundButton")
	_check("the Home button agrees", home_button.icon == SoundButton.OFF, true)
	await _click(home_button)
	_check("sound is back", [Sounds.muted, Sounds.last_played], [false, "button"])


## Counts landed pieces whose centre lies on the title or summary text.
func _confetti_on_text(results: ResultsScreen, confetti: Confetti) -> int:
	var hits: int = 0
	for label: Label in [results.get_node("%Title"), results.get_node("%Summary"), results.get_node("%TestNote")]:
		var font_size: int = label.get_theme_font_size("font_size")
		var text_size: Vector2 = label.get_theme_font("font").get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var area: Rect2 = Rect2(label.get_global_rect().get_center() - text_size / 2.0, text_size)
		for piece: Dictionary in confetti.pieces:
			if area.has_point(confetti.get_global_transform() * (piece.end * confetti.size.x)):
				hits += 1
	var scores: Rect2 = results.get_node("%Scores").get_global_rect()
	for piece: Dictionary in confetti.pieces:
		if scores.has_point(confetti.get_global_transform() * (piece.end * confetti.size.x)):
			hits += 1
	return hits


## Home, half a game, back to Home, the rest of the game, Results, Home again.
func _test_whole_game() -> void:
	var home: HomeScreen = main.get_node("%Home")
	var results: ResultsScreen = main.get_node("%Results")
	# Leaving the last test's game saves it, so leave first and forget after that.
	main.go_home()
	_forget_progress()
	main.puzzles.assign([fixture])
	main.errors.assign(["Sorry, broken.json can't be opened: it is not a puzzle."])
	main.go_home()
	await _settle()
	_check("home shows the puzzle and the broken file", [home.visible, _text_in(home).contains("30 December 2026|Not started"), _text_in(home).contains("broken.json")], [true, true, true])
	await _save_picture("home_new")
	await _click(home.get_node("%Cards").get_child(0))
	_check("tapping a puzzle opens it", play.visible, true)
	await _press_keys("ALBUS")
	_check("wrong word shakes", _cell(4, 2).slide != 0.0, true)
	await _press_keys("M")
	_check("right word is painted and ticked", [_cell(4, 2).topic, _cell(0, 2).ticked], ["entertainment", true])
	await _click(play.get_node("%HintButton"))
	_check("hint button", [_cell(4, 5).letter, play.game.hints], ["A", 1])
	play.game.select_word(4)
	await _press_keys("WICKET")
	await create_timer(0.4).timeout
	await _save_picture("playing")
	var seconds: float = play.game.seconds
	_check("time is counted", seconds > 0.4, true)
	await _click(play.get_node("%HomeButton"))
	_check("home shows progress", _text_in(home).contains("2 of 8 words solved"), true)
	await _save_picture("home_started")
	await _click(home.get_node("%Cards").get_child(0))
	_check("progress returns", [play.game.solved_count(), play.game.hints, _cell(6, 0).topic, play.game.seconds >= seconds], [2, 1, "sports", true])
	for i: int in play.game.words.size():
		if not play.game.is_word_solved(i):
			play.game.select_word(i)
			for place: Vector2i in play.game.current_cells().duplicate():
				if play.game.word_index == i and not play.game.letters.has(place):
					play.game.tap(place) if play.game.cell != place else null
					await _press_keys(play.game.words[i].answer[play.game.current_cells().find(place)])
	_check("last letter finishes the game", play.game.is_finished, true)
	await create_timer(0.95).timeout
	_check("results open", results.visible, true)
	await create_timer(0.4).timeout
	var confetti: Confetti = results.get_node("%Confetti")
	_check("confetti lands within 0.4 seconds and rests", [confetti.progress, confetti.pieces.size()], [1.0, Confetti.PIECES])
	_check("finishing tune", Sounds.last_played, "finish")
	_check("confetti lands beside the words, not on them", _confetti_on_text(results, confetti), 0)
	var text: String = _text_in(results)
	_check("the hinted A is in ACTOR and MEDAL, so both are left out", [text.contains("Puzzle complete!"), text.contains("You|6|"), text.contains("1 hint")], [true, true, true])
	_check("AI scores come from the file", [text.contains("Sports fan|5|of 8 words"), text.contains("Entertainment fan|-|no data"), text.contains("Current affairs fan|-|no data")], [true, true, true])
	_check("every answer is listed", fixture.words.all(func(w: Dictionary) -> bool: return text.contains(w.answer) and text.contains(w.source.title)), true)
	await _save_picture("results")
	await create_timer(Confetti.REST + 0.6).timeout
	_check("confetti is gone after the celebration", confetti.pieces.size(), 0)
	await _save_picture("results_after")
	# Swap the browser for a note, so the test does not open a web page.
	for link: Dictionary in results.story_chosen.get_connections():
		results.story_chosen.disconnect(link.callable)
	var opened: Array[String] = []
	results.story_chosen.connect(func(url: String) -> void: opened.append(url))
	for button: Node in results.get_node("%Words").find_children("*", "Button", true, false):
		button.pressed.emit()
	_check("each link opens its own source", opened, play.game.words.map(func(w: Dictionary) -> String: return w.source.url))
	await _click(results.get_node("%BackButton"))
	_check("home shows it finished", _text_in(home).contains("Finished, 6 of 8 without a hint"), true)
	await _click(home.get_node("%Cards").get_child(0))
	_check("a finished puzzle reopens its results", results.visible, true)
	_check("no new confetti when only reopening", confetti.pieces.size(), 0)
	await _click(results.get_node("%Sign"))
	_check("tapping the sign throws confetti again", confetti.pieces.size(), Confetti.PIECES)
	await create_timer(0.4).timeout
	results.get_node("%Scroll").scroll_vertical = 300
	await _settle()
	_check("confetti leaves when scrolling", confetti.modulate.a, 0.0)
	await _type(KEY_ESCAPE)
	_check("escape goes home", home.visible, true)


func _test_finish_early() -> void:
	_forget_progress()
	main.open_puzzle(fixture)
	await _settle()
	await _press_keys("ALBUM")
	var finish: Button = play.get_node("%ClueList").get_node("%FinishButton")
	await _click(play.get_node("%CluesButton"))
	_check("solved clue has a tick", [play.get_node("%ClueList").rows[0].icon != null, play.get_node("%ClueList").rows[1].icon != null], [true, false])
	await _save_picture("clues")
	await _click(finish)
	_check("first press only asks", [play.game.is_finished, finish.text], [false, "Finish and show all answers?"])
	await _click(finish)
	await _settle()
	var results: ResultsScreen = main.get_node("%Results")
	_check("second press shows results", [results.visible, _text_in(results).contains("Good try!"), _text_in(results).contains("You|1|")], [true, true, true])
	_check("no confetti when finishing early", results.get_node("%Confetti").pieces.size(), 0)
	await _save_picture("results_early")


func _save_picture(picture: String) -> void:
	var folder: PackedStringArray = OS.get_cmdline_user_args()
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder[0].path_join(picture + ".png"))
