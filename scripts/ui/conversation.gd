extends "res://scripts/ui/satchel.gd"
## Talking with June Bell: through the intercom, the night desk hatch, or the walkie-talkie.
const CHANNELS := {
	"intercom": "OBSERVATION 04    /    WALL INTERCOM",
	"hatch": "RECORDS    /    NIGHT DESK HATCH",
	"radio": "WALKIE-TALKIE    /    CHANNEL 2",
	"power": "WALKIE-TALKIE    /    CHANNEL 2",
}
var talk_id := ""
var beat_id := ""
var transcript: Array = []
var visited: Array = []


## Opens a conversation at a beat, or continues the one in progress.
func talk(id: String, beat := "open") -> void:
	if id != talk_id or beat == "open" or mode != "talk":
		transcript.clear()
		visited.clear()
	talk_id = id
	beat_id = beat
	visited.append(beat)
	var step: Dictionary = Story.TALKS[id][beat]
	var spoken := false
	for line in step.get("say", []):
		var words: String = line[1].replace("{advice}", game.advice())
		transcript.append([line[0], words])
		spoken = spoken or line[0] == "BELL"
	if spoken and id in ["radio", "power"]:
		game.sound.play("squelch", "Dialogue", -9)
	if step.has("do"):
		game.actions.effect(step.do)
	show_talk(step)


func show_talk(step: Dictionary) -> void:
	frame("talk", CHANNELS[talk_id], "June Bell", play)
	var last: Control
	for line in transcript:
		match line[0]:
			"BELL":
				var said := stack(content, 0)
				label(said, "BELL", MONO, 14, GOLD)
				last = label(said, line[1], SERIF, 26, BONE, true)
			"PALOMA":
				last = label(content, "Me:   " + line[1], ITALIC, 25, PALE, true)
			_:
				last = label(content, line[1], ITALIC, 22, DIM, true)
	rule(content, RUST)
	var choices := 0
	for ask in step.get("ask", []):
		var next: String = ask[1]
		if next in visited or (ask.size() > 2 and not game.actions.holds(ask[2])):
			continue
		button(content, ask[0], func(): talk(talk_id, next), choices == 0)
		choices += 1
	if step.has("then"):
		button(content, "Go on", func(): talk(talk_id, step.then), true)
	elif choices == 0:
		button(content, "End  [Esc]", play, true)
	var scroll := content.get_parent() as ScrollContainer
	var first: Button = null
	for n in content.get_children():
		if n is Button:
			first = n
			break
	# Once laid out, show the newest line and put the first choice under the cursor.
	var settle := func():
		if is_instance_valid(last) and last.is_inside_tree():
			scroll.ensure_control_visible(last)
		if is_instance_valid(first) and first.is_inside_tree():
			first.grab_focus()
	settle.call_deferred()
