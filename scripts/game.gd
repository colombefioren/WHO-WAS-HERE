extends Node3D

const Ward = preload("res://scripts/world/listening_ward.gd")
const Walker = preload("res://scripts/player/walker.gd")
const Interface = preload("res://scripts/ui/interface.gd")
const Soundscape = preload("res://scripts/audio/soundscape.gd")
const CaseFile = preload("res://scripts/saving/case_file.gd")
const Exposure = preload("res://scripts/puzzles/exposure.gd")
const chapter = preload("res://resources/listening_ward.tres")
const MOVES = {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D}
const ARROWS = {"forward": KEY_UP, "back": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}
const ACTION_NAMES = {
	"forward": "Move forward",
	"back": "Move back",
	"left": "Move left",
	"right": "Move right",
	"interact": "Interact",
	"torch": "Flashlight",
	"crouch": "Crouch",
	"view": "Perspective",
	"hint": "Hint"
}
var actions := preload("res://scripts/investigation/case_actions.gd").new()
var file := CaseFile.new()
var sound := Soundscape.new()
var ui := Interface.new()
var ward: Ward
var player: Walker
var scanner := Exposure.new()
var target_id := ""
var rebind := ""
var running := false
var proximity_clock := 0.
var shake_clock := 0.
var strip_sound: AudioStreamPlayer
var world_root: Node3D
var quitting := false
var background: AudioStreamPlayer
## Seconds until Bell calls back once the generator is running; negative when no call is due.
var call_clock := -1.


func _ready() -> void:
	actions.game = self
	get_tree().auto_accept_quit = false
	file.preferences(false)
	load_keys()
	add_child(sound)
	sound.mix(file.settings)
	background = AudioStreamPlayer.new()
	var surf: AudioStreamOggVorbis = Soundscape.TRACKS.sea.duplicate()
	surf.loop = true
	background.stream = surf
	background.bus = "Ambient"
	background.volume_db = -14
	add_child(background)
	background.play()
	add_child(ui)
	ui.setup(self)
	ui.title()


func title_view() -> void:
	if is_instance_valid(world_root) and not is_instance_valid(player):
		return
	unload_ward()
	world_root = Node3D.new()
	add_child(world_root)
	ward = Ward.new()
	world_root.add_child(ward)
	var lens := Camera3D.new()
	world_root.add_child(lens)
	# The title kneels close to the one they covered and left in the hall.
	lens.position = Vector3(-.4, .62, -4.5)
	lens.look_at(Vector3(-2.95, .22, -3.3))
	lens.fov = 44
	var drift := lens.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	drift.tween_property(lens, "position", lens.position + Vector3(.2, .05, .12), 14.)
	drift.tween_property(lens, "position", lens.position, 14.)
	if RenderingServer.get_current_rendering_method() == "forward_plus" and file.settings.quality:
		var optics := CameraAttributesPractical.new()
		optics.dof_blur_far_enabled = true
		optics.dof_blur_far_distance = 4.2
		optics.dof_blur_far_transition = 3.
		optics.dof_blur_amount = .13
		lens.attributes = optics
	lens.make_current()
	sound.populate(ward.casualty_spots)
	apply_settings()


func begin(resume: bool) -> void:
	if resume:
		if not file.restore():
			ui.title()
			return
	else:
		file.fresh()
	unload_ward()
	world_root = Node3D.new()
	add_child(world_root)
	ward = preload("res://scenes/environments/listening_ward.tscn").instantiate()
	world_root.add_child(ward)
	player = preload("res://scenes/player/paloma.tscn").instantiate()
	world_root.add_child(player)
	sound.populate(ward.casualty_spots)
	player.position = file.position
	player.yaw = file.yaw
	player.model.rotation.y = file.yaw
	player.update_aim()
	player.perspective(false)
	player.footfall.connect(func(speed): sound.located("step", player.position, "Effects", -13 if speed < 1.5 else -7))
	ui.tape.clear()
	ui.open_entry = ""
	ui.tracking = false
	ui.machine_note = ""
	ui.carried_note = ""
	scanner.reset()
	for id in ward.doors:
		ward.set_door(id, file.stages.get(id, false))
	for id in ward.pickups:
		ward.pickups[id].visible = not file.stages.get("took_" + id, false)
	ward.set_release(file.stages.get("panel_open", false), file.stages.get("ward_door", false))
	ring_intercom(file.stages.get("bell_calling", false) and not file.stages.get("bell_heard", false))
	ward.set_lockdown(file.stages)
	actions.label_tape()
	if file.stages.get("power"):
		run_engine()
	call_clock = 1.5 if file.stages.get("power") and not file.stages.get("power_call") else -1.
	ward.exposure_lamp.visible = false
	apply_settings()
	ui.play()
	if not resume:
		checkpoint()
		player.pivot.position.y = .97
		player.model.pose(.8, 0., true, true)
		sound.play("breath", "Effects", -4)
		ui.awakening()
	elif file.stages.get("glass_done"):
		ui.glass_ending()
	elif file.stages.get("finished") and not file.stages.get("glass_started"):
		ui.finale()
	elif feed_available():
		set_feed(true)


