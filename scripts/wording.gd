class_name Wording
extends RefCounted
## Turns data into words a player can read, the same way on every screen.

const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June",
		"July", "August", "September", "October", "November", "December"]


static func date(text: String) -> String:
	var parts: PackedStringArray = text.split("-")
	return "%d %s %s" % [parts[2].to_int(), MONTHS[parts[1].to_int() - 1], parts[0]]


static func time(seconds: float) -> String:
	var whole: int = int(seconds)
	if whole >= 3600:
		return "%d:%02d:%02d" % [whole / 3600, whole / 60 % 60, whole % 60]
	return "%d:%02d" % [whole / 60, whole % 60]


static func hints(count: int) -> String:
	return "no hints" if count == 0 else "1 hint" if count == 1 else "%d hints" % count


static func is_test(puzzle: Dictionary) -> bool:
	return puzzle.puzzle_id.begins_with("TEST")
