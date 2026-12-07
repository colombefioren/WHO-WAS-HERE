extends RefCounted
## The chapter's words: Paloma's waking thoughts and questions, June Bell's conversations,
## what Paloma can carry, and the fittings in the ward that need one of those things.

## Paloma's first thoughts, in the dark, before she can see the room.
const WAKING := [
	"Rain. Somewhere close, water is dripping into water.",
	"There is tape on my temples. Wires, cut short.",
	"I don't know this room.",
	"I reach for my own name, and there is nothing there. No face. No name. Nothing at all.",
	"Breathe. Get up. Find someone who knows.",
]


## The questions Paloma keeps asking herself, each with what she has found out so far.
static func questions(file) -> Array:
	var s: Dictionary = file.stages
	var e: Array = file.evidence
	var who := ["I don't remember my own name, or anyone else's."]
	if "band" in e:
		who = ["The band by my pillow says PALOMA, 19, OBSERVATION 04.", "It must be me. The name means nothing to me."]
	var where := ["A small clinical room. A bed, a supper tray, a locked door. Rain and sea outside the window."]
	if s.get("met_bell"):
		who.append("June Bell, the night nurse, knows me. She says I came here three weeks ago to help with the children's lessons.")
	if s.get("bell_heard"):
		where = ["The ECHO Institute, a ward on an island. They teach children here with a machine that copies one person's learning into another."]
	if s.get("ward_door"):
		where.append("Outside my room is a hall with signs: Residence, Records, Coastal relay.")
	var happened := ["The lights are dim and nobody answers. The door was locked from outside."]
	if s.get("bell_heard"):
		happened = ["Bell says there was a bang from the north wing at two in the morning. The power died and every door locked itself."]
	if "rook" in e:
		happened.append("Tom Rook, the orderly, is dead in the hall. Someone covered him with a sheet.")
	if "price" in e:
		happened.append("Evan Price, the maintenance man, died in the relay with a spare fuse in his hand.")
	if s.get("power"):
		happened.append("I got the generator running. Bell reached the mainland: a boat is coming at first light.")
	var asked := [["Who am I?", who], ["Where am I?", where], ["What happened here?", happened]]
	if "chart" in e:
		asked.append(
			[
				"What did they do to me at two in the morning?",
				["My chart says I had a 'session with the Director' at 02:00. Nothing was written after that."]
			]
		)
	return asked