func set_playing(value: bool) -> void:
	running = value
	if is_instance_valid(player):
		player.enabled = value
		player.velocity = Vector3.ZERO
	if not value:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif get_window().has_focus() and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(background):
		background.volume_db = -24 if value else -14


const Guide = preload("res://scripts/investigation/guidance.gd")
const Story = preload("res://scripts/investigation/ward_script.gd")


func lead(view := "play") -> String:
	return Guide.lead(file, is_instance_valid(player) and player.observer, view)


func objective() -> String:
	return chapter.leads[lead()][0]


## Rings the observation intercom, buzzing until it is answered, or stops it.
func ring_intercom(on: bool) -> void:
	ward.ring(on, func(): sound.located("buzz", ward.targets["intercom"].pos, "Effects", -14))


## The generator's running note, looping in the relay for as long as the ward has power.
func run_engine() -> void:
	sound.located("engine", ward.targets["generator"].pos + Vector3.UP * .4, "Effects", -15, true)


## Bell's answer when asked over the radio what to do next.
func advice() -> String:
	var key := lead()
	if Story.ADVICE.has(key):
		return Story.ADVICE[key]
	return "%s %s" % [chapter.leads[key][0], chapter.leads[key][1]]


## Leads whose marker belongs on a fitting with a different id.
const LEAD_TARGETS := {
	"panel": "release_panel",
	"release": "release_panel",
	"bell": "hatch",
	"case": "fire_case",
	"crowbar": "fire_case",
	"lever": "relay_door",
	"batteries": "surf",
	"fuse": "price",
	"board": "fuse_board",
	"dryer": "dryer_switch",
}


func guide_point(key: String) -> Vector3:
	key = LEAD_TARGETS.get(key, key)
	if key.begins_with("plate"):
		return ward.contacts[int(key.right(1)) - 1] + Vector3.UP * .30
	if ward.targets.has(key):
		return Guide.local_waypoint(player.global_position, ward.targets[key].pos)
	return Vector3.INF


func checkpoint() -> void:
	if is_instance_valid(player):
		if file.save_at(player.position, player.yaw):
			ui.saved()
		else:
			ui.say("The recorder could not write the checkpoint.")


func load_keys() -> void:
	var config := ConfigFile.new()
	config.load("user://keys.cfg")
	for action in MOVES:
		InputMap.action_erase_events(action)
		for code in [config.get_value("movement", action, MOVES[action]), ARROWS[action]]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			InputMap.action_add_event(action, e)


func binding(action: String) -> String:
	return OS.get_keycode_string(InputMap.action_get_events(action)[0].physical_keycode)


func bind_key(code: int) -> void:
	if not ((code >= KEY_A and code <= KEY_Z) or code in ARROWS.values()):
		ui.binding_screen(rebind, "Choose a letter or an arrow key.")
		return
	for a in InputMap.get_actions():
		if a == rebind or a.begins_with("ui_"):
			continue
		for e in InputMap.action_get_events(a):
			if e is InputEventKey and e.physical_keycode == code:
				ui.binding_screen(rebind, "%s already controls %s." % [OS.get_keycode_string(code), ACTION_NAMES.get(a, a)])
				return
	var config := ConfigFile.new()
	config.load("user://keys.cfg")
	config.set_value("movement", rebind, code)
	config.save("user://keys.cfg")
	rebind = ""
	load_keys()
	ui.settings()


func option(key: String, value: Variant) -> void:
	file.settings[key] = value
	file.preferences(true)
	apply_settings()


