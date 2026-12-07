extends "res://scripts/ui/conversation.gd"
## The corridor recorder where Paloma can leave her own words as a checkpoint.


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
