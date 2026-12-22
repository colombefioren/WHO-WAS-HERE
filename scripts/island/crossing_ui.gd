extends "res://scripts/ui/typesetter.gd"

const GUIDE = preload("res://resources/island/field_guide.tres")
const END_TITLES := {
	"daughter": "The Daughter", "stranger": "The Stranger", "inheritance": "The Inheritance"
}
const WELL_NAMES := ["House", "Pier", "Sea"]
const DIALS := ["Chair", "Bed", "Wall"]
const DEFAULT_TIMES := [121, 117, 121]
const Reticle = preload("res://scripts/ui/reticle.gd")
## The aiming point, open over anything Paloma can handle. It never names the thing.
var reticle: Control
var objective: Label
var return_hint := ""
var read_id := ""
var read_from_book := false
var open_references: Dictionary = {}


func location_name() -> String:
	return "Transfer laboratory" if game.mothers_body() else GUIDE.places[game.place][1]


func station(id: String, where: String, title_text: String) -> void:
	var keep_position := mode == id and id in ["weights", "drum", "lift", "bridge", "accident"]
	var focus := get_viewport().gui_get_focus_owner() as Button
	var focus_words := focus.text if is_instance_valid(focus) else ""
	var scroll_y: int = content.get_parent().scroll_vertical if keep_position else 0
	if id != mode and id != "hint" and mode != "hint":
		open_references.clear()
	frame(id, where, title_text, back)
	if id in ["drum", "weights", "lift", "bridge", "accident", "trace_mark", "writer"]:
		tool_button(content, "H", "Ask for a hint", hint)
	if keep_position:
		restore_station_focus(content, focus_words, scroll_y)


func restore_station_focus(column: Control, words: String, scroll_y: int) -> void:
	await get_tree().process_frame
	if not is_instance_valid(column) or column != content or not column.is_inside_tree():
		return
	var scroll := column.get_parent() as ScrollContainer
	scroll.scroll_vertical = scroll_y
	for candidate: Button in column.find_children("*", "Button", true, false):
		if candidate.text == words and not candidate.disabled:
			candidate.grab_focus()
			break


func prose(words: String) -> void:
	label(content, words, SERIF, 26, BONE, true)


func choice(words: String, action: Callable, primary := false) -> Button:
	return button(content, words, action, primary)


func message(title_text: String, words: String, again: Callable = Callable()) -> void:
	station("message", location_name(), title_text)
	prose(words)
	choice("Continue", again if again.is_valid() else play, true).grab_focus()


func intro() -> void:
	var p: Array = GUIDE.places[game.place]
	if game.place == "dock":
		if game.mothers_body():
			message(
				"Coming round",
				"I feel the chair arms beneath hands I don’t know. Across the room a girl is getting to her feet. When she looks up she sees her mother’s face."
			)
		else:
			message(
				"Off the landing",
				"The mooring line drops into the black water. The island starts to move away. Someone is waiting at the bow."
			)
		return
	station("intro", "Chapter " + p[0], p[1])
	prose(p[2])
	key_hints(content, [["E", "Examine"], ["Tab", "Notebook"], ["H", "Hint"]])
	choice("Stand and listen", play, true).grab_focus()


func play() -> void:
	clear("play")
	var col := stack(screen, 3)
	bounds(col, .044, .765, .92, .97)
	objective = label(col, "", SANS, 20, BONE, true)
	objective.add_theme_constant_override("outline_size", 5)
	objective.add_theme_color_override("font_outline_color", Color("101919"))
	reticle = Reticle.new()
	screen.add_child(reticle)
	bounds(reticle, .5, .5, .5, .5)
	reticle.offset_left = -40
	reticle.offset_top = -40
	reticle.offset_right = 40
	reticle.offset_bottom = 40
	update_hud()


func update_hud() -> void:
	if mode != "play":
		return
	objective.text = (
		GUIDE.leads[game.lead()][0]
		if game.saved_ok
		else "The checkpoint could not be written. Check the save location."
	)
	reticle.point(not game.target_id.is_empty())


func diagram(id: String, values: Array = []) -> void:
	var drawing := preload("res://scripts/island/strip_drawing.gd").new()
	drawing.kind = id
	drawing.weights = values
	drawing.custom_minimum_size.y = 142
	drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(drawing)


