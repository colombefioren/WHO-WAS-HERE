extends "res://scripts/ui/satchel.gd"
## Talking with June Bell: through the intercom, the night desk hatch, or the walkie-talkie.
##
## A conversation plays over the room like a film's subtitles: bars close in at the top and
## bottom, the words come up in the lower left one line at a time as they are spoken, each
## under its speaker's name on a strip of tape, and Paloma's replies wait on the right.
## Paloma's question stays above the answer to it. Any key or a click hurries a line along.
const CHANNELS := {
	"intercom": "Observation 04    /    Wall intercom",
	"hatch": "Records    /    Night desk hatch",
	"radio": "Walkie-talkie    /    Channel 2",
	"power": "Walkie-talkie    /    Channel 2",
	"testimony": "Walkie-talkie    /    Channel 2",
}
## Each speaker's name in the transcript, the colour of the name and mark, and of the words.
const VOICES := {
	"BELL": ["JUNE BELL", Color("e8a77f"), Color("efe9dc")],
	"PALOMA": ["PALOMA", Color("8ccbc0"), Color("dbe8e4")],
}
const ASIDE := Color("aeb7af")
var talk_id := ""
var beat_id := ""
var transcript: Array = []
var visited: Array = []
## Where the newest exchange starts in the transcript.
var fresh := 0
## Which of Bell's statements is chosen while she gives her account.
var statement := 0
var choices: VBoxContainer
var choice_buttons: Array[Button] = []
var footer: HBoxContainer
## The lines of the newest exchange still to come up, each [label, speaker, words], and a
## count that tells a reveal in progress its screen has been replaced.
var revealing: Array = []
var reveal_token := 0
var hurry := false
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
		# A line with a condition is said only when it fits what Paloma has already done.
		if line.size() > 2 and not game.actions.holds(line[2]):
			continue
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
		choice("End the conversation", play, true)
	keys_line([["Esc", "Leave"]])
	settle()


