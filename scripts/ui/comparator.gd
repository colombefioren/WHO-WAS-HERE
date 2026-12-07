extends "res://scripts/ui/conversation.gd"
## Traces share a feed rate. Origin offsets differ between machines.
const TIME_MARKS := [[.3, 1.1, 1.9, 2.7], [.8, 1.25, 2.3, 3.95], [.4, 1.8, 2.2, 3.6]]
const REFERENCE := [.20, .65, 1.70, 3.35]
var channel := 0
var monitor_note := ""


func trace(parent: Control, times: Array, tint: Color) -> void:
	var panel := Control.new()
	panel.custom_minimum_size.y = 45
	parent.add_child(panel)
	panel.draw.connect(
		func():
			var w := panel.size.x
			panel.draw_rect(Rect2(0, 0, w, 45), Color("101a1a"))
			for i in 17:
				var x := 12 + i * (w - 24) / 16.
				panel.draw_line(Vector2(x, 8), Vector2(x, 39), Color("364541"), 1.)
			panel.draw_line(Vector2(12, 29), Vector2(w - 12, 29), tint, 1.)
			for t in times:
				var x := 12 + float(t) * (w - 24) / 4.2
				panel.draw_polyline(
					PackedVector2Array([Vector2(x - 4, 29), Vector2(x, 9), Vector2(x + 3, 36), Vector2(x + 9, 29)]), tint, 2, true
				)
	)
	panel.resized.connect(panel.queue_redraw)


func comparator() -> void:
	frame("comparator", "RECORDS    /    ACOUSTIC SURVEY", "Identify the source duct", play)
	label(
		content,
		"Both pens travel at the same speed. The reels started at different times. Match the gaps between four impacts.",
		ITALIC,
		24,
		PALE,
		true
	)
	label(content, "BEDSIDE REEL    /    Impact marks at 0.20, 0.65, 1.70, 3.35 seconds", MONO, 14, GOLD, true)
	trace(content, REFERENCE, Color("cab393"))
	var tabs := row(content)
	for i in 3:
		button(
			tabs,
			"Survey " + ["I", "II", "III"][i],
			func():
				channel = i
				monitor_note = ""
				game.play_survey(i)
				comparator(),
			i == channel
		)
	label(content, "SURVEY TRACE    /    " + str(TIME_MARKS[channel]) + " seconds", MONO, 14, PALE)
	trace(content, TIME_MARKS[channel], Color("9cbcb1"))
	if not monitor_note.is_empty():
		label(content, monitor_note, MONO, 15, GOLD, true)
	button(content, "File this match", func(): game.actions.match_duct(channel), true)


func recorder_station() -> void:
	frame("station", "CORRIDOR    /    LOCAL DICTATION", "Leave a record", play)
	var memory: String = game.file.stages.get("own_record", "")
	if memory.is_empty():
		label(content, "The red light comes on. If someone follows me, what do I want them to hear?", ITALIC, 26, BONE, true)
		for thought in [
			"I heard water before I knew my name.", "I came back for the child on the tape.", "I am frightened. I am here anyway."
		]:
			button(content, thought, func(): game.actions.record_own(thought), false)
	else:
		label(content, "PALOMA    /    PERSONAL RECORDING", MONO, 14, GOLD)
		label(content, "“" + memory + "”", ITALIC, 30, BONE, true)
		button(
			content,
			"Save checkpoint here",
			func():
				play()
				game.checkpoint(),
			true
		)
