extends SceneTree

const CaseFile = preload("res://scripts/saving/case_file.gd")
const Guide = preload("res://scripts/investigation/guidance.gd")
const Glass = preload("res://scripts/puzzles/glasshouse.gd")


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
	file.stages["awake"] = true
	assert(Guide.lead(file) == "spoon")
	file.carry("spoon")
	assert(Guide.lead(file) == "panel")
	file.use_up("spoon")
	file.stages["panel_open"] = true
	assert(Guide.lead(file) == "release")
	file.stages["ward_door"] = true
	assert(Guide.lead(file) == "bell")
	file.stages["met_bell"] = true
	assert(Guide.lead(file) == "extinguisher")
	file.carry("extinguisher")
	assert(Guide.lead(file) == "case")
	file.use_up("extinguisher")
	file.stages["case_broken"] = true
	assert(Guide.lead(file) == "crowbar")
	file.carry("crowbar")
	assert(Guide.lead(file) == "lever")
	file.use_up("crowbar")
	file.stages["relay_door"] = true
	assert(Guide.lead(file) == "batteries")
	file.carry("batteries")
	assert(Guide.lead(file) == "combine")
	file.use_up("batteries")
	file.carry("torch")
	assert(Guide.lead(file) == "fuse")
	file.carry("fuse")
	assert(Guide.lead(file) == "board")
	file.use_up("fuse")
	file.stages["fuse_in"] = true
	assert(Guide.lead(file) == "dryer")
	file.stages["dryer_off"] = true
	assert(Guide.lead(file) == "generator")
	file.stages["power"] = true
	assert(Guide.lead(file) == "radio_call")
	file.stages["power_call"] = true
	assert(Guide.lead(file) == "shutter")
	file.add_evidence("shutter")
	assert(Guide.lead(file) == "testimony")
	file.stages["testimony"] = 1
	assert(Guide.lead(file) == "find_tape")
	file.add_evidence("surf")
	assert(Guide.lead(file) == "testimony_tape")
	file.stages["confessed"] = true
	assert(Guide.lead(file) == "okafor")
	file.carry("card")
	assert(Guide.lead(file) == "card")
	file.use_up("card")
	file.stages["gallery"] = true
	assert(Guide.lead(file) == "lund")
	file.carry("keys")
	assert(Guide.lead(file) == "drawers")
	file.use_up("keys")
	file.carry("tape_reel")
	assert(Guide.lead(file) == "recorder")
	file.use_up("tape_reel")
	file.stages["reel_on"] = true
	assert(Guide.lead(file) == "recorder")
	file.stages["finished"] = true
	assert(Guide.lead(file) == "glass_door")
	file.stages["elbows"] = [2, 1, 2, 0, 3, 3]
	assert("elbow F clockwise 1 click" in Guide.direct_step("rinse", file, ""))
	file.stages["suspects"] = [4, 5]
	assert("E once" in Guide.direct_step("balance", file, ""))
	assert("F twice" in Guide.direct_step("balance", file, ""))
	assert(Guide.local_waypoint(Vector3(10, 0, 3), Vector3(-10, 1, -3)).x > 0)
	assert(Guide.local_waypoint(Vector3(0, 0, -40), Vector3(10, 1, -3)).z == -35.)
	assert(file.save_at(Vector3(2, 0, 1), 0.3))
	var valid_path: String = file.path
	file.path = "user://absent-directory-%d/case.save" % OS.get_process_id()
	assert(not file.save_at(Vector3.ZERO, 1.))
	assert(file.position == Vector3(2, 0, 1) and is_equal_approx(file.yaw, 0.3))
	file.path = valid_path
	var second = CaseFile.new()
	second.path = file.path
	assert(second.restore())
	assert(second.position == Vector3(2, 0, 1) and second.carries("torch") and second.stages.get("power"))
	DirAccess.remove_absolute(file.path)
	print("PASS evidence, leads, capacity and persistent checkpoint")
	quit()