## The conversation screen: the room stays in view between black bars, Bell's channel and
## name at the top left, the lines in the lower left and Paloma's choices on the right.
## Testimony and records fill more of the screen, as Paloma studies them.
func column_frame(id: String, channel: String, title: String, subtitle := "") -> void:
	clear(id)
	choice_buttons.clear()
	revealing.clear()
	reveal_token += 1
	game.voices.stop()
	var tall := id in ["testimony", "present"]
	var catcher := fill(screen, Color("03060624") if not tall else Color("03060699"))
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: hurry_lines())
	var fade := TextureRect.new()
	fade.texture = SHADE
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(fade)
	bounds(fade, 0, .0 if tall else .28, 1, 1)
	for edge in [[0., .06], [.955, 1.]]:
		var bar := ColorRect.new()
		bar.color = Color("020404")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(bar)
		bounds(bar, 0, edge[0], 1, edge[1])
	var titles := stack(screen, 0)
	bounds(titles, .05, .085, .6, .085)
	outline_label(kicker(titles, channel, PALE))
	outline_label(label(titles, title, SERIF, 28, BONE, true))
	if not subtitle.is_empty():
		outline_label(label(titles, subtitle, ITALIC, 18, GOLD, true))
	if tall:
		var tools := row(screen, 10)
		bounds(tools, .82, .08, .95, .08)
		tools.alignment = BoxContainer.ALIGNMENT_END
		tool_button(tools, "H", "Hint", func(): game.ui.hint())
	var scroll := ScrollContainer.new()
	screen.add_child(scroll)
	bounds(scroll, .06, .24 if tall else .6, .54 if tall else .5, .915)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if not tall else ScrollContainer.SCROLL_MODE_AUTO
	content = stack(scroll, 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Lines gather at the foot of the screen, like subtitles.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(gap)
	# Paloma's replies on the right, with the keys that work here just under them.
	var side := stack(screen, 14)
	bounds(side, .6, .915, .94, .915)
	side.grow_vertical = Control.GROW_DIRECTION_BEGIN
	choices = stack(side, 0)
	footer = row(side, 0)
	footer.modulate.a = .8
	newest = null


## Dark edging on words laid straight over the room, so they read against a lit wall.
func outline_label(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color("030606e0"))
	l.add_theme_constant_override("outline_size", 5)
	return l


## One line of the newest exchange: the speaker's name on tape over what they say, or, for
## what Paloma notices, italics without a name. Earlier exchanges are gone from the screen;
## their lines stay in the notebook and in the people pages. New lines wait to be revealed.
func entry(line: Array, new := true, _order := 0, big := false, tag := "") -> Control:
	var who: String = line[0]
	var box := stack(content, 3)
	var words: Label
	if VOICES.has(who):
		var voice: Array = VOICES[who]
		tape_label(box, voice[0] if tag.is_empty() else tag, 12)
		words = label(box, line[1], SERIF, 24 if big else 22, voice[2], true)
	else:
		words = label(box, line[1], ITALIC, 20, ASIDE, true)
	outline_label(words)
	if not new:
		box.hide()
	else:
		if newest == null:
			newest = box
		words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		words.visible_ratio = 0.
		# The speaker's name stays hidden with the words until their line begins; the
		# space is kept so the lines above don't jump.
		box.modulate.a = 0.
		revealing.append([words, who, line[1], box])
	return box


## A numbered reply on the right. Number keys pick it as well as the mouse.
func choice(words: String, fn: Callable, primary := false, parent: Control = null) -> Button:
	var line := row(choices if parent == null else parent, 6)
	if choice_buttons.size() < 9:
		keycap(line, str(choice_buttons.size() + 1))
	var b := button(line, words, fn, primary)
	b.add_theme_font_override("font", SERIF)
	b.add_theme_font_size_override("font_size", text_size(20))
	b.custom_minimum_size.y = 34
	b.add_theme_color_override("font_color", Color("e9c48f") if primary else Color("d3d6cc"))
	b.add_theme_color_override("font_outline_color", Color("030606e0"))
	b.add_theme_constant_override("outline_size", 5)
	if parent == null:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choice_buttons.append(b)
	return b


## The keys that work on this screen, under the choices: the number keys, then the rest.
func keys_line(rest: Array) -> void:
	var count := mini(choice_buttons.size(), 9)
	var pairs: Array = [["1" if count == 1 else "1–%d" % count, "Choose"]] if count > 0 else []
	key_hints(footer, pairs + [["Space", "Next line"]] + rest, DIM)


## Presses the numbered choice, if there is one. Returns whether a choice was made.
func pick(index: int) -> bool:
	if index < 0 or index >= mini(choice_buttons.size(), 9):
		return false
	var b := choice_buttons[index]
	if not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


## Once laid out, brings the newest lines up one at a time, each spoken as it types out,
## then shows Paloma's replies and puts the first under the cursor.
func settle() -> void:
	var token := reveal_token
	var scroll := content.get_parent() as ScrollContainer
	choices.modulate.a = 0. if not revealing.is_empty() else 1.
	await get_tree().process_frame
	await get_tree().process_frame
	for item in revealing.duplicate():
		if token != reveal_token:
			return
		if not is_instance_valid(item[0]):
			return
		var words: Label = item[0]
		var box := item[3] as Control
		hurry = false
		var spoken: float = game.voices.speak(item[1], item[2])
		box.visible = game.file.settings.subtitles or spoken <= 0.
		box.modulate.a = 1.
		if box.visible and is_instance_valid(scroll) and scroll.is_inside_tree():
			scroll.ensure_control_visible(words)
		var typing := clampf(item[2].length() / 46., .3, 4.)
		if spoken > 0.:
			typing = minf(typing, spoken * .85) if box.visible else 0.
		var clock := 0.
		while clock < typing and not hurry:
			await get_tree().process_frame
			if token != reveal_token or not is_instance_valid(words):
				return
			clock += get_process_delta_time()
			words.visible_ratio = clock / typing
		words.visible_ratio = 1.
		var rest := maxf(spoken - clock, 0.) + .35
		while rest > 0. and not hurry:
			await get_tree().process_frame
			if token != reveal_token:
				return
			rest -= get_process_delta_time()
		if hurry:
			game.voices.stop()
	if token != reveal_token:
		return
	revealing.clear()
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	if not is_instance_valid(choices):
		return
	var show := choices.create_tween()
	show.tween_property(choices, "modulate:a", 1., .25)
	if not choice_buttons.is_empty() and is_instance_valid(choice_buttons[0]) and choice_buttons[0].is_inside_tree():
		choice_buttons[0].grab_focus()


## Whether lines of the newest exchange are still coming up.
func lines_running() -> bool:
	return not revealing.is_empty()


## Finishes the line coming up now, and cuts its voice short, so the next one follows.
func hurry_lines() -> void:
	hurry = true


## A statement of Bell's on a paper card, numbered. The one Paloma is looking at lies flat
## and bright with a mark on its edge; any other can be clicked to look at it instead.
func statement_card(index: int, count: int, words: String, chosen: bool) -> Control:
	var card := PanelContainer.new()
	content.add_child(card)
	card.add_theme_stylebox_override("panel", paper_sheet(14))
	card.modulate = Color.WHITE if chosen else Color(.66, .64, .6)
	var col := stack(card, 4)
	var head := "Statement %d of %d" % [index + 1, count]
	kicker(col, ("▶  " + head + "  ·  looking at this one") if chosen else head, RUST if chosen else Color("6b5d4a"))
	label(col, "“%s”" % words, SERIF, 21 if chosen else 18, INK, true)
	if not chosen:
		var pick_me := card_button(card, func(): testify(index))
		pick_me.accessibility_name = "Statement %d" % (index + 1)
		pick_me.tooltip_text = "Look at this statement"
	return card


## What Paloma has already noticed does not fit Bell's story, as a torn note: the same
## lines her notebook keeps, so she does not have to remember them through the account.
func doubts_note() -> void:
	var noticed: Array = Story.DOUBTS.keys().filter(func(id): return game.file.stages.get("doubt_" + id))
	if noticed.is_empty():
		return
	var note := PanelContainer.new()
	content.add_child(note)
	note.add_theme_stylebox_override("panel", paper_sheet(12))
	note.modulate = Color(.9, .88, .82)
	var col := stack(note, 3)
	kicker(col, "What I've noticed doesn't fit", RUST)
	for id in noticed:
		label(col, "·  " + Story.DOUBTS[id][2], ITALIC, 16, INK, true)


## Bell's account of where Mara went. One of her statements is false. Paloma looks at one at
## a time, presses Bell on it, or shows her the record that proves it false. Bell's answer
## comes up under the statements, never between them.
func testify(index := statement, reply: Array = []) -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	var statements: Array = account.statements
	statement = clampi(index, 0, statements.size() - 1)
	var said: Dictionary = statements[statement]
	column_frame("testimony", CHANNELS.radio, account.title, "June Bell’s account. One of these statements is a lie.")
	outline_label(label(content, "Find the statement a record proves false, then show her that record.", ITALIC, 18, GOLD, true))
	doubts_note()
	for i in statements.size():
		var card := statement_card(i, statements.size(), statements[i].say, i == statement)
		if i == statement and reply.is_empty():
			newest = card
	for r in reply.size():
		entry(reply[r], true, r + 1)
	var number := statement + 1
	outline_label(kicker(choices, "Statement %d" % number, GOLD))
	choice("Show her a record that proves it false", present_list, true)
	choice("Ask her more about it", func(): testify(statement, [["PALOMA", "Tell me more about that."], ["BELL", said.press]]))
	if statement < statements.size() - 1:
		choice("Next statement", func(): testify(statement + 1))
	if statement > 0:
		choice("Previous statement", func(): testify(statement - 1))
	choice("Stop for now", play)
	keys_line([["H", "Hint"], ["Esc", "Stop"]])
	settle()


## A record from the notebook as an index card: its picture if it has one, what kind of
## record it is, its title and what it says, so it can be read against Bell's words without
## opening the notebook. A record Paloma has already found at odds with Bell is marked.
## Choosing the card holds the record up against her statement.
func record_card(parent: Control, id: String, doubt := "") -> Button:
	var record: Array = game.chapter.entries[id]
	var card := PanelContainer.new()
	parent.add_child(card)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", paper_sheet(14))
	var col := stack(card, 4)
	var path: String = RECORD_PICTURES.get(id, "res://assets/art/records/%s.jpg" % id if id in FORM_KEYS else "")
	if not path.is_empty():
		var thumb := TextureRect.new()
		thumb.texture = load(path)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.custom_minimum_size.y = 54
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(thumb)
	kicker(col, record[0], Color("8a5a3c"))
	label(col, record[1], SERIF, 18, INK, true)
	label(col, String(record[2]).replace("\n", "   ").strip_edges(), SANS, 13, Color("4a4036"), true)
	if not doubt.is_empty():
		label(col, "Doesn't fit: " + doubt, ITALIC, 14, RUST, true)
	var hold := card_button(card, func(): present(id))
	hold.accessibility_name = record[1]
	return hold


## The records Paloma can hold up against the statement she chose, the ones she already
## knows are at odds with Bell's story first.
func present_list() -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	column_frame("present", "Paloma’s notebook", "Which record proves statement %d false?" % (statement + 1))
	statement_card(statement, account.statements.size(), account.statements[statement].say, true)
	outline_label(label(content, "Read each record against her words. Choose the one that cannot be true if she is.", ITALIC, 18, ASIDE, true))
	var doubted := {}
	for id in Story.DOUBTS:
		if game.file.stages.get("doubt_" + id):
			doubted[Story.DOUBTS[id][3]] = Story.DOUBTS[id][2]
	var order: Array = game.file.evidence.filter(func(id): return doubted.has(id))
	order += game.file.evidence.filter(func(id): return not doubted.has(id))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	content.add_child(grid)
	var first: Button = null
	for id in order:
		var card := record_card(grid, id, doubted.get(id, ""))
		if first == null:
			first = card
	choice("Back to her statements", func(): testify())
	keys_line([["Esc", "Back"]])
	var scroll := content.get_parent() as ScrollContainer
	await get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		scroll.scroll_vertical = 0
	if is_instance_valid(first) and first.is_inside_tree():
		first.grab_focus()


## Holds a record up against Bell's statement: either it breaks her story, or she brushes it off.
func present(id: String) -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	var said: Dictionary = account.statements[statement]
	if id in said.get("breaks", []):
		talk("testimony", account.broken[id])
		return
	var named: String = game.chapter.entries[id][1]
	var answer: Array = Story.REPLIES.get(id, Story.REPLIES[""])
	var thought: String = answer[1]
	if account.statements.any(func(other): return id in other.get("breaks", [])):
		answer = ["And? That doesn't change what I just said, pet."]
		thought = account.near
	testify(statement, [["PALOMA", "What about this? " + named + "."], ["BELL", answer[0]], ["", thought]])
