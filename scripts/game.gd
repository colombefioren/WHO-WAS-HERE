extends Node3D

const Ward = preload("res://scripts/world/listening_ward.gd")
const Walker = preload("res://scripts/player/walker.gd")
const Interface = preload("res://scripts/ui/interface.gd")
const Soundscape = preload("res://scripts/audio/soundscape.gd")
const Voices = preload("res://scripts/audio/voices.gd")
const CaseFile = preload("res://scripts/saving/case_file.gd")
const Exposure = preload("res://scripts/puzzles/exposure.gd")
const chapter = preload("res://resources/listening_ward.tres")
const MOVES = {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D}
const ARROWS = {"forward": KEY_UP, "back": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}
const BINDINGS := {
	"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
	"interact": KEY_E, "sprint": KEY_SHIFT, "crouch": KEY_C, "view": KEY_V, "torch": KEY_F,
	"radio": KEY_R, "map": KEY_M, "journal": KEY_TAB, "items": KEY_I, "hint": KEY_H,
}
const DISPLAY_BINDINGS := {
	"E": "interact", "Shift": "sprint", "C": "crouch", "V": "view", "F": "torch",
	"R": "radio", "M": "map", "Tab": "journal", "I": "items", "H": "hint",
}
const ACTION_NAMES = {
	"forward": "Move forward",
	"back": "Move back",
	"left": "Move left",
	"right": "Move right",
	"interact": "Interact",
	"torch": "Flashlight",
	"crouch": "Crouch",
	"view": "Perspective",
	"hint": "Hint", "sprint": "Sprint", "radio": "Radio", "map": "Map",
	"journal": "Notebook", "items": "Carried objects"
}
var actions := preload("res://scripts/investigation/case_actions.gd").new()
var file := CaseFile.new()
var sound := Soundscape.new()
var voices := Voices.new()
var ui := Interface.new()
var ward: Ward
var player: Walker
var scanner := Exposure.new()
var target_id := ""
## How deep into the unlit relay Paloma stands, eased, from 0 outside to 1 inside.
var darkness := 0.
## The ward's ambient light, put out inside the unlit relay.
const AMBIENT := .15
const Aim = preload("res://scripts/player/aim.gd")
var rebind := ""
var running := false
var proximity_clock := 0.
var shake_clock := 0.
var strip_sound: AudioStreamPlayer
var world_root: Node3D
var title_camera: Camera3D
var title_drift: Tween
var quitting := false
var background: AudioStreamPlayer
## Seconds until Bell calls back once the generator is running; negative when no call is due.
var call_clock := -1.
## Counts down to Bell ringing round to Observation 04, once Paloma is up.
var ring_clock := -1.
var instruction_keys := RegEx.create_from_string("(\\b[Pp]ress |\\b[Hh]old |\\bwith |\\[\\s*)(E|F|C|I|R|M|Tab)(?=\\s|[.,!?:\\]])")


func _ready() -> void:
	actions.game = self
	get_tree().auto_accept_quit = false
	file.preferences(false)
	load_keys()
	add_child(sound)
	add_child(voices)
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
	ward = preload("res://scenes/environments/listening_ward.tscn").instantiate()
	world_root.add_child(ward)
	var lens := Camera3D.new()
	title_camera = lens
	world_root.add_child(lens)
	# The title kneels close to the one they covered and left in the hall.
	lens.position = Vector3(-.4, .62, -4.5)
	lens.look_at(Vector3(-2.95, .22, -3.3))
	lens.fov = 44
	title_drift = lens.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	title_drift.tween_property(lens, "position", lens.position + Vector3(.2, .05, .12), 14.)
	title_drift.tween_property(lens, "position", lens.position, 14.)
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
	if is_instance_valid(title_camera):
		title_camera.queue_free()
		title_camera = null
		title_drift.kill()
	else:
		unload_ward()
		world_root = Node3D.new()
		add_child(world_root)
		ward = preload("res://scenes/environments/listening_ward.tscn").instantiate()
		world_root.add_child(ward)
		sound.populate(ward.casualty_spots)
	player = preload("res://scenes/player/paloma.tscn").instantiate()
	world_root.add_child(player)
	player.position = file.position
	player.yaw = file.yaw
	player.model.rotation.y = file.yaw
	player.update_aim()
	player.perspective(false)
	player.footfall.connect(func(speed): sound.located("step", player.position, "Effects", -13 if speed < 1.5 else -7))
	ui.open_entry = ""
	ui.tracking = false
	ui.carried_note = ""
	scanner.reset()
	for id in ward.doors:
		ward.set_door(id, file.stages.get(id, false))
	for id in ward.pickups:
		ward.pickups[id].visible = not file.stages.get("took_" + id, false)
	ward.set_release(file.stages.get("panel_open", false), file.stages.get("ward_door", false))
	ring_intercom(file.stages.get("bell_calling", false) and not file.stages.get("bell_heard", false))
	ring_clock = 18. if file.stages.get("stood") and not file.stages.get("bell_calling") else -1.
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