## Conversations with June Bell, the night nurse. Each beat has lines to say, then either
## choices or the next beat. A choice is [words, next beat] or [words, next beat, condition].
## A hub lists questions; a question already answered drops out of its list. "do" names an
## effect the beat has on the game when it is reached.
const TALKS := {
	"intercom":
	{
		"open":
		{
			"say":
			[
				["", "The intercom crackles. A woman's voice, hoarse, very close to the speaker."],
				["BELL", "Hello? Obs Four? I heard your door go. Is somebody in there?"]
			],
			"ask": [["Yes. I'm here. Who is that?", "name"], ["Please help me. I can't get out.", "name"]]
		},
		"name":
		{
			"say":
			[
				["BELL", "Paloma? Is that you, love? Oh, thank God. It's June. June Bell, the night nurse."],
				["PALOMA", "I don't know who that is. I don't know who I am. The band on the bed says Paloma."],
				["BELL", "...You don't remember me? Three weeks I've sat with you."],
				["BELL", "Right. All right. One thing at a time, pet. Ask me what you need to."]
			],
			"then": "hub"
		},
		"hub":
		{
			"say": [],
			"ask":
			[
				["Where am I?", "where"],
				["What happened here?", "what"],
				["Is anyone else alive?", "alive"],
				["Why can't I remember anything?", "memory"],
				["How do I get out of this room?", "out"]
			]
		},
		"where":
		{
			"say":
			[
				["BELL", "The ward. The ECHO Institute, on the island. They teach children here, with a machine that copies what one person has learned into somebody else."],
				["BELL", "You came three weeks ago to help with the lessons. You signed up for it. You were proud of it."]
			],
			"then": "hub"
		},
		"what":
		{
			"say":
			[
				["BELL", "At two in the morning there was a bang from the north wing. The power died and every door in the place locked itself. Lockdown."],
				["BELL", "I heard people shouting, then nothing. I'm shut in the night office in Records. I came down hard on my ankle. I think it's broken."]
			],
			"then": "hub"
		},
		"alive":
		{
			"say":
			[
				["BELL", "I don't know. The telephone's dead and the big radio needs the mains. You're the first voice I've heard since half past two."]
			],
			"then": "hub"
		},
		"memory":
		{
			"say":
			[
				["BELL", "..."],
				["BELL", "I don't know, pet. You had a session last night. Maybe that's it. It'll come back."],
				["", "She doesn't sound sure."]
			],
			"then": "hub"
		},
		"out":
		{
			"say":
			[
				["BELL", "Every door has a manual release beside it, behind a red cover. Four screws. Find something thin and flat to turn them, then pull the handle."],
				["BELL", "Then come to me. The night office is in Records: across the hall, on the right. Come quick."]
			],
			"do": "heard_bell"
		},
	},
	"hatch":
	{
		"open":
		{
			"say":
			[
				["", "Behind the frosted glass, a shadow leans toward the hatch. The pane slides up a hand's width. Lamp light, and the smell of antiseptic."],
				["BELL", "Paloma! You got out. Let me look at you..."],
				["BELL", "Oh, pet. You've still got the tape on your temples."]
			],
			"ask": [["Open the door, June.", "door"], ["Are you badly hurt?", "door"]]
		},
		"door":
		{
			"say":
			[
				["BELL", "I can't open it. When the shouting started I pushed the filing cabinet across the door, and now I can't shift it back with this ankle."],
				["BELL", "The lock's dead anyway, like all the others. Nothing opens properly until the power's back."]
			],
			"then": "plan"
		},
		"plan":
		{
			"say":
			[
				["BELL", "Listen to me. The backup generator is in the coastal relay, behind the steel door at the north end of the hall. Get it running and I can call the mainland on the big radio."],
				["BELL", "That door's motor is dead like all the rest. There's a crowbar in the fire point beside it. You'll have to break the glass; the little hammer went missing months ago."],
				["BELL", "And it's black as pitch in the relay. Take my torch. The batteries are flat, I left it on all night. The children's tape players take the same ones."],
				["", "A walkie-talkie and a heavy rubber torch slide through the slot under the glass."],
				["BELL", "The walkie's on channel two. Press R and talk to me, wherever you are."]
			],
			"do": "give_radio",
			"then": "hub"
		},
		"hub":
		{
			"say": [],
			"ask":
			[
				["Who is the man under the sheet in the hall?", "tom", "seen:rook"],
				["Where are the children?", "children"],
				["What did they do to me last night?", "session"],
				["I'll get the power back.", "bye"]
			]
		},
		"tom":
		{
			"say":
			[
				["BELL", "Tom Rook. The orderly. He carried the little ones to breakfast on his back, every morning."],
				["BELL", "I covered him. I couldn't leave him looking at the ceiling like that."]
			],
			"then": "hub"
		},
		"children":
		{
			"say":
			[
				["BELL", "Safe. They were all moved to the quiet room before the storm. Q-12, right in the middle of the island. No windows. Nothing can get at them in there."],
				["BELL", "Mara too. I took her myself, at six."]
			],
			"then": "hub"
		},
		"session":
		{
			"say":
			[
				["BELL", "I'm a nurse, pet. They don't tell me what the sessions are. They tell me when to wake you and when not to."],
				["BELL", "Last night it was: don't wake her before two."]
			],
			"then": "hub"
		},
		"bye": {"say": [["BELL", "Be careful. And Paloma... come back and tell me what you find."]]},
		"again": {"say": [["BELL", "You're back. What is it, pet?"]], "then": "hub"},
	},
	"power":
	{
		"open":
		{
			"say":
			[
				["", "The walkie-talkie crackles in my pocket."],
				["BELL", "Paloma! The lights! Every lamp on my board just came on!"],
				["BELL", "Hold on, pet. I'm on the big radio now. Mainland, mainland, this is the ECHO ward on the island, do you hear me..."],
				["", "Minutes of static. Then her voice again, shaking."],
				["BELL", "They heard me. There's a boat coming at first light. Help is coming, love."],
				["BELL", "And I can work the doors from my desk again. I'm letting the north wing go. The walking gallery's open."]
			],
			"do": "open_gallery"
		},
	},
	"radio":
	{
		"open":
		{
			"say": [["", "Static, then the click of her handset."], ["BELL", "I'm here, pet. What do you need?"]],
			"ask": [["What should I do next?", "advice"], ["Over and out.", "bye"]]
		},
		"advice": {"say": [["BELL", "{advice}"]], "then": "open_again"},
		"open_again": {"say": [], "ask": [["Over and out.", "bye"]]},
		"bye": {"say": [["BELL", "Mind how you go."]]},
	},
}


