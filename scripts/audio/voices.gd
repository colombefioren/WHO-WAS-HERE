extends Node
## The spoken lines: each is recorded ahead of time for its speaker and found by its words,
## so a line plays wherever it is written. Lines with no recording stay silent.
##
## tools/list_voice_lines.gd gathers every line, and tools/make_voices.py records them.

## Which voice speaks for whom. Narration in a conversation, and Paloma's thoughts, are
## Paloma's own voice.
const VOICE_OF := {"BELL": "bell", "PALOMA": "paloma", "": "paloma"}
var player := AudioStreamPlayer.new()


func _ready() -> void:
	player.bus = "Dialogue"
	add_child(player)


## The file a line is recorded in: the voice, then the start of a hash of the words.
static func key(speaker: String, words: String) -> String:
	return "%s_%s" % [VOICE_OF.get(speaker, "paloma"), words.strip_edges().md5_text().substr(0, 12)]


## Speaks a line, cutting off the one before. Returns how long it lasts, or 0 if unrecorded.
func speak(speaker: String, words: String) -> float:
	var path := "res://assets/voice/%s.ogg" % key(speaker, words)
	if not ResourceLoader.exists(path):
		player.stop()
		return 0.
	player.stream = load(path)
	player.play()
	return player.stream.get_length()


## How long a line lasts when spoken, or 0 if it was never recorded.
func length(speaker: String, words: String) -> float:
	var path := "res://assets/voice/%s.ogg" % key(speaker, words)
	return (load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 0.


func stop() -> void:
	player.stop()


func speaking() -> bool:
	return player.playing
