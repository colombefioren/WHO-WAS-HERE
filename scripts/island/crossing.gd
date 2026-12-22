extends Node3D

const GUIDE = preload("res://resources/island/field_guide.tres")
const Rooms = preload("res://scripts/island/rooms.gd")
const Walker = preload("res://scripts/player/walker.gd")
const ORDER := ["tide", "office", "recovery", "lab", "dock"]
var host
var file
var state: Dictionary
var place: String
var ward: Rooms
var player: Walker
var ui := preload("res://scripts/island/crossing_ui.gd").new()
var stories := preload("res://scripts/island/stations.gd").new()
var playing := false
var target_id := ""
var saved_ok := true
var focus_timer := 0.
var chair_rims: Node3D
var knock_time := 3.
var second_knock := false


func start(owner_game, resume: bool) -> void:
	host = owner_game
	file = host.file
	if not file.stages.has("crossing"):
		file.stages["crossing"] = {"place": "tide", "notes": []}
	state = file.stages.crossing
	state.in_ward = false
	# JSON numbers hydrate as floats. The mechanism detents are discrete stops.
	for key in ["weights", "times"]:
		if state.has(key):
			state[key] = state[key].map(func(value): return int(value))
	stories.game = self
	add_child(ui)
	ui.setup(self)
	var where := str(state.place)
	load_room(where, file.position if resume else Vector3(0, .06, 5.92), file.yaw if resume else 0.)
	if state.get("complete"):
		ui.finished()
	elif resume or state.get("visited_tide"):
		ui.play()
	else:
		ui.intro()
	state.visited_tide = true
	save()


func load_room(id: String, pos: Vector3, angle: float) -> void:
	host.stop_audition()
	for stream in host.sound.get_children():
		if stream is AudioStreamPlayer3D:
			stream.stop()
			stream.queue_free()
	if is_instance_valid(ward):
		remove_child(ward)
		ward.queue_free()
	place = id
	state.place = id
	ward = Rooms.new()
	add_child(ward)
	ward.build(id, state, file.settings.quality)
	if not is_instance_valid(player):
		player = Walker.new()
		add_child(player)
		player.footfall.connect(
			func(speed):
				host.sound.located("step", player.position, "Effects", -13 if speed < 1.5 else -8)
		)
	player.position = pos
	player.yaw = angle
	player.pitch = -.13
	player.model.rotation.y = angle
	player.velocity = Vector3.ZERO
	player.update_aim()
	player.perspective(mothers_body() or player.first)
	# Start close while the new room's collision bodies enter the physics world.
	player.arm.spring_length = .015
	player.camera.position.z = .015
	player.model.hide()
	if mothers_body():
		player.shoulder_offset = 0.
		player.pivot.position = Vector3(0, 1.17, 0)
		player.arm.spring_length = .025
		chair_rims = preload("res://assets/models/wheelchair_01.glb").instantiate()
		player.add_child(chair_rims)
		chair_rims.rotation.y = angle + PI
	target_id = ""
	apply_preferences()
	host.sound.located(
		"sea" if place in ["tide", "dock"] else "vent", Vector3(-5, 1, -1), "Ambient", -15, true
	)
	# Somewhere past the north gate a child is humming: Mara, ahead on the way to the boat.
	if place == "tide" and not has_note("chalk"):
		host.sound.located("lullaby", Vector3(0, 1.2, -14), "Dialogue", -6, true)
	if place == "recovery":
		knock_time = 3.
		second_knock = false
		host.sound.located("drips", Vector3(3, .5, -3), "Ambient", -20, true)
	host.background.volume_db = -27


func mothers_body() -> bool:
	return place == "dock" and state.get("ending") == "inheritance"


func apply_preferences() -> void:
	player.walk_multiplier = clampf(file.settings.walking_speed, 70., 140.) / 100.
	player.sensitivity = file.settings.sensitivity
	player.invert = file.settings.invert
	player.reduced = not file.settings.motion
	player.torch.shadow_enabled = file.settings.quality
	ward.environment.tonemap_exposure = file.settings.brightness
	ward.apply_quality(file.settings.quality)


func set_playing(value: bool) -> void:
	playing = value
	if is_instance_valid(player):
		player.enabled = value and not mothers_body()
		player.velocity = Vector3.ZERO
	if not value:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif is_instance_valid(player):
		player.capture_pointer()


func save() -> void:
	if is_instance_valid(player):
		saved_ok = file.save_at(player.position, player.yaw)


func note(id: String) -> void:
	if id not in state.notes:
		state.notes.append(id)
		save()


func has_note(id: String) -> bool:
	return id in state.notes


func trace_lead() -> String:
	if not has_note("trace"):
		return "trace"
	if not has_note("lamp_note"):
		return "lamp_note"
	return "birth"


func lead(view := "") -> String:
	match view:
		"accident":
			return trace_lead()
		"trace_mark":
			return "mark"
		"weights":
			return "to_office" if state.get("gate") else "weights"
		"drum":
			return "to_recovery" if has_note("carbon") else "file"
		"lift":
			return "chair" if state.get("lift") else "power"
		"bridge":
			if state.get("bridged"):
				return "decision" if state.get("consent") else "consent"
			return "bridge" if has_note("manual") else "manual"
	match place:
		"tide":
			if not has_note("soundings"):
				return "soundings"
			if not has_note("rubbing"):
				return "rubbing"
			return "to_office" if state.get("gate") else "weights"
		"office":
			for id in ["order", "strips", "clock"]:
				if not has_note(id):
					return id
			return "to_recovery" if has_note("carbon") else "file"
		"recovery":
			if not has_note("birth"):
				return trace_lead()
			if not state.get("met"):
				return "mother"
			if not state.get("freed"):
				return "jack" if state.get("crank") else "crank"
			if not state.get("rescued"):
				return "chair" if state.get("lift") else "power"
			return "to_lab" if state.get("disclosed") else "truth"
		"lab":
			return "decision" if has_note("backup") else "backup"
	return "reunion" if mothers_body() else "dock"


