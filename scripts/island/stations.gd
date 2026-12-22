extends RefCounted
## Story interactions outside the glasshouse. All consequences persist in the case file.
var game


func accident(feedback := "") -> void:
	var ui = game.ui
	if game.has_note("birth"):
		ui.record("birth")
		return
	ui.station("accident", "Accident recorder", "First response")
	var mark := clampi(int(game.state.get("recorder_mark", 0)), 0, 2)
	ui.diagram("trace", [mark])
	ui.prose([
		"01:59 · Chair and Bed 04 are both drawing.",
		"02:01 · Both pens stop short of their end marks.",
		"03:40 · A third pen starts. The input stamp reads AUX-04.",
	][mark])
	if not feedback.is_empty():
		ui.prose(feedback)
	ui.reference("trace")
	ui.reference("lamp_note")
	if mark > 0:
		ui.choice("Wind back", func(): move_trace(mark - 1))
	if mark < 2:
		ui.choice("Advance the strip", func(): move_trace(mark + 1))
	if not game.has_note("trace") or not game.has_note("lamp_note"):
		ui.prose("I need the continuity strip and the attendant’s chit to read these stamps.")
		return
	if mark < 2:
		return
	ui.prose("What made the third pen move?")
	for answer in ["The director speaking", "Paloma entering the chair", "The observation lamp"]:
		ui.choice(answer, func(): identify_response(answer))


func move_trace(mark: int) -> void:
	game.state.recorder_mark = mark
	game.host.sound.play("relay", "Effects", -14)
	game.save()
	accident()


func identify_response(answer: String) -> void:
	var ui = game.ui
	match answer:
		"The director speaking":
			accident("The director's voice is on the Chair pen at 01:59. It stops at the break.")
		"Paloma entering the chair":
			accident("Bed 04 already has a signal before the cut. The new line starts hours later.")
		"The observation lamp":
			ui.station("trace_mark", "Accident recorder", "AUX-04 · 03:40")
			ui.prose("I know this part without the paper. At the window, I caught the cord on the second tap.")
			ui.choice("Mark the first response", func():
				game.host.sound.play("knocks", "Effects", -12)
				game.note("birth")
				ui.record("birth")
			, true).grab_focus()


func trolley() -> void:
	var s: Dictionary = game.state
	if not s.get("met"):
		(
			game
			. ui
			. message(
				"Service trolley",
				"The crank fits a lifting jack. Someone across the partition scrapes metal against metal."
			)
		)
	elif not s.get("crank"):
		s.crank = true
		game.save()
		(
			game
			. ui
			. message(
				"The lifting crank",
				"A red crank with a square socket. I take it off the hook. From the bed she says, “Yes. That’s the one.”"
			)
		)
	elif s.get("rescued") and not s.get("cell") and not s.get("stable"):
		s.cell = true
		game.save()
		(
			game
			. ui
			. message(
				"Reserve cell",
				"Under the empty shelf there’s a charged reserve cell. The chair will take it under the left armrest."
			)
		)
	else:
		game.ui.message(
			"Service trolley",
			(
				"The jack handle is with me."
				if not s.get("rescued")
				else "The reserve cell has been taken off its charger."
			)
		)


