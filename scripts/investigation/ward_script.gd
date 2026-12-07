extends RefCounted
## What Paloma can carry, and the fittings in the ward that need one of those things.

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
	if s.get("ward_door"):
		where.append("Outside my room is a hall with signs: Residence, Records, Coastal relay. A hospital, or a school.")
	var happened := ["The lights are dim and nobody answers. The door was locked from outside."]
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
				["BELL", "Listen to me. The backup generator is in the coastal relay, through the north shutter in the hall. Get it running and I can call the mainland on the big radio."],
				["BELL", "Take this."],
				["", "A walkie-talkie slides through the hatch."],
				["BELL", "Channel two. Press R and talk to me, wherever you are."]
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
const ADVICE := {}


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
}