func reference(id: String) -> void:
	if not game.has_note(id):
		return
	var excerpt := label(content, GUIDE.records[id][1], SERIF, 21, PALE, true)
	excerpt.visible = open_references.get(id, false)
	choice("Consult " + str(GUIDE.records[id][0]), func():
		excerpt.visible = not excerpt.visible
		open_references[id] = excerpt.visible
	)


func record(id: String, from_book := false) -> void:
	read_id = id
	read_from_book = from_book
	var doc: Array = GUIDE.records[id]
	station("reading", "Filed in the notebook" if from_book else "Island records", doc[0])
	if id == "trace":
		diagram("trace")
	if id == "rubbing":
		diagram("rubbing", [0, 1, 2])
	prose(doc[1])
	(
		choice(
			"Back to the notebook" if from_book else "Put it down",
			notebook if from_book else play,
			true
		)
		. grab_focus()
	)


func notebook() -> void:
	station("notes", "Field notebook", location_name())
	prose(GUIDE.leads[game.lead()][0])
	for id in game.state.notes:
		choice(GUIDE.records[id][0], func(): record(id, true))
	if game.state.get("crank"):
		label(content, "Carried · lifting crank", SANS, 19, PALE)
	if game.state.get("cell"):
		label(content, "Carried · charged reserve cell", SANS, 19, PALE)
	choice("Earlier ward entries", earlier_entries)


func earlier_entries() -> void:
	station("older", "Field notebook", "The listening ward")
	for id in game.file.evidence:
		if game.host.chapter.entries.has(id):
			var item: Array = game.host.chapter.entries[id]
			choice(str(item[0]), func(): message(str(item[0]), str(item[2]), earlier_entries))


func hint() -> void:
	if mode != "hint":
		return_hint = mode
	var key: String = game.lead(return_hint)
	var index := clampi(int(game.file.hints.get("island_" + key, 0)), 0, 3)
	var text: String = GUIDE.leads[key][index + 1]
	if key == "weights" and index == 3:
		var w: Array = game.state.get("weights", [1, 2, 0])
		if w[0] > 0:
			text = "Move one weight from House to Pier. If Pier is full, move Pier to Sea first."
		elif w[2] < 2:
			text = "House is empty. Move one weight from Pier to Sea until Sea holds two, then lift the gate."
		elif w[2] > 2:
			text = "Move one weight from Sea back to Pier, then lift the gate."
		else:
			text = "The gauges now read zero, one, two. Lift the gate."
	elif key == "file" and index == 3:
		var times: Array = game.state.get("times", DEFAULT_TIMES)
		var moves := PackedStringArray()
		for i in 3:
			if times[i] != [119, 120, 121][i]:
				moves.append("Set %s to %s." % [DIALS[i], clock_time([119, 120, 121][i])])
		text = " ".join(moves) + (" Then file the incident." if not moves.is_empty() else "File the incident.")
	elif key == "bridge" and index == 3:
		var step := int(game.state.get("bridge_step", 0))
		text = "Choose %s." % ["Start spare supply", "Close bridge", "Disconnect local supply"][step]
	elif key == "birth" and index == 3 and int(game.state.get("recorder_mark", 0)) >= 2:
		text = "Consult the attendant's chit. Match its AUX-04 heading to the stamp below the new pen."
	station("hint", "Paloma’s notebook", "Hint %d of 4" % (index + 1))
	prose(text)
	if index < 3:
		choice(
			"A clearer hint",
			func():
				game.file.hints["island_" + key] = index + 1
				game.save()
				hint()
		)
	choice("Go back", leave_hint, true)


func leave_hint() -> void:
	match return_hint:
		"drum":
			drum()
		"weights":
			weights()
		"lift":
			lift()
		"bridge":
			bridge()
		"writer":
			writer()
		"accident":
			game.stories.accident()
		"trace_mark":
			game.stories.identify_response("The observation lamp")
		"notes":
			notebook()
		"reading":
			record(read_id, read_from_book)
		"older":
			earlier_entries()
		"pause":
			pause()
		_:
			play()


func pause() -> void:
	station("pause", "Investigation paused", location_name())
	prose(GUIDE.leads[game.lead()][0])
	choice("Resume", play, true).grab_focus()
	choice(
		"Save checkpoint",
		func():
			game.save()
			message(
				"Checkpoint",
				"Saved here." if game.saved_ok else "The recorder could not write here.",
				pause
			)
	)
	choice("Restart from checkpoint", func(): game.host.begin(true))
	choice("Controls and settings", game.host.crossing_settings)
	choice("Save and return to title", game.host.return_to_title)


