class_name GridView
extends GridContainer
## Shows a puzzle as 9 by 9 squares and reports which one was tapped.
## Squares only show what the player typed, never the answers.

signal cell_tapped(place: Vector2i)

var cells: Dictionary = {}


func show_puzzle(puzzle: Dictionary) -> void:
	_make_cells()
	var numbers: Dictionary = PuzzleRules.cell_numbers(puzzle.grid)
	for place: Vector2i in cells:
		var gap: bool = PuzzleRules.letter_at(puzzle.grid, place) == PuzzleRules.EMPTY
		cells[place].setup(gap, numbers.get(place, 0))


func refresh(game: PuzzleGame) -> void:
	var word: Array = game.current_cells()
	for place: Vector2i in cells:
		var cell: CellView = cells[place]
		cell.paint(game.topic_at(place), game.has_tick(place))
		cell.update_state(game.letters.get(place, ""), place in word, place == game.cell)


## The whole wave takes the same time for short and long words, under 0.4 seconds.
func wave(places: Array[Vector2i]) -> void:
	for i: int in places.size():
		var share: float = float(i) / float(places.size() - 1)
		cells[places[i]].ride_wave(share * (TouchEffects.LONGEST - CellView.HOP_TIME))


func shake(places: Array[Vector2i]) -> void:
	for place: Vector2i in places:
		cells[place].shake()


## Squares are made once and reused, so changing puzzle does not rebuild the grid.
func _make_cells() -> void:
	if not cells.is_empty():
		return
	for y: int in PuzzleRules.SIZE:
		for x: int in PuzzleRules.SIZE:
			var place: Vector2i = Vector2i(x, y)
			var cell: CellView = CellView.new()
			cell.tapped.connect(cell_tapped.emit.bind(place))
			cells[place] = cell
			add_child(cell)
