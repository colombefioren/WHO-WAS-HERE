extends SceneTree
## Lists every line June Bell speaks, in the order the story reaches them, for
## tools/make_voices.py to record. Paloma is not voiced. Lines that change at run time are
## listed in every form they can take, such as Bell's advice in place of {advice}.
##
##     godot --headless --script tools/list_voice_lines.gd -- OUT.json

const Story = preload("res://scripts/investigation/ward_script.gd")
const chapter = preload("res://resources/listening_ward.tres")

var lines := {"bell": []}


func _initialize() -> void:
	var advice: Array = Story.ADVICE.values()
	for key in chapter.leads:
		advice.append("%s %s" % [chapter.leads[key][0], chapter.leads[key][1]])
	for talk in Story.TALKS.values():
		for beat in talk.values():
			for line in beat.get("say", []):
				for words in expand(line[1], advice):
					add(line[0], words)
	for chatter in Story.CHATTER.values():
		for line in chatter:
			add(line[0], line[1])
	for account in Story.TESTIMONY:
		for said in account.statements:
			add("BELL", said.say)
			add("BELL", said.press)
	add("BELL", "And? That doesn't change what I just said, pet.")
	for reply in Story.REPLIES.values():
		add("BELL", reply[0])
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	out.store_string(JSON.stringify(lines, "  "))
	out.close()
	print("bell %d" % lines.bell.size())
	quit()


func expand(words: String, advice: Array) -> Array:
	if not words.contains("{advice}"):
		return [words]
	return advice.map(func(a): return words.replace("{advice}", a))


func add(speaker: String, words: String) -> void:
	words = words.strip_edges()
	if speaker == "BELL" and not words.is_empty() and words not in lines.bell:
		lines.bell.append(words)
