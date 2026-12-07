extends RefCounted

const PAIR := ["transfer", "shutter"]
const LOADS := [2, 1, 3]


static func contradiction(ids: Array) -> bool:
	return ids.size() == 2 and PAIR.all(func(k): return k in ids)


static func routing(switches: Array) -> String:
	var load_sum := 0
	for i in LOADS.size():
		if switches[i]:
			load_sum += LOADS[i]
	if load_sum > 3:
		return "The breaker releases. The three-amp line cannot carry that load."
	if switches == [true, true, false]:
		return ""
	return "The line holds, but the observation loop needs both a picture and a release signal."


static func stage(flags: Dictionary) -> int:
	for id in ["awake", "route", "power", "gallery", "finished"]:
		if not flags.get(id, false):
			return ["awake", "route", "power", "gallery", "finished"].find(id)
	if flags.get("glass_done"):
		return 8
	if flags.get("glass_ready") and flags.get("weighed"):
		return 7
	if flags.get("glass_started"):
		return 6
	return 5
