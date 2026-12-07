extends RefCounted
## Interpret discoveries and operate the ward on behalf of the current session.
const Story = preload("res://scripts/investigation/ward_script.gd")
var game


func interact(id: String) -> void:
	if id.is_empty():
		return
	if id in game.ward.pickups:
		take(id)
		return
	if id == "release_panel":
		call_bell()
		release()
		return
	if id == "intercom":
		if game.file.stages.get("bell_heard"):
			game.ui.say("The intercom is quiet now. Bell said to come to the night office in Records.")
		else:
			game.ui.talk("intercom")
		return
	if id == "hatch":
		game.ui.talk("hatch", "again" if game.file.stages.get("met_bell") else "open")
		return
	if id == "specimen" and not game.file.stages.get("rinsed"):
		game.ui.say("The salt has glued the linen shut. The rainwater rinse is on the west table by the door.")
		return
	if game.chapter.entries.has(id):
		if game.ward.targets[id].detail and not game.player.first:
			if game.player.observer:
				game.set_feed(false)
			game.player.perspective(true)
			game.ui.say("A closer look.   [ E ]  Examine", 3)
			return
		game.file.add_evidence(id)
		if "specimen" in game.file.evidence and "envelope" in game.file.evidence:
			game.file.stages["glass_ready"] = true
		if id == "band":
			game.file.stages["awake"] = true
			call_bell()
		if id == "surf":
			game.sound.play("room_tone", "Dialogue", -3)
		if id == "reel" and not "Three tape strips" in game.file.inventory:
			game.file.inventory.append("Three tape strips")
		game.checkpoint()
		game.ui.read_entry(id)
		return
	if id == "ward_door":
		call_bell()
		if game.file.stages.get("panel_open"):
			game.ui.say("The red handle behind the panel will let the lock go.")
		else:
			game.ui.say("Locked. The lamp over the door is red. There's a release panel on the wall beside it.")
		return
	if id in game.ward.doors:
		var gate: String = {
			"relay_door": "route", "gallery_door": "power", "archive_door": "gallery", "glass_door": "glass_started"
		}[id]
		if game.file.stages.get(gate):
			open_door(id)
		else:
			game.ui.say(
				{
					"glass_door": "A return lead runs from this shutter to the accession recorder.",
					"relay_door": "Three routes branch behind this shutter. The records may tell me which to release.  [Tab]",
					"gallery_door": "The camera release is on the dead line.",
					"archive_door": "Three floor contacts. The observer must witness them in sequence."
				}[id]
			)
		return
	match id:
		"rinse":
			if game.file.stages.get("rinsed"):
				game.ui.say("All six pockets run clear. The fern is on the east bench.")
			else:
				game.ui.rinse_rack()
		"balance":
			if game.file.stages.get("weighed"):
				game.ui.say("I left the glass carrier in the contact frame.")
			else:
				game.ui.balance()
		"lightframe":
			if game.file.stages.get("glass_done"):
				game.ui.glass_ending()
			elif not game.file.stages.get("weighed"):
				game.ui.say("The glass carrier is missing. Someone left six sealed sleeves on the balance table.")
			elif game.file.stages.get("glass_ready"):
				game.ui.contact_frame()
			else:
				game.ui.say("The frame needs the specimen and the seed envelope. There’s a workbench on either side.")
		"station":
			game.ui.recorder_station()
		"survey":
			if not "surf" in game.file.evidence:
				game.ui.say("This machine compares a field recording against the building survey. I need a field recording.")
			else:
				game.ui.monitor_note = ""
				game.ui.comparator()
		"circuit":
			if game.file.stages.get("power"):
				game.ui.say("The observation line is holding at three amps.")
			else:
				game.ui.machine_note = ""
				game.ui.circuitry()
		"observer":
			if not "index" in game.file.evidence:
				game.ui.say("A walking test on the opposite table explains this camera.")
			else:
				game.file.stages["linked"] = true
				game.checkpoint()
				game.set_feed(true)
				game.ui.say("I can see myself. W moves away from the lens.  [V] returns to my eyes.", 6)
		"splicer":
			if not "reel" in game.file.evidence:
				game.ui.say("The take-up spindle is empty. Three loose strips lie on the archive worktable.")
			else:
				game.ui.machine_note = ""
				game.ui.splicer()


