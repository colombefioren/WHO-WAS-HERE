extends "res://scripts/ui/satchel.gd"
## Talking with June Bell: through the intercom, the night desk hatch, or the walkie-talkie.
##
## Conversations sit in a column on the right, so the room stays in view on the left. The
## column reads like a transcript: every line is tagged with who said it, Paloma's own
## choices included, and the newest exchange is bright while older lines fade back.
const CHANNELS := {
	"intercom": "OBSERVATION 04    /    WALL INTERCOM",
	"hatch": "RECORDS    /    NIGHT DESK HATCH",
	"radio": "WALKIE-TALKIE    /    CHANNEL 2",
	"power": "WALKIE-TALKIE    /    CHANNEL 2",
	"testimony": "WALKIE-TALKIE    /    CHANNEL 2",
}
## Each speaker's name in the transcript, the colour of the name and mark, and of the words.
const VOICES := {
	"BELL": ["JUNE BELL", Color("d2af83"), Color("e8e4d5")],
	"PALOMA": ["PALOMA", Color("8fbfb8"), Color("d4e2de")],
}
const ASIDE := Color("a7aea4")
var talk_id := ""
var beat_id := ""
var transcript: Array = []
var visited: Array = []
## Where the newest exchange starts in the transcript.
var fresh := 0
## Which of Bell's statements is on screen while she gives her account.
var statement := 0
var choices: VBoxContainer
var choice_buttons: Array[Button] = []
var footer: Label
## The first line of the newest exchange, which the transcript scrolls to.
var newest: Control


## Opens a conversation at a beat, or continues the one in progress. When Paloma chose a
## line to say, it goes into the transcript first, so her question stays above the answer.
func talk(id: String, beat := "open", said := "") -> void:
	if id != talk_id or beat == "open" or mode != "talk":
		transcript.clear()
		visited.clear()
		fresh = 0
	talk_id = id
	var start := transcript.size()
	if not said.is_empty():
		transcript.append(["PALOMA", said])
	var step := enter(beat)
	# A beat that only offers questions joins the answer before it, so both show together.
	while step.has("then") and not step.has("ask") and Story.TALKS[id][step.then].get("say", []).is_empty():
		step = enter(step.then)
	if transcript.size() > start:
		fresh = start
	show_talk(step)


## Adds a beat's lines to the transcript and applies what it changes in the game.
func enter(beat: String) -> Dictionary:
	beat_id = beat
	visited.append(beat)
	var step: Dictionary = Story.TALKS[talk_id][beat]
	var spoken := false
	for line in step.get("say", []):
		var words: String = line[1].replace("{advice}", game.advice())
		transcript.append([line[0], words])
		spoken = spoken or line[0] == "BELL"
	if spoken and CHANNELS[talk_id] == CHANNELS.radio:
		game.sound.play("squelch", "Dialogue", -9)
	if step.has("do"):
		game.actions.effect(step.do)
	return step


func show_talk(step: Dictionary) -> void:
	column_frame("talk", CHANNELS[talk_id], "June Bell", "Night nurse")
	for i in transcript.size():
		entry(transcript[i], i >= fresh, i - fresh)
	for ask in step.get("ask", []):
		var next: String = ask[1]
		if next in visited or (ask.size() > 2 and not game.actions.holds(ask[2])):
			continue
		var words: String = ask[0]
		choice(words, func(): talk(talk_id, next, words), choice_buttons.is_empty())
	if step.has("then"):
		choice("Go on", func(): talk(talk_id, step.then), true)
	elif step.has("testify"):
		choice("Go on", func(): testify(0), true)
	elif choice_buttons.is_empty():
		choice("End  [Esc]", play, true)
	keys_line("Esc  Leave")
	settle()


## The conversation screen: the room dimmed on the left, a transcript column on the right
## with the speaker's name at the top and Paloma's choices pinned under the transcript.
func column_frame(id: String, kicker: String, title: String, subtitle := "") -> void:
	clear(id)
	choice_buttons.clear()
	fill(screen, Color("04070730"))
	var wash := Gradient.new()
	wash.offsets = PackedFloat32Array([0., .3, 1.])
	wash.colors = PackedColorArray([Color("06090900"), Color("060909d6"), Color("060909f2")])
	var shade := GradientTexture2D.new()
	shade.gradient = wash
	shade.fill_to = Vector2(1, 0)
	var side := TextureRect.new()
	side.texture = shade
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(side)
	bounds(side, .4, 0, 1, 1)
	var column := stack(screen, 8)
	bounds(column, .545, .05, .955, .955)
	newest = null
	var heading := row(column, 12)
	var tag := label(heading, kicker.replace("    ", "  "), MONO, 13, DIM)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if id in ["testimony", "present"]:
		button(heading, "Hint  [H]", func(): game.ui.hint())
	# A short note sits beside the name; a longer one gets its own line under it.
	var beside := subtitle.length() <= 16 and title.length() <= 18
	var top := row(column, 14)
	var name_label := label(top, title, SERIF, 38, BONE, not beside)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not beside else Control.SIZE_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_END
	if not subtitle.is_empty():
		var note := label(top if beside else column, subtitle, ITALIC, 20, GOLD, true)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.size_flags_vertical = Control.SIZE_SHRINK_END
	rule(column, RUST)
	var scroll := ScrollContainer.new()
	column.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content = stack(scroll, 16)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Lines gather at the bottom of the column, next to the choices, like a conversation.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(gap)
	rule(column, Color("4b3d33"))
	choices = stack(column, 2)
	footer = label(column, "", MONO, 13, DIM)


