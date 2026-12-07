extends RefCounted
const Rack = preload("res://scripts/puzzles/glasshouse.gd")

const STATIONS := {
	"calls": "calls",
	"circuit": "circuit",
	"comparator": "survey",
	"splicer": "splicer",
	"contact": "lightframe",
	"rinse": "rinse",
	"balance": "balance"
}


static func lead(file, observer: bool, mode := "play") -> String:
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
	if not s.get("route"):
		if "transfer" not in e:
			return "transfer"
		if mode == "compare" and "shutter" in e and not s.get("contradiction"):
			return "pair"
		if "surf" not in e:
			return "surf"
		if "shutter" not in e:
			return "shutter"
		if "ductprint" not in e:
			return "survey"
		return "destination" if s.get("contradiction") else "pair"
	if not s.get("power"):
		return "diagram" if "diagram" not in e else "circuit"
	if not s.get("gallery"):
		if "index" not in e:
			return "index"
		if not observer:
			return "observer"
		return "plate%d" % clampi(int(s.get("contacts", 0)) + 1, 1, 3)
	if not s.get("finished"):
		return "reel" if "reel" not in e else "splicer"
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


static func direct_step(key: String, file, default_text: String) -> String:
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
	if key == "circuit":
		var changes := PackedStringArray()
		for i in 3:
			if bool(file.circuits[i]) != (i < 2):
				changes.append(("turn on " if i < 2 else "turn off ") + ["Imaging head", "Latch coil", "Drying cabinet"][i])
		if changes.is_empty():
			return "Choose Energize the line."
		var steps := ", then ".join(changes)
		return steps.left(1).to_upper() + steps.substr(1) + ". Choose Energize the line."

	if key == "lightframe":
		var selected := int(file.stages.get("glass_sheet", 0))
		if selected != 1:
			return "Choose Change sheet until B is in the frame."
		if not file.stages.get("glass_flipped"):
			return "Sheet B is in place. Choose Turn it over so the pinholes line up, then File this exposure."
		return "The pinholes and both breaks match. Choose File this exposure."
	return default_text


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
