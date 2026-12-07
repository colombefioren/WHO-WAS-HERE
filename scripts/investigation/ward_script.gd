extends RefCounted
## What Paloma can carry, and the fittings in the ward that need one of those things.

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
