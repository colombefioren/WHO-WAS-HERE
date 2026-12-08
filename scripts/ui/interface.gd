extends "res://scripts/ui/glass_benches.gd"
var hint_origin := "play"
var hint_key := "band"
var tracking := false
var next_goal: Label
var trail_marker: Label
var grade: ShaderMaterial
var prompt: Label
var caption: Label
var feed: Label
var crosshair: Label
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


func title() -> void:
	clear("title")
	game.title_view()
	var lens := fill(screen, Color.WHITE)
	var plate := ShaderMaterial.new()
	plate.shader = preload("res://shaders/plate.gdshader")
	lens.material = plate
	var wash := Gradient.new()
	wash.colors = PackedColorArray([Color("050808f0"), Color("05080800")])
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
	var spaced := FontVariation.new()
	spaced.base_font = SERIF
	spaced.spacing_glyph = 5
	var word := label(column, "WHO WAS HERE", spaced, 92, BONE)
	word.add_theme_color_override("font_shadow_color", Color("6b1d14a0"))
	word.add_theme_constant_override("shadow_offset_x", 2)
	word.add_theme_constant_override("shadow_offset_y", 0)
	falter(word)
	var under := label(column, "T H E   L I S T E N I N G   W A R D", MONO, 15, DIM)
	under.add_theme_constant_override("outline_size", 0)
	space(column, 54)
	var menu := stack(column, 2)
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
		b.add_theme_font_size_override("font_size", 30)
	first.grab_focus()
	var note := label(screen, "Best heard with headphones, with the lights off.", ITALIC, 18, DIM)
	bounds(note, .08, .92, .7, .97)


## The title's light is unsteady: long calm stretches, then a brief stutter.
func falter(n: CanvasItem) -> void:
	var t := n.create_tween().set_loops()
	for step in [[5.6, 1.], [.05, .35], [.06, .9], [.04, .2], [.12, 1.], [8.2, 1.], [.07, .55], [.2, 1.]]:
		t.tween_property(n, "modulate:a", step[1], step[0])


func new_game() -> void:
	frame("confirm", "FIELD TAPE    /    REWIND", "Start a new investigation?", title)
	label(content, "Starting again replaces the current ward checkpoint.", ITALIC, 25, PALE, true)
	button(content, "Keep checkpoint", title, true)
	button(content, "Start from the observation room", func(): game.begin(false))


func play() -> void:
	clear("play")
	var plate := fill(screen, Color.WHITE)
	grade = ShaderMaterial.new()
	grade.shader = preload("res://shaders/plate.gdshader")
	plate.material = grade
	prompt = label(screen, "", MONO, 17)
	bounds(prompt, .12, .846, .88, .912)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption = label(screen, "", ITALIC, 27, BONE, true)
	bounds(caption, .15, .69, .85, .835)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feed = label(screen, "", MONO, 16, Color("dfca9c"))
	bounds(feed, .045, .045, .96, .10)
	crosshair = label(screen, "·", MONO, 23, BONE)
	bounds(crosshair, .47, .46, .53, .54)
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	save_label = label(screen, "", MONO, 13, PALE)
	bounds(save_label, .62, .846, .954, .89)
	save_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var strip := stack(screen, 1)
	bounds(strip, .043, .878, .69, .995)
	next_goal = label(strip, game.objective(), SERIF, 21, BONE, true)
	var keys := label(strip, "H  Hint     Tab  Notebook     Esc  Pause", MONO, 14, PALE)
	trail_marker = label(screen, "", MONO, 15, GOLD)
	trail_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pickups = stack(screen, 10)
	bounds(pickups, .64, .14, .955, .62)
	pickups.alignment = BoxContainer.ALIGNMENT_END
	pickups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray = row(screen, 6)
	bounds(tray, .5, .9, .955, .985)
	tray.alignment = BoxContainer.ALIGNMENT_END
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_items = []
	fill_tray(false)
	for l in [caption, prompt, feed, save_label, crosshair, next_goal, keys, trail_marker]:
		outline(l)
	message_time = 0
	game.refresh_targets()
	if not pending.is_empty():
		say(pending[0], pending[1])
		pending.clear()
	for id in pending_items:
		picked_up(id)
	pending_items.clear()


