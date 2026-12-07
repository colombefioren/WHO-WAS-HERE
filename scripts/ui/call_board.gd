extends "res://scripts/ui/typesetter.gd"

# A plug closes two independent lamp circuits. Simultaneous calls share the lamps.
const SOCKETS := ["Bed 06", "Night desk", "Linen room", "East stair"]
const CONTACTS := [9, 6, 5, 18]
const RECORDED := 15


func call_board(note := "") -> void:
	frame("calls", "", "Night call register", func(): game.ui.read_entry("shutter"))
	label(
		content, "18:16. Two handsets lifted together. The recorder caught lamps 1, 2, 3 and 4. Lamp 5 stayed dark.", SERIF, 24, BONE, true
	)
	label(content, "Each plug lights the two lamps on its label. Try two plugs to reproduce the reading.", ITALIC, 22, PALE, true)
	var plugs: Array = game.file.stages.get("call_plugs", [])
	var lit := 0
	for plug in plugs:
		lit |= CONTACTS[int(plug)]
	var lamps := row(content, 12)
	for i in 5:
		var on := bool(lit & (1 << i))
		label(lamps, "%s %d" % ["●" if on else "○", i + 1], MONO, 25, GOLD if on else PALE)
	for i in SOCKETS.size():
		var numbers := PackedStringArray()
		for pin in 5:
			if CONTACTS[i] & (1 << pin):
				numbers.append(str(pin + 1))
		var plugged := plugs.any(func(p): return int(p) == i)
		var jack := button(
			content, "%s    %s    /    %s" % ["●" if plugged else "○", SOCKETS[i], " + ".join(numbers)], func(): switch_plug(i), plugged
		)
		jack.accessibility_name = "%s, lamps %s, %s" % [SOCKETS[i], " and ".join(numbers), "connected" if plugged else "disconnected"]
	if not note.is_empty():
		label(content, note, ITALIC, 21, GOLD, true)
	var accept := button(content, "File the call", func(): file_call(lit), true)
	accept.disabled = plugs.size() != 2


func switch_plug(index: int) -> void:
	var plugs: Array = game.file.stages.get("call_plugs", []).duplicate()
	for i in plugs.size():
		if int(plugs[i]) == index:
			plugs.remove_at(i)
			game.file.stages["call_plugs"] = plugs
			game.checkpoint()
			call_board()
			return
	if plugs.size() == 2:
		call_board("Both cords are in use. Pull one plug to free a cord.")
		return
	plugs.append(index)
	game.file.stages["call_plugs"] = plugs
	game.checkpoint()
	call_board()


func file_call(lit: int) -> void:
	if lit == RECORDED:
		game.file.add_evidence("call_record")
		game.checkpoint()
		game.ui.read_entry("call_record")
	else:
		call_board("That lights lamp 5." if lit & 16 else "Compare the lit lamps with the four on the roll.")