func apply_settings() -> void:
	sound.mix(file.settings)
	get_viewport().scaling_3d_scale = 1.0 if file.settings.quality else .72
	if not is_instance_valid(ward):
		return
	# The title backdrop previews brightness and fog as soon as they change.
	var advanced := RenderingServer.get_current_rendering_method() == "forward_plus"
	ward.environment.tonemap_exposure = file.settings.brightness
	ward.environment.volumetric_fog_enabled = file.settings.quality and advanced
	if not is_instance_valid(player):
		return
	player.walk_multiplier = clampf(file.settings.walking_speed, 70., 140.) / 100.
	player.sensitivity = file.settings.sensitivity
	player.invert = file.settings.invert
	player.reduced = not file.settings.motion
	ward.sunlight.directional_shadow_max_distance = 85 if file.settings.quality else 32
	player.torch.shadow_enabled = file.settings.quality
	ward.environment.ssao_enabled = file.settings.quality and advanced
	ward.environment.ssr_enabled = file.settings.quality and advanced
	ward.weather.visible = file.settings.quality


func _input(event: InputEvent) -> void:
	if not is_instance_valid(ui.screen):
		return
	if event is InputEventMouseMotion and running:
		player.aim(event.relative)
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.is_action_pressed("pause"):
		ui.escape()
	elif ui.mode == "binding":
		bind_key(event.physical_keycode)
	elif event.is_action_pressed("journal") and ui.mode in ["play", "notebook"]:
		if running:
			ui.notebook()
		else:
			ui.play()
	elif event.is_action_pressed("items") and ui.mode in ["play", "notebook"]:
		if running or ui.section != "items":
			ui.section = "items"
			ui.notebook()
		else:
			ui.play()
	elif (
		event.is_action_pressed("hint")
		and (
			ui.mode
			in [
				"testimony",
				"present",
				"notebook",
				"splicer",
				"contact",
				"balance",
				"rinse",
				"use",
				"hint",
				"evidence",
				"pause"
			]
		)
	):
		ui.hint()
	elif running:
		if event.is_action_pressed("interact"):
			refresh_targets()
			actions.interact(target_id)
		elif event.is_action_pressed("view"):
			if player.observer:
				set_feed(false)
			elif feed_available() and player.first:
				set_feed(true)
			else:
				player.perspective(not player.first)
		elif event.is_action_pressed("radio"):
			if not file.carries("radio"):
				ui.say("I have nothing to call anyone with.", 3)
			elif file.stages.get("power") and not file.stages.get("power_call"):
				call_clock = -1.
				ui.talk("power")
			elif file.stages.get("power_call") and not file.stages.get("confessed"):
				ui.talk("radio", "mara")
			else:
				ui.talk("radio")
		elif event.is_action_pressed("torch"):
			if file.carries("torch"):
				player.torch.visible = not player.torch.visible
			elif file.carries("dead_torch"):
				ui.say("Click. Nothing. The torch's batteries are flat.", 3)
			else:
				ui.say("I have nothing to see by.", 3)
		elif event.is_action_pressed("hint"):
			ui.hint()
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


func _physics_process(dt: float) -> void:
	if not running:
		return
	if player.position.y < -2:
		begin(true)
		return
	if call_clock > 0:
		call_clock -= dt
		if call_clock <= 0:
			ui.talk("power")
			return
	proximity_clock -= dt
	if proximity_clock <= 0:
		refresh_targets()
		proximity_clock = .085
		actions.room_memory()
	var status := ""
	if in_gallery() and file.stages.get("power") and not file.stages.get("gallery"):
		status = tick_gallery(dt)
	else:
		if player.observer:
			set_feed(false)
		scanner.reset()
		ward.exposure_lamp.visible = false
		ward.scan_light.visible = false
	if shake_clock > 0:
		shake_clock = maxf(0, shake_clock - dt)
		player.camera.h_offset = sin(shake_clock * 68) * shake_clock * .035
	ui.hud(dt, target_id, status)


