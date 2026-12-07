extends "res://scripts/ui/contact_frame.gd"
const Rack = preload("res://scripts/puzzles/glasshouse.gd")
const PIPE_NAMES := ["north–east", "east–south", "south–west", "west–north"]
const ALL := [0, 1, 2, 3, 4, 5]


func rinse_rack(note := "") -> void:
	frame("rinse", "", "The linen rinse", play)
	label(
		content, "Six pockets of linen, stiff with salt. Turn each elbow to carry rainwater through the whole rack.", ITALIC, 23, PALE, true
	)
	var turns: Array = game.file.stages.get("elbows", Rack.START)
	var flow := Rack.trace(turns)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	content.add_child(grid)
	for y in 2:
		label(grid, "Inlet →" if y == 0 else "", ITALIC, 21, GOLD)
		for x in 3:
			var i := y * 3 + x
			var turn := int(turns[i])
			var wet: bool = i in flow.wet
			var tile := button(grid, "", func(): rotate_elbow(i))
			tile.custom_minimum_size = Vector2(104, 64)
			tile.tooltip_text = "%s · %s · %s" % [Rack.LETTERS[i], PIPE_NAMES[turn], "flowing" if wet else "dry"]
			tile.accessibility_name = tile.tooltip_text
			tile.draw.connect(draw_elbow.bind(tile, turn, wet, i))
		label(grid, "→ Bath" if y == 1 else "", ITALIC, 21, GOLD)
	label(content, "%d of 6 pockets running" % flow.wet.size(), MONO, 15, BONE)
	if not note.is_empty():
		label(content, note, ITALIC, 22, GOLD, true)
	button(content, "Lift the linen", func(): lift_linen(flow.drains), true)


func draw_elbow(tile: Button, turn: int, wet: bool, index: int) -> void:
	var mid := tile.size * .5
	var path := PackedVector2Array(
		[mid + Vector2(Rack.STEP[turn]) * Vector2(mid.x, mid.y), mid, mid + Vector2(Rack.STEP[(turn + 1) % 4]) * Vector2(mid.x, mid.y)]
	)
	tile.draw_polyline(path, Color("918a79"), 10, true)
	tile.draw_polyline(path, Color("b6e2da") if wet else Color("414644"), 5, true)
	tile.draw_string(MONO, Vector2(7, 17), Rack.LETTERS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, BONE)


func rotate_elbow(i: int) -> void:
	var turns: Array = game.file.stages.get("elbows", Rack.START).duplicate()
	turns[i] = (int(turns[i]) + 1) % 4
	game.file.stages["elbows"] = turns
	game.sound.play("relay", "Effects", -19)
	game.checkpoint()
	rinse_rack()


func lift_linen(ready_to_lift: bool) -> void:
	if not ready_to_lift:
		rinse_rack("The water stops at the last bright elbow. The linen still clings.")
		return
	game.file.stages["rinsed"] = true
	game.checkpoint()
	play()
	game.ui.say("The salt gives way. I lay the fern flat on the east bench. Even the broken leaflets held.")


func balance(note := "") -> void:
	frame("balance", "", "The specimen balance", play)
	label(
		content,
		"Six sealed sleeves. Five hold paper. One holds heavier glass. Inez scratched two words into the beam. “Two weighings?”",
		ITALIC,
		23,
		PALE,
		true
	)
	var s: Dictionary = game.file.stages
	if not s.has("master_sleeve"):
		s["master_sleeve"] = randi_range(0, 5)
		game.checkpoint()
	var pans: Array = s.get("pans", [0, 0, 0, 0, 0, 0])
	beam_diagram(int(s.get("beam_side", 0)))
	var slips := row(content, 6)
	for i in 6:
		var place := int(pans[i])
		var b := button(slips, "%s\n%s" % [Rack.LETTERS[i], ["Table", "Left", "Right"][place]], func(): move_sleeve(i), place != 0)
		b.custom_minimum_size.x = 80
	label(content, "Touch a sleeve to move it from table to left pan to right pan.", MONO, 14, PALE, true)
	var use_beam := row(content)
	button(use_beam, "Release the beam", weigh, true)
	button(use_beam, "Clear the pans", clear_pans)
	for line in s.get("weighings", []):
		label(content, line, MONO, 15, BONE, true)
	if not note.is_empty():
		label(content, note, ITALIC, 22, GOLD, true)
	if s.has("weighings"):
		label(content, "Which sleeve holds the glass?", ITALIC, 21, BONE)
		var seals := row(content, 6)
		for i in 6:
			button(seals, "Open " + Rack.LETTERS[i], func(): choose_sleeve(i))