## The first time Paloma stirs, Bell hears her and calls the observation intercom.
func call_bell() -> void:
	var s: Dictionary = game.file.stages
	if s.get("bell_calling") or s.get("bell_heard") or s.get("ward_door"):
		return
	s["bell_calling"] = true
	game.ring_intercom(true)
	game.ui.later("The intercom by the door is buzzing. Someone is calling.")


## A condition from a conversation: seen:<record>, has:<object> or stage:<flag>.
func holds(condition: String) -> bool:
	var kind := condition.get_slice(":", 0)
	var id := condition.get_slice(":", 1)
	match kind:
		"seen":
			return id in game.file.evidence
		"has":
			return game.file.carries(id)
		"stage":
			return bool(game.file.stages.get(id, false))
	return false


## What a conversation beat changes in the game.
func effect(id: String) -> void:
	match id:
		"heard_bell":
			game.file.stages["bell_heard"] = true
			game.ring_intercom(false)
		"give_radio":
			game.file.carry("radio")
			game.file.stages["met_bell"] = true
			game.sound.play("pickup", "Effects", -8)
	game.checkpoint()


## Picks up an object and hides it from the room.
func take(id: String) -> void:
	game.file.carry(id)
	game.ward.pickups[id].visible = false
	game.sound.play("pickup", "Effects", -7)
	game.checkpoint()
	game.ui.say(Story.ITEMS[id][2] + "   [Tab] Notebook  ·  Carried", 5)


## The observation release: the cover needs a tool, then the handle lets the door go.
func release() -> void:
	var s: Dictionary = game.file.stages
	if s.get("ward_door"):
		game.ui.say("The handle is down. The door is open.")
	elif s.get("panel_open"):
		game.ward.set_release(true, true)
		game.sound.located("latch", game.ward.targets["release_panel"].pos, "Effects", -3)
		open_door("ward_door")
		game.ui.say("The handle drops with a clunk and the lock lets go. The door slides open.")
	else:
		offer("release_panel")


## Shows what Paloma carries for a fitting, or says what it needs when she has nothing.
func offer(fitting: String) -> void:
	if game.file.inventory.is_empty():
		game.ui.say(Story.FITTINGS[fitting].need, 6)
	else:
		game.ui.use_on(fitting)


## Tries a carried object on a fitting.
func apply(item: String, fitting: String) -> void:
	var rule: Dictionary = Story.FITTINGS[fitting]
	if item != rule.item:
		game.ui.use_on(fitting, rule.wrong)
		return
	game.ui.play()
	match fitting:
		"release_panel":
			game.file.use_up("spoon")
			game.file.stages["panel_open"] = true
			game.ward.set_release(true, false)
			game.sound.located("unscrew", game.ward.targets["release_panel"].pos, "Effects", -4)
			game.ui.say("Four screws, one at a time. The cover drops away. Behind it is a red handle.", 6)
	game.checkpoint()


func open_door(id: String) -> void:
	game.file.stages[id] = true
	game.ward.set_door(id, true, true)
	game.sound.located("shutter", game.ward.targets[id].pos, "Effects", -6)
	game.checkpoint()


func validate_pair(ids: Array) -> void:
	if game.reason.contradiction(ids):
		game.file.links = ids.duplicate()
		game.file.stages["contradiction"] = true
		game.checkpoint()
		game.ui.comparison_note = "A sealed room cannot receive a child. Where did the recorder go instead?"
		game.ui.destinations()
	else:
		game.ui.comparison_note = "Both observations could be true at once. One record must physically rule out the other."
		game.ui.compare()


