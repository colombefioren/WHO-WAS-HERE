extends Node
## The spoken lines: each is recorded ahead of time for its speaker and found by its words,
## so a line plays wherever it is written. Lines with no recording stay silent.
##
## tools/list_voice_lines.gd gathers every line, and tools/make_voices.py records them.

## Who is voiced. Paloma is not: her words and thoughts are read, as the player's own, and
## only the people she talks to are heard.
const VOICE_OF := {"BELL": "bell"}
var player := AudioStreamPlayer.new()


func _ready() -> void:
	player.bus = "Dialogue"
	add_child(player)


## The file a line is recorded in: the voice, then the start of a hash of the words.
static func key(speaker: String, words: String) -> String:
	return "%s_%s" % [VOICE_OF.get(speaker, "unvoiced"), words.strip_edges().md5_text().substr(0, 12)]


## Speaks a line, cutting off the one before. Returns how long it lasts, or 0 if unrecorded.
func speak(speaker: String, words: String) -> float:
	var path := "res://assets/voice/%s.ogg" % key(speaker, words)
	stop()
	if not ResourceLoader.exists(path):
		return 0.
	player.stream = load(path)
	player.play()
	return player.stream.get_length()


func stop() -> void:
	player.stop()
	player.stream = null


func speaking() -> bool:
	return player.playing