func beam_diagram(side: int) -> void:
	var beam := Control.new()
	beam.custom_minimum_size.y = 62
	content.add_child(beam)
	beam.draw.connect(
		func():
			var centre := Vector2(beam.size.x * .5, 20)
			var slant := [0., 8., -8.][side] as float
			var arm := Vector2(106., -slant)
			beam.draw_line(centre - arm, centre + arm, GOLD, 3., true)
			beam.draw_line(centre, centre + Vector2(0, 37), PALE, 2., true)
			for end in [centre - arm, centre + arm]:
				var pan: Vector2 = end + Vector2.DOWN * 23.
				beam.draw_polyline(PackedVector2Array([pan + Vector2.LEFT * 24., end, pan + Vector2.RIGHT * 24.]), PALE, 1.5, true)
				beam.draw_arc(pan + Vector2(0, -23), 33., PI * .24, PI * .76, 20, GOLD, 2., true)
	)


func choose_sleeve(i: int) -> void:
	var possible: Array = game.file.stages.get("suspects", ALL)
	if not possible.any(func(candidate): return int(candidate) == i):
		balance("My readings already ruled that sleeve out. I leave the seal intact.")
	elif possible.size() > 1:
		balance("More than one sleeve fits these readings. I can still test them against each other.")
	else:
		take_negative()


func move_sleeve(i: int) -> void:
	var pans: Array = game.file.stages.get("pans", [0, 0, 0, 0, 0, 0]).duplicate()
	pans[i] = (int(pans[i]) + 1) % 3
	game.file.stages["pans"] = pans
	game.checkpoint()
	balance()


func clear_pans() -> void:
	game.file.stages["pans"] = [0, 0, 0, 0, 0, 0]
	game.checkpoint()
	balance()


func weigh() -> void:
	var s: Dictionary = game.file.stages
	var pans: Array = s.get("pans", [0, 0, 0, 0, 0, 0])
	var left := PackedStringArray()
	var right := PackedStringArray()
	for i in 6:
		match int(pans[i]):
			1:
				left.append(Rack.LETTERS[i])
			2:
				right.append(Rack.LETTERS[i])
	if left.is_empty() or left.size() != right.size():
		balance("The sleeves weigh something too. Both pans need the same number.")
		return
	var master := int(s.master_sleeve)
	var old: Array = s.get("suspects", ALL)
	var suspects := Rack.compare(pans, old, master)
	var result: String = ["level", "left heavier", "right heavier"][int(pans[master])]
	var reading := "%s  /  %s     %s" % ["+".join(left), "+".join(right), result]
	var logbook: Array = s.get("weighings", [])
	if reading not in logbook:
		logbook.append(reading)
	s["weigh_count"] = int(s.get("weigh_count", 0)) + 1
	s["beam_side"] = int(pans[master])
	s["weighings"] = logbook
	s["suspects"] = suspects
	game.checkpoint()
	balance("The beam settles. Which sleeves could have done that?" if suspects.size() > 1 else "Only one sleeve fits my readings.")


func take_negative() -> void:
	game.file.stages["weighed"] = true
	game.checkpoint()
	play()
	game.ui.say("A glass carrier with three exposures inside. I set it in the contact frame at the far end.")
