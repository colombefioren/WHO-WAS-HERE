extends RefCounted
## Interpret discoveries and operate the ward on behalf of the current session.
const Story = preload("res://scripts/investigation/ward_script.gd")
## What can be found or worked in the coastal relay, which is black until the generator runs.
const RELAY := ["price", "price_note", "fuse_board", "dryer_switch", "generator"]
## Records that hand Paloma an object the first time she files them: what the dead were holding.
const FOUND_ON := {"price": "fuse", "okafor": "card", "lund": "keys"}
var game


func interact(id: String) -> void:
	if id.is_empty():
		return
	if id in RELAY and not lit():
		game.ui.say("It's too dark in here to see what I'm doing. I need a light.", 4)
		return
	if Story.NOT_YET.has(id) and not holds(Story.NOT_YET[id][0]):
		game.ui.say(Story.NOT_YET[id][1], 5)
		return
	if id in game.ward.pickups:
		take(id)
		return
	match id:
		"fire_case":
			fire_case()
			return
		"fuse_board":
			if game.file.stages.get("fuse_in"):
				game.ui.say("The fuse is in. The board needs the generator running.")
			else:
				offer("fuse_board")
			return
		"dryer_switch":
			dryer_switch()
			return
		"generator":
			start_generator()
			return
		"surf":
			if "surf" in game.file.evidence:
				tape_player()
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
	if id == "night_door":
		night_door()
		return
	if id == "specimen" and not game.file.stages.get("rinsed"):
		game.file.stages["noticed_specimen"] = true
		game.ui.say("The salt has glued the linen shut. The rainwater rinse is on the west table by the door.")
		return
	if game.chapter.entries.has(id):
		if game.ward.targets[id].detail and not game.player.first:
			game.player.perspective(true)
			game.ui.say("A closer look.   [ E ]  Examine", 3)
			return
		var first_look: bool = game.file.add_evidence(id)
		var found: bool = first_look and FOUND_ON.has(id)
		if found:
			game.file.carry(FOUND_ON[id])
		if first_look and game.file.carries("radio") and Story.CHATTER.has(id):
			game.ui.radio(Story.CHATTER[id])
		if "specimen" in game.file.evidence and "envelope" in game.file.evidence:
			game.file.stages["glass_ready"] = true
		if id == "band":
			game.file.stages["awake"] = true
			call_bell()
		if id == "surf":
			game.sound.play("room_tone", "Dialogue", -3)
			label_tape()
		game.checkpoint()
		game.ui.read_entry(id)
		if found:
			game.ui.picked_up(FOUND_ON[id])
		return
	if id == "ward_door":
		game.file.stages["noticed_ward_door"] = true
		call_bell()
		if game.file.stages.get("panel_open"):
			game.ui.say("The red handle behind the panel will let the lock go.")
		else:
			game.ui.say("Locked. The lamp over the door is red. There's a release panel on the wall beside it.")
		return
	if id == "relay_door" or (id == "archive_door" and not game.file.stages.get("gallery")):
		offer(id)
		return
	if id in game.ward.doors:
		var gate: String = {"gallery_door": "confessed", "archive_door": "gallery", "glass_door": "glass_started"}[id]
		if game.file.stages.get(gate):
			open_door(id)
		elif id == "gallery_door" and game.file.stages.get("power"):
			game.ui.say("Still locked. Bell can open it from her desk now, and she hasn't. What is she keeping from me?", 5)
		else:
			game.ui.say(
				{
					"glass_door": "A return lead runs from this shutter to the accession recorder.",
					"gallery_door": "Locked down, and no power to the motor. Bell can work the doors from her desk once the generator runs."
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
		"drawers":
			if game.file.stages.get("drawer_open"):
				game.ui.say("Drawer 04 stands open and empty. The other eleven are still locked.")
			else:
				offer("drawers")
		"recorder":
			if game.file.stages.get("finished"):
				game.ui.say("The reel has run out. I don't want to hear it again.")
			elif game.file.stages.get("reel_on"):
				game.ui.playback(0)
			else:
				offer("recorder")


## Bell rings the observation intercom: soon after Paloma gets up, as she rings round every
## room, or at once if Paloma makes a noise she can hear across the hall. It buzzes until
## it is answered or Paloma finds her.
func call_bell() -> void:
	var s: Dictionary = game.file.stages
	if s.get("bell_calling") or s.get("bell_heard"):
		return
	s["bell_calling"] = true
	game.ring_intercom(true)
	game.ui.later("A buzzer, right by the door. Someone is calling this room.")


## Once Paloma holds both halves of a contradiction in Bell's story, she says so, one at a
## time between other thoughts, and her notebook keeps it under "Where is Mara?".
func notice_doubts() -> void:
	if game.ui.message_time > 0 or game.ui.mode != "play":
		return
	if not game.file.stages.get("m_is_mara") and holds(Story.M_IS_MARA):
		game.file.stages["m_is_mara"] = true
		game.sound.play("memory", "Effects", -14)
		game.ui.say(Story.M_THOUGHT, 7.)
		game.checkpoint()
		return
	if game.file.stages.get("confessed"):
		return
	for id in Story.DOUBTS:
		if game.file.stages.get("doubt_" + id) or not holds(Story.DOUBTS[id][0]):
			continue
		game.file.stages["doubt_" + id] = true
		game.sound.play("memory", "Effects", -14)
		game.ui.say(Story.DOUBTS[id][1], 8.)
		game.checkpoint()
		return


## Bell's own door, open a crack and stopped dead by the cabinet she pushed across it.
func night_door() -> void:
	game.sound.located("latch", game.ward.targets["night_door"].pos, "Effects", -10)
	if game.file.stages.get("met_bell"):
		game.ui.say("I push again. Two inches, then the cabinet. June's right: from out here I can't shift it, and she can't stand.", 6)
	else:
		game.ui.say("The door gives two inches and stops dead. Through the gap: the grey side of a steel filing cabinet, jammed across it from inside.", 6)


## Whether Paloma can see in the relay: the generator lights it, or her torch is on.
func lit() -> bool:
	return game.file.stages.get("power", false) or game.player.torch.visible


## The fire point: break the glass with something heavy, then take the crowbar.
func fire_case() -> void:
	var s: Dictionary = game.file.stages
	if s.get("took_crowbar"):
		game.ui.say("The fire point is empty. I took the crowbar.")
	elif s.get("case_broken"):
		take("crowbar")
		game.ward.set_fire_point(true, true)
	else:
		offer("fire_case")


## Mara's tape player: its batteries stay in it until Paloma has a torch that needs them,
## so a player who found it early comes back for them.
func tape_player() -> void:
	if game.file.stages.get("took_batteries"):
		game.ui.say("The tape player is empty. I took its batteries.")
		return
	if not (game.file.carries("dead_torch") or game.file.carries("torch")):
		game.ui.say("Two fat round batteries in the back of it. It's Mara's. I leave it where she'll look for it.", 5)
		return
	take("batteries")
	game.ui.say("Two big round cells, like the torch takes. I'm sorry, Mara. I'll bring them back.", 5)
	label_tape()


## Names the tape player for what Paloma can still do with it.
func label_tape() -> void:
	var s: Dictionary = game.file.stages
	var heard: bool = "surf" in game.file.evidence
	game.ward.targets["surf"].name = (
		"Mara's tape player, empty" if s.get("took_batteries") else ("Take the batteries out of the tape player" if heard else "Play Mara's tape")
	)


## The dryer's isolator: off keeps its flooded socket out of the line.
func dryer_switch() -> void:
	var s: Dictionary = game.file.stages
	if s.get("power"):
		game.ui.say("Price was right about the socket. It stays off.")
		return
	s["dryer_off"] = not s.get("dryer_off", false)
	game.ward.set_dryer(not s.dryer_off)
	game.sound.located("latch", game.ward.targets["dryer_switch"].pos, "Effects", -12)
	game.checkpoint()
	if s.dryer_off:
		game.ui.say("The lever drops to OFF. The drying cabinet is cut off from the line.", 5)
	else:
		game.ui.say("The lever snaps up to ON.", 4)


## The starter: nothing without the main fuse, a short while the flooded dryer is on, power otherwise.
func start_generator() -> void:
	var s: Dictionary = game.file.stages
	var at: Vector3 = game.ward.targets["generator"].pos
	if s.get("power"):
		game.ui.say("The generator is running. I can feel it through the floor.")
		return
	if not s.get("fuse_in"):
		game.sound.located("latch", at, "Effects", -8)
		game.ui.say(
			"I pull the cord. The engine turns over and coughs, but nothing on the line comes alive. The MAIN FUSE holder on the middle rack is empty.", 7
		)
		return
	if not s.get("dryer_off"):
		var cranking: AudioStreamPlayer3D = game.sound.located("generator", at, "Effects", -6)
		game.get_tree().create_timer(1.2).timeout.connect(
			func():
				if is_instance_valid(cranking):
					cranking.stop()
					cranking.queue_free()
				if is_instance_valid(game.ward):
					game.ward.spark_burst()
					game.sound.located("spark", game.ward.dryer_socket, "Effects", -3)
		)
		s["shorted"] = true
		game.checkpoint()
		game.ui.say(
			"The engine catches. Then a bang from the drying cabinet: sparks spray out of its flooded socket and the engine dies. The breaker threw it out.", 8
		)
		return
	s["power"] = true
	game.ward.set_power(true)
	game.sound.located("generator", at, "Effects", -4)
	game.run_engine()
	game.get_tree().create_timer(2.4).timeout.connect(func(): game.sound.play("alarm", "Effects", -17))
	game.checkpoint()
	game.call_clock = 6.
	game.ui.say("The engine catches and holds. The light above me buzzes, flickers and stays on. Somewhere far off, an alarm starts.", 7)


## Tries two carried objects together.
func combine(first: String, second: String) -> void:
	var pair := [first, second]
	pair.sort()
	var key := "+".join(pair)
	if not Story.COMBOS.has(key):
		game.ui.carried_note = "Those don't go together."
		game.ui.notebook()
		return
	var made: Array = Story.COMBOS[key]
	game.file.use_up(first)
	game.file.use_up(second)
	game.file.carry(made[0])
	game.ui.open_item = made[0]
	game.ui.carried_note = made[1]
	game.sound.play("pickup", "Effects", -8)
	if made[0] == "torch":
		game.player.torch.visible = true
	game.checkpoint()
	game.ui.notebook()


## A condition from a conversation: seen:<record>, has:<object> or stage:<flag>,
## or any of them after "!" to mean the opposite. Conditions joined by "&" must all hold.
func holds(condition: String) -> bool:
	if "|" in condition:
		return Array(condition.split("|")).any(holds)
	if "&" in condition:
		return Array(condition.split("&")).all(holds)
	if condition.begins_with("!"):
		return not holds(condition.substr(1))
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


## What a conversation beat changes in the game. "learn:<who>" records that Bell told
## Paloma something about that person, for the notebook's people pages.
func effect(id: String) -> void:
	if id.begins_with("learn:"):
		game.file.stages["learned_" + id.trim_prefix("learn:")] = true
		game.checkpoint()
		return
	match id:
		"star":
			game.file.stages["asked_star"] = true
			game.file.stages["learned_mara"] = true
		"spoke_to_bell":
			game.file.stages["spoke_to_bell"] = true
		"named_people":
			game.file.stages["named_people"] = true
		"heard_bell":
			game.file.stages["bell_heard"] = true
			game.file.stages["spoke_to_bell"] = true
			game.ring_intercom(false)
		"give_radio":
			game.file.carry("radio")
			game.file.carry("dead_torch")
			game.file.stages["met_bell"] = true
			game.sound.play("pickup", "Effects", -8)
			game.ui.picked_up("radio")
			game.ui.picked_up("dead_torch")
		"power_call":
			game.file.stages["power_call"] = true
		"speakers":
			game.file.stages["speakers"] = true
			game.sound.play("room_tone", "Dialogue", -9)
		"testimony_next":
			game.file.stages["testimony"] = 1
		"confess":
			game.file.stages["confessed"] = true
			open_door("gallery_door")
	game.checkpoint()


## Picks up an object and hides it from the room.
func take(id: String) -> void:
	game.file.carry(id)
	if game.ward.pickups.has(id):
		game.ward.pickups[id].visible = false
	game.sound.play("pickup", "Effects", -7)
	game.checkpoint()
	game.ui.picked_up(id)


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
	game.file.stages["noticed_" + fitting] = true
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
	var at: Vector3 = game.ward.targets[fitting].pos
	game.file.use_up(item)
	match fitting:
		"release_panel":
			game.file.stages["panel_open"] = true
			game.ward.set_release(true, false)
			game.sound.located("unscrew", at, "Effects", -4)
			game.ui.say("Four screws, one at a time. The cover drops away. Behind it is a red handle.", 6)
		"fire_case":
			game.file.stages["case_broken"] = true
			game.ward.set_fire_point(true, false)
			game.sound.located("smash", at, "Effects", -4)
			game.ui.say("I swing the extinguisher into the glass. It bursts across the floor. I leave the extinguisher there; it has done its job.", 6)
		"relay_door":
			game.sound.located("pry", at, "Effects", -3)
			open_door("relay_door", false)
			game.ui.say(
				"I jam the crowbar into the gap and lean on it with all my weight. The door grinds along its track. I leave the bar wedged in so it can't roll shut.",
				7
			)
		"fuse_board":
			game.file.stages["fuse_in"] = true
			game.ward.fuse_carrier.visible = true
			game.sound.located("latch", at, "Effects", -10)
			game.ui.say("The fuse clicks into its holder. The board stays dark: the generator still has to run.", 6)
		"drawers":
			game.file.stages["drawer_open"] = true
			game.ward.set_drawer(true)
			game.file.carry("tape_reel")
			game.sound.located("latch", at, "Effects", -8)
			game.ui.say("Twelve keys, twelve drawers. The key stamped 04 turns. Inside is a single reel: MARA V. 06 → PALOMA 04.", 7)
			game.ui.picked_up("tape_reel")
		"recorder":
			game.file.stages["reel_on"] = true
			game.ui.playback(0)
		"archive_door":
			game.file.stages["gallery"] = true
			game.ward.set_reader(true)
			game.sound.located("latch", at, "Effects", -8)
			open_door("archive_door")
			game.ui.say("I hold Okafor's card to the reader. Its lamp turns green, and the archive shutter rises.", 6)
	game.checkpoint()


func open_door(id: String, motor := true) -> void:
	game.file.stages[id] = true
	game.ward.set_door(id, true, true)
	if motor:
		game.sound.located("shutter", game.ward.targets[id].pos, "Effects", -6)
	game.checkpoint()


## The reel has played to its end: its accession card goes in the notebook and the side closes.
func finish_reel() -> void:
	game.stop_audition()
	game.file.stages["finished"] = true
	game.file.add_evidence("echo")
	game.checkpoint()
	game.sound.play("coda", "Music", -4)
	game.ui.finale()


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
		words = "Four beds. Three made tight, the blankets folded back to exactly the same place. The one by the window was slept in."
	elif p.x > 6. and absf(p.z) < 5.:
		id = "records"
		words = "Paper swells in the damp. The shutter roll is metal."
	elif p.z < -6.2 and p.z > -12.:
		id = "relay"
		words = (
			"My hand goes to the dead switch before I see the waterline."
			if lit()
			else "Pitch dark. Salt water, and something burnt. I can't see my own hands. I need a light."
		)
	elif p.z < -35.3:
		id = "glass"
		words = "Pressed ferns, prints, a balance. Someone careful worked here. Whose eyes am I looking through?"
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
	game.ui.say("The shutter lifts onto a glasshouse full of ferns. I know every one of their names, and I never learned them.", 7)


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