func set_playing(value: bool) -> void:
	running = value
	if is_instance_valid(player):
		player.enabled = value
		player.velocity = Vector3.ZERO
	if not value:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif is_instance_valid(player):
		player.capture_pointer()
	if is_instance_valid(background):
		background.volume_db = -24 if value else -14


const Guide = preload("res://scripts/investigation/guidance.gd")
const Story = preload("res://scripts/investigation/ward_script.gd")


func lead(view := "play") -> String:
	return Guide.lead(file, view)


## The goal of the moment and what Paloma has noticed it needs.
func goal() -> Dictionary:
	return Guide.goal(file)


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
	"find_tape": "surf",
	"fuse": "price",
	"board": "fuse_board",
	"dryer": "dryer_switch",
	"card": "archive_door",
}


func guide_point(key: String) -> Vector3:
	key = LEAD_TARGETS.get(key, key)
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
	for action in BINDINGS:
		InputMap.action_erase_events(action)
		var section := "movement" if MOVES.has(action) else "actions"
		var codes := [config.get_value(section, action, BINDINGS[action])]
		if ARROWS.has(action) and ARROWS[action] not in codes:
			codes.append(ARROWS[action])
		for code in codes:
			var e := InputEventKey.new()
			e.physical_keycode = code
			InputMap.action_add_event(action, e)


func binding(action: String) -> String:
	return OS.get_keycode_string(InputMap.action_get_events(action)[0].physical_keycode)


func display_key(key: String) -> String:
	if key == "W A S D":
		var names := PackedStringArray()
		for action in MOVES:
			names.append(binding(action))
		return " ".join(names)
	return binding(DISPLAY_BINDINGS[key]) if DISPLAY_BINDINGS.has(key) else key


func bind_instructions(words: String) -> String:
	var matches := instruction_keys.search_all(words)
	matches.reverse()
	for occurrence: RegExMatch in matches:
		words = words.substr(0, occurrence.get_start(2)) + display_key(occurrence.get_string(2)) + words.substr(occurrence.get_end(2))
	return words


func bind_key(code: int) -> void:
	if not ((code >= KEY_A and code <= KEY_Z) or code in [KEY_SHIFT, KEY_TAB] or code in ARROWS.values()):
		ui.binding_screen(rebind, "Choose a letter, an arrow key, Tab or Shift.")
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
	config.set_value("movement" if MOVES.has(rebind) else "actions", rebind, code)
	if config.save("user://keys.cfg") != OK:
		ui.binding_screen(rebind, "The binding could not be saved.")
		return
	rebind = ""
	load_keys()
	ui.settings()


## Fills the screen, or not, as the player chose. Test scripts keep the window they asked for.
func apply_window() -> void:
	if DisplayServer.get_name() == "headless" or "--script" in OS.get_cmdline_args():
		return
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if full != bool(file.settings.fullscreen):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if file.settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func option(key: String, value: Variant) -> void:
	file.settings[key] = value
	file.preferences(true)
	apply_settings()


func apply_settings() -> void:
	sound.mix(file.settings)
	apply_window()
	get_viewport().scaling_3d_scale = 1.0 if file.settings.quality else .72
	# Multisampling keeps tile edges and thin lit details from crawling as the view moves.
	get_viewport().msaa_3d = Viewport.MSAA_4X if file.settings.quality else Viewport.MSAA_DISABLED
	get_viewport().use_debanding = true
	if not is_instance_valid(ward):
		return
	# The title backdrop previews brightness and fog as soon as they change.
	var advanced := RenderingServer.get_current_rendering_method() == "forward_plus"
	ward.environment.tonemap_exposure = file.settings.brightness
	ward.environment.volumetric_fog_enabled = file.settings.quality and advanced
	ward.environment.ssao_enabled = file.settings.quality and advanced
	ward.environment.ssr_enabled = file.settings.quality and advanced
	ward.weather.visible = file.settings.quality
	if not is_instance_valid(player):
		if is_instance_valid(title_drift) and title_drift.is_valid():
			if file.settings.motion:
				title_drift.play()
			else:
				title_drift.pause()
		return
	player.walk_multiplier = clampf(file.settings.walking_speed, 70., 140.) / 100.
	player.sensitivity = file.settings.sensitivity
	player.invert = file.settings.invert
	player.reduced = not file.settings.motion
	if player.reduced or not file.settings.shake:
		shake_clock = 0.
		player.camera.h_offset = 0.
	ward.sunlight.directional_shadow_max_distance = 85 if file.settings.quality else 32
	player.torch.shadow_enabled = file.settings.quality