func refresh_targets() -> void:
	target_id = ""
	if not is_instance_valid(player):
		return
	var best := -INF
	var eye := player.global_position + Vector3.UP * (1.12 if player.crouched else 1.42)
	var look := -player.pivot.global_basis.z
	for id in ward.targets:
		if id in ward.doors and file.stages.get(id):
			continue
		if id in ward.pickups and file.stages.get("took_" + id):
			continue
		# The terminal is already linked while its feed is on screen.
		if id == "observer" and player.observer:
			continue
		var item: Dictionary = ward.targets[id]
		var delta: Vector3 = item.pos - eye
		var distance := delta.length()
		var limit := 2.5 if file.settings.assist else 2.0
		if distance > limit:
			continue
		var dot := look.dot(delta.normalized())
		if not player.observer and dot < (-.12 if distance < 1.35 else .18):
			continue
		var ray := PhysicsRayQueryParameters3D.create(eye, item.pos, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and hit.position.distance_to(item.pos) > .58:
			continue
		var score := dot * .95 - distance * .59
		if score > best:
			target_id = id
			best = score


func in_gallery() -> bool:
	return player.position.z < -15.12 and player.position.z > -27.05


# The observer camera only runs while the walking test is live.
func feed_available() -> bool:
	var s := file.stages
	return s.get("linked", false) and s.get("power", false) and not s.get("gallery", false) and in_gallery()


func set_feed(on: bool) -> void:
	player.perspective(false, on)
	ward.camera_feed.current = on
	if not on:
		player.camera.make_current()
	for mark in ward.marks:
		mark.visible = on


func tick_gallery(dt: float) -> String:
	var p := player.position
	var exposed: bool = p.z < -17.7 and p.z > -26.25
	ward.camera_feed.keep_aspect = (Camera3D.KEEP_WIDTH if get_viewport().get_visible_rect().size.aspect() < 1.22 else Camera3D.KEEP_HEIGHT)
	var caught := scanner.advance(dt, exposed and Vector2(player.velocity.x, player.velocity.z).length() > .45, player.crouched)
	ward.sampler_frame(scanner.time, scanner.phase)
	ward.exposure_lamp.visible = scanner.phase != "idle"
	ward.exposure_lamp.light_color = (Color("ff753e") if scanner.phase == "warning" else Color("fa4231"))
	if caught:
		ward.shutter_strike()
		player.position = Vector3(0, .08, -16.4)
		player.velocity = Vector3.ZERO
		sound.located("shutter", Vector3(1, 3, -21), "Effects", -3)
		if file.settings.motion and file.settings.shake:
			shake_clock = .3
		ui.say("The shutter drove me back. When the lamp turns red, crouch or hold still. The contacts keep their place.", 7)
	if player.observer:
		var next: int = file.stages.get("contacts", 0)
		for i in ward.contacts.size():
			if Vector2(p.x - ward.contacts[i].x, p.z - ward.contacts[i].z).length() > .91:
				continue
			if i == next:
				file.stages["contacts"] = i + 1
				sound.play("relay", "Effects", -6)
				if i == 2:
					file.stages["gallery"] = true
					actions.open_door("archive_door")
					set_feed(false)
					ui.say("Three contacts. The archive shutter is rising.")
				else:
					checkpoint()
			elif i > next and scanner.last_plate != i:
				ui.say("The relay waits for the earlier contact.")
			scanner.last_plate = i
			break
		return "●  OBS–02     |     CONTACT %d / 3     |     %s" % [file.stages.get("contacts", 0), scanner.display()]
	return "OBS–02     /     " + scanner.display() if exposed else ""


func preview_strip(strip: String) -> void:
	var track: String = {"Sea against the duct": "duct", "Mara humming with the sea": "room_tone", "Dry voice in a closed room": "recall"}[strip]
	audition(track)


func audition(track: String) -> void:
	stop_audition()
	strip_sound = AudioStreamPlayer.new()
	strip_sound.stream = Soundscape.TRACKS[track]
	strip_sound.bus = "Dialogue"
	strip_sound.volume_db = -7
	add_child(strip_sound)
	strip_sound.finished.connect(strip_sound.queue_free)
	strip_sound.play()


func stand_up() -> void:
	ui.play()
	ui.say("Hello? ...Is anyone there?  Nobody answers. My name must be written down somewhere.", 6.5)


func stop_audition() -> void:
	if is_instance_valid(strip_sound):
		strip_sound.stop()
		strip_sound.queue_free()
		strip_sound = null


func unload_ward() -> void:
	stop_audition()
	for source in sound.get_children():
		source.stop()
		source.queue_free()
	if is_instance_valid(world_root):
		remove_child(world_root)
		world_root.queue_free()
		world_root = null
		player = null
		ward = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN and running and is_inside_tree():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		quit_game()


func quit_game() -> void:
	if quitting:
		return
	quitting = true
	if running:
		checkpoint()
	set_playing(false)
	unload_ward()
	background.stop()
	# Let the audio mixer release active streams before shutting down the engine.
	var drain_until := Time.get_ticks_msec() + 175
	while Time.get_ticks_msec() < drain_until:
		await get_tree().process_frame
	get_tree().quit()