func back() -> void:
	match mode:
		"ending", "embrace":
			game.host.return_to_title()
		"play":
			pause()
		"hint":
			leave_hint()
		"confirm_choice":
			writer()
		"older":
			notebook()
		_:
			play()


func weights(feedback := "") -> void:
	station("weights", "Harbour gate", "Counterweight bank")
	var w: Array = game.state.get("weights", [1, 2, 0])
	diagram("wells", w)
	prose("House   %d      ·      Pier   %d      ·      Sea   %d" % w)
	label(
		content,
		feedback if feedback != "" else "One stroke moves one weight between adjacent wells.",
		SANS,
		20,
		GOLD,
		true
	)
	reference("soundings")
	reference("rubbing")
	if game.state.get("gate"):
		prose("The north chain hangs loose.")
		return
	for pair in [[0, 1], [1, 0], [1, 2], [2, 1]]:
		var a: int = pair[0]
		var b: int = pair[1]
		var btn := choice(
			"%s → %s" % [WELL_NAMES[a], WELL_NAMES[b]],
			func():
				w[a] -= 1
				w[b] += 1
				game.state.weights = w
				game.ward.refresh(game.state)
				game.host.sound.play("relay", "Effects", -12)
				game.save()
				weights()
		)
		btn.disabled = w[a] == 0
	choice(
		"Lift the gate",
		func():
			if not game.has_note("rubbing") or not game.has_note("soundings"):
				weights(
					"The harbour setting needs checking against both the tally and Inez’s marks."
				)
			elif w[0] != 0:
				weights("The House pawl is still under load. Check the tally's line about the House well.")
			elif w[2] - w[1] != 1:
				weights("The House pawl is clear. The other two need the difference specified in the tally.")
			else:
				game.state.gate = true
				game.save()
				game.host.sound.play("latch", "Effects", -6)
				message(
					"The north chain",
					"The gate lifts silently for the last inch. I catch it before it hits the stop. I knew it would do that."
				),
		true
	)