func _input(event: InputEvent) -> void:
	if not is_instance_valid(ui.screen):
		return
	if event is InputEventMouseMotion and running:
		player.aim(event.screen_relative)
		return
	if ui.mode == "awakening" and event.is_pressed() and not event.is_echo():
		ui.hurry_awakening()
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if ui.mode in ["talk", "testimony", "present"] and ui.lines_running() and (event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or event.is_action_pressed("interact")):
		ui.hurry_lines()
		get_viewport().set_input_as_handled()
		return
	if event.physical_keycode == KEY_F11:
		option("fullscreen", not file.settings.fullscreen)
		if ui.mode == "settings":
			ui.settings()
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
	elif event.is_action_pressed("map") and ui.mode in ["play", "map"]:
		if ui.mode == "map":
			ui.play()
		elif file.carries("plan"):
			ui.ward_map()
		else:
			ui.say("I don't know my way round here. Places like this keep a plan of the floor on a wall somewhere.", 4.5)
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
	elif ui.mode in ["talk", "testimony", "present"] and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
		ui.pick(event.physical_keycode - KEY_1)
	elif running:
		if event.is_action_pressed("interact"):
			refresh_targets()
			actions.interact(target_id)
		elif event.is_action_pressed("view"):
			player.perspective(not player.first)
		elif event.is_action_pressed("radio"):
			if not file.carries("radio"):
				ui.say("I have nothing to call anyone with.", 3)
			elif file.stages.get("power") and not file.stages.get("power_call"):
				call_clock = -1.
				ui.talk("power")
			else:
				ui.talk("radio")
		elif event.is_action_pressed("torch"):
			if file.carries("torch"):
				player.torch.visible = not player.torch.visible
			elif file.carries("dead_torch"):
				ui.say("Click. Nothing. The batteries are flat: two big round cells. I've seen cells like that somewhere.", 4)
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
	if ring_clock > 0:
		ring_clock -= dt
		if ring_clock <= 0:
			actions.call_bell()
	proximity_clock -= dt
	if proximity_clock <= 0:
		refresh_targets()
		proximity_clock = .085
		actions.room_memory()
		actions.notice_doubts()
	var status := ""
	if in_gallery() and file.stages.get("power") and not file.stages.get("gallery"):
		status = tick_gallery(dt)
	else:
		scanner.reset()
		ward.exposure_lamp.visible = false
		ward.scan_light.visible = false
	update_darkness(dt)
	if shake_clock > 0:
		shake_clock = maxf(0, shake_clock - dt)
		player.camera.h_offset = sin(shake_clock * 68) * shake_clock * .035
	ui.hud(dt, target_id, status)


## What Paloma is pointing at, leaving out doors already open and things already taken.
func refresh_targets() -> void:
	if not is_instance_valid(player):
		target_id = ""
		return
	var skip := func(id):
		return (id in ward.doors and file.stages.get(id)) or (id in ward.pickups and file.stages.get("took_" + id))
	target_id = Aim.pick(player, ward.targets, skip, target_id)


## The relay has no windows. Until the generator runs, no light reaches inside: walking in
## without a torch, Paloma's eyes find nothing at all, and with the torch only its beam
## shows anything.
func update_darkness(dt: float) -> void:
	var p := player.position
	var depth := clampf((-5.2 - p.z) / 1.6, 0., 1.) * clampf((p.z + 14.9) / .6, 0., 1.)
	var unlit: bool = not file.stages.get("power", false)
	var black := depth if unlit else 0.
	darkness = move_toward(darkness, black, dt * 1.4)
	var blind := darkness if not player.torch.visible else 0.
	ward.environment.ambient_light_energy = lerpf(AMBIENT, 0., darkness)
	ward.environment.tonemap_exposure = file.settings.brightness * lerpf(1., .03, blind)


func in_gallery() -> bool:
	return player.position.z < -15.12 and player.position.z > -27.05


## Under the red exposure lamp the gallery's safety shutter drops on anything moving upright.
func tick_gallery(dt: float) -> String:
	var p := player.position
	var exposed: bool = p.z < -17.7 and p.z > -26.25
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
		ui.say(bind_instructions("The safety shutter sent me back. At red, stop moving or hold C to crouch."), 7)
	return "EXPOSURE LAMP     /     " + scanner.display(binding("crouch")) if exposed else ""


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
	file.stages["stood"] = true
	ring_clock = 18.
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
		title_camera = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN and running and is_inside_tree():
		player.capture_pointer()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		quit_game()


func quit_game() -> void:
	if quitting:
		return
	quitting = true
	if running:
		checkpoint()
	ui.clear("quit")
	voices.stop()
	unload_ward()
	background.stop()
	# Let the audio mixer release active streams before shutting down the engine.
	var drain_until := Time.get_ticks_msec() + 175
	while Time.get_ticks_msec() < drain_until:
		await get_tree().process_frame
	get_tree().quit()