## One line of the transcript. Spoken lines carry the speaker's name and a coloured mark;
## what Paloma notices or thinks is set in italics without a name. Older lines fade back,
## and new ones come up one after another.
func entry(line: Array, new := true, order := 0, big := false, tag := "") -> Control:
	var who: String = line[0]
	var box := PanelContainer.new()
	content.add_child(box)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := StyleBoxFlat.new()
	mark.bg_color = Color.TRANSPARENT
	mark.content_margin_left = 18
	mark.content_margin_top = 2
	mark.content_margin_bottom = 2
	var col := stack(box, 4)
	if VOICES.has(who):
		var voice: Array = VOICES[who]
		mark.border_color = voice[1]
		mark.border_width_left = 3
		label(col, voice[0] if tag.is_empty() else tag, MONO, 14, voice[1])
		label(col, line[1], SERIF, 29 if big else 25, voice[2], true)
	else:
		label(col, line[1], ITALIC, 22, ASIDE, true)
	box.add_theme_stylebox_override("panel", mark)
	if not new:
		box.modulate.a = .45
	else:
		if newest == null:
			newest = box
		box.modulate.a = 0.
		var rise := box.create_tween()
		rise.tween_interval(.12 * maxi(order, 0))
		rise.tween_property(box, "modulate:a", 1., .35)
	return box


## A numbered choice under the transcript. Number keys pick it as well as the mouse.
func choice(words: String, fn: Callable, primary := false, parent: Control = null) -> Button:
	var line := row(choices if parent == null else parent, 10)
	var number := label(line, str(choice_buttons.size() + 1) if choice_buttons.size() < 9 else "", MONO, 16, GOLD)
	number.custom_minimum_size.x = 18
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var b := button(line, words, fn, primary)
	if parent == null:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choice_buttons.append(b)
	return b


## The keys that work on this screen, under the choices.
func keys_line(rest: String) -> void:
	var count := mini(choice_buttons.size(), 9)
	footer.text = ("1   Choose" if count == 1 else "1–%d   Choose" % count) + "        " + rest


## Presses the numbered choice, if there is one. Returns whether a choice was made.
func pick(index: int) -> bool:
	if index < 0 or index >= mini(choice_buttons.size(), 9):
		return false
	var b := choice_buttons[index]
	if not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


## Once laid out, scrolls so the newest exchange starts at the top of the transcript, or
## shows the end if it all fits, and puts the first choice under the cursor.
func settle() -> void:
	var scroll := content.get_parent() as ScrollContainer
	var first: Button = choice_buttons[0] if not choice_buttons.is_empty() else null
	var start := newest
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		var end := int(scroll.get_v_scroll_bar().max_value - scroll.size.y)
		var top := end
		if is_instance_valid(start):
			top = mini(end, int(start.position.y) - 6)
		scroll.scroll_vertical = maxi(top, 0)
	if is_instance_valid(first) and first.is_inside_tree():
		first.grab_focus()


## Bell's account of where Mara went, one statement at a time. Paloma can press her for more,
## or hold a record from her notebook up against the statement on screen.
func testify(index := statement, reply: Array = []) -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	var statements: Array = account.statements
	statement = clampi(index, 0, statements.size() - 1)
	var said: Dictionary = statements[statement]
	column_frame("testimony", CHANNELS.radio, account.title, "June Bell’s account. Press her, or prove a statement wrong.")
	for i in statements.size():
		var current := i == statement
		var line := ["BELL", ("“%s”" % statements[i].say) if current else statements[i].say]
		var tag := "JUNE BELL    ·    STATEMENT %d OF %d" % [i + 1, statements.size()] if current else "STATEMENT %d" % (i + 1)
		var shown := entry(line, current, 0, current, tag)
		if not current:
			shown.modulate.a = .38
		if current:
			for r in reply.size():
				entry(reply[r], true, r + 1)
	choice("Press her: “Tell me more about that.”", func(): testify(statement, [["PALOMA", "Tell me more about that."], ["BELL", said.press]]), reply.is_empty())
	choice("Present a record from my notebook", present_list, not reply.is_empty())
	var steps := row(choices, 18)
	if statement > 0:
		choice("Previous statement", func(): testify(statement - 1), false, steps)
	if statement < statements.size() - 1:
		choice("Next statement", func(): testify(statement + 1), false, steps)
	choice("Stop for now  [Esc]", play)
	keys_line("H   Hint        Esc   Stop")
	settle()


## The records Paloma can hold up against the statement Bell has just made.
func present_list() -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	column_frame("present", "PALOMA    /    NOTEBOOK", "Which record proves her wrong?")
	entry(["BELL", "“" + account.statements[statement].say + "”"], true, 0, true, "JUNE BELL    ·    STATEMENT %d" % (statement + 1))
	for id in game.file.evidence:
		var record: Array = game.chapter.entries[id]
		var b := button(content, record[1] + "    ·    " + record[0].capitalize(), func(): present(id))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choice("Back to her statement  [Esc]", func(): testify())
	keys_line("Esc   Back")
	var scroll := content.get_parent() as ScrollContainer
	var first: Button = null
	for n in content.get_children():
		if n is Button:
			first = n
			break
	await get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		scroll.scroll_vertical = 0
	if is_instance_valid(first) and first.is_inside_tree():
		first.grab_focus()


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
