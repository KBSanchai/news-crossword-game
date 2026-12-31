class_name WordTile
extends TextureRect
## A small painted tile standing for one word. The tick says "solved" to players
## who cannot rely on the colour.

const HOLE: Texture2D = preload("res://art/hole.png")
const TICK: Texture2D = preload("res://art/tick.png")
const PAINT: Dictionary = {
	"sports": preload("res://art/tile_sports.png"),
	"entertainment": preload("res://art/tile_entertainment.png"),
	"current_affairs": preload("res://art/tile_current_affairs.png"),
	"other": preload("res://art/tile_other.png"),
}

var solved: bool = false


static func create(topic: String, is_solved: bool, side: float, painted: bool) -> WordTile:
	var made: WordTile = WordTile.new()
	made.solved = is_solved
	made.texture = PAINT[topic] if painted else HOLE
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.custom_minimum_size = Vector2.ONE * side
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


func _draw() -> void:
	if solved:
		var side: float = size.x * 0.62
		draw_texture_rect(TICK, Rect2((size - Vector2(side, side * 1.08)) / 2.0, Vector2.ONE * side), false)
