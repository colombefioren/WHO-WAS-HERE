extends RefCounted
const Rack = preload("res://scripts/puzzles/glasshouse.gd")

const STATIONS := {
	"contact": "lightframe",
	"rinse": "rinse",
	"balance": "balance"
}


static func lead(file, mode := "play") -> String:
	var s: Dictionary = file.stages
	var e: Array = file.evidence
	if STATIONS.has(mode):
		return STATIONS[mode]
	if not s.get("ward_door"):
		if s.get("bell_calling") and not s.get("bell_heard"):
			return "intercom"
		if not s.get("awake"):
			return "band"
		if not s.get("panel_open"):
			return "panel" if file.carries("spoon") else "spoon"
		return "release"
	if not s.get("met_bell"):
		return "bell"
	if not s.get("power"):
		return power_lead(file)
	if not s.get("power_call"):
		return "radio_call"
	if not s.get("confessed"):
		if int(s.get("testimony", 0)) > 0:
			return "testimony_tape" if "surf" in e else "find_tape"
		return "testimony" if "shutter" in e or "surf" in e else "shutter"
	if not s.get("gallery"):
		return "card" if file.carries("card") else "okafor"
	if not s.get("finished"):
		if file.carries("tape_reel") or s.get("reel_on"):
			return "recorder"
		return "drawers" if file.carries("keys") else "lund"
	if not s.get("glass_started"):
		return "glass_door"
	if s.get("glass_done"):
		return "done"
	if not s.get("rinsed"):
		return "rinse"
	if "specimen" not in e:
		return "specimen"
	if "envelope" not in e:
		return "envelope"
	if not s.get("weighed"):
		return "balance"
	return "lightframe"


## Leads that belong to one goal: the power, and Inez's glasshouse.
const POWER_LEADS := ["extinguisher", "case", "crowbar", "lever", "batteries", "combine", "fuse", "board", "dryer", "generator"]
const GLASS_LEADS := ["glass_door", "rinse", "specimen", "envelope", "balance", "lightframe"]


## The goal of the moment, in Paloma's words, and the things she has noticed it needs, each
## with whether it is done. A note appears only once she has met the problem herself, by
## trying a door or reading a note, so the card remembers for her without solving anything.
## The exact next step stays in the hints.
static func goal(file) -> Dictionary:
	var s: Dictionary = file.stages
	var e: Array = file.evidence
	var key := lead(file)
	var notes: Array = []
	var title := ""
	if key in POWER_LEADS:
		title = "Get the backup generator running in the coastal relay."
		if s.get("noticed_relay_door") or s.get("relay_door"):
			notes.append(["The relay door's motor is dead. It needs a strong lever.", s.get("relay_door", false)])
		if s.get("noticed_fire_case") or s.get("case_broken"):
			notes.append(["A crowbar hangs in the fire point, behind glass.", s.get("took_crowbar", false)])
		if s.get("met_bell"):
			notes.append(["Bell's torch needs two big round batteries.", file.carries("torch")])
		if s.get("noticed_fuse_board") or s.get("fuse_in"):
			notes.append(["The main fuse board has no fuse in it.", s.get("fuse_in", false)])
		if "price_note" in e:
			notes.append(["Price's note: keep the drying cabinet switched OFF.", s.get("dryer_off", false)])
		if s.get("relay_door"):
			notes.append(["Start the generator.", s.get("power", false)])
	elif key in GLASS_LEADS:
		title = "Find out what Inez left in the glasshouse."
		if s.get("noticed_specimen") or s.get("rinsed"):
			notes.append(["Salt has glued Inez's linen shut. It needs rinsing.", s.get("rinsed", false)])
		if s.get("rinsed"):
			notes.append(["Read the fern and Inez's note.", "specimen" in e and "envelope" in e])
		if "envelope" in e:
			notes.append(["Find the sleeve on the balance that holds the glass print.", s.get("weighed", false)])
		if s.get("weighed"):
			notes.append(["Match the fern to its print on the light frame.", s.get("glass_done", false)])
	else:
		match key:
			"band", "intercom":
				title = "Find out who I am, and who M is."
			"spoon", "panel", "release":
				title = "Get out of Observation 04 and find M."
				if s.get("noticed_ward_door") or s.get("noticed_release_panel") or s.get("panel_open"):
					notes.append(["The door is locked. The release panel beside it should let the lock go.", s.get("ward_door", false)])
				if s.get("noticed_release_panel") or s.get("panel_open"):
					notes.append(["The panel's cover is held on by four slotted screws.", s.get("panel_open", false)])
			"bell":
				title = "Find June Bell's night office in Records. She'll know who M is." if not s.get("m_is_mara") else "Find June Bell's night office in Records. She'll know where Mara is."
			"radio_call":
				title = "Wait for June to reach the mainland."
			"shutter", "testimony", "testimony_tape", "find_tape":
				title = "Find out what really happened to Mara."
				var told := int(s.get("testimony", 0))
				notes.append(["June says she took Mara to Q-12 at six.", told > 0])
				if told > 0:
					notes.append(["Now she says Mara was asleep in her bed by six.", s.get("confessed", false)])
			"okafor", "card":
				title = "Get through the walking gallery into the archive."
				if "index" in e:
					notes.append(["Under a red lamp, stand still or stay low.", s.get("gallery", false)])
				if s.get("noticed_archive_door"):
					notes.append(["The archive door wants a staff card with archive access.", s.get("gallery", false)])
			"lund", "drawers", "recorder":
				title = "Find out what they did to me last night."
				if s.get("noticed_drawers"):
					notes.append(["Drawer 04 is mine, and every drawer has its own lock.", s.get("drawer_open", false)])
				if s.get("drawer_open") or file.carries("tape_reel"):
					notes.append(["Play the reel from drawer 04.", s.get("finished", false)])
			_:
				title = "Wait for the boat."
	return {"title": title, "notes": notes}


