extends "res://scripts/ui/comparator.gd"

const PRINT = preload("res://scripts/ui/botanical_print.gd")


func leaf_image(parent: Control, reference: bool, index: int, flipped: bool) -> void:
	var n := PRINT.new()
	n.specimen = reference
	n.sheet = index
	# A photographic contact print reverses left and right when lifted from the glass.
	n.reversed = false if reference else not flipped
	n.custom_minimum_size = Vector2(170, 180)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(n)


func contact_frame(message := "") -> void:
	frame("contact", "The glasshouse", "The contact frame", play)
	label(content, "Inez dried one fern on this board. Which exposure came from it?", ITALIC, 24, PALE, true)
	var views := row(content, 16)
	var left := stack(views, 4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leaf_image(left, true, 1, false)
	label(left, "Pressed specimen", ITALIC, 20, BONE)
	var selected: int = game.file.stages.get("glass_sheet", 0)
	var flipped: bool = game.file.stages.get("glass_flipped", false)
	var right := stack(views, 4)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leaf_image(right, false, selected, flipped)
	label(right, "Sheet " + ["A", "B", "C"][selected] + (" · glass side" if flipped else " · paper side"), MONO, 14, GOLD, true)
	var tools := row(content)
	button(
		tools,
		"Change sheet",
		func():
			game.file.stages["glass_sheet"] = (selected + 1) % 3
			game.checkpoint()
			contact_frame()
	)
	button(
		tools,
		"Turn it over",
		func():
			game.file.stages["glass_flipped"] = not flipped
			game.checkpoint()
			contact_frame()
	)
	button(tools, "File this exposure", func(): game.actions.identify_print(selected, flipped), true)
	if not message.is_empty():
		label(content, message, ITALIC, 22, GOLD, true)


func glass_ending() -> void:
	frame("glass_ending", "Inez's file", "The second signature", game.ui.title)
	label(
		content,
		"Mara taught me the interval between waves. Inez taught me to turn a leaf over. Until today I thought noticing things was something I did alone.",
		ITALIC,
		30,
		BONE,
		true
	)
	paper_entry(content, "second_donor")
	if int(game.file.stages.get("weigh_count", 0)) == 2:
		label(content, "Two weighings. Before I left, I put two pencil strokes next to hers.", ITALIC, 22, GOLD, true)
	button(content, "Close the file", game.ui.title, true)
