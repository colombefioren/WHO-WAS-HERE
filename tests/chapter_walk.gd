extends SceneTree
## Walks the release route through real collisions, interact detection and menu callbacks.
var game
var shots := ""
var failed := false


func _initialize() -> void:
	run.call_deferred()


func require(ok: bool, why: String) -> void:
	if not ok and not failed:
		failed = true
		push_error("WALK FAILED: " + why)
		quit(1)


func click(text: String) -> void:
	for node in game.ui.screen.find_children("*", "Button", true, false):
		if node.text == text and not node.disabled:
			node.pressed.emit()
			return
	require(false, "Missing enabled button " + text + " in " + game.ui.mode)


func key(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	game._input(e)


func snap(id: String) -> void:
	if shots.is_empty():
		return
	await process_frame
	RenderingServer.force_draw(false)
	require(root.get_texture().get_image().save_png(shots + "/" + id + ".png") == OK, "Capture " + id)


func walk(x: float, z: float) -> void:
	var dest := Vector2(x, z)
	for frame in 950:
		var pos := Vector2(game.player.position.x, game.player.position.z)
		var d := dest - pos
		if d.length() < .12:
			break
		var u := d.normalized()
		game.player.yaw = atan2(-u.x, -u.y)
		game.player.update_aim()
		Input.action_press("forward")
		await physics_frame
	for a in ["left", "right", "forward", "back"]:
		Input.action_release(a)
	for frame in 15:
		await physics_frame
	var final := Vector2(game.player.position.x, game.player.position.z)
	require(dest.distance_to(final) < .45, "Collision on path to " + str(dest) + " at " + str(final))


func face(id: String) -> void:
	# Points the centre of the view at the object, as a player does with the mouse. The
	# camera sits behind her shoulder, so its aim is settled over a few passes.
	var p: Vector3 = game.ward.targets[id].pos
	for pass_ in 6:
		var d: Vector3 = p - game.player.camera.global_position
		game.player.yaw = atan2(-d.x, -d.z)
		game.player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		game.player.update_aim()
	game.refresh_targets()
	require(game.target_id == id, "Expected " + id + " picked " + game.target_id + " at " + str(game.player.position))


func use(id: String) -> void:
	face(id)
	key(KEY_E)
	if game.ward.targets[id].detail and game.ui.mode == "play":
		key(KEY_E)


## Holds up a notebook record against the statement Bell is making.
func present(title: String) -> void:
	click("Show her a record that proves it false")
	require(game.ui.mode == "present", "Record list open")
	for node in game.ui.screen.find_children("*", "Button", true, false):
		if node.accessibility_name == title:
			node.pressed.emit()
			return
	require(false, "Missing record " + title)


## Answers a conversation by taking the first choice each time until it ends.
func talk_through() -> void:
	require(game.ui.mode == "talk", "Conversation open")
	for step in 40:
		if game.ui.mode != "talk":
			return
		var options: Array = game.ui.choice_buttons.filter(func(n): return is_instance_valid(n) and not n.disabled)
		require(not options.is_empty(), "Conversation offers a way on")
		options[0].pressed.emit()
	require(false, "Conversation never ended")


## Picks a carried object from the open "Use what?" list.
func choose(item_name: String) -> void:
	require(game.ui.mode == "use", "Use list open for " + item_name)
	for node in game.ui.screen.find_children("*", "Button", true, false):
		if node.accessibility_name == "Use " + item_name:
			node.pressed.emit()
			return
	require(false, "Missing carried " + item_name)


func collect(id: String) -> void:
	use(id)
	require(game.ui.mode == "evidence" and id in game.file.evidence, "Failed to file " + id)
	key(KEY_ESCAPE)


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.file.path = "user://walk-test-%d.save" % OS.get_process_id()
	DirAccess.remove_absolute(game.file.path)
	game.ui.title()
	await process_frame
	require(game.ui.mode == "title", "Title")
	await snap("01-title")
	var saved_brightness: float = game.file.settings.brightness
	game.file.settings.brightness = 1.4
	game.apply_settings()
	require(is_equal_approx(game.ward.environment.tonemap_exposure, 1.4), "Title previews brightness")
	game.file.settings.brightness = saved_brightness
	game.apply_settings()
	click("Settings")
	var old_size: int = game.file.settings.text_size
	click("Text size   %d%%" % old_size)
	require(game.file.settings.text_size != old_size, "Display control changes the saved text size")
	require(game.ui.text_size(20) == roundi(game.file.settings.text_size / 5.), "Shared type scales from the preference")
	await snap("01b-large-text")
	game.option("text_size", old_size)
	game.ui.settings()
	click("Sound")
	click("Controls")
	var pace_found := false
	for slider: HSlider in game.ui.screen.find_children("*", "HSlider", true, false):
		if slider.accessibility_name == "Walking speed":
			pace_found = slider.min_value == 70 and slider.max_value == 140 and slider.value == game.file.settings.walking_speed
	require(pace_found, "Controls shows the saved walking pace and range")
	var forward_key: String = game.binding("forward")
	click("Rebind forward    " + forward_key)
	key(KEY_E)
	require(game.ui.mode == "binding" and game.binding("forward") == forward_key, "Rejected key keeps the binding")
	var told: bool = game.ui.screen.find_children("*", "Label", true, false).any(func(l): return l.text == "E already controls Interact.")
	require(told, "Explain why a key was rejected")
	key(KEY_ESCAPE)
	click("Rebind interact    E")
	key(KEY_G)
	var remap := InputEventKey.new()
	remap.physical_keycode = KEY_G
	remap.pressed = true
	require(remap.is_action_pressed("interact") and game.binding("interact") == "G", "Interaction accepts the new physical key")
	require(game.bind_instructions("Press E. Hold C.") == "Press G. Hold C.", "Interaction hint follows the binding")
	game.load_keys()
	require(game.binding("interact") == "G", "Reload keeps the interaction binding")
	click("Rebind interact    G")
	key(KEY_E)
	key(KEY_ESCAPE)
	var title_ward: Node3D = game.ward
	click("Play")
	require(game.ui.mode == "awakening", "Awakening")
	require(game.ward == title_ward, "Play reuses the ward already drawn behind the title")
	click("Stand up")
	for i in 20:
		await physics_frame
	await snap("02-observation")
	key(KEY_F)
	require(not game.player.torch.visible, "No torch before Bell lends one")
	key(KEY_H)
	click("Show next hint")
	require(game.file.hints.get("band", 0) == 2, "Progressive hint")
	key(KEY_H)
	require(game.file.hints.get("band", 0) == 2, "Repeated shortcut does not reveal a stronger hint")
	click("Show me the method")
	click("Give me the next step")
	require(game.file.hints.get("band", 0) == 4, "Answer tier is explicit and saved")
	click("Show me where")
	require(game.ui.mode == "play" and game.ui.tracking, "Hint marker")
	game.ui.update_direction()
	require(game.ui.trail_marker.visible, "Wristband waypoint")
	await walk(-1, 9.45)
	collect("band")
	key(KEY_TAB)
	require(game.ui.mode == "notebook" and game.ui.section == "questions", "Notebook opens on Paloma's questions")
	var named: bool = game.ui.screen.find_children("*", "Label", true, false).any(func(l): return "PALOMA, 19" in l.text)
	require(named, "The band answers who she is")
	key(KEY_TAB)
	await walk(-1.45, 10.9)
	collect("chart")
	require(game.Story.questions(game.file).size() == 5, "The chart raises the 02:00 question beside Who is M")
	await walk(-1, 9.45)
	for i in 30:
		await physics_frame
	key(KEY_V)
	require(not game.player.first and not game.player.model.visible, "Camera clears Paloma before showing her")
	for i in 20:
		await physics_frame
	require(game.player.model.visible, "Third person restores Paloma")
	game.player.reduced = true
	key(KEY_V)
	require(game.player.first and game.player.camera.position.z < .03 and not game.player.model.visible, "Reduced motion cuts straight to first person")
	key(KEY_V)
	for i in 20:
		await physics_frame
	game.player.reduced = not game.file.settings.motion
	require(game.player.model.visible, "Reduced motion restores third-person visibility once the arm is clear")
	require(game.file.stages.get("bell_calling", false) and game.lead() == "intercom", "Reading the band brings a call")
	await walk(0, 6.55)
	use("ward_door")
	require(not game.file.stages.get("ward_door", false), "Lockdown holds the observation door")
	await walk(-2.6, 6.1)
	use("intercom")
	talk_through()
	require(game.file.stages.get("bell_heard", false) and game.ui.mode == "play", "Bell explains the release")
	await walk(-1.1, 6.2)
	use("release_panel")
	require(game.ui.mode == "play" and not game.file.stages.get("panel_open", false), "Empty hands cannot open the panel")
	require(game.lead() == "spoon", "Hint points to the spoon")
	await walk(-.8, 9.2)
	use("spoon")
	require(game.file.carries("spoon") and not game.ward.pickups.spoon.visible, "Spoon carried")
	key(KEY_I)
	require(game.ui.mode == "notebook" and game.ui.section == "items", "Carried objects page")
	key(KEY_I)
	require(game.ui.mode == "play", "Carried page closes with I")
	game.ui.section = "records"
	await walk(-1.1, 6.2)
	use("release_panel")
	choose("Spoon")
	require(game.file.stages.get("panel_open", false) and not game.file.carries("spoon"), "Spoon turns the screws")
	use("release_panel")
	require(game.file.stages.get("ward_door", false), "Release handle opens the door")
	await walk(0, 6.55)
	await walk(0, 3.25)
	await walk(1.68, 3.4)
	use("plan")
	require(game.file.carries("plan"), "Takes the evacuation plan off the hall wall")
	key(KEY_M)
	require(game.ui.mode == "map", "M opens the plan")
	key(KEY_M)
	require(game.ui.mode == "play", "M puts the plan away")
	use("station")
	click("The band says Observation Four. I opened the door with a spoon.")
	key(KEY_ESCAPE)
	await walk(0, 3.25)
	await walk(0, 0)
	await walk(-1.5, -2.5)
	collect("rook")
	await walk(0, 0)
	await walk(-9.8, 0)
	await walk(-10.45, 2.75)
	collect("transfer")
	await walk(-9.32, 2.8)
	collect("drawing")
	await walk(-9.82, 0)
	await walk(-10.50, -2.7)
	collect("surf")
	use("surf")
	require(game.file.carries("batteries") and not game.file.carries("dead_torch"), "Save the tape before salvaging its batteries on the first visit")
	use("surf")
	require(game.file.inventory.count("batteries") == 1 and "surf" in game.file.evidence, "The spent player gives no duplicate cells and the testimony record stays filed")
	await walk(-9.8, 0)
	await walk(0, 0)
	await walk(8.55, 0)
	await walk(8.3, 2.6)
	await walk(11.5, 3.1)
	use("hatch")
	talk_through()
	require(game.file.carries("radio") and game.file.carries("dead_torch"), "Bell hands over her radio and torch")
	key(KEY_R)
	talk_through()
	require(game.ui.mode == "play", "Radio call ends")
	var old_subtitles: bool = game.file.settings.subtitles
	game.file.settings.subtitles = false
	game.ui.radio_queue = [["BELL", "The walkie's on channel two. Press R and talk to me, wherever you are. Ask me anything."]]
	game.ui.show_radio_line()
	require(game.voices.speaking() and not game.ui.radio_box.visible, "Subtitles off leaves recorded radio audible")
	game.ui.radio_queue = [["PALOMA", "Four notes."]]
	game.ui.show_radio_line()
	require(game.ui.radio_box.visible, "Unrecorded radio text remains readable")
	game.ui.radio_queue.clear()
	game.ui.show_radio_line()
	game.ui.radio_time = 0.
	game.file.settings.subtitles = old_subtitles
	require(game.file.carries("batteries"), "Taking Bell's torch keeps the cells already salvaged in Residence")
	key(KEY_F)
	require(not game.player.torch.visible, "A dead torch gives no light")
	key(KEY_I)
	click("Dead torch")
	click("Use it with: Batteries")
	require(game.file.carries("torch") and game.player.torch.visible, "Batteries make the torch work")
	key(KEY_I)
	key(KEY_F)
	await walk(8.3, 2.6)
	await walk(8.3, .1)
	await walk(9.75, .15)
	use("shutter")
	click("Read transcript")
	require("shutter" in game.file.evidence and game.ui.mode == "evidence", "Shutter roll filed")
	key(KEY_ESCAPE)
	await walk(10.9, .15)
	collect("photo")
	game.ui.open_entry = ""
	key(KEY_TAB)
	click("Records")
	var marked: Array = game.ui.screen.find_children("*", "Button", true, false).filter(
		func(b): return b.text == game.chapter.entries[game.file.evidence.back()][1]
	)
	require(marked.size() == 1 and marked[0].button_pressed, "Notebook marks the open entry")
	key(KEY_TAB)
	require(game.lead() == "extinguisher", "Bell's plan starts with the fire point")
	await walk(8.3, 2.0)
	await walk(7.2, 3.95)
	use("extinguisher")
	require(game.file.carries("extinguisher") and not game.ward.pickups.extinguisher.visible, "Extinguisher carried")
	await walk(7.0, 0)
	await walk(0, 0)
	await walk(-1.85, -4.0)
	use("fire_case")
	choose("Walkie-talkie")
	require(not game.file.stages.get("case_broken", false) and game.ui.mode == "use", "A walkie-talkie cannot break glass")
	choose("Fire extinguisher")
	require(game.file.stages.get("case_broken", false) and not game.file.carries("extinguisher"), "Extinguisher breaks the glass")
	use("fire_case")
	require(game.file.carries("crowbar") and not game.ward.case_bar.visible, "Crowbar taken")
	await walk(0, -4.0)
	use("relay_door")
	choose("Crowbar")
	require(game.file.stages.get("relay_door", false), "Crowbar forces the relay door")
	key(KEY_ESCAPE)
	click("Save checkpoint")
	var previous: Vector3 = game.player.position
	game.begin(true)
	require(
		game.player.position.distance_to(previous) < .1 and "surf" in game.file.evidence and game.file.stages.has("own_record"), "Continue"
	)
	require(game.file.carries("torch") and game.ward.shards.visible and not game.ward.case_bar.visible, "Continue keeps the ward as it was")
	await walk(0, -6.2)
	await walk(-2.0, -6.15)
	use("price_note")
	require("price_note" not in game.file.evidence and game.ui.mode == "play", "Nothing can be read in the dark")
	key(KEY_F)
	collect("price_note")
	await walk(1.7, -8.9)
	collect("price")
	require(game.file.carries("fuse"), "Price's fuse")
	await walk(0, -11.5)
	await walk(-1.15, -12.7)
	use("fuse_board")
	choose("Fuse")
	require(game.file.stages.get("fuse_in", false), "Fuse in the board")
	await walk(1.0, -12.4)
	await walk(2.8, -12.45)
	use("generator")
	require(game.file.stages.get("shorted", false) and not game.file.stages.get("power", false), "The flooded dryer shorts the line")
	await walk(3.9, -11.5)
	await walk(4.1, -9.15)
	use("dryer_switch")
	require(game.file.stages.get("dryer_off", false), "Dryer switched off")
	await walk(3.9, -11.5)
	await walk(2.8, -12.45)
	use("generator")
	require(game.file.stages.get("power", false) and game.ward.relay_lamp.visible, "Generator restores power")
	for i in 600:
		if game.ui.mode == "talk":
			break
		await physics_frame
	talk_through()
	require(game.ui.mode == "testimony" and not game.file.stages.get("gallery_door", false), "Bell gives her account of Mara")
	present("Q–12 shutter roll")
	require(game.ui.mode == "testimony" and not game.file.stages.has("testimony"), "The roll does not break her first statement")
	key(KEY_H)
	require(game.ui.hint_key == "testimony", "Testimony hint")
	key(KEY_ESCAPE)
	require(game.ui.mode == "testimony", "Hint returns to the testimony")
	click("Next statement")
	present("Q–12 shutter roll")
	talk_through()
	require(game.ui.mode == "testimony" and game.file.stages.get("testimony") == 1, "Bell changes her story")
	click("Stop for now")
	await walk(0.4, -13.8)
	use("gallery_door")
	require(not game.file.stages.get("gallery_door", false), "Gallery stays shut while Bell lies")
	require(game.lead() == "testimony_tape", "Lead follows the second account")
	key(KEY_R)
	talk_through()
	click("Next statement")
	present("Mara’s tape · 18:15")
	talk_through()
	require(game.file.stages.get("confessed", false) and game.file.stages.get("gallery_door", false), "Bell confesses and opens the gallery")
	await walk(0, -13)
	await walk(0, -16.8)
	await walk(-2.53, -16.65)
	collect("index")
	await walk(0, -16.8)
	game.scanner.time = 0.
	await walk(0, -26.0)
	use("archive_door")
	require(game.ui.mode == "use" and not game.file.stages.get("gallery", false), "Archive door asks for a card")
	key(KEY_ESCAPE)
	require(game.lead() == "okafor", "Lead points to Okafor")
	await walk(0, -21.0)
	game.scanner.time = 8.98
	Input.action_press("right")
	for i in 73:
		await physics_frame
	Input.action_release("right")
	require(game.player.position.z > -17.0, "The red lamp drives Paloma back")
	await snap("03-gallery")
	Input.action_press("crouch")
	await walk(0, -22.0)
	await walk(3.0, -24.0)
	Input.action_release("crouch")
	use("okafor")
	require("okafor" in game.file.evidence and game.file.carries("card"), "Okafor's card")
	key(KEY_ESCAPE)
	Input.action_press("crouch")
	await walk(0.6, -26.1)
	Input.action_release("crouch")
	use("archive_door")
	choose("Okafor's card")
	require(game.file.stages.get("gallery", false) and game.file.stages.get("archive_door", false), "Card opens the archive")
	await walk(3.0, -24.0)
	use("okafor")
	key(KEY_ESCAPE)
	require(not game.file.carries("card"), "Reading Okafor again gives no second card")
	await walk(0.3, -26.0)
	await walk(0, -28.7)
	await walk(-1.72, -30.2)
	collect("reel")
	await walk(1.0, -31.4)
	use("recorder")
	require(game.ui.mode == "use" and game.lead() == "lund", "Recorder needs a reel")
	key(KEY_ESCAPE)
	await walk(-1.5, -31.6)
	await walk(-3.0, -32.5)
	use("lund")
	require(game.file.carries("keys"), "Lund's keys")
	key(KEY_ESCAPE)
	await walk(-1.0, -31.4)
	await walk(3.4, -31.3)
	await walk(2.1, -29.2)
	collect("note")
	await walk(3.4, -31.3)
	await walk(3.6, -33.0)
	use("drawers")
	choose("Lund's keys")
	require(game.file.carries("tape_reel") and game.file.stages.get("drawer_open", false), "Drawer 04 gives up its reel")
	await walk(1.9, -31.9)
	use("recorder")
	choose("Reel 06 → 04")
	require(game.ui.mode == "playback", "Reel plays")
	key(KEY_ESCAPE)
	require(game.lead() == "recorder" and not game.file.stages.get("finished", false), "Leaving the tape keeps it on the spindle")
	use("recorder")
	click("Keep listening")
	click("Keep listening")
	click("Stop the tape")
	require(game.ui.mode == "finale" and "echo" in game.file.evidence, "Chapter ending")
	await snap("04-accession")
	game.begin(true)
	require(game.ui.mode == "finale", "Finished checkpoint")
	click("Follow the shutter into the glasshouse")
	await walk(0, -32.)
	await walk(0, -37.8)
	await walk(-2.85, -37.95)
	use("rinse")
	click("Lift the linen")
	require(not game.file.stages.get("rinsed"), "Dry linen")
	var tiles: Array = game.ui.screen.find_children("*", "Button", true, false)
	for tile in tiles:
		if tile.tooltip_text.begins_with("A ·"):
			tile.pressed.emit()
			break
	require(int(game.file.stages.elbows[0]) == 1, "Rotate elbow using the tile")
	key(KEY_H)
	click("Show next hint")
	key(KEY_ESCAPE)
	require(game.ui.mode == "rinse" and game.file.hints.rinse == 2, "Bench hints")
	game.begin(true)
	await physics_frame
	use("rinse")
	var solution := [2, 1, 2, 0, 3, 0]
	for i in 6:
		while int(game.file.stages.elbows[i]) != solution[i]:
			game.ui.rotate_elbow(i)
	click("Lift the linen")
	require(game.file.stages.get("rinsed", false), "Water reaches the bath")
	await walk(2.85, -37.95)
	use("balance")
	require(game.ui.mode == "play", "The sealed sleeves wait until Inez's note says what to look for")
	await walk(0, -37.9)
	await walk(0, -42.)
	await walk(-2.1, -41.9)
	collect("envelope")
	await walk(0, -42.)
	await walk(0, -37.9)
	await walk(2.85, -37.95)
	use("balance")
	click("Release the beam")
	require(not game.file.stages.has("weighings"), "Reject empty pans")
	for i in 4:
		game.ui.move_sleeve(i)
		if i >= 2:
			game.ui.move_sleeve(i)
	click("Release the beam")
	var pair: Array = game.file.stages.suspects
	require(pair.size() == 2, "Two sleeves remain after the first weighing")
	click("Open " + game.ui.Rack.LETTERS[int(pair[0])])
	require(not game.file.stages.get("weighed"), "An ambiguous sleeve stays sealed")
	game.begin(true)
	await physics_frame
	use("balance")
	click("Clear the pans")
	game.ui.move_sleeve(int(pair[0]))
	game.ui.move_sleeve(int(pair[1]))
	game.ui.move_sleeve(int(pair[1]))
	click("Release the beam")
	var carrier := int(game.file.stages.master_sleeve)
	click("Open " + game.ui.Rack.LETTERS[(carrier + 1) % 6])
	require(game.ui.mode == "balance", "Reject disproven sleeve")
	click("Open " + game.ui.Rack.LETTERS[carrier])
	require(game.file.stages.get("weighed", false), "Glass carrier recovered")
	await walk(0, -37.9)
	await walk(0, -42.)
	await walk(0, -46.5)
	await walk(2.28, -46.6)
	collect("specimen")
	await walk(0, -46.6)
	await walk(.45, -49.8)
	use("lightframe")
	click("File this exposure")
	require(game.ui.mode == "contact", "Reject reversed exposure")
	click("Turn it over")
	click("File this exposure")
	require(not game.file.stages.get("glass_done"), "Reject wrong frond")
	click("Change sheet")
	click("File this exposure")
	require(game.ui.mode == "glass_ending" and "second_donor" in game.file.evidence, "Glasshouse coda")
	game.begin(true)
	require(game.ui.mode == "glass_ending", "Restore completed glasshouse")
	DirAccess.remove_absolute(game.file.path)
	if not failed:
		print(
			"PASS menu, collision walk, investigation, carried tools, checkpoint, power chain, testimony, gallery card, archive reel, rinse, balance, mirrored print and both codas"
		)
	if failed:
		quit(1)
	else:
		await game.quit_game()
