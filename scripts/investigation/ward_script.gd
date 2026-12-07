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


## Each object: its name, what Paloma notices about it, and what she thinks as she takes it.
const ITEMS := {
	"spoon":
	[
		"Spoon",
		"A steel spoon from the supper tray I never touched. The handle is thin and flat.",
		"A spoon. Thin and flat. It could turn a screw."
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