## What Bell says over the radio when asked what to do next, by the current lead.
## Leads without an entry fall back to the objective and its first hint.
const ADVICE := {
	"extinguisher":
	"You need something heavy for that glass. There's a fire extinguisher on the wall in Records, to the right as you come in. It's empty, but it's heavy.",
	"case": "Swing the extinguisher at the glass, pet. Turn your face away.",
	"crowbar": "Take the crowbar out of the case. Mind the edges.",
	"lever": "Get the flat end of the crowbar into the gap at the edge of the relay door and lean on it. The door runs along a track.",
	"batteries":
	"Mara's tape player is on the table between the beds in Residence. Play her tape if you want, then have the batteries out of it.",
	"combine": "Put the batteries in my torch, pet. Press I, choose the torch, and try it with the batteries.",
	"fuse":
	"Evan went to the stores for a spare fuse when it all went dark. Have you seen him? ...He's in the relay? Oh, God. Look in his hands, love. He'd not have let go of it.",
	"board": "The fuse goes in the white board on the middle rack at the back of the relay. The one that says MAIN FUSE.",
	"dryer": "If that drying cabinet is switched on, it'll short the whole line. Its switch is on the wall beside it. Knock it down to OFF.",
	"generator": "Now pull the starter cord on the generator, the big green engine in the corner. Pull hard.",
}


## Each object: its name, what Paloma notices about it, and what she thinks as she takes it.
const ITEMS := {
	"spoon":
	[
		"Spoon",
		"A steel spoon from the supper tray I never touched. The handle is thin and flat.",
		"A spoon. Thin and flat. It could turn a screw."
	],
	"radio":
	[
		"Walkie-talkie",
		"June Bell's spare handset, set to channel two. Press R to talk to her.",
		"Bell's walkie-talkie. Channel two."
	],
	"dead_torch":
	[
		"Dead torch",
		"Bell's heavy rubber torch. She left it on all night and the batteries are flat. She says the children's tape players take the same batteries.",
		"Bell's torch. The batteries are flat."
	],
	"extinguisher":
	[
		"Fire extinguisher",
		"A steel fire extinguisher from the wall in Records. Empty, but heavy as a stone.",
		"A fire extinguisher. Empty, but heavy enough to break glass."
	],
	"crowbar":
	[
		"Crowbar",
		"A steel crowbar from the fire point in the hall. One end is flat enough to force into a gap.",
		"A crowbar. Strong enough to force a door."
	],
	"batteries":
	[
		"Batteries",
		"Two fat batteries from Mara's tape player.",
		"Two batteries from Mara's tape player. They should fit Bell's torch."
	],
	"torch":
	[
		"Torch",
		"Bell's torch, running on the batteries from Mara's tape player. Press F to switch it on or off.",
		"The torch works."
	],
	"fuse":
	[
		"Fuse",
		"A white ceramic fuse marked 3 A. Evan Price was holding it when he died.",
		"I take the fuse out of his hand. He was bringing it back to the board."
	],
}

## Two carried objects that go together: what they make, and what Paloma says as she does it.
## Keys list the two ids in alphabetical order, joined by "+".
const COMBOS := {
	"batteries+dead_torch":
	[
		"torch",
		"I unscrew the cap and drop Mara's batteries into the torch. It flickers, then holds.  [F] switches it on and off."
	],
}

## Each fitting that takes an object: the object that works on it, what Paloma thinks
## when she carries nothing that fits, and what she thinks when she tries the wrong one.
const FITTINGS := {
	"release_panel":
	{
		"item": "spoon",
		"name": "release panel",
		"need": "Four slotted screws hold the cover on. I need something thin and flat to turn them.",
		"wrong": "That won't turn a slotted screw. I need something thin and flat."
	},
	"fire_case":
	{
		"item": "extinguisher",
		"name": "fire point",
		"need": "The little hammer that should hang on the chain is gone. I need something heavy to break the glass.",
		"wrong": "That isn't heavy enough to break the glass."
	},
	"relay_door":
	{
		"item": "crowbar",
		"name": "relay door",
		"need": "The door's motor is dead, but there's a finger's gap at its edge. A strong lever could force it along its track.",
		"wrong": "That won't shift a steel door. I need a strong lever."
	},
	"fuse_board":
	{
		"item": "fuse",
		"name": "main fuse board",
		"need": "The MAIN FUSE holder is empty. Nothing on the line can work without a fuse in it.",
		"wrong": "That doesn't fit the fuse holder."
	},
}
