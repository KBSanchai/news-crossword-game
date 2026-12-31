class_name SaveStore
extends RefCounted
## Keeps the player's progress in one small file on their own device.
## Puzzle files are never written to.

## Tests point this at another file, so they cannot touch real progress.
static var path: String = "user://progress.json"


static func read(puzzle: Dictionary) -> Dictionary:
	var progress: Variant = _read_all().get(_key(puzzle))
	return progress if progress is Dictionary else {}


static func write(puzzle: Dictionary, progress: Dictionary) -> void:
	var everything: Dictionary = _read_all()
	everything[_key(puzzle)] = progress
	# Write a second file, then swap: if the phone dies halfway, the old save survives.
	var draft: String = path + ".new"
	var file: FileAccess = FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		push_warning("Progress could not be saved: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(everything))
	file.close()
	var problem: Error = DirAccess.rename_absolute(draft, path)
	if problem != OK:
		push_warning("Progress could not be saved: %s" % error_string(problem))


## The grid is part of the key. If a puzzle is made again under the same name,
## old letters must not appear in the new grid.
static func _key(puzzle: Dictionary) -> String:
	return "%s %s %s" % [puzzle.news_date, puzzle.puzzle_id, "".join(puzzle.grid).md5_text()]


static func _read_all() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data
