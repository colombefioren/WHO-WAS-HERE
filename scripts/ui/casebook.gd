extends "res://scripts/ui/typesetter.gd"

var open_entry := ""
var section := "questions"
var open_item := ""
var open_question := 0
var inspected := ""
## The notebook's tabs, in order: the section id and its name on the tab.
const SECTIONS := [["questions", "Questions"], ["records", "Records"], ["items", "Carried"]]


func read_entry(id: String) -> void:
	inspected = id
	frame("evidence", game.chapter.entries[id][0], game.chapter.entries[id][1], play)
	paper_entry(content, id)
	if id == "surf":
		button(content, "Replay room tone", func(): game.sound.play("room_tone", "Dialogue", -3))
	button(content, "File it in my notebook", play, true)


## Paloma's notebook: tabs along the top, a list on the left and the chosen page on the right.
func notebook() -> void:
	clear("notebook")
	veil(screen, .8)
	var panel := PanelContainer.new()
	screen.add_child(panel)
	bounds(panel, .045, .055, .955, .945)
	panel.add_theme_stylebox_override("panel", panel_box(PANEL, EDGE, 26))
	var col := stack(panel, 14)
	var head := row(col, 18)
	var titles := stack(head, 2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kicker(titles, "Paloma’s notebook   ·   Goal")
	label(titles, game.objective(), SERIF, 27, BONE, true)
	var tools := row(head, 14)
	tools.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tool_button(tools, "H", "Hint", func(): game.ui.hint())
	tool_button(tools, "Tab", "Close", play)
	var tabs := row(col, 6)
	for pair in SECTIONS:
		var tab := button(
			tabs,
			pair[1],
			func():
				section = pair[0]
				notebook()
		)
		select(tab, section == pair[0])
	rule(col)
	var body := row(col, 30)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := pane(body, 1.)
	var right := pane(body, 1.75)
	match section:
		"items":
			carried_pages(left, right)
		"questions":
			question_pages(left, right)
		_:
			record_pages(left, right)


## One side of the notebook's body: a column that scrolls when its page runs long.
func pane(parent: Control, share: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	parent.add_child(scroll)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = share
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := stack(scroll, 8)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return column


## A choice in one of the notebook's lists, marked while its page is open.
func list_entry(parent: Control, words: String, chosen: bool, fn: Callable) -> Button:
	var b := button(parent, words, fn)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 20)
	select(b, chosen)
	return b


## The records Paloma has filed, and the one she is reading.
func record_pages(left: VBoxContainer, right: VBoxContainer) -> void:
	if open_entry not in game.file.evidence and not game.file.evidence.is_empty():
		open_entry = game.file.evidence.back()
	for id in game.file.evidence:
		list_entry(
			left,
			game.chapter.entries[id][1],
			id == open_entry,
			func():
				open_entry = id
				notebook()
		)
	if game.file.evidence.is_empty():
		label(left, "Nothing filed yet.", ITALIC, 22, PALE, true)
	if open_entry in game.file.evidence:
		var record: Array = game.chapter.entries[open_entry]
		kicker(right, record[0])
		label(right, record[1], SERIF, 34, BONE, true)
		paper_entry(right, open_entry)
	else:
		label(right, "Whatever I find, I write down here.", ITALIC, 25, PALE, true)


## What Paloma keeps asking herself, and what she has worked out so far.
func question_pages(left: VBoxContainer, right: VBoxContainer) -> void:
	var asked: Array = game.Story.questions(game.file)
	open_question = clampi(open_question, 0, asked.size() - 1)
	for i in asked.size():
		list_entry(
			left,
			asked[i][0],
			i == open_question,
			func():
				open_question = i
				notebook()
		)
	kicker(right, "What I know so far")
	label(right, asked[open_question][0], SERIF, 34, BONE, true)
	space(right, 4)
	for line in asked[open_question][1]:
		fact(right, line)


## One thing Paloma knows, set off by a small mark.
func fact(parent: Control, words: String) -> void:
	var line := row(parent, 14)
	var dot := label(line, "•", SANS_BOLD, 22, GOLD)
	dot.custom_minimum_size.y = 30
	dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var said := label(line, words, SERIF, 24, BONE, true)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func carried_pages(_left: VBoxContainer, _right: VBoxContainer) -> void:
	pass


## The reel from drawer 04, one part at a time, each part playing as it appears.
func playback(part: int) -> void:
	var parts: Array = game.Story.PLAYBACK
	frame("playback", "Accession recorder    /    Reel 06 → 04", "Reel 06 → 04", play)
	label(content, "MARA V.  06    →    PALOMA  04        LISTENING        21:30", SANS_BOLD, 17, GOLD, true)
	for i in part + 1:
		label(content, parts[i][1], SANS_BOLD, 15, GOLD)
		label(content, parts[i][2], ITALIC, 26, BONE, true)
	game.audition(parts[part][0])
	if part + 1 < parts.size():
		button(content, "Keep listening", func(): playback(part + 1), true)
	else:
		label(content, game.Story.PLAYBACK_END, ITALIC, 26, GOLD, true)
		button(content, "Stop the tape", game.actions.finish_reel, true)


func play() -> void:
	pass