func clock_time(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func drum(feedback := "") -> void:
	station("drum", "Night office", "Incident filing drum")
	if game.has_note("carbon"):
		prose(GUIDE.records.carbon[1])
		return
	prose("Set the harbour time for each strip. Each brass wheel turns one minute per click.")
	reference("clock")
	reference("strips")
	var times: Array = game.state.get("times", DEFAULT_TIMES.duplicate())
	for i in 3:
		var line := row(content)
		label(line, "%s    %s" % [DIALS[i], clock_time(times[i])], TYPEWRITER, 22, BONE)
		for direction in [-1, 1]:
			button(
				line,
				("Earlier · " if direction < 0 else "Later · ") + DIALS[i],
				func():
					times[i] = 116 + posmod(int(times[i]) - 116 + direction, 9)
					game.state.times = times
					game.save()
					drum()
			)
	if feedback != "":
		label(content, feedback, SANS, 20, GOLD, true)
	choice(
		"File the incident",
		func():
			if not (game.has_note("clock") and game.has_note("strips") and game.has_note("order")):
				drum("I still need the order, clock card and three strips to file this.")
			elif times != [119, 120, 121]:
				var corrections := PackedStringArray()
				if times[0] != 119:
					corrections.append("Chair runs fast. Its filed time has to be earlier than the strip.")
				if times[1] != 120:
					corrections.append("Bed runs slow. Its filed time has to be later than the strip.")
				if times[2] != 121:
					corrections.append("Wall already reads harbour time. Copy its strip as written.")
				drum(" ".join(corrections))
			else:
				game.note("carbon")
				game.host.sound.play("latch", "Effects", -8)
				record("carbon"),
		true
	)


func lift() -> void:
	station("lift", "Evacuation service", "One available feed")
	var pump: bool = game.state.get("dryer", true)
	prose(
		(
			"DRAIN PUMP   %s      /      EVAC CHAIR   %s"
			% ["ON" if pump else "OFF", "ON" if game.state.get("lift") else "OFF"]
		)
	)
	if game.state.get("lift"):
		return
	prose("Both motors share a single feed. The plate says to isolate the pump during evacuation.")
	choice(
		"Isolate the drain pump" if pump else "Reconnect the drain pump",
		func():
			game.state.dryer = not pump
			game.save()
			lift()
	)
	choice(
		"Supply the chair lift",
		func():
			if pump:
				message(
					"Overload trip",
					"The pump is still running. Isolate it before you put the chair on this feed.",
					lift
				)
			else:
				game.state.lift = true
				game.ward.refresh(game.state)
				game.save()
				message(
					"Evacuation service", "The motor catches across the room. The lift is ready."
				)
	)


func bridge() -> void:
	station("bridge", "Relief circuit", "Changeover board")
	if game.state.get("bridged"):
		prose("The second chair holds steady on its own supply.")
		return
	if not game.has_note("manual"):
		prose("A carbon of the service procedure is clipped under the maker's plate.")
		choice("Read the service copy", func():
			game.note("manual")
			record("manual")
		)
		return
	var step: int = game.state.get("bridge_step", 0)
	var sequence := ["Start spare supply", "Close bridge", "Disconnect local supply"]
	prose(
		[
			"LOCAL LIVE · spare supply idle",
			"BOTH SUPPLIES LIVE · bridge open",
			"BRIDGE CARRYING LOAD · local still connected"
		][step]
	)
	for action in ["Close bridge", "Disconnect local supply", "Start spare supply"]:
		choice(
			action,
			func():
				if action != sequence[step]:
					message(
						"Interlock",
						"The contact refuses to move under this load. Check the relief circuit service copy.",
						bridge
					)
				else:
					game.state.bridge_step = step + 1
					if step == 2:
						game.state.bridged = true
					game.save()
					bridge()
		)


func writer() -> void:
	station("writer", "Transfer laboratory", "The writing head")
	if not game.has_note("backup"):
		prose(
			"The cold cabinet has one reel in it. I want to know whose it is before I touch this."
		)
		return
	prose("One body can hold one complete person. The boat outside is ready.")
	choice("Restore the original Paloma", func(): confirm_choice("daughter"))
	choice("Destroy the baseline and leave", func(): confirm_choice("stranger"))
	if (
		game.state.get("stable")
		and game.state.get("bridged")
		and game.has_note("manual")
		and game.state.get("consent")
	):
		choice("Accept her mother’s offer", func(): confirm_choice("inheritance"))
	else:
		label(
			content,
			"Second-chair transfer requires a stable occupant, an independent supply, the service procedure and her consent.",
			SANS,
			19,
			PALE,
			true
		)


func confirm_choice(id: String) -> void:
	station("confirm_choice", "Writing head", "Before the switch")
	prose(
		{
			"daughter": "The girl who lived here will wake up. The person who walked here won’t.",
			"stranger":
			"I will leave with her mother. Once I erase this reel, the girl in the recording can never return.",
			"inheritance":
			"Paloma will open her own eyes. I will open her mother’s. The woman who brought us here will be gone."
		}[id]
	)
	choice("Step away", writer, true)
	choice("Commit this choice", func(): game.commit_ending(id))


func embrace() -> void:
	clear("embrace")
	game.ward.daughter.reach_for(game.player.position)
	var shade := fill(screen, Color(0, 0, 0, 0))
	var end := stack(screen, 8)
	bounds(end, .18, .60, .82, .85)
	var words := label(end, "“Mom?”", SERIF, 32, BONE, true)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.hide()
	var fade := create_tween()
	fade.tween_interval(1.1)
	fade.tween_callback(words.show)
	fade.tween_interval(1.2)
	fade.tween_property(shade, "color", Color.BLACK, 1.6)
	fade.tween_callback(finished)


func finished() -> void:
	var id: String = game.state.ending
	station("ending", "WHO WAS HERE", END_TITLES[id])
	prose(
		{
			"daughter":
			"Paloma leans against her mother as the island falls behind them. “How did we get out?”\n\n“Someone helped us.”\n\n“Who?”\n\nHer mother holds the mooring rope in her lap until the harbour is out of sight.\n\nAt the bow a small girl in a red oilskin hums four notes, perfectly, and keeps looking back at the island, as if somebody promised to come.",
			"stranger":
			"Mara climbs off the bench at the bow and into my lap, oilskin and all. “You came,” she says. “You promised.” I don’t remember promising. I keep it anyway.\n\nHer mother unfolds the harbour photograph and flattens its soft corner.\n\n“I'm sorry I can't be her.”\n\n“Then tell me about yourself.”\n\nI start with the lamp cord knocking against the glass. Then I tell her about the girl who drew the boat beneath the gutter.",
			"inheritance": "“Mom?”"
		}[id]
	)
	choice("Return to title", game.host.return_to_title, true).grab_focus()
