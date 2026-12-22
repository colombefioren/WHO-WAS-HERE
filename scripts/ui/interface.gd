extends "res://scripts/ui/glass_benches.gd"
var hint_origin := "play"
var hint_key := "band"
var tracking := false
## The opening card and waking thoughts fading in, which any key or click hurries along.
var waking: Tween
## The goal card at the top left, and the goal it last showed, so it is rebuilt only on a change.
var goal_card: VBoxContainer
var shown_goal := {}
var goal_fade: Tween
var trail_marker: Label
var grade: ShaderMaterial
## What the player can do with the thing in front of them, beside its key cap.
## Paloma's thoughts and short notes, in a dark box over the bottom of the screen.
var caption: Label
var caption_box: PanelContainer
var feed: Label
var feed_pill: PanelContainer
const Reticle = preload("res://scripts/ui/reticle.gd")
var reticle: Control
var save_label: Label
var message_time := 0.
var save_time := 0.
var origin := ""
var settings_page := "Display"
var pending: Array = []
## Objects picked up while a screen was open, announced once Paloma is back in the world.
var pending_items: Array = []
var pickups: VBoxContainer
var tray: HBoxContainer
var tray_items: Array = []
## The keys along the bottom left, rebuilt when the walkie-talkie adds one.
var key_strip: HBoxContainer
var strip_keys: Array = []
## The keys last shown at the top right. The strip shows only when this set changes, then
## fades away, so the room is clear of interface while Paloma explores.
var announced_keys: Array = []
## The widest a caption grows before its words wrap.
const CAPTION_WIDTH := 760.
## Words passing over the walkie-talkie while Paloma explores. The first line is the one on
## screen; it stays queued until its time is up, so opening a screen never loses it.
var radio_queue: Array = []
var radio_box: PanelContainer
var radio_who: Label
var radio_words: Label
var radio_time := 0.


func title() -> void:
	clear("title")
	game.title_view()
	var lens := fill(screen, Color.WHITE)
	var plate := ShaderMaterial.new()
	plate.shader = preload("res://shaders/plate.gdshader")
	lens.material = plate
	var wash := Gradient.new()
	wash.colors = PackedColorArray([Color("050808f2"), Color("05080800")])
	var gradient := GradientTexture2D.new()
	gradient.gradient = wash
	gradient.fill_to = Vector2(.62, 0)
	var shade := TextureRect.new()
	shade.texture = gradient
	screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := stack(screen, 0)
	bounds(column, .08, .2, .6, .96)
	var word := label(column, "WHO WAS HERE", tracked(WORDMARK, 5), 92, BONE)
	word.add_theme_color_override("font_shadow_color", Color("6b1d14a0"))
	word.add_theme_constant_override("shadow_offset_x", 2)
	word.add_theme_constant_override("shadow_offset_y", 0)
	if game.file.settings.motion:
		falter(word)
	label(column, "THE LISTENING WARD", tracked(DISPLAY, 7), 17, DIM)
	space(column, 48)
	var menu := stack(column, 4)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var has_file: bool = not game.file.read_save().is_empty()
	var first: Button
	if has_file:
		first = button(menu, "Continue", func(): game.begin(true), true)
	var start := button(menu, "New game" if has_file else "Play", func(): new_game() if has_file else game.begin(false), not has_file)
	if not has_file:
		first = start
	button(
		menu,
		"Settings",
		func():
			origin = "title"
			settings()
	)
	button(
		menu,
		"Credits",
		func():
			origin = "title"
			credits()
	)
	button(menu, "Quit", game.quit_game)
	for b: Button in menu.get_children():
		b.add_theme_font_size_override("font_size", text_size(27))
		b.custom_minimum_size = Vector2(320, 50)
	first.grab_focus()
	var note := label(screen, "Best heard with headphones, with the lights off.", ITALIC, 19, DIM)
	bounds(note, .08, .92, .7, .97)


## The title's light is unsteady: long calm stretches, then a brief stutter.
func falter(n: CanvasItem) -> void:
	var t := n.create_tween().set_loops()
	for step in [[5.6, 1.], [.05, .35], [.06, .9], [.04, .2], [.12, 1.], [8.2, 1.], [.07, .55], [.2, 1.]]:
		t.tween_property(n, "modulate:a", step[1], step[0])


