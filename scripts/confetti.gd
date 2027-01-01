class_name Confetti
extends Control
## Paper pieces that burst out and land on the results page. The burst follows
## the game's 0.4 second limit. The pieces rest for a moment, so there is time to
## see them, then drop and fade until the page is clear.

const PIECES: int = 90
const REST: float = 1.2
const COLOURS: Array[Color] = [Color("ff9ac6"), Color("8ede6f"), Color("8fcbff"), Color("cfb0ff"), Color("ffd257")]
# Where pieces may land: beside the title and summary, never on the words.
# (left, top, width, height), all as parts of our width. The page's text does not
# move down on a taller phone, so the height must not be used here.
const LANDING: Array[Rect2] = [
	Rect2(0.0, 0.0, 0.13, 0.17), Rect2(0.87, 0.0, 0.13, 0.17),
	Rect2(0.0, 0.18, 0.23, 0.16), Rect2(0.77, 0.18, 0.23, 0.16),
]

## 0 is the start of the burst, 1 is landed.
var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()

## 0 is resting on the page, 1 is gone.
var leaving: float = 0.0:
	set(value):
		leaving = value
		queue_redraw()

var pieces: Array[Dictionary] = []

var _burst: Tween


func throw() -> void:
	pieces.clear()
	for i: int in PIECES:
		var area: Rect2 = LANDING[i % LANDING.size()]
		pieces.append({
			"end": area.position + Vector2(randf(), randf()) * area.size,
			"turn": randf_range(-PI, PI),
			"size": Vector2(randf_range(14, 26), randf_range(9, 16)),
			"colour": COLOURS[i % COLOURS.size()],
		})
	if _burst != null:
		_burst.kill()
	progress = 0.0
	leaving = 0.0
	_burst = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_burst.tween_property(self, "progress", 1.0, TouchEffects.LONGEST)
	_burst.tween_property(self, "leaving", 1.0, TouchEffects.LONGEST).set_ease(Tween.EASE_IN).set_delay(REST)
	_burst.tween_callback(clear)


func clear() -> void:
	if _burst != null:
		_burst.kill()
	pieces.clear()
	queue_redraw()


func _draw() -> void:
	var start: Vector2 = Vector2(0.5, 0.18)
	for piece: Dictionary in pieces:
		var place: Vector2 = start.lerp(piece.end, progress)
		# An arc instead of a straight line, like something thrown.
		place.y += leaving * 0.1 - sin(progress * PI) * 0.12
		draw_set_transform(place * size.x, piece.turn + progress * TAU, Vector2.ONE)
		draw_rect(Rect2(-piece.size / 2.0, piece.size), Color(piece.colour, 1.0 - leaving))
