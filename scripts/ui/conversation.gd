extends "res://scripts/ui/satchel.gd"
## Talking with June Bell: through the intercom, the night desk hatch, or the walkie-talkie.
const CHANNELS := {
	"intercom": "OBSERVATION 04    /    WALL INTERCOM",
	"hatch": "RECORDS    /    NIGHT DESK HATCH",
	"radio": "WALKIE-TALKIE    /    CHANNEL 2",
	"power": "WALKIE-TALKIE    /    CHANNEL 2",
	"testimony": "WALKIE-TALKIE    /    CHANNEL 2",
}
var talk_id := ""
var beat_id := ""
var transcript: Array = []
var visited: Array = []
## Which of Bell's statements is on screen while she gives her account.
var statement := 0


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
	if spoken and CHANNELS[id] == CHANNELS.radio:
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
	elif step.has("testify"):
		button(content, "Go on", func(): testify(0), true)
	elif choices == 0:
		button(content, "End  [Esc]", play, true)
	settle(last)


## Once laid out, shows the newest line and puts the first choice under the cursor.
func settle(last: Control) -> void:
	var scroll := content.get_parent() as ScrollContainer
	var first: Button = null
	for n in content.get_children():
		if n is Button:
			first = n
			break
	var show := func():
		if is_instance_valid(last) and last.is_inside_tree():
			scroll.ensure_control_visible(last)
		if is_instance_valid(first) and first.is_inside_tree():
			first.grab_focus()
	show.call_deferred()


## Bell's account of where Mara went, one statement at a time. Paloma can press her for more,
## or hold a record from her notebook up against the statement on screen.
func testify(index := statement, reply: Array = []) -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	var statements: Array = account.statements
	statement = clampi(index, 0, statements.size() - 1)
	var said: Dictionary = statements[statement]
	frame("testimony", CHANNELS.radio, account.title, play)
	label(content, "JUNE BELL    /    STATEMENT %d OF %d" % [statement + 1, statements.size()], MONO, 14, GOLD)
	var last := label(content, "“" + said.say + "”", SERIF, 30, BONE, true)
	for line in reply:
		match line[0]:
			"BELL":
				last = label(content, "Bell:   " + line[1], SERIF, 25, BONE, true)
			"PALOMA":
				last = label(content, "Me:   " + line[1], ITALIC, 24, PALE, true)
			_:
				last = label(content, line[1], ITALIC, 23, GOLD, true)
	rule(content, RUST)
	button(content, "Press her: “Tell me more about that.”", func(): testify(statement, [["BELL", said.press]]), reply.is_empty())
	button(content, "Present a record from my notebook", present_list, not reply.is_empty())
	var steps := row(content)
	if statement > 0:
		button(steps, "Previous statement", func(): testify(statement - 1))
	if statement < statements.size() - 1:
		button(steps, "Next statement", func(): testify(statement + 1))
	button(content, "Stop for now  [Esc]", play)
	settle(last)


## The records Paloma can hold up against the statement Bell has just made.
func present_list() -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	frame("present", "PALOMA    /    NOTEBOOK", "Which record proves her wrong?", func(): testify())
	label(content, "“" + account.statements[statement].say + "”", ITALIC, 24, PALE, true)
	rule(content, RUST)
	for id in game.file.evidence:
		var record: Array = game.chapter.entries[id]
		button(content, record[1] + "    ·    " + record[0].capitalize(), func(): present(id))
	button(content, "Back to her statement  [Esc]", func(): testify())
	settle(null)


## Holds a record up against Bell's statement: either it breaks her story, or she brushes it off.
func present(id: String) -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	var said: Dictionary = account.statements[statement]
	if said.get("breaks", "") == id:
		talk("testimony", account.broken)
		return
	var named: String = game.chapter.entries[id][1]
	var answer: Array = Story.REPLIES.get(id, Story.REPLIES[""])
	var thought: String = answer[1]
	if account.statements.any(func(other): return other.get("breaks", "") == id):
		answer = ["And? That doesn't change what I just said, pet."]
		thought = account.near
	testify(statement, [["PALOMA", "What about this? " + named + "."], ["BELL", answer[0]], ["", thought]])