func new_game() -> void:
	frame("confirm", "New game", "Start a new investigation?", title)
	label(content, "Starting again replaces the checkpoint you have now.", ITALIC, 25, PALE, true)
	button(content, "Keep my checkpoint", title, true)
	button(content, "Start again from the observation room", func(): game.begin(false))


## A darkening laid over part of the screen so the words on it stay readable:
## linear from one edge, or radial from a corner.
func shade(l: float, t: float, r: float, b: float, from: Vector2, to: Vector2, depth: float, radial := false) -> void:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.02, .035, .035, depth), Color(0.02, .035, .035, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL if radial else GradientTexture2D.FILL_LINEAR
	texture.fill_from = from
	texture.fill_to = to
	var n := TextureRect.new()
	n.texture = texture
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(n)
	bounds(n, l, t, r, b)


## A rounded dark pill, centred in a band of the screen, that sizes itself to what it holds.
func pill(l: float, t: float, r: float, b: float) -> PanelContainer:
	var center := CenterContainer.new()
	screen.add_child(center)
	bounds(center, l, t, r, b)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	center.add_child(p)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := style(Color("0a1010e0"), Color("efe9dc30"))
	s.set_border_width_all(1)
	s.set_corner_radius_all(24)
	s.content_margin_left = 12
	s.content_margin_right = 20
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", s)
	return p


func play() -> void:
	# Leaving a conversation cuts off whoever was still talking.
	if mode in ["talk", "testimony", "present"]:
		game.voices.stop()
	clear("play")
	var plate := fill(screen, Color.WHITE)
	grade = ShaderMaterial.new()
	grade.shader = preload("res://shaders/plate.gdshader")
	plate.material = grade
	shade(0, 0, .44, .3, Vector2.ZERO, Vector2(1, 1), .5, true)
	shade(0, .7, 1, 1, Vector2(0, 1), Vector2(0, 0), .58)
	var left := stack(screen, 22)
	bounds(left, .026, .04, .33, .04)
	goal_card = stack(left, 5)
	shown_goal = {}
	show_goal()
	feed_pill = pill(0, .035, 1, .1)
	feed = label(feed_pill, "", SANS_BOLD, 17, Color("f1c48c"))
	feed_pill.hide()
	# The aiming point. It opens into a ring over anything Paloma can handle, without
	# saying what it is: the room has to be looked at to be understood.
	reticle = Reticle.new()
	screen.add_child(reticle)
	bounds(reticle, .5, .5, .5, .5)
	reticle.offset_left = -40
	reticle.offset_top = -40
	reticle.offset_right = 40
	reticle.offset_bottom = 40
	caption_box = PanelContainer.new()
	var center := CenterContainer.new()
	screen.add_child(center)
	bounds(center, .12, .79, .88, .905)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(caption_box)
	caption_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words_box := style(Color("070c0cc4"), Color.TRANSPARENT)
	words_box.set_corner_radius_all(8)
	words_box.content_margin_left = 22
	words_box.content_margin_right = 22
	words_box.content_margin_top = 10
	words_box.content_margin_bottom = 12
	caption_box.add_theme_stylebox_override("panel", words_box)
	caption = label(caption_box, "", ITALIC, 27, BONE, true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_box.hide()
	radio_box = PanelContainer.new()
	left.add_child(radio_box)
	radio_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var radio_lines := stack(radio_box, 4)
	radio_who = kicker(radio_lines, "")
	radio_words = label(radio_lines, "", SERIF, 24, BONE, true)
	radio_box.hide()
	radio_time = 0.
	save_label = label(screen, "", SANS, 15, PALE)
	bounds(save_label, .6, .855, .972, .895)
	save_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	strip_keys = []
	key_strip = null
	update_keys()
	trail_marker = label(screen, "", SANS_BOLD, 17, GOLD)
	pickups = stack(screen, 12)
	bounds(pickups, .64, .12, .972, .64)
	pickups.alignment = BoxContainer.ALIGNMENT_END
	tray = row(screen, 6)
	bounds(tray, .45, .905, .972, .982)
	tray.alignment = BoxContainer.ALIGNMENT_END
	tray_items = []
	fill_tray(false)
	for l in [caption, feed, save_label, trail_marker]:
		outline(l)
	message_time = 0
	game.refresh_targets()
	if not pending.is_empty():
		say(pending[0], pending[1])
		pending.clear()
	for id in pending_items:
		picked_up(id)
	pending_items.clear()


## The goal card: one line for the goal of the moment and, under it, only the next thing
## Paloma has noticed it needs. The full list stays in the notebook. The card shows
## plainly when the goal changes, then settles back so the room is what she looks at.
func show_goal() -> void:
	var now: Dictionary = game.goal()
	if now == shown_goal:
		return
	var fresh: bool = shown_goal.is_empty() or now.title != shown_goal.get("title")
	var moved: bool = fresh or now.notes != shown_goal.get("notes")
	shown_goal = now
	for n in goal_card.get_children():
		goal_card.remove_child(n)
		n.queue_free()
	outline(label(goal_card, now.title, SERIF, 21, BONE, true))
	var open: Array = now.notes.filter(func(note): return not note[1])
	if not open.is_empty():
		outline(goal_note(goal_card, open[0][0], false, 16))
	if not moved:
		return
	if goal_fade:
		goal_fade.kill()
	goal_card.modulate.a = 1.
	goal_fade = goal_card.create_tween()
	goal_fade.tween_interval(9.)
	goal_fade.tween_property(goal_card, "modulate:a", .5, 1.6)


## Keeps HUD words readable against a bright wall.
func outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color("0b1212d0"))
	l.add_theme_constant_override("outline_size", 4)


## The keys that work while exploring, small at the top right, out of the way of her
## thoughts. The radio key joins them once Bell has handed over her walkie-talkie.
func update_keys() -> void:
	var keys := [["H", "Hint"], ["Tab", "Notebook"], ["I", "Carried"]]
	if game.file.carries("radio"):
		keys.append(["R", "Radio"])
	if game.file.carries("plan"):
		keys.append(["M", "Plan"])
	keys.append(["Esc", "Pause"])
	if keys == strip_keys:
		return
	strip_keys = keys
	if is_instance_valid(key_strip):
		key_strip.queue_free()
	if keys == announced_keys:
		return
	announced_keys = keys
	key_strip = key_hints(screen, keys)
	bounds(key_strip, .4, .04, .972, .085)
	key_strip.alignment = BoxContainer.ALIGNMENT_END
	key_strip.modulate.a = 0.
	var fade := key_strip.create_tween()
	fade.tween_property(key_strip, "modulate:a", .78, .6)
	fade.tween_interval(9.)
	fade.tween_property(key_strip, "modulate:a", 0., 1.2)
	for n in key_strip.find_children("*", "Label", true, false):
		n.add_theme_font_size_override("font_size", text_size(15))
		outline(n)


## The objects Paloma carries, drawn small at the bottom right while she explores.
## Anything new since the last look springs into place, so a pickup is hard to miss.
func fill_tray(animate := true) -> void:
	var carried: Array = game.file.inventory
	if carried == tray_items:
		return
	var fresh: Array = carried.filter(func(id): return id not in tray_items)
	tray_items = carried.duplicate()
	for n in tray.get_children():
		tray.remove_child(n)
		n.queue_free()
	if carried.is_empty():
		return
	keycap(tray, "I")
	var key := label(tray, "Carried", SANS, 16, PALE)
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	outline(key)
	for id in carried:
		var slot := PanelContainer.new()
		tray.add_child(slot)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge := style(Color("0a1010cc"), Color("efe9dc38"))
		edge.set_border_width_all(1)
		edge.set_content_margin_all(4)
		slot.add_theme_stylebox_override("panel", edge)
		picture(slot, id, 46)
		if animate and id in fresh:
			slot.pivot_offset = Vector2(27, 27)
			slot.scale = Vector2(1.45, 1.45)
			slot.modulate = Color(1.7, 1.35, .8)
			var spring := slot.create_tween().set_parallel()
			spring.tween_property(slot, "scale", Vector2.ONE, .7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			spring.tween_property(slot, "modulate", Color.WHITE, 1.4)


## A card at the right of the screen showing what Paloma just picked up, with its drawing.
func picked_up(id: String) -> void:
	if mode != "play" or not is_instance_valid(pickups):
		pending_items.append(id)
		return
	var card := PanelContainer.new()
	pickups.add_child(card)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", paper_sheet(18))
	card.rotation_degrees = -1.
	var line := row(card, 16)
	picture(line, id, 88)
	var words := stack(line, 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kicker(words, "Picked up", RUST)
	label(words, Story.ITEMS[id][0], SERIF, 29, INK, true)
	label(words, Story.ITEMS[id][2], ITALIC, 19, Color("4a4238"), true)
	space(words, 2)
	label(words, "I  ·  see what I carry", tracked(DISPLAY, 1), 15, Color("6b5d4a"))
	card.modulate.a = 0.
	var show := card.create_tween()
	show.tween_property(card, "modulate:a", 1., .3)
	show.tween_interval(5.5)
	show.tween_property(card, "modulate:a", 0., .7)
	show.tween_callback(card.queue_free)


func hud(dt: float, id: String, status: String) -> void:
	if mode != "play":
		return
	fill_tray()
	update_keys()
	feed.text = status
	feed_pill.visible = not status.is_empty()
	show_goal()
	update_direction()
	reticle.point(not id.is_empty())
	if not radio_queue.is_empty():
		if radio_time <= 0.:
			show_radio_line()
		else:
			radio_time -= dt
			if radio_time <= 0:
				radio_queue.pop_front()
				show_radio_line()
	message_time -= dt
	save_time -= dt
	if message_time <= 0 and caption_box.visible:
		caption.text = ""
		caption_box.hide()
	if save_time <= 0:
		save_label.text = ""


## Queues an exchange over the walkie-talkie. It plays while Paloma keeps exploring.
func radio(lines: Array) -> void:
	radio_queue.append_array(lines)


## Puts the next walkie-talkie line on screen, edged in the colour of whoever speaks, with
## the click of the handset when Bell answers. Each line stays long enough to read.
func show_radio_line() -> void:
	if radio_queue.is_empty():
		radio_box.hide()
		return
	var line: Array = radio_queue[0]
	var voice: Array = VOICES[line[0]]
	radio_who.text = (voice[0] + ("   ·   walkie-talkie" if line[0] == "BELL" else "   ·   into the walkie-talkie")).to_upper()
	radio_who.add_theme_color_override("font_color", voice[1])
	radio_words.text = line[1]
	radio_words.add_theme_font_override("font", SERIF if line[0] == "BELL" else ITALIC)
	radio_box.add_theme_stylebox_override("panel", plate(18))
	var spoken: float = game.voices.speak(line[0], line[1])
	radio_box.visible = game.file.settings.subtitles or spoken <= 0.
	radio_time = maxf(clampf(1.6 + line[1].length() * .055, 3.2, 9.), spoken + .5)
	if line[0] == "BELL":
		game.sound.play("squelch", "Dialogue", -9)


## Shows a caption: the box fits a short line, and long ones wrap at a comfortable width.
func say(words: String, seconds := 5.5) -> void:
	if mode != "play":
		return
	caption.text = words
	var wide: float = ITALIC.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size(27)).x + 4
	caption.custom_minimum_size.x = minf(wide, CAPTION_WIDTH)
	caption_box.visible = not words.is_empty()
	message_time = seconds


## A caption for the next time the player is back in the world, if a screen is open now.
func later(words: String, seconds := 5.5) -> void:
	if mode == "play":
		say(words, seconds)
	else:
		pending = [words, seconds]


func saved() -> void:
	if mode == "play":
		save_label.text = "•   Checkpoint saved"
		save_time = 2.4


func pause_menu() -> void:
	frame("pause", "Paused", "The Listening Ward", play)
	content.add_theme_constant_override("separation", 2)
	var goal := stack(content, 5)
	kicker(goal, "Goal", DIM)
	goal_block(goal, 26, 20)
	space(content, 6)
	button(content, "Resume", play, true)
	button(content, "Hint", hint)
	button(
		content,
		"Save checkpoint",
		func():
			play()
			game.checkpoint()
	)
	button(content, "Restart from checkpoint", func(): game.begin(true))
	button(
		content,
		"Controls and settings",
		func():
			origin = "pause"
			settings()
	)
	button(
		content,
		"Credits",
		func():
			origin = "pause"
			credits()
	)
	button(
		content,
		"Save and return to title",
		func():
			game.checkpoint()
			title()
	)


func back_origin() -> void:
	if origin == "pause":
		pause_menu()
	else:
		title()


func credits() -> void:
	frame("credits", "Credits", "WHO WAS HERE", back_origin)
	label(content, "The Listening Ward", ITALIC, 32, GOLD)
	label(content, "A game by Colombe Fioren\nBuilt with Godot Engine 4.5.1", SANS, 20, BONE, true)
	label(
		content,
		"Institution and soundscape by Colombe Fioren. Scanned objects, surfaces and sky from Poly Haven and its contributors (CC0). Paloma, her movement and the ward's fallen staff adapted from Microsoft Rocketbox (MIT). Recorded sound effects from Freesound recordists, released as CC0. Voices synthesized with the Kokoro text-to-speech model (Apache 2.0).",
		SANS,
		17,
		PALE,
		true
	)
	label(
		content,
		"Typefaces    Crimson Text · Barlow · Barlow Condensed · IM FELL English · Special Elite\nFont licenses and engine notices accompany the download.",
		SANS,
		16,
		PALE,
		true
	)


func settings() -> void:
	frame("settings", "Preferences", "Settings", back_origin)
	var tabs := row(content, 6)
	for name_s in ["Display", "Sound", "Controls"]:
		var tab := button(
			tabs,
			name_s,
			func():
				settings_page = name_s
				settings()
		)
		select(tab, settings_page == name_s)
	rule(content)
	match settings_page:
		"Display":
			toggle("Full screen  (F11)", "fullscreen")
			slider("Brightness", "brightness", .6, 1.65, .05)
			toggle("Detailed shadows and full resolution", "quality")
			toggle("Camera movement effects", "motion")
			toggle("Shutter camera shake", "shake")
			toggle("Spoken dialogue subtitles", "subtitles")
			var size_percent := int(game.file.settings.text_size)
			button(content, "Text size   %d%%" % size_percent, func():
				game.option("text_size", 100 if size_percent >= 130 else size_percent + 10)
				settings()
			).accessibility_name = "Text size, %d percent" % size_percent
		"Sound":
			for k in ["master", "ambient", "effects", "dialogue", "music"]:
				slider(k.capitalize(), k, 0, 1, .05)
		"Controls":
			slider("Walking speed", "walking_speed", 70, 140, 5, "%.0f%%")
			slider("Mouse sensitivity", "sensitivity", .35, 2.5, .05)
			toggle("Invert vertical look", "invert")
			space(content, 4)
			for line in [
				[["W A S D", "Move"], ["Mouse", "Look"], ["Shift", "Sprint"], ["C", "Crouch (hold)"]],
				[["E", "Interact"], ["V", "Camera"], ["F", "Torch"], ["R", "Radio"], ["F11", "Full screen"]],
				[["Tab", "Notebook"], ["I", "Carried"], ["H", "Hint"], ["1–9", "Choose a reply"], ["Esc", "Pause"]],
			]:
				key_hints(content, line)
			space(content, 4)
			for k in game.BINDINGS:
				button(
					content,
					"Rebind " + k + "    " + game.binding(k),
					func():
						game.rebind = k
						binding_screen(k)
				)


func binding_screen(k: String, note := "") -> void:
	frame("binding", "Controls", "Rebind " + k, settings)
	label(content, "Press an unused letter, arrow key, Tab or Shift. Escape cancels.", SANS, 19, PALE, true)
	if not note.is_empty():
		label(content, note, ITALIC, 24, GOLD, true)


func slider(title_s: String, key: String, low: float, high: float, step: float, value_format := "%.2f") -> void:
	var line := row(content, 16)
	var l := label(line, title_s, SANS, 19)
	l.custom_minimum_size.x = 250
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var bar := HSlider.new()
	bar.accessibility_name = title_s
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.value = game.file.settings[key]
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size.y = 36
	line.add_child(bar)
	var val := label(line, value_format % bar.value, SANS_BOLD, 17, GOLD)
	val.custom_minimum_size.x = 64
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.value_changed.connect(
		func(v):
			val.text = value_format % v
			game.option(key, v)
	)


## A setting that is on or off: a small switch, lit when on, and its name and state.
func toggle(title_s: String, key: String) -> void:
	var on: bool = game.file.settings[key]
	var b := button(
		content,
		"",
		func():
			game.option(key, not on)
			settings()
	)
	b.accessibility_name = title_s
	b.custom_minimum_size.y = 46
	var line := row(b, 16)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 16
	var track := PanelContainer.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.custom_minimum_size = Vector2(44, 24)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("8ccbc0") if on else Color("26302f")
	groove.border_color = Color("8ccbc0") if on else Color("4a5855")
	groove.set_border_width_all(1)
	groove.set_corner_radius_all(12)
	groove.set_content_margin_all(3)
	track.add_theme_stylebox_override("panel", groove)
	line.add_child(track)
	var slot := row(track, 0)
	slot.alignment = BoxContainer.ALIGNMENT_END if on else BoxContainer.ALIGNMENT_BEGIN
	var knob := Panel.new()
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.custom_minimum_size = Vector2(16, 16)
	var round := StyleBoxFlat.new()
	round.bg_color = Color("0c1313") if on else PALE
	round.set_corner_radius_all(8)
	knob.add_theme_stylebox_override("panel", round)
	slot.add_child(knob)
	var name_l := label(line, title_s, SANS, 21, Color("d5d8cf"))
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var state := label(line, "On" if on else "Off", SANS_BOLD, 17, Color("8ccbc0") if on else DIM)
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	state.custom_minimum_size.x = 48


func update_direction() -> void:
	trail_marker.hide()
	if not tracking:
		return
	var key: String = game.lead()
	var point: Vector3 = game.guide_point(key)
	if not point.is_finite():
		return
	var lens: Camera3D = game.player.get_viewport().get_camera_3d()
	if not is_instance_valid(lens):
		return
	var metres := roundi(game.player.position.distance_to(point))
	var spot: String = game.LEAD_TARGETS.get(key, key)
	var waypoint := not key.begins_with("plate") and point.distance_to(game.ward.targets[spot].pos) > .1
	var behind := lens.is_position_behind(point)
	var pixel := lens.unproject_position(point) if not behind else screen.size * Vector2(.5, .23)
	trail_marker.text = ("Turn around" if behind else ("Doorway" if waypoint else "◇")) + "   %d m" % metres
	trail_marker.reset_size()
	trail_marker.position = (pixel - trail_marker.size * .5).clamp(
		screen.size * Vector2(.05, .13), screen.size * Vector2(.95, .76) - trail_marker.size
	)
	trail_marker.show()


func hint() -> void:
	if mode != "hint":
		hint_origin = mode
		hint_key = game.lead(mode)
	var lead_data: Array = game.chapter.leads[hint_key]
	var level := clampi(int(game.file.hints.get(hint_key, 0)), 1, 4)
	game.file.hints[hint_key] = level
	game.checkpoint()
	frame("hint", "Paloma’s notebook", "Hint %d of 4" % level, leave_hint)
	var advice: String = game.Guide.question(hint_key, game.file) if level == 1 else lead_data[level - 1]
	if hint_key == "testimony" and level in [2, 3] and "shutter" not in game.file.evidence:
		advice = "Look at Mara’s recording from Residence." if level == 2 else "Compare the place and time on the tape with Bell's account of the walk to Q–12."
	if level == 4:
		advice = game.Guide.direct_step(hint_key, game.file, advice)
	label(content, game.bind_instructions(advice), SERIF, 25, PALE, true)
	rule(content)
	if level < 4:
		button(content, ["Show next hint", "Show me the method", "Give me the next step"][level - 1], func():
			game.file.hints[hint_key] = level + 1
			hint()
		).grab_focus()
	if hint_origin in ["play", "pause", "notebook", "evidence"] and (tracking or game.guide_point(hint_key).is_finite()):
		button(
			content,
			"Hide direction marker" if tracking else "Show me where",
			func():
				tracking = not tracking
				play()
		)
	button(content, "Back", leave_hint, true)


func leave_hint() -> void:
	match hint_origin:
		"pause":
			pause_menu()
		"evidence":
			read_entry(inspected)
		"testimony", "present":
			testify()
		"rinse":
			rinse_rack()
		"balance":
			balance()
		"contact":
			contact_frame()
		"use":
			use_on(fitting)
		"notebook":
			notebook()
		_:
			play()


## Waking: Paloma's first thoughts arrive one at a time in the dark, then the room comes up.
func awakening() -> void:
	clear("awakening")
	var tint := fill(screen, Color("060808fe"))
	var opening := stack(screen, 14)
	bounds(opening, .12, .3, .88, .62)
	opening.alignment = BoxContainer.ALIGNMENT_CENTER
	var lines_in: Array = game.Story.OPENING
	kicker(opening, lines_in[0]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label(opening, lines_in[1], SERIF, 40, BONE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label(opening, lines_in[2], ITALIC, 28, GOLD, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	opening.modulate.a = 0.
	var thoughts := stack(screen, 18)
	bounds(thoughts, .14, .17, .86, .62)
	var lines: Array[Label] = []
	for line in game.Story.WAKING:
		var thought := label(thoughts, line, ITALIC, 32, BONE, true)
		thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		thought.modulate.a = 0.
		lines.append(thought)
	var col := stack(screen, 12)
	bounds(col, .045, .64, .62, .965)
	var place := stack(col, 0)
	kicker(place, "The ECHO Institute   ·   Listening ward")
	label(place, "Observation room 04", SERIF, 38)
	var keys := stack(col, 8)
	key_hints(keys, [["W A S D", "Move"], ["E", "Examine / use"], ["V", "Camera"]])
	key_hints(keys, [["Tab", "Notebook"], ["I", "Carried"], ["H", "Hint"], ["Esc", "Pause"]])
	var stand := button(col, "Stand up", game.stand_up, true)
	stand.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stand.add_theme_font_size_override("font_size", text_size(24))
	for n: Control in [place, keys, stand]:
		n.modulate.a = 0.
	waking = create_tween()
	waking.tween_property(opening, "modulate:a", 1., 1.)
	waking.tween_interval(3.)
	waking.tween_property(opening, "modulate:a", 0., .8)
	waking.tween_interval(.3)
	# The humming comes with her first thought, from nowhere she can see.
	waking.tween_callback(func(): game.sound.play("lullaby", "Dialogue", -3))
	for i in lines.size():
		if i == 1:
			waking.tween_callback(func(): game.sound.play("knocks", "Effects", -12))
		if i >= 3:
			waking.tween_callback(lines[i - 3].hide)
		waking.tween_property(lines[i], "modulate:a", 1., .9)
		waking.tween_interval(1.4)
	waking.tween_property(tint, "color", Color("0a10108c"), 1.6)
	for n: Control in [place, keys, stand]:
		waking.parallel().tween_property(n, "modulate:a", 1., 1.2)
	waking.tween_callback(stand.grab_focus)


## Plays the rest of the waking quickly, for a player who has read it before.
func hurry_awakening() -> void:
	if is_instance_valid(waking) and waking.is_running():
		waking.set_speed_scale(6.)


func finale() -> void:
	frame("finale", "Accession 06 → 04    /    End of side A", "Borrowed hearing", title)
	paper_entry(content, "echo")
	label(
		content,
		"The reel clicks empty. Through the wall, three waves strike the island. Before the fourth comes, I find myself humming Mara’s note.",
		ITALIC,
		26,
		GOLD,
		true
	)
	if game.file.stages.get("own_record"):
		label(content, "My own tape is still in the corridor. “" + game.file.stages.own_record + "”", ITALIC, 22, PALE, true)
	button(content, "Follow the shutter into the glasshouse", game.actions.continue_to_glass, true)
	button(content, "Return to title", title)


## The evacuation plan Paloma took from the hall wall, with her pencil ring where she stands.
func ward_map() -> void:
	clear("map")
	veil(screen, .86)
	var sheet := preload("res://scripts/ui/ward_map.gd").new()
	screen.add_child(sheet)
	bounds(sheet, .3, .05, .7, .95)
	sheet.at = Vector2(game.player.position.x, game.player.position.z)
	sheet.yaw = game.player.yaw
	var side := stack(screen, 8)
	bounds(side, .05, .08, .28, .5)
	kicker(side, "Carried   ·   Evacuation plan")
	label(side, "The ward, north at the top. The ring is where I'm standing.", ITALIC, 20, PALE, true)
	key_hints(side, [["M", "Close"], ["Esc", "Back"]])


func escape() -> void:
	match mode:
		"play":
			pause_menu()
		"title":
			pass
		"settings", "credits":
			back_origin()
		"binding":
			game.rebind = ""
			settings()
		"confirm", "finale", "glass_ending":
			title()
		"present":
			testify()
		"hint":
			leave_hint()
		"awakening":
			game.stand_up()
		_:
			play()
