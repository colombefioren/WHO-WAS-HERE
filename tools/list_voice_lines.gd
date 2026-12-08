extends SceneTree
## Lists every line that is spoken aloud, by speaker, for tools/make_voices.py to record.
## Lines that change at run time are listed in every form they can take: Bell's advice in
## place of {advice}, and each record named in "What about this?".
##
##     godot --headless --script tools/list_voice_lines.gd -- OUT.json

const Story = preload("res://scripts/investigation/ward_script.gd")
const chapter = preload("res://resources/listening_ward.tres")

var lines := {"bell": [], "paloma": []}


func _initialize() -> void:
	var advice: Array = Story.ADVICE.values()
	for key in chapter.leads:
		advice.append("%s %s" % [chapter.leads[key][0], chapter.leads[key][1]])
	for talk in Story.TALKS.values():
		for beat in talk.values():
			for line in beat.get("say", []):
				for words in expand(line[1], advice):
					add(line[0], words)
			for ask in beat.get("ask", []):
				add("PALOMA", ask[0])
	for chatter in Story.CHATTER.values():
		for line in chatter:
			add(line[0], line[1])
	add("PALOMA", "Tell me more about that.")
	for account in Story.TESTIMONY:
		add("", account.near)
		for said in account.statements:
			add("BELL", said.say)
			add("BELL", said.press)
	add("BELL", "And? That doesn't change what I just said, pet.")
	for reply in Story.REPLIES.values():
		add("BELL", reply[0])
		add("", reply[1])
	for id in chapter.entries:
		add("PALOMA", "What about this? " + chapter.entries[id][1] + ".")
		add("", chapter.entries[id][3])
	for doubt in Story.DOUBTS.values():
		add("", doubt[1])
	for item in Story.ITEMS.values():
		add("", item[2])
	for rule in Story.FITTINGS.values():
		add("", rule.need)
	for words in Story.WAKING:
		add("", words)
	add("", Story.PLAYBACK_END)
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	out.store_string(JSON.stringify(lines, "  "))
	out.close()
	print("bell %d, paloma %d" % [lines.bell.size(), lines.paloma.size()])
	quit()


func expand(words: String, advice: Array) -> Array:
	if not words.contains("{advice}"):
		return [words]
	return advice.map(func(a): return words.replace("{advice}", a))


func add(speaker: String, words: String) -> void:
	var voice := "bell" if speaker == "BELL" else "paloma"
	words = words.strip_edges()
	if not words.is_empty() and words not in lines[voice]:
		lines[voice].append(words)