func go(id: String, back := false) -> void:
	load_room(id, Vector3(0, .08, -5.92 if back else 5.92), PI if back else 0.)
	save()
	if back or state.get("visited_" + id):
		ui.play()
	else:
		state["visited_" + id] = true
		ui.intro()


func commit_ending(id: String) -> void:
	var landing := Vector3(0, .08, 5.92)
	state.ending = id
	state.place = "dock"
	saved_ok = file.save_at(landing, 0.)
	if not saved_ok:
		state.erase("ending")
		state.place = place
		ui.message("Checkpoint", "The writer couldn't save this choice. Check the save location and try again.", ui.writer)
		return
	state.visited_dock = true
	load_room("dock", landing, 0.)
	ui.intro()


func forward() -> void:
	match place:
		"tide":
			if state.get("gate"):
				go("office")
			else:
				ui.message(
					"The gate chain",
					"The weights are pulling against each other. The chain won’t lift."
				)
		"office":
			if has_note("carbon"):
				go("recovery")
			else:
				ui.message("Recovery latch", "The incident drawer still holds the recovery key.")
		"recovery":
			if state.get("disclosed"):
				go("lab")
			else:
				ui.message("The recovery door", "The tapping starts again. I can’t leave her here.")
		"lab":
			ui.writer()


func inspect(id: String) -> void:
	if id.is_empty():
		return
	match id:
		"back":
			if place == "tide":
				host.return_to_glasshouse()
			else:
				go(ORDER[ORDER.find(place) - 1], true)
		"exit":
			forward()
		"weights":
			if has_note("soundings") and has_note("rubbing"):
				ui.weights()
			else:
				ui.message("The gate chain", "Three wells of iron weights hold the chain. I don't know yet how the gate wants them set.")
		"file":
			if has_note("clock") and has_note("strips") and has_note("order"):
				ui.drum()
			else:
				ui.message("Incident filing drum", "Brass wheels for the time of each strip. I haven't read what goes in it yet.")
		"birth":
			stories.accident()
		"mother":
			stories.mother()
		"trolley":
			stories.trolley()
		"power":
			if state.get("freed"):
				ui.lift()
			else:
				ui.message("Evacuation service", "This feed runs the evacuation chair. There's nobody in the chair to lift yet.")
		"bridge":
			ui.bridge()
		"passenger":
			stories.arrival()
		_:
			if GUIDE.records.has(id):
				note(id)
				ui.record(id)


func refresh_target() -> void:
	target_id = preload("res://scripts/player/aim.gd").pick(player, ward.targets, Callable(), target_id)


func move_chair(dt: float) -> void:
	var input := Input.get_vector("left", "right", "forward", "back")
	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, player.yaw)
	var target := direction * 1.15
	player.velocity.x = move_toward(player.velocity.x, target.x, dt * 3.4)
	player.velocity.z = move_toward(player.velocity.z, target.z, dt * 3.4)
	player.velocity.y = -.3 if player.is_on_floor() else player.velocity.y - 16. * dt
	player.move_and_slide()
	if direction.length_squared() > .01:
		chair_rims.rotation.y = lerp_angle(
			chair_rims.rotation.y, atan2(direction.x, direction.z), 1 - exp(-5. * dt)
		)


func _physics_process(dt: float) -> void:
	if not playing:
		return
	if mothers_body():
		move_chair(dt)
	if place == "recovery" and not state.get("met"):
		knock_time -= dt
		if knock_time <= 0:
			host.sound.located("relay", ward.targets.mother.pos, "Effects", -16)
			knock_time = 9. if second_knock else .48
			second_knock = not second_knock
	if player.position.y < -2.5:
		player.position = Vector3(0, .08, 5.5)
		player.velocity = Vector3.ZERO
	focus_timer -= dt
	if focus_timer <= 0.:
		focus_timer = .10
		refresh_target()
		ui.update_hud()


func handle(event: InputEvent) -> void:
	var input_viewport := get_viewport()
	if event is InputEventMouseMotion and playing:
		player.aim(event.screen_relative, mothers_body())
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_F11:
		host.option("fullscreen", not file.settings.fullscreen)
	elif event.is_action_pressed("pause"):
		ui.back()
	elif ui.mode in ["ending", "embrace"]:
		return
	elif event.is_action_pressed("hint"):
		ui.hint()
	elif event.is_action_pressed("journal") or event.is_action_pressed("items"):
		if ui.mode == "notes":
			ui.play()
		else:
			ui.notebook()
	elif playing:
		if event.is_action_pressed("interact"):
			refresh_target()
			inspect(target_id)
		elif event.is_action_pressed("torch"):
			player.torch.visible = not player.torch.visible
		elif event.is_action_pressed("view") and not mothers_body():
			player.perspective(not player.first)
		else:
			return
	else:
		return
	input_viewport.set_input_as_handled()