func route_answer(dest: String) -> void:
	if not "surf" in game.file.evidence:
		game.ui.comparison_note = "I need to hear Mara's bedside reel before I can place her."
	elif not "ductprint" in game.file.evidence:
		game.ui.comparison_note = "It sounds like water. I can identify the actual duct by comparing the bedside tape with the acoustic survey desk in Records."
	elif dest != "The coastal listening ward":
		game.ui.comparison_note = "That room has no open seawater duct. The tide is present on the 18:15 reel."
	else:
		game.file.stages["route"] = true
		game.ui.play()
		open_door("relay_door")
		game.ui.say("Sea in the duct. They took her west of the quiet rooms. The coastal relay is open.")
		return
	game.ui.destinations()


func flip_circuit(i: int) -> void:
	game.file.circuits[i] = not game.file.circuits[i]
	game.ui.machine_note = ""
	game.sound.play("relay", "Effects", -11)
	game.checkpoint()
	game.ui.circuitry()


func energize() -> void:
	game.ui.machine_note = game.reason.routing(game.file.circuits)
	if not game.ui.machine_note.is_empty():
		game.ui.circuitry()
		return
	game.file.stages["power"] = true
	game.ui.play()
	open_door("gallery_door")
	game.ui.say("One circuit to see her. One to let her out.")


func test_tape(selected: Array) -> void:
	if selected != ["Sea against the duct", "Mara humming with the sea", "Dry voice in a closed room"]:
		game.ui.machine_note = "The splice skips a generation. The sound itself comes first, then its learner, then its listener."
		game.ui.splicer()
		return
	game.stop_audition()
	game.file.stages["finished"] = true
	game.file.add_evidence("echo")
	game.checkpoint()
	game.sound.play("coda", "Music", -4)
	game.ui.finale()


func match_duct(index: int) -> void:
	if index != 1:
		game.ui.monitor_note = "The first marks can be aligned, but the later impacts drift apart. Compare the spacing."
		game.ui.comparator()
		return
	game.file.add_evidence("ductprint")
	game.checkpoint()
	game.ui.read_entry("ductprint")


func record_own(words: String) -> void:
	game.file.stages["own_record"] = words
	game.sound.play("relay", "Effects", -10)
	game.checkpoint()
	game.ui.recorder_station()


func room_memory() -> void:
	if game.ui.message_time > 0:
		return
	var p: Vector3 = game.player.position
	var id := ""
	var words := ""
	if p.x < -6. and absf(p.z) < 5.:
		id = "residence"
		words = "Four beds made. The blankets folded back to exactly the same place."
	elif p.x > 6. and absf(p.z) < 5.:
		id = "records"
		words = "Paper swells in the damp. The shutter roll is metal."
	elif p.z < -7.4 and p.z > -12.:
		id = "relay"
		words = "My hand goes to the dead switch before I see the waterline."
	elif p.z < -35.3:
		id = "glass"
		words = "A drip lands on the beam. For a moment the empty pans disagree."
	elif p.z < -28.2:
		id = "archive"
		words = "I know the smell of this room. I wish I didn’t."
	if id.is_empty() or game.file.stages.get("visit_" + id):
		return
	game.file.stages["visit_" + id] = true
	game.ui.say(words, 5.)


func continue_to_glass() -> void:
	game.file.stages["glass_started"] = true
	game.ui.play()
	open_door("glass_door")
	game.ui.say("The archive shutter lifts. I can smell wet earth through the gap.")


func identify_print(sheet: int, flipped: bool) -> void:
	if not flipped:
		game.ui.contact_frame("The pinhole is on the opposite side. I’m looking through the paper.")
	elif sheet != 1:
		game.ui.contact_frame("One of the breaks falls on healthy tissue. This was a different fern.")
	else:
		game.file.add_evidence("second_donor")
		game.file.stages["glass_done"] = true
		game.checkpoint()
		game.sound.play("coda", "Music", -8)
		game.ui.glass_ending()
