extends Control
## Loads the puzzles and moves between Home, Play and Results.

const PADDING: float = 16.0
# On a wide computer window the page stays phone-shaped instead of stretching.
const MAX_WIDTH: float = 1080.0
# Lets the player see the last word turn into painted tiles before Results opens.
const LAST_LOOK: float = 0.8

var puzzles: Array[Dictionary] = []
var errors: Array[String] = []

var _open_puzzle: Dictionary


func _ready() -> void:
	resized.connect(_fit_to_screen)
	_fit_to_screen()
	var loaded: Dictionary = PuzzleLoader.load_all()
	puzzles = loaded.puzzles
	errors = loaded.errors
	%Home.puzzle_chosen.connect(open_puzzle)
	%Play.closed.connect(go_home)
	%Play.finished.connect(_on_finished)
	%Results.closed.connect(go_home)
	%Results.story_chosen.connect(func(url: String) -> void: OS.shell_open(url))
	go_home()


func open_puzzle(puzzle: Dictionary) -> void:
	_open_puzzle = puzzle
	%Play.start(puzzle)
	if %Play.game.is_finished:
		_show_results()
	else:
		_show_only(%Play)


func go_home() -> void:
	if %Play.visible:
		%Play.save()
	%Home.show_puzzles(puzzles, errors)
	_show_only(%Home)


## Escape on a computer and the Back button on Android do the same thing.
func go_back() -> void:
	if %Home.visible:
		if OS.has_feature("mobile"):
			get_tree().quit()
	elif not (%Play.visible and %Play.go_back()):
		go_home()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		go_back()


func _on_finished() -> void:
	var finished_puzzle: Dictionary = _open_puzzle
	var complete: bool = %Play.game.solved_count() == PuzzleRules.WORD_COUNT
	if complete:
		await get_tree().create_timer(LAST_LOOK).timeout
	# The player may have gone Home during that short wait.
	if %Play.visible and _open_puzzle == finished_puzzle:
		_show_results()
		if complete:
			%Results.celebrate()


func _show_results() -> void:
	%Results.show_results(_open_puzzle, %Play.game)
	_show_only(%Results)


func _show_only(screen: Control) -> void:
	for option: Control in [%Home, %Play, %Results]:
		option.visible = option == screen


## Keeps everything clear of the notch and the rounded corners.
func _fit_to_screen() -> void:
	var side: float = maxf((size.x - MAX_WIDTH) / 2.0, 0.0) + PADDING
	var margins: Dictionary = {"left": side, "right": side, "top": PADDING, "bottom": PADDING}
	# On a computer the "safe area" describes the whole monitor, not our window.
	if OS.has_feature("mobile"):
		var screen: Vector2 = Vector2(DisplayServer.window_get_size())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		# The phone reports real pixels; the layout uses our 1080-wide units.
		var unit: Vector2 = size / screen
		margins.left += safe.position.x * unit.x
		margins.top += safe.position.y * unit.y
		margins.right += maxf(screen.x - safe.end.x, 0.0) * unit.x
		margins.bottom += maxf(screen.y - safe.end.y, 0.0) * unit.y
	for edge: String in margins:
		%Safe.add_theme_constant_override("margin_" + edge, int(margins[edge]))