func mother() -> void:
	var ui = game.ui
	var s: Dictionary = game.state
	if game.place == "lab":
		in_the_lab()
		return
	if not game.has_note("birth"):
		(
			ui
			. message(
				"Behind the partition",
				"I hear a woman trying to speak. The recorder next to the beds keeps playing over her. I can make out the words if I finish listening to it."
			)
		)
	elif not s.get("met"):
		s.met = true
		game.save()
		(
			ui
			. message(
				"The woman under the rail",
				"“Paloma. Mind your feet. There’s glass.”\n\nShe says it as if I’ve come downstairs without my slippers. I ask how she knows my name.\n\n“I’m your mother.” She tries to reach for me. The bed frame shifts against her leg. “There’s a jack under here. I couldn’t find the handle.”"
			)
		)
	elif not s.get("freed"):
		if not s.get("crank"):
			ui.message(
				"Pinned rail",
				"“Look for something red,” she says. I can see a service trolley across the room."
			)
		else:
			ui.station("bed", "Recovery", "The lifting jack")
			ui.prose("The square socket fits. She holds the rail still while I take the weight.")
			ui.choice(
				"Wind the jack and slide the rail clear",
				func():
					s.freed = true
					game.ward.refresh(s)
					game.save()
					(
						ui
						. message(
							"One hand free",
						"She loosens her grip. “You heard the girl, did you? She wouldn't leave until I put my coat on her. I sent her to the launch.”\n\n“Was she humming?”\n\n“The whole time.”\n\nThe chair lift has no power."
						)
					)
			)
	elif not s.get("rescued"):
		if not s.get("lift"):
			(
				ui
				. message(
					"The chair",
					"The frame is clear. The chair lift needs the feed marked EVAC. The switchboard is on the far wall."
				)
			)
		else:
			s.rescued = true
			game.ward.refresh(s)
			game.note("photograph")
			game.save()
			(
				ui
				. message(
					"Above the waterline",
					"The wheels catch on the track. She digs a wet photograph out of her coat. “There. The shoes are in your hand. You wouldn't put them on till the tide came in.”",
					mother
				)
			)
	elif not s.get("disclosed"):
		ui.station("truth", "Recovery", "The photograph")
		(
			ui
			. prose(
				"“You always tell that story better than I do.” She waits. When I hand the picture back, she looks at my face for a long time."
			)
		)
		ui.choice(
			"Tell her about the lamp and the blank stretch of paper",
			func():
				s.disclosed = true
				game.save()
				(
					ui
					. message(
						"Two knocks",
						"“I remember the lamp and the cord. I don't remember those shoes.”\n\nShe folds the photograph. “I pulled the breaker. I thought I'd get to you before it started.”\n\nI wait for her to look up. She doesn't. She taps the chair arm twice. “Could we go?”"
					)
				)
		)
	elif s.get("cell") and not s.get("stable"):
		ui.station("cell", "Recovery", "The reserve socket")
		(
			ui
			. prose(
				"The lamp under her armrest keeps going out. I hold the spare cell beside the socket."
			)
		)
		ui.choice(
			"Connect the reserve and wait for the steady lamp",
			func():
				s.stable = true
				s.cell = false
				game.save()
				(
					ui
					. message(
						"The green lamp",
						"The chair settles into a steady hum. Her hand is warm again. She asks if she can hold mine for a minute."
					)
				)
		)
	else:
		ui.message(
			"At the chair",
			(
				"“I need a little time,” she says. She lets me wheel her as far as the lab door."
				if not s.get("stable")
				else "The reserve is holding. “I can go on now.”"
			)
		)


func in_the_lab() -> void:
	var ui = game.ui
	var s: Dictionary = game.state
	if not game.has_note("backup"):
		(
			ui
			. message(
				"The chair by the window",
				"“I keep waiting for you to say your feet are cold.” She looks out at the water. “Would you mind shutting the window?”"
			)
		)
	elif s.get("consent"):
		ui.message("Her answer", "“I know what I’m asking. It’s still your choice.”")
	elif s.get("stable") and game.has_note("manual") and s.get("bridged"):
		ui.station("offer", "The second chair", "Her offer")
		(
			ui
			. prose(
				"She reads the service copy all the way through. “She gets her body back. You can have this one.”\n\n“Why would you do this for me? You don't even know me.”\n\n“I didn't know my daughter when she was born either.”"
			)
		)
		ui.choice(
			"Ask if she understands what happens to her",
			func():
				s.consent = true
				game.save()
				(
					ui
					. message(
						"Her answer",
						"“Yes. I don’t get to come with you. I’d have liked to.” She puts her own hand on the consent contact."
					)
				)
		)
	else:
		(
			ui
			. message(
				"The chair by the window",
				"She smooths the corner of the photograph. “Would you keep this dry for me? I don't have a pocket left that shuts.”"
			)
		)


func arrival() -> void:
	var s: Dictionary = game.state
	if s.get("complete"):
		game.ui.finished()
		return
	s.complete = true
	game.save()
	if s.ending == "inheritance":
		game.ui.embrace()
	else:
		game.ui.finished()
