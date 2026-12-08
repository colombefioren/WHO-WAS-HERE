extends RefCounted
## Story interactions outside the glasshouse. All consequences persist in the case file.
var game


func accident() -> void:
	var ui = game.ui
	if game.has_note("birth"):
		ui.record("birth")
		return
	ui.station("accident", "Accident recorder", "First response")
	(
		ui
		. prose(
			"Two needles run together, then go still. Farther along the paper a third needle makes its first mark. Which event belongs beside that mark?"
		)
	)
	if not game.has_note("trace") or not game.has_note("lamp_note"):
		ui.prose(
			"The strip and the attendant’s lamp chit belong with this spool. I should read both."
		)
		return
	for answer in ["The director speaking", "Paloma entering the chair", "The observation lamp"]:
		ui.choice(
			answer,
			func():
				if answer == "The observation lamp":
					game.note("birth")
					ui.record("birth")
				else:
					(
						ui
						. message(
							"Blank paper",
							"That happened before both needles stopped. The third line starts on the other side of the gap.",
							accident
						)
					)
		)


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
							"She loosens her grip one finger at a time. “You paid for that photograph yourself,” she says, nodding at the wet pocket of her coat. “You were so pleased with the change.”\n\nThen, more quietly: “A little girl came through here before you. Humming. She sat with me so I wouldn’t sleep. I put my oilskin on her and sent her down to the launch to wait for the boat.” Mara.\n\nThe lift under the chair has no power."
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
					"We raise the seat together until its wheels find the track. She hands me the wet photograph. “See your shoes? You wouldn’t put them on. You wanted the whole sea between your toes.” I turn it over to find out where it was taken."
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
						"“I remember turning a lamp off. I don’t remember the sea on my feet.”\n\nShe puts the picture away. “I pulled their breaker. I heard you in there.” For a while she won’t look at me. Then she knocks twice on the chair arm. “Get me out of this room. Please.”"
					)
				)
		)
	elif s.get("cell") and not s.get("stable"):
		ui.station("cell", "Recovery", "The reserve socket")
		(
			ui
			. prose(
				"The old chair keeps cutting out between breaths. The charged cell fits beneath her armrest."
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
				"“I keep thinking you’ll tell me your feet are cold.” She looks out at the water. “I know you didn’t do this to her.”"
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
				"“When I came here I thought I was bringing one girl home.” She smooths the corner of the photograph. “Whatever happened in that room, you came back for me.”"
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
