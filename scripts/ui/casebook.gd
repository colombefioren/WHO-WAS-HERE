extends "res://scripts/ui/call_board.gd"

var open_entry := ""
var section := "questions"
var open_item := ""
var open_question := 0
var inspected := ""
var picks: Array = []
var comparison_note := ""
var tape: Array = []
var machine_note := ""


func read_entry(id: String) -> void:
	inspected = id
	frame("evidence", "", game.chapter.entries[id][1], play)
	paper_entry(content, id)
	if id == "shutter":
		button(content, "Trace the call on the reverse", func(): call_board())
	if id == "surf":
		button(content, "Replay room tone", func(): game.sound.play("room_tone", "Dialogue", -3))
	button(content, "File in notebook   [Esc]", play, true)


func notebook() -> void:
	clear("notebook")
	fill(screen, Color("131819c4"))
	var spread := AspectRatioContainer.new()
	spread.ratio = 1.68
	screen.add_child(spread)
	bounds(spread, .04, .035, .96, .97)
	var leaf := TextureRect.new()
	leaf.texture = preload("res://assets/art/field-book.png")
	leaf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spread.add_child(leaf)
	var left := book_column(leaf, .075, .445)
	var right := book_column(leaf, .55, .92)
	label(left, "Paloma’s notebook", SERIF, 35, INK, true)
	label(left, game.objective(), ITALIC, 23, INK, true)
	var sections := row(left, 4)
	for pair in [["questions", "Questions"], ["records", "Records"], ["items", "Carried  [I]"]]:
		var tab := button(
			sections,
			pair[1],
			func():
				section = pair[0]
				notebook()
		)
		if section == pair[0]:
			tab.add_theme_font_override("font", ITALIC)
	rule(left, Color("76664f88"))
	if section == "items":
		carried_pages(left, right)
		return
	if section == "questions":
		question_pages(left, right)
		return
	if open_entry not in game.file.evidence and not game.file.evidence.is_empty():
		open_entry = game.file.evidence.back()
	for id in game.file.evidence:
		var words: String = game.chapter.entries[id][1]
		var entry_button := button(
			left,
			words,
			func():
				open_entry = id
				notebook()
		)
		entry_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if id == open_entry:
			entry_button.add_theme_font_override("font", ITALIC)
	if open_entry in game.file.evidence:
		var record: Array = game.chapter.entries[open_entry]
		label(right, record[0].capitalize(), ITALIC, 20, Color("70513c"))
		label(right, record[1], SERIF, 33, INK, true)
		if open_entry in ["photo", "drawing"]:
			var picture := TextureRect.new()
			picture.texture = (
				preload("res://assets/art/breakfast.png") if open_entry == "photo" else preload("res://assets/art/house-drawing.png")
			)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size.y = 120
			right.add_child(picture)
		label(right, record[2], SERIF, 23, INK, true)
		label(right, record[3], ITALIC, 23, Color("60452e"), true)
		if open_entry == "shutter":
			button(right, "Trace the call on the reverse", func(): call_board())
	else:
		label(right, "I should write down what I find.", ITALIC, 25, INK, true)
	rule(right, Color("76664f88"))
	button(right, "Compare records", compare)
	button(right, "Timeline and questions", timeline)
	button(right, "Hint  [H]", func(): game.ui.hint())
	button(right, "Close notebook", play)


func carried_pages(_left: VBoxContainer, _right: VBoxContainer) -> void:
	pass


## What Paloma keeps asking herself, and what she has worked out so far.
func question_pages(left: VBoxContainer, right: VBoxContainer) -> void:
	var asked: Array = game.Story.questions(game.file)
	open_question = clampi(open_question, 0, asked.size() - 1)
	for i in asked.size():
		var ask := button(
			left,
			asked[i][0],
			func():
				open_question = i
				notebook()
		)
		ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if i == open_question:
			ask.add_theme_font_override("font", ITALIC)
	label(right, "What I know so far", ITALIC, 20, Color("70513c"))
	label(right, asked[open_question][0], SERIF, 33, INK, true)
	for line in asked[open_question][1]:
		label(right, line, SERIF, 23, INK, true)
	rule(right, Color("76664f88"))
	button(right, "Hint  [H]", func(): game.ui.hint())
	button(right, "Close notebook", play)