## The way to the generator: force the relay door, make a light, then fuse, dryer and starter.
static func power_lead(file) -> String:
	var s: Dictionary = file.stages
	if not s.get("relay_door"):
		if file.carries("crowbar"):
			return "lever"
		if s.get("case_broken"):
			return "crowbar"
		return "case" if file.carries("extinguisher") else "extinguisher"
	if not file.carries("torch"):
		return "combine" if file.carries("batteries") else "batteries"
	if not s.get("fuse_in"):
		return "board" if file.carries("fuse") else "fuse"
	if not s.get("dryer_off"):
		return "dryer"
	return "generator"


static func direct_step(key: String, file, default_text: String) -> String:
	if key == "testimony" and "surf" in file.evidence and "shutter" not in file.evidence:
		return "On the statement about taking Mara down at six, choose Show her a record that proves it false. Present Mara’s tape · 18:15."
	if key == "recorder" and file.stages.get("reel_on"):
		return "Use the accession recorder again. Choose Keep listening until the tape ends, then Stop the tape."
	if key == "batteries" and "surf" in file.evidence:
		return "Return to the tape player at Mara’s bed. The recording is filed, so interact once to take the cells."
	if key == "rinse":
		var turns: Array = file.stages.get("elbows", Rack.START)
		var solved := [2, 1, 2, 0, 3, 0]
		for i in [0, 3, 4, 1, 2, 5]:
			var clicks := posmod(solved[i] - int(turns[i]), 4)
			if clicks:
				return (
					"Turn elbow %s clockwise %d %s. Ask again after you turn it; the next instruction follows the water."
					% [Rack.LETTERS[i], clicks, "click" if clicks == 1 else "clicks"]
				)
		return "Water is passing through all six pockets. Choose Lift the linen."
	if key == "balance":
		var suspects: Array = file.stages.get("suspects", [0, 1, 2, 3, 4, 5])
		if suspects.size() == 1:
			return "Only sleeve %s fits your readings. Choose Open %s." % [Rack.LETTERS[int(suspects[0])], Rack.LETTERS[int(suspects[0])]]
		var count := 2 if suspects.size() >= 5 else 1
		var left := PackedStringArray()
		var right := PackedStringArray()
		for i in count:
			left.append(Rack.LETTERS[int(suspects[i])])
			right.append(Rack.LETTERS[int(suspects[i + count])])
		return (
			"Clear the pans. Click %s once for the left pan and %s twice for the right. Release the beam. The glass is on the heavier side, or off both pans if level."
			% [" and ".join(left), " and ".join(right)]
		)
	if key == "lightframe":
		var selected := int(file.stages.get("glass_sheet", 0))
		if selected != 1:
			return "Choose Change sheet until B is in the frame."
		if not file.stages.get("glass_flipped"):
			return "Sheet B is in place. Choose Turn it over so the pinholes line up, then File this exposure."
		return "The pinholes and both breaks match. Choose File this exposure."
	return default_text


static func question(key: String, file) -> String:
	match key:
		"band": return "Where would a nurse write down my name?"
		"intercom", "bell": return "Who else is awake in here?"
		"spoon", "panel", "release": return "How does the door release work with the power out?"
		"extinguisher", "case", "crowbar", "lever": return "What could move the relay door along its track?"
		"batteries", "combine": return "What else in the ward runs on cells like these?"
		"fuse", "board", "dryer", "generator": return "What is stopping the generator from feeding the ward?"
		"shutter", "testimony": return "What could prove where Mara was at six?"
		"find_tape", "testimony_tape": return "What could prove Mara was still awake in bed?"
		"okafor", "card": return "Who had access to the archive?"
		"lund", "drawers", "recorder": return "Where would they keep a recording of my lesson?"
		"rinse": return "What would loosen the cloth without tearing the specimen?"
		"specimen", "envelope", "lightframe": return "What would let me recognise Inez’s specimen in a print?"
		"balance": return "How would the glass change the weight of one sleeve?"
	return goal(file).title


static func local_waypoint(p: Vector3, target: Vector3) -> Vector3:
	# First leave the current side room, then cross the hall thresholds in travel order.
	if absf(p.z) < 5.1 and absf(p.x) > 4.8:
		var side := signf(p.x)
		if target.x * side <= 4.8 or absf(target.z) > 5.1:
			return Vector3(side * 4.45, 1.45, 0)
	for z in [5., -5., -15., -27., -35.]:
		if p.z > z + .9 and target.z < z - .45:
			return Vector3(0, 1.45, z)
	for z in [-35., -27., -15., -5., 5.]:
		if p.z < z - .9 and target.z > z + .45:
			return Vector3(0, 1.45, z)
	if absf(target.x) > 4.8 and absf(target.z) < 5. and p.x * signf(target.x) < 4.45:
		return Vector3(signf(target.x) * 4.85, 1.45, 0)
	return target