## Keeps HUD words readable against a bright wall.
func outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color("111919df"))
	l.add_theme_constant_override("outline_size", 5)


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
	var key := label(tray, "I   Carried", MONO, 14, PALE)
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	outline(key)
	for id in carried:
		var slot := PanelContainer.new()
		tray.add_child(slot)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge := style(Color("0a0f0fbf"), Color("7d6b55"))
		edge.set_border_width_all(1)
		edge.set_content_margin_all(3)
		slot.add_theme_stylebox_override("panel", edge)
		picture(slot, id, 48)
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
	var box := style(Color("0a0f0fec"), Color("b08a5a"), 3)
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", box)
	var line := row(card, 14)
	picture(line, id, 96)
	var words := stack(line, 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label(words, "PICKED UP", MONO, 13, GOLD)
	label(words, Story.ITEMS[id][0], SERIF, 30, BONE, true)
	label(words, Story.ITEMS[id][2], ITALIC, 19, PALE, true)
	label(words, "I    See what I carry", MONO, 13, DIM)
	card.modulate.a = 0.
	var show := card.create_tween()
	show.tween_property(card, "modulate:a", 1., .3)
	show.tween_interval(5.5)
	show.tween_property(card, "modulate:a", 0., .7)
	show.tween_callback(card.queue_free)


func hud(dt: float, id: String, status: String) -> void:
	if mode != "play":
		return
	var assist: bool = game.file.settings.assist
	fill_tray()
	crosshair.visible = game.player.first
	feed.text = status
	next_goal.text = game.objective()
	update_direction()
	prompt.text = ""
	if not id.is_empty():
		var act: String = game.ward.targets[id].name
		if game.ward.targets[id].detail and not game.player.first:
			act = act + "  ·  Look closer" if assist else "Inspect"
		prompt.text = "[ E ]   " + act if assist else "[ E ]"
	message_time -= dt
	save_time -= dt
	if message_time <= 0:
		caption.text = ""
	if save_time <= 0:
		save_label.text = ""


func say(words: String, seconds := 5.5) -> void:
	if mode == "play":
		caption.text = words
		message_time = seconds


## A caption for the next time the player is back in the world, if a screen is open now.
func later(words: String, seconds := 5.5) -> void:
	if mode == "play":
		say(words, seconds)
	else:
		pending = [words, seconds]


func saved() -> void:
	if mode == "play":
		save_label.text = "●   Checkpoint recorded"
		save_time = 2.4


func pause_menu() -> void:
	frame("pause", "FIELD TAPE    /    PAUSED", "The Listening Ward", play)
	label(content, game.objective(), ITALIC, 25, PALE, true)
	button(content, "Resume", play, true)
	button(content, "Hint  [H]", hint)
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
	frame("credits", "FIELD TAPE    /    CREDITS", "WHO WAS HERE", back_origin)
	label(content, "The Listening Ward", ITALIC, 32, GOLD)
	label(content, "A game by Colombe Fioren\nBuilt with Godot Engine 4.5.1", MONO, 19, BONE, true)
	label(
		content,
		"Institution and soundscape by Colombe Fioren. Scanned objects, surfaces and sky from Poly Haven and its contributors (CC0). Paloma, her movement and the ward's fallen staff adapted from Microsoft Rocketbox (MIT).",
		MONO,
		16,
		PALE,
		true
	)
	label(
		content,
		"Typefaces    IM FELL English · Special Elite · Barlow Condensed\nFont licenses and engine notices accompany the download.",
		MONO,
		15,
		PALE,
		true
	)


func settings() -> void:
	frame("settings", "FIELD TAPE    /    PREFERENCES", "Settings", back_origin)
	var tabs := row(content)
	for name_s in ["Display", "Sound", "Controls"]:
		button(
			tabs,
			name_s,
			func():
				settings_page = name_s
				settings(),
			settings_page == name_s
		)
	match settings_page:
		"Display":
			slider("Brightness", "brightness", .6, 1.65, .05)
			toggle("Detailed shadows and full resolution", "quality")
			toggle("Camera movement effects", "motion")
			toggle("Shutter camera shake", "shake")
			toggle("Spoken and sound captions", "subtitles")
			toggle("Detailed interaction prompts", "assist")
		"Sound":
			for k in ["master", "ambient", "effects", "dialogue", "music"]:
				slider(k.capitalize(), k, 0, 1, .05)
		"Controls":
			slider("Walking speed", "walking_speed", 70, 140, 5, "%.0f%%")
			slider("Mouse sensitivity", "sensitivity", .35, 2.5, .05)
			toggle("Invert vertical look", "invert")
			label(
				content,
				"WASD or arrows    Move     ·     Mouse    Look\nE    Interact     ·     V    Perspective     ·     F    Flashlight\nHold C    Crouch     ·     Shift    Sprint\nTab    Notebook     ·     I    Carried objects     ·     R    Radio\nH    Progressive hint     ·     Esc    Pause / back",
				MONO,
				16,
				PALE,
				true
			)
			for k in ["forward", "back", "left", "right"]:
				button(
					content,
					"Rebind " + k + "    " + game.binding(k),
					func():
						game.rebind = k
						binding_screen(k)
				)


func binding_screen(k: String, note := "") -> void:
	frame("binding", "INPUT    /    MOVEMENT", "Rebind " + k, settings)
	label(content, "Press an unused letter or arrow key. Escape cancels.", MONO, 17, PALE, true)
	if not note.is_empty():
		label(content, note, ITALIC, 22, GOLD, true)


func slider(title_s: String, key: String, low: float, high: float, step: float, value_format := "%.2f") -> void:
	var line := row(content, 16)
	var l := label(line, title_s, MONO, 16)
	l.custom_minimum_size.x = 235
	var bar := HSlider.new()
	bar.accessibility_name = title_s
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.value = game.file.settings[key]
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size.y = 36
	line.add_child(bar)
	var val := label(line, value_format % bar.value, MONO, 14, GOLD)
	bar.value_changed.connect(
		func(v):
			val.text = value_format % v
			game.option(key, v)
	)


func toggle(title_s: String, key: String) -> void:
	var on: bool = game.file.settings[key]
	button(
		content,
		("[x]   " if on else "[ ]   ") + title_s,
		func():
			game.option(key, not on)
			settings()
	)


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
	var level := mini(3, int(game.file.hints.get(hint_key, 0)) + 1)
	game.file.hints[hint_key] = level
	game.checkpoint()
	clear("hint")
	fill(screen, Color("121918df"))
	var col := stack(screen, 12)
	bounds(col, .15, .20, .85, .95)
	label(col, "HINT   %d / 3" % level, MONO, 15, GOLD)
	label(col, lead_data[0], SERIF, 38, BONE, true)
	var advice: String = lead_data[level]
	if level == 3:
		advice = game.Guide.direct_step(hint_key, game.file, advice)
	label(col, advice, SERIF, 26, PALE, true)
	if level < 3:
		button(col, "Show next hint" if level == 1 else "Give me the next step", hint)
	if hint_origin in ["play", "pause", "notebook", "evidence"] and (tracking or game.guide_point(hint_key).is_finite()):
		button(
			col,
			"Hide direction marker" if tracking else "Show me where",
			func():
				tracking = not tracking
				play()
		)
	button(col, "Back  [Esc]", leave_hint, true)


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
	var thoughts := stack(screen, 16)
	bounds(thoughts, .14, .17, .86, .62)
	var lines: Array[Label] = []
	for line in game.Story.WAKING:
		var thought := label(thoughts, line, ITALIC, 31, BONE, true)
		thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		thought.modulate.a = 0.
		lines.append(thought)
	var col := stack(screen, 7)
	bounds(col, .065, .66, .575, .965)
	var place := label(col, "Observation room 04", SERIF, 36)
	var keys := label(col, "WASD   Move     E   Examine / use     V   Perspective\nTab   Notebook     I   Carried     H   Hint     Esc   Pause", MONO, 15, PALE)
	var stand := button(col, "Stand up", game.stand_up, true)
	stand.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for n: Control in [place, keys, stand]:
		n.modulate.a = 0.
	var waking := create_tween()
	for thought in lines:
		waking.tween_property(thought, "modulate:a", 1., 1.1)
		waking.tween_interval(1.25)
	waking.tween_property(tint, "color", Color("0a10108c"), 1.6)
	for n: Control in [place, keys, stand]:
		waking.parallel().tween_property(n, "modulate:a", 1., 1.2)
	waking.tween_callback(stand.grab_focus)


func finale() -> void:
	frame("finale", "ACCESSION 06 → 04    /    END OF SIDE A", "Borrowed hearing", title)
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
