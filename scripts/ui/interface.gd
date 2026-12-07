extends "res://scripts/ui/glass_benches.gd"
var hint_origin := "play"
var hint_key := "0"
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


func title() -> void:
	clear("title")
	game.title_view()
	var wash := Gradient.new()
	wash.colors = PackedColorArray([Color("0a1316dd"), Color("10191908")])
	var gradient := GradientTexture2D.new()
	gradient.gradient = wash
	gradient.fill_to = Vector2(.75, .16)
	var shade := TextureRect.new()
	shade.texture = gradient
	screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := stack(screen, 0)
	bounds(column, .08, .16, .63, .96)
	var word := label(column, "WHO WAS HERE", SERIF, 74, BONE)
	word.add_theme_constant_override("outline_size", 1)
	label(column, "I remember a life I never lived.", ITALIC, 27, BONE)
	space(column, 32)
	var menu := stack(column, 1)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var has_file: bool = not game.file.read_save().is_empty()
	if has_file:
		button(menu, "Continue investigation", func(): game.begin(true), true)
	button(menu, "New investigation", func(): new_game() if has_file else game.begin(false), not has_file)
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
	bounds(save_label, .72, .926, .954, .98)
	save_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l in [caption, prompt, feed, save_label, crosshair]:
		l.add_theme_color_override("font_outline_color", Color("111919df"))
		l.add_theme_constant_override("outline_size", 5)
	message_time = 0
	game.refresh_targets()


func hud(dt: float, id: String, status: String) -> void:
	if mode != "play":
		return
	var assist: bool = game.file.settings.assist
	crosshair.visible = game.player.first
	feed.text = status
	grade.set_shader_parameter("observer", 1. if game.player.observer else 0.)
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


func saved() -> void:
	if mode == "play":
		save_label.text = "●   Checkpoint recorded"
		save_time = 2.4


func pause_menu() -> void:
	frame("pause", "FIELD TAPE    /    PAUSED", "The Listening Ward", play)
	label(content, game.objective(), ITALIC, 25, PALE, true)
	button(content, "Resume", play, true)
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
		"Institution and soundscape by Colombe Fioren. Scanned objects, surfaces and sky from Poly Haven. Paloma adapted from Realistic Woman by Mint.",
		MONO,
		16,
		PALE,
		true
	)
	label(
		content,
		"Typefaces    Barlow Condensed · IBM Plex Mono · Crimson Text\nFont licenses and engine notices accompany the download.",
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
			slider("Mouse sensitivity", "sensitivity", .35, 2.5, .05)
			toggle("Invert vertical look", "invert")
			label(
				content,
				"WASD or arrows    Move     ·     Mouse    Look\nE    Interact     ·     V    Perspective     ·     F    Flashlight\nHold C    Crouch     ·     Shift    Sprint\nTab    Notebook     ·     H    Progressive hint     ·     Esc    Pause / back",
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


func binding_screen(k: String) -> void:
	frame("binding", "INPUT    /    MOVEMENT", "Rebind " + k, settings)
	label(content, "Press an unused letter or arrow key. Escape cancels.", MONO, 17, PALE, true)


func slider(title_s: String, key: String, low: float, high: float, step: float) -> void:
	var line := row(content, 16)
	var l := label(line, title_s, MONO, 16)
	l.custom_minimum_size.x = 235
	var bar := HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.value = game.file.settings[key]
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size.y = 36
	line.add_child(bar)
	var val := label(line, "%.2f" % bar.value, MONO, 14, GOLD)
	bar.value_changed.connect(
		func(v):
			val.text = "%.2f" % v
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


func hint() -> void:
	if mode != "hint":
		hint_origin = mode
		var topics := {
			"comparator": "survey",
			"compare": "pair",
			"destinations": "destination",
			"splicer": "reel",
			"contact": "7",
			"balance": "balance",
			"rinse": "rinse",
			"circuit": "2"
		}
		hint_key = topics.get(mode, str(game.stage()))
		if mode in ["play", "notebook"] and game.stage() in [6, 7]:
			if not game.file.stages.get("weighed") and (game.target_id == "balance" or game.file.stages.get("glass_ready")):
				hint_key = "balance"
			elif not game.file.stages.get("rinsed") and game.target_id in ["rinse", "specimen"]:
				hint_key = "rinse"
	var arr: Array = game.chapter.thoughts[hint_key]
	var used := int(game.file.hints.get(hint_key, 0))
	game.file.hints[hint_key] = mini(used + 1, arr.size())
	game.checkpoint()
	clear("hint")
	fill(screen, Color("101717a8"))
	var col := stack(screen, 9)
	bounds(col, .16, .40, .83, .92)
	label(col, arr[mini(used, arr.size() - 1)], ITALIC, 34, BONE, true)
	if used + 1 < arr.size():
		button(col, "Follow the thought", hint)
	button(col, "Return  [Esc]", leave_hint, true)


func leave_hint() -> void:
	match hint_origin:
		"rinse":
			rinse_rack()
		"balance":
			balance()
		"contact":
			contact_frame()
		"comparator":
			comparator()
		"compare":
			compare()
		"destinations":
			destinations()
		"splicer":
			splicer()
		"circuit":
			circuitry()
		"notebook":
			notebook()
		_:
			play()


func awakening() -> void:
	clear("awakening")
	var tint := fill(screen, Color("10181855"))
	var col := stack(screen, 7)
	bounds(col, .065, .54, .575, .965)
	label(col, "OBSERVATION 04    /    FIRST ENTRY", MONO, 14, GOLD)
	label(col, "The room is still running.", DISPLAY, 43)
	label(col, "Cold cotton against my cheek. Beyond the glass, something heavy turns over in the water.", ITALIC, 25, BONE, true)
	label(col, "WASD   Move     E   Examine     V   Perspective\nTab   Notebook     H   Hint      Esc   Pause", MONO, 15, PALE)
	var stand := button(col, "Stand up", game.stand_up, true)
	stand.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tint.modulate.a = 1
	var fade := create_tween()
	fade.tween_property(tint, "color", Color("10181855"), 1.3).from(Color("060808fe"))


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
		"hint":
			leave_hint()
		"awakening":
			game.stand_up()
		"compare", "timeline":
			notebook()
		"destinations":
			compare()
		_:
			play()
