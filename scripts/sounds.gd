class_name Sounds
extends Node
## Plays the game's sounds and remembers whether the player muted them.
## It sits first in the main scene; any script can call Sounds.play("letter").

## Tests point this at another file, so they cannot change the real setting.
static var settings_path: String = "user://settings.cfg"
static var muted: bool = false
## The last sound that really played, so tests can check without listening.
static var last_played: String = ""

const CLIPS: Dictionary = {
	"tap": preload("res://sounds/tap.wav"),
	"letter": preload("res://sounds/letter.wav"),
	"delete": preload("res://sounds/delete.wav"),
	"button": preload("res://sounds/button.wav"),
	"wrong": preload("res://sounds/wrong.wav"),
	"solved": preload("res://sounds/solved.wav"),
	"hint": preload("res://sounds/hint.wav"),
	"rustle": preload("res://sounds/rustle.wav"),
	"finish": preload("res://sounds/finish.wav"),
}

static var _players: Dictionary = {}


static func play(clip: String) -> void:
	if muted or not _players.has(clip):
		return
	last_played = clip
	_players[clip].play()


static func set_muted(value: bool) -> void:
	muted = value
	if muted:
		for clip: String in _players:
			_players[clip].stop()
	var settings: ConfigFile = ConfigFile.new()
	settings.set_value("sound", "muted", muted)
	if settings.save(settings_path) != OK:
		push_warning("The sound setting could not be saved.")


func _enter_tree() -> void:
	var settings: ConfigFile = ConfigFile.new()
	settings.load(settings_path)
	var saved: Variant = settings.get_value("sound", "muted", false)
	muted = saved is bool and saved
	for clip: String in CLIPS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = CLIPS[clip]
		# Fast typing overlaps sounds instead of cutting each one off.
		player.max_polyphony = 4
		add_child(player)
		_players[clip] = player
	# Every button clicks, including ones made later, such as puzzle cards.
	get_tree().node_added.connect(_give_click)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_give_click)
	_players.clear()


func _give_click(node: Node) -> void:
	# These have their own sound.
	if node is Button and not node.theme_type_variation in ["KeyButton", "DeleteButton"] and node.name != "HintButton":
		if not node.pressed.is_connected(_click):
			node.pressed.connect(_click)


func _click() -> void:
	play("button")
