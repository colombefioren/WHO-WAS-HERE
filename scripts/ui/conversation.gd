extends "res://scripts/ui/satchel.gd"
## Talking with June Bell: through the intercom, the night desk hatch, or the walkie-talkie.
##
## Conversations sit on a solid panel on the right, so the room stays in view on the left.
## The panel reads like a transcript: every line is tagged with who said it, Paloma's own
## choices included, and the newest exchange is bright while older lines step back.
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
## Records with a picture of their own to show on their index card.
const RECORD_PICTURES := {
	"photo": "res://assets/art/breakfast.png",
	"drawing": "res://assets/art/house-drawing.png",
}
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
		choice("End the conversation", play, true)
	keys_line([["Esc", "Leave"]])
	settle()


## The conversation screen: the room dimmed on the left, and on the right a solid panel with
## who is speaking at the top, the transcript, and Paloma's choices pinned under it.
func column_frame(id: String, channel: String, title: String, subtitle := "") -> void:
	clear(id)
	choice_buttons.clear()
	fill(screen, Color("04070738"))
	var panel := PanelContainer.new()
	screen.add_child(panel)
	bounds(panel, .5, 0, 1, 1)
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color(PANEL, 1.)
	sheet.border_color = EDGE
	sheet.border_width_left = 1
	sheet.content_margin_left = 36
	sheet.content_margin_right = 36
	sheet.content_margin_top = 30
	sheet.content_margin_bottom = 24
	sheet.shadow_color = Color(0, 0, 0, .55)
	sheet.shadow_size = 40
	panel.add_theme_stylebox_override("panel", sheet)
	var column := stack(panel, 12)
	newest = null
	var heading := row(column, 12)
	var titles := stack(heading, 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kicker(titles, channel, DIM)
	label(titles, title, SERIF, 38, BONE, true)
	if not subtitle.is_empty():
		label(titles, subtitle, ITALIC, 22, GOLD, true)
	if id in ["testimony", "present"]:
		var tools := row(heading, 10)
		tools.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		tool_button(tools, "H", "Hint", func(): game.ui.hint())
	rule(column)
	var scroll := ScrollContainer.new()
	column.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content = stack(scroll, 18)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Lines gather at the bottom of the panel, next to the choices, like a conversation.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(gap)
	rule(column)
	choices = stack(column, 2)
	footer = row(column, 0)


## One line of the transcript. Spoken lines carry the speaker's name and a coloured mark;
## what Paloma notices or thinks is set in italics without a name. Older lines step back,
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
	var col := stack(box, 3)
	if VOICES.has(who):
		var voice: Array = VOICES[who]
		mark.border_color = voice[1]
		mark.border_width_left = 3
		label(col, voice[0] if tag.is_empty() else tag, kicker_font, 15, voice[1])
		label(col, line[1], SERIF, 28 if big else 25, voice[2], true)
	else:
		label(col, line[1], ITALIC, 23, ASIDE, true)
	box.add_theme_stylebox_override("panel", mark)
	if not new:
		box.modulate.a = .55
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
	var line := row(choices if parent == null else parent, 8)
	if choice_buttons.size() < 9:
		keycap(line, str(choice_buttons.size() + 1))
	var b := button(line, words, fn, primary)
	b.add_theme_font_override("font", SERIF)
	b.add_theme_font_size_override("font_size", 23)
	if parent == null:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choice_buttons.append(b)
	return b


## The keys that work on this screen, under the choices: the number keys, then the rest.
func keys_line(rest: Array) -> void:
	var count := mini(choice_buttons.size(), 9)
	var pairs: Array = [["1" if count == 1 else "1–%d" % count, "Choose"]] if count > 0 else []
	key_hints(footer, pairs + rest, DIM)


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


## A statement of Bell's on a card. The chosen one is lit; any other can be clicked to choose it.
func statement_card(index: int, count: int, words: String, chosen: bool) -> Control:
	var card := PanelContainer.new()
	content.add_child(card)
	var face := style(Color("e8a77f14") if chosen else Color("efe9dc08"), Color("e8a77f") if chosen else EDGE, 3)
	face.content_margin_left = 20
	face.content_margin_top = 12
	face.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", face)
	var col := stack(card, 4)
	kicker(col, "Statement %d of %d" % [index + 1, count], Color("e8a77f") if chosen else DIM)
	label(col, "“%s”" % words, SERIF, 27 if chosen else 23, BONE if chosen else PALE, true)
	if not chosen:
		var pick_me := button(card, "", func(): testify(index))
		pick_me.accessibility_name = "Statement %d" % (index + 1)
		pick_me.tooltip_text = "Choose this statement"
	return card


## Bell's account of where Mara went. Every statement is on show; Paloma chooses one, then
## presses Bell on it or holds a record from her notebook up against it.
func testify(index := statement, reply: Array = []) -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	var statements: Array = account.statements
	statement = clampi(index, 0, statements.size() - 1)
	var said: Dictionary = statements[statement]
	column_frame("testimony", CHANNELS.radio, account.title, "June Bell’s account")
	label(content, "Choose a statement. Press her on it, or prove it false with a record from my notebook.", ITALIC, 21, ASIDE, true)
	for i in statements.size():
		var card := statement_card(i, statements.size(), statements[i].say, i == statement)
		if i == statement:
			newest = card
			for r in reply.size():
				entry(reply[r], true, r + 1)
	choice("Press her on this statement", func(): testify(statement, [["PALOMA", "Tell me more about that."], ["BELL", said.press]]), reply.is_empty())
	choice("Present a record against it", present_list, not reply.is_empty())
	if statement < statements.size() - 1:
		choice("Next statement", func(): testify(statement + 1))
	if statement > 0:
		choice("Previous statement", func(): testify(statement - 1))
	choice("Stop for now", play)
	keys_line([["H", "Hint"], ["Esc", "Stop"]])
	settle()


## A record from the notebook as a small index card: its picture if it has one, what kind of
## record it is and its title. Choosing the card holds the record up against Bell's words.
func record_card(parent: Control, id: String) -> Button:
	var record: Array = game.chapter.entries[id]
	var card := PanelContainer.new()
	parent.add_child(card)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sheet := style(PAPER, Color("b3a184"), 3)
	sheet.content_margin_top = 12
	sheet.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sheet)
	var col := stack(card, 4)
	var path: String = RECORD_PICTURES.get(id, "res://assets/art/records/%s.jpg" % id if id in FORM_KEYS else "")
	if not path.is_empty():
		var thumb := TextureRect.new()
		thumb.texture = load(path)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.custom_minimum_size.y = 84
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(thumb)
	kicker(col, record[0], Color("8a5a3c"))
	label(col, record[1], SERIF, 22, INK, true)
	var hold := button(card, "", func(): present(id))
	hold.accessibility_name = record[1]
	var lit := style(Color("e3a85f2e"), Color("b5742f"), 4)
	for state in ["hover", "focus", "pressed", "hover_pressed"]:
		hold.add_theme_stylebox_override(state, lit)
	return hold


## The records Paloma can hold up against the statement she chose.
func present_list() -> void:
	var account: Dictionary = Story.TESTIMONY[int(game.file.stages.get("testimony", 0))]
	column_frame("present", "Paloma’s notebook", "Which record proves her wrong?")
	statement_card(statement, account.statements.size(), account.statements[statement].say, true)
	label(content, "Choose the record that shows this statement is false.", ITALIC, 21, ASIDE, true)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	content.add_child(grid)
	var first: Button = null
	for id in game.file.evidence:
		var card := record_card(grid, id)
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
