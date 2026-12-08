extends SceneTree
## Starts with a version-two glasshouse checkpoint. Walk to each fitting through real
## collisions, use the normal action, reload mid-puzzle and branch only the test file.
var game
var island
var failed := false
var shots := ""


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, reason: String) -> void:
	if not ok and not failed:
		failed = true
		push_error(reason)
		quit(1)


func click(words: String) -> void:
	var surface = island.ui if is_instance_valid(island) else game.ui
	for b in surface.screen.find_children("*", "Button", true, false):
		if b.text == words and not b.disabled:
			b.pressed.emit()
			return
	check(false, "No button %s in %s" % [words, surface.mode])


func key(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	game._input(e)


func play() -> void:
	if island.ui.mode != "play":
		key(KEY_ESCAPE)


func walk(x: float, z: float) -> void:
	var dest := Vector2(x, z)
	for frame in 700:
		var p: Vector3 = island.player.position
		var d := dest - Vector2(p.x, p.z)
		if d.length() < .12:
			break
		island.player.yaw = atan2(-d.x, -d.y)
		island.player.update_aim()
		Input.action_press("forward")
		await physics_frame
	Input.action_release("forward")
	for frame in 12:
		await physics_frame
	var end: Vector3 = island.player.position
	check(
		dest.distance_to(Vector2(end.x, end.z)) < .45,
		"Blocked walking to %s from %s in %s" % [dest, end, island.place]
	)


func use(id: String) -> void:
	play()
	var pos: Vector3 = island.ward.targets[id].pos
	var approach := pos.z + 1.17 if id != "back" else pos.z - 1.2
	await walk(0, island.player.position.z)
	await walk(0, approach)
	await walk(pos.x, approach)
	# Points the centre of the view at it, as a player does with the mouse.
	# The camera arm settles against walls over a frame, so the aim is checked again after.
	for pass_ in 8:
		var look: Vector3 = pos - island.player.camera.global_position
		island.player.yaw = atan2(-look.x, -look.z)
		island.player.pitch = atan2(look.y, Vector2(look.x, look.z).length())
		island.player.update_aim()
		if pass_ % 2:
			await physics_frame
	island.refresh_target()
	check(
		island.target_id == id,
		(
			"Expected %s, facing %s from %s in %s"
			% [id, island.target_id, island.player.position, island.place]
		)
	)
	key(KEY_E)


func reload_checkpoint() -> void:
	game.return_to_title()
	island = null
	game.begin(true)
	island = game.island
	await physics_frame


func photo(id: String) -> void:
	if shots.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(shots + "/" + id + ".jpg", .94)


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.file.path = "user://island-test-%d.save" % OS.get_process_id()
	game.file.fresh()
	game.file.stages.glass_done = true
	game.file.save_at(Vector3(0, .08, -49), 0)
	game.begin(true)
	check(game.ui.mode == "glass_ending", "Restore legacy glasshouse coda")
	click("Follow the sea wall to the sounding house")
	island = game.island
	click("Stand and listen")
	await photo("pier")
	key(KEY_H)
	click("A clearer hint")
	click("A clearer hint")
	key(KEY_ESCAPE)
	await use("rubbing")
	await use("soundings")
	await use("back")
	check(
		game.island == null and game.ui.mode == "play" and game.player.position.z < -45,
		"Back through to the glasshouse"
	)
	game.begin(true)
	check(game.island == null and game.ui.mode == "play", "Reload in the ward")
	var d: Vector3 = game.ward.targets.lightframe.pos - game.player.position - Vector3.UP * 1.42
	game.player.yaw = atan2(-d.x, -d.z)
	game.player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	game.player.update_aim()
	key(KEY_E)
	check(game.ui.mode == "glass_ending", "Reopen the route at Inez’s contact frame")
	island = null
	click("Follow the sea wall to the sounding house")
	island = game.island
	check(island.has_note("rubbing"), "Keep evidence on a round trip")
	key(KEY_ESCAPE)
	click("Controls and settings")
	check(game.ui.visible and game.ui.mode == "settings", "Ward settings from campaign")
	key(KEY_ESCAPE)
	check(island.ui.visible and island.ui.mode == "pause", "Return from settings")
	await use("weights")
	click("Lift the gate")
	check(not island.state.get("gate"), "Wrong gate setting")
	click("House → Pier")
	await reload_checkpoint()
	check(island.state.weights == [0, 3, 0], "Keep partial counterweights")
	await use("weights")
	click("Pier → Sea")
	click("Pier → Sea")
	click("Lift the gate")
	await use("exit")
	check(island.place == "office", "Access the office")
	play()
	await photo("office")
	await use("order")
	await use("clock")
	await use("strips")
	await use("file")
	click("File the incident")
	check(not island.has_note("carbon"), "Incorrect timeline stays editable")
	click("Earlier · Chair")
	click("Earlier · Chair")
	for i in 3:
		click("Later · Bed")
	click("File the incident")
	check(island.has_note("carbon"), "Incident carbon")
	await use("exit")
	await use("trace")
	await use("lamp_note")
	await use("birth")
	click("The director speaking")
	check(not island.has_note("birth"), "Reject the director’s final transmission")
	click("Continue")
	click("The observation lamp")
	await use("mother")
	check(island.state.get("met", false), "Meet mother")
	await use("trolley")
	await use("mother")
	click("Wind the jack and slide the rail clear")
	await use("power")
	click("Supply the chair lift")
	check(not island.state.get("lift"), "Both loads trip")
	click("Continue")
	click("Disconnect the dryer")
	click("Supply the chair lift")
	await use("mother")
	check(island.state.get("rescued", false), "Rescue")
	await use("mother")
	click("Tell her about the lamp and the blank stretch of paper")
	await use("exit")
	await use("backup")
	await use("exit")
	check(island.ui.mode == "writer", "Writer reachable")
	check(not has_button("Accept her mother’s offer"), "No transfer without consent")
	island.save()
	var pre_choice := FileAccess.get_file_as_string(game.file.path)
	for ending in ["daughter", "stranger"]:
		await resolve(ending)
		game.return_to_title()
		island = null
		var f := FileAccess.open(game.file.path, FileAccess.WRITE)
		f.store_string(pre_choice)
		f.close()
		game.begin(true)
		island = game.island
		await physics_frame
	await use("back")
	await use("trolley")
	await use("mother")
	click("Connect the reserve and wait for the steady lamp")
	await use("back")
	await use("manual")
	await use("exit")
	await use("exit")
	await use("bridge")
	click("Close bridge")
	check(not island.state.get("bridged"), "Live changeover rejects unsafe sequence")
	click("Continue")
	click("Start spare supply")
	click("Close bridge")
	click("Disconnect local supply")
	await use("mother")
	click("Ask if she understands what happens to her")
	await resolve("inheritance")
	game.return_to_title()
	DirAccess.remove_absolute(game.file.path)
	if not failed:
		print(
			"PASS glasshouse handoff, real collision route, tide, timeline, recorder, rescue, hidden consent path and all three persistent endings"
		)
	await game.quit_game()


func has_button(words: String) -> bool:
	for b in island.ui.screen.find_children("*", "Button", true, false):
		if b.text == words and not b.disabled:
			return true
	return false


func resolve(id: String) -> void:
	await use("exit")
	var selection: String = {
		"daughter": "Restore the original Paloma",
		"stranger": "Destroy the baseline and leave",
		"inheritance": "Accept her mother’s offer"
	}[id]
	click(selection)
	click("Step away")
	check(not island.state.has("ending"), "Can step away before committing")
	click(selection)
	click("Commit this choice")
	check(island.state.ending == id and island.place == "dock", "Committed choice " + id)
	await reload_checkpoint()
	check(island.mothers_body() == (id == "inheritance"), "Body perspective " + id)
	await use("passenger")
	check(island.state.complete, "Reached passenger " + id)
	if id == "inheritance":
		for frame in 280:
			await physics_frame
		check(island.ui.mode == "ending", "Fade from the embrace")
	await reload_checkpoint()
	check(
		island.ui.mode == "ending" and island.state.ending == id, "Restore completed ending " + id
	)
