class_name PuzzleLoader
extends RefCounted
## Reads puzzle files. It only ever reads them, so puzzle data cannot change.

const FOLDER: String = "res://puzzles/"


## Returns good puzzles (newest first) and a message for each bad file, so one
## broken file never hides the others.
static func load_all(folder: String = FOLDER) -> Dictionary:
	var puzzles: Array[Dictionary] = []
	var errors: Array[String] = []
	var files: PackedStringArray = DirAccess.get_files_at(folder)
	for file_name: String in files:
		if file_name.get_extension().to_lower() != "json":
			continue
		var data: Variant = _read_json(folder.path_join(file_name))
		var problem: String = PuzzleRules.find_problem(data)
		if problem == "":
			puzzles.append(data)
		else:
			errors.append("Sorry, %s can't be opened: %s." % [file_name, problem])
	# Dates are written year-month-day, so sorting the text also sorts the dates.
	puzzles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.news_date > b.news_date)
	return {"puzzles": puzzles, "errors": errors}


static func _read_json(path: String) -> Variant:
	# JSON.new().parse() reports a mistake quietly; JSON.parse_string() would log an engine error.
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return json.data