func book_column(parent: Control, start: float, end: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	parent.add_child(scroll)
	bounds(scroll, start, .09, end, .91)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := stack(scroll, 6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return column


func compare() -> void:
	frame("compare", "PALOMA    /    WORKING HYPOTHESIS", "Which records cannot both be true?", notebook)
	label(content, "Mark two records, then test the contradiction.", ITALIC, 23, PALE, true)
	for id in game.file.evidence:
		var prefix := "●   " if id in picks else "○   "
		button(content, prefix + game.chapter.entries[id][1], func(): toggle_pick(id), id in picks)
	if not comparison_note.is_empty():
		label(content, comparison_note, MONO, 15, GOLD, true)
	var accept := button(content, "Test this pair", func(): game.actions.validate_pair(picks), true)
	accept.disabled = picks.size() != 2
	if game.file.stages.get("contradiction"):
		button(content, "Trace Mara's destination", destinations)


func toggle_pick(id: String) -> void:
	if id in picks:
		picks.erase(id)
	elif picks.size() < 2:
		picks.append(id)
	else:
		picks = [picks[1], id]
	comparison_note = ""
	compare()


func destinations() -> void:
	frame("destinations", "PALOMA    /    ROUTE RECONSTRUCTION", "Where was the second recording made?", compare)
	label(
		content,
		"Q–12 was sealed twenty minutes before the transfer. Which location fits the sound on the bedside reel?",
		ITALIC,
		25,
		PALE,
		true
	)
	for dest in ["The inland quiet room", "The coastal listening ward", "The sealed power vault"]:
		button(content, dest, func(): game.actions.route_answer(dest))
	if not comparison_note.is_empty():
		label(content, comparison_note, MONO, 15, GOLD, true)


func circuitry() -> void:
	frame("circuit", "COASTAL SERVICE    /    3 AMPERE BACKUP", "Distribution rack", play)
	label(
		content,
		"A waterline crosses the drying cabinet. The observer requires an imaging feed and a release signal.",
		ITALIC,
		23,
		PALE,
		true
	)
	var used: int = 0
	for i in 3:
		var on: bool = game.file.circuits[i]
		var rating: int = game.reason.LOADS[i]
		if on:
			used += rating
		var desc: String = ["Imaging head", "Latch coil", "Drying cabinet"][i]
		button(content, "%s    %d A    %s" % ["ON " if on else "OFF", rating, desc], func(): game.actions.flip_circuit(i), on)
	label(content, "CONNECTED LOAD    %d / 3 A" % used, MONO, 16, GOLD)
	if not machine_note.is_empty():
		label(content, machine_note, MONO, 15, PALE, true)
	button(content, "Energize the line", game.actions.energize, true)


func splicer() -> void:
	frame("splicer", "ACCESSION    /    THREE-HEAD RECORDER", "Reconstruct the teaching reel", play)
	label(content, "Head order    Reference → Acquisition → Isolated recall", MONO, 17, GOLD, true)
	label(
		content,
		"Thread the loose strips in playback order. The contents are audible and transcribed on each leader.",
		ITALIC,
		23,
		PALE,
		true
	)
	for strip in ["Dry voice in a closed room", "Sea against the duct", "Mara humming with the sea"]:
		var idx := tape.find(strip)
		button(content, ("%02d   " % (idx + 1) if idx >= 0 else "+    ") + strip, func(): choose_strip(strip), idx >= 0)
	if not machine_note.is_empty():
		label(content, machine_note, MONO, 15, GOLD, true)
	var actions := row(content)
	button(
		actions,
		"Remove strips",
		func():
			tape.clear()
			machine_note = ""
			splicer()
	)
	button(actions, "Run the reel", func(): game.actions.test_tape(tape), true).disabled = tape.size() != 3


func choose_strip(strip: String) -> void:
	if strip in tape:
		tape.erase(strip)
	else:
		tape.append(strip)
	game.preview_strip(strip)
	machine_note = ""
	splicer()


func play() -> void:
	pass


func timeline() -> void:
	frame("timeline", "PALOMA    /    EVENT ORDER", "Timeline and open questions", notebook)
	var found := false
	for mark in [
		["shutter", "17:40", "The mechanical roll records Q–12 closing."],
		["transfer", "18:00", "A handwritten entry places Mara inside Q–12."],
		["surf", "18:15", "A field recorder picks up the tide and Mara’s voice."]
	]:
		if mark[0] in game.file.evidence:
			label(content, mark[1] + "    " + mark[2], MONO, 18, BONE, true)
			found = true
	if not found:
		label(content, "I have no times to place yet.", ITALIC, 24, PALE)
	rule(content)
	if game.file.stages.get("contradiction"):
		label(content, "Who changed the transfer slip after the shutter closed?", ITALIC, 25, GOLD, true)
	else:
		label(content, "Where did the residents go?", ITALIC, 25, GOLD, true)
	if game.file.stages.get("own_record"):
		label(content, "PERSONAL DICTATION", MONO, 14, GOLD)
		label(content, "“" + game.file.stages.own_record + "”", ITALIC, 25, BONE, true)
