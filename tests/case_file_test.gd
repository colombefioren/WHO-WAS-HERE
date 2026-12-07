extends SceneTree

const CaseFile = preload("res://scripts/saving/case_file.gd")
const Guide = preload("res://scripts/investigation/guidance.gd")
const Glass = preload("res://scripts/puzzles/glasshouse.gd")
const Reasoning = preload("res://scripts/investigation/reasoning.gd")


func _initialize() -> void:
	assert(not Glass.trace(Glass.START).drains)
	assert(Glass.trace([2, 1, 2, 0, 3, 0]).drains)
	for master in 6:
		var pair := Glass.compare([1, 1, 2, 2, 0, 0], [0, 1, 2, 3, 4, 5], master)
		assert(pair.size() == 2)
		var pans := [0, 0, 0, 0, 0, 0]
		pans[pair[0]] = 1
		pans[pair[1]] = 2
		assert(Glass.compare(pans, pair, master) == [master])
	var file = CaseFile.new()
	file.path = "user://wwh-test-case.save"
	assert(file.add_evidence("transfer"))
	assert(not file.add_evidence("transfer"))
	assert(Reasoning.contradiction(["shutter", "transfer"]))
	assert(not Reasoning.contradiction(["surf", "transfer"]))
	assert(not Reasoning.routing([true, false, true]).is_empty())
	assert(Reasoning.routing([true, true, false]).is_empty())
	file.stages["awake"] = true
	assert(Guide.lead(file, false) == "spoon")
	file.carry("spoon")
	assert(Guide.lead(file, false) == "panel")
	file.use_up("spoon")
	file.stages["panel_open"] = true
	assert(Guide.lead(file, false) == "release")
	file.stages["ward_door"] = true
	assert(Guide.lead(file, false) == "bell")
	file.stages["met_bell"] = true
	assert(Guide.lead(file, false) == "surf")
	file.add_evidence("shutter")
	assert(Guide.lead(file, false, "compare") == "pair")
	file.stages["elbows"] = [2, 1, 2, 0, 3, 3]
	assert("elbow F clockwise 1 click" in Guide.direct_step("rinse", file, ""))
	file.stages["suspects"] = [4, 5]
	assert("E once" in Guide.direct_step("balance", file, ""))
	assert("F twice" in Guide.direct_step("balance", file, ""))
	assert(Guide.local_waypoint(Vector3(10, 0, 3), Vector3(-10, 1, -3)).x > 0)
	assert(Guide.local_waypoint(Vector3(0, 0, -40), Vector3(10, 1, -3)).z == -35.)
	file.links = ["shutter", "transfer"]
	assert(file.save_at(Vector3(2, 0, 1), 0.3))
	var second = CaseFile.new()
	second.path = file.path
	assert(second.restore())
	assert(second.links == file.links and second.position == Vector3(2, 0, 1))
	assert(Reasoning.stage(second.stages) == 1)
	DirAccess.remove_absolute(file.path)
	print("PASS evidence, hypothesis, capacity and persistent checkpoint")
	quit()
