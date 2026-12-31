class_name CellView
extends Control
## One square: a hole in the board, or a wooden tile once it has a letter.
## It draws itself, so everything keeps its proportions at any screen size.

signal tapped

const HOLE: Texture2D = preload("res://art/hole.png")
const HOLE_IN_WORD: Texture2D = preload("res://art/hole_word.png")
const TILE: Texture2D = preload("res://art/tile_wood.png")
const POP_TIME: float = 0.18
const SHAKE_TIME: float = 0.32
const HOP_TIME: float = 0.16

var letter: String = ""
var number: int = 0
var is_gap: bool = true
var in_word: bool = false
var is_current: bool = false
## "" until a solved word covers this square.
var topic: String = ""
var ticked: bool = false
## 1 is normal size. Only the drawing grows, so the tap area never moves.
var zoom: float = 1.0:
	set(value):
		zoom = value
		queue_redraw()

## Sideways movement of the drawing only, as a part of the square's width.
var slide: float = 0.0:
	set(value):
		slide = value
		queue_redraw()

## Upward jump of the drawing only, as a part of the square's height.
var hop: float = 0.0:
	set(value):
		hop = value
		queue_redraw()

# What is painted right now. During a wave this waits for the wave to arrive.
var _shown_topic: String = ""
var _is_newly_painted: bool = false
var _pop: Tween
var _wave: Tween
var _shake: Tween


func setup(gap: bool, clue_number: int) -> void:
	is_gap = gap
	number = clue_number
	letter = ""
	topic = ""
	ticked = false
	_shown_topic = ""
	hop = 0.0
	if _wave != null:
		_wave.kill()
	queue_redraw()


func update_state(new_letter: String, highlighted: bool, current: bool) -> void:
	var landed: bool = new_letter != "" and new_letter != letter
	letter = new_letter
	in_word = highlighted
	is_current = current
	# The outlined square is drawn last, so its neighbours cannot cover the outline.
	z_index = 1 if current else 0
	if landed:
		_play_pop(1.3)
	queue_redraw()


func paint(new_topic: String, tick: bool) -> void:
	# Only on a change: typing during a wave refreshes the grid, and must not
	# paint squares that the wave has not reached yet.
	_is_newly_painted = new_topic != "" and topic == ""
	if new_topic != topic:
		_shown_topic = new_topic
	topic = new_topic
	ticked = tick
	queue_redraw()


## One square's part in a wave: wait, turn to the topic colour, hop.
func ride_wave(delay: float) -> void:
	if _wave != null:
		_wave.kill()
	if _is_newly_painted:
		_shown_topic = ""
	_wave = create_tween().set_trans(Tween.TRANS_SINE)
	_wave.tween_interval(delay)
	_wave.tween_callback(func() -> void: _shown_topic = topic)
	_wave.tween_property(self, "hop", 0.24, HOP_TIME / 2.0).set_ease(Tween.EASE_OUT)
	_wave.tween_property(self, "hop", 0.0, HOP_TIME / 2.0).set_ease(Tween.EASE_IN)


## A gentle "not quite" when a full word is wrong.
func shake() -> void:
	if _shake != null:
		_shake.kill()
	_shake = create_tween().set_trans(Tween.TRANS_SINE)
	for place: float in [0.09, -0.09, 0.05, 0.0]:
		_shake.tween_property(self, "slide", place, SHAKE_TIME / 4.0)


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()
		if not is_gap:
			_play_pop(0.86)


func _play_pop(from: float) -> void:
	if _pop != null:
		_pop.kill()
	zoom = from
	_pop = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop.tween_property(self, "zoom", 1.0, POP_TIME)


func _draw() -> void:
	# Containers can ask for a drawing before they have given us any room.
	if is_gap or size.x < 8.0 or size.y < 8.0:
		return
	draw_set_transform(size * (1.0 - zoom) / 2.0 + Vector2(size.x * slide, -size.y * hop), 0.0, Vector2.ONE * zoom)
	var area: Rect2 = Rect2(Vector2.ZERO, size)
	var has_tile: bool = letter != ""
	var empty: Texture2D = HOLE_IN_WORD if in_word else HOLE
	var tile: Texture2D = TILE if _shown_topic == "" else WordTile.PAINT[_shown_topic]
	draw_texture_rect(tile if has_tile else empty, area, false)
	if in_word:
		_draw_outline(area)
	var font: Font = get_theme_default_font()
	if number > 0:
		var on_dark: bool = not has_tile and not in_word
		draw_string(font, Vector2(size.x * 0.12, size.y * 0.36), str(number),
				HORIZONTAL_ALIGNMENT_LEFT, -1, int(size.y * 0.27),
				Palette.CREAM if on_dark else Palette.INK)
	if has_tile:
		draw_string(font, Vector2(size.x * 0.05, size.y * 0.76), letter,
				HORIZONTAL_ALIGNMENT_CENTER, size.x, int(size.y * 0.62), Palette.INK)
	if ticked and _shown_topic != "":
		var side: float = size.x * 0.34
		draw_texture_rect(WordTile.TICK, Rect2(size.x - side, 0.0, side, side), false)


## Thin gold for the word; thick dark and white for the current square, so it
## stands out by shape and not only by colour.
func _draw_outline(area: Rect2) -> void:
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.set_corner_radius_all(int(size.x * 0.17))
	line.border_color = Palette.INK if is_current else Color("ffd257")
	line.set_border_width_all(11 if is_current else 5)
	draw_style_box(line, area.grow(3.0))
	if is_current:
		line.border_color = Palette.OUTLINE
		line.set_border_width_all(7)
		draw_style_box(line, area.grow(5.0))
