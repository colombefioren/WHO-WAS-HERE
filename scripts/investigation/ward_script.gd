extends RefCounted
## The chapter's words: Paloma's waking thoughts and questions, June Bell's conversations,
## what Paloma can carry, and the fittings in the ward that need one of those things.

## The card before the story begins: where and when, and what kind of place this is.
const OPENING := [
	"The ECHO Institute",
	"A school on an island off the north coast, for children with rare gifts.",
	"03:40, the night of the storm. The power has been out since two.",
]

## Paloma's first thoughts, in the dark, before she can see the room. A child's humming
## comes with the first, and the paper star in her fist gives her someone to find.
const WAKING := [
	"Somewhere, a child is humming. Four notes, a little off, then right. Then only rain.",
	"A cord taps the glass. I catch it on the second knock. There’s tape on my temples.",
	"Something is crushed in my fist. A paper star. Inside, in crayon: DON'T LET THEM TAKE ME. — M",
	"I can’t get past the letter M.",
	"I must have promised her something. I’ll look for her.",
]
## Once Paloma can put a name to M: the condition, any of whose parts will do, and her thought.
const M_IS_MARA := "seen:drawings|stage:named_people|stage:learned_mara"
const M_THOUGHT := "M. Mara. The same crayon as the star in my pocket. She was asking me not to let them take her."


## The questions Paloma keeps asking herself, each with what she has found out so far.
static func questions(file) -> Array:
	var s: Dictionary = file.stages
	var e: Array = file.evidence
	var who := ["I don't remember my own name, or anyone else's."]
	if "band" in e:
		who = ["The band by my pillow says PALOMA, 19, OBSERVATION 04.", "It must be me. The name means nothing to me."]
	var where := ["A small clinical room. A bed, a supper tray, a locked door. Rain and sea outside the window."]
	if s.get("met_bell"):
		who.append("June Bell, the night nurse, knows me. She says I came here three weeks ago to help with the children's lessons.")
	if s.get("learned_place"):
		where = ["The ECHO Institute, a ward on an island. They teach children here with a machine that copies one person's learning into another."]
	if s.get("ward_door"):
		where.append("Outside my room is a high hall. The fire plan by my door shows Residence to the west, Records to the east, and the relay plant room to the north.")
	var happened := ["The lights are dim and nobody answers. The door was locked from outside."]
	if s.get("learned_bang"):
		happened = ["Bell says there was a bang from the north wing at two in the morning. The power died and every door locked itself."]
	if "rook" in e:
		happened.append("Tom Rook, the orderly, is dead in the hall. Someone covered him with a sheet.")
	if "price" in e:
		happened.append("Evan Price, the maintenance man, died in the relay with a spare fuse in his hand.")
	if s.get("power"):
		happened.append("I got the generator running. Bell reached the mainland: a boat is coming at first light.")
	if s.get("speakers"):
		happened.append("Then the ward speakers switched on by themselves and played Mara humming, and cut out mid-note.")
	if "okafor" in e:
		happened.append("Dr Okafor is dead in the walking gallery. The safety shutter came down on him.")
	if "lund" in e:
		happened.append("Helen Lund, the archivist, sat down against the archive wall and never got up.")
	if s.get("own_record"):
		who.append("On the corridor recorder I said: “%s”" % s.own_record)
	var asked := [["Who am I?", who], ["Where am I?", where], ["What happened here?", happened]]
	if not s.get("m_is_mara"):
		asked.insert(1, ["Who is M?", [
			"When I woke I was holding a paper star. Inside, in a child's crayon: DON'T LET THEM TAKE ME. — M",
			"I promised M something. I have to find out who M is, and find them."
		]])
	if s.get("m_is_mara") and not (s.get("power_call") or s.get("named_people")):
		asked.insert(1, ["Where is Mara?", ["M is Mara, the girl in bed 06. The star in my pocket is in her crayon: DON'T LET THEM TAKE ME."]])
	if s.get("power_call") or s.get("named_people"):
		var mara := ["June says Mara, the girl in bed 06, is safe in Q-12. She says she walked her down herself at six, tape player and all."]
		if s.get("m_is_mara"):
			mara.push_front("M is Mara. The star in my pocket is in her crayon: DON'T LET THEM TAKE ME.")
		for id in DOUBTS:
			if s.get("doubt_" + id):
				mara.append("Doesn't fit: " + DOUBTS[id][2])
		if int(s.get("testimony", 0)) > 0:
			mara = [
				"Bell lied. Q-12 was sealed at 17:40, so Mara never went in.",
				"Now Bell says Mara stayed in her own bed in Residence, asleep by six."
			]
		if s.get("confessed"):
			mara = [
				"Mara was awake at a quarter past six. Her tape caught her humming.",
				"At half past six Dr Okafor took her to the listening room in the north wing, past the walking gallery. Bell wrote Q-12 on the slip to hide it.",
				"Mara never came back."
			]
		if s.get("finished"):
			mara.append("Her lesson is on the reel in drawer 04: the sea, then Mara copying it, then my voice copying her.")
		asked.insert(1, ["Where is Mara?", mara])
	if s.get("glass_started"):
		var ferns := ["I can name every fern in the glasshouse. I never learned them."]
		if "specimen" in e or "envelope" in e:
			ferns.append("A girl called Inez, from Bed 09, pressed these ferns and printed them.")
		if s.get("glass_done"):
			ferns.append("I found Inez's print of her fern without trying. Her way of looking was copied into me too.")
		asked.append(["Why do I know these plants?", ferns])
	if "chart" in e:
		var done := ["My chart says I had a 'session with the Director' at 02:00. Nothing was written after that."]
		if s.get("finished"):
			done.push_front("At 21:30, my 'listening lesson', they copied what Mara had learned into me. I can hum her tune.")
		asked.append(["What did they do to me last night?", done])
	return asked


## Everyone Paloma meets or hears of, and what she knows about each of them so far. Each
## person has a name, who they are, where they are now, the facts, and a picture: a drawing
## of Mara's once Paloma has found them, a staff badge, or a blank until then.
static func people(file) -> Array:
	var s: Dictionary = file.stages
	var e: Array = file.evidence
	var named: bool = s.get("named_people", false)
	var drawn: bool = "drawings" in e
	var found: Array = []
	var me := ["I woke in Observation 04 with tape on my temples, remembering nothing. Not even my name."]
	if "band" in e:
		me.append("The band by my pillow says PALOMA, 19, OBSERVATION 04.")
	if s.get("spoke_to_bell"):
		me.append("June says I came three weeks ago to help with the children's lessons.")
	if drawn:
		me.append("Mara drew me holding her hand. We must have been close.")
	if "chart" in e:
		me.append("My chart says I had a session with the Director at 02:00. Nothing was written after it.")
	if s.get("finished"):
		me.append("Mara's listening lesson was copied into me at 21:30. That's why I know her tune.")
	if s.get("glass_done"):
		me.append("Inez's way of looking at things was copied into me too.")
	found.append(person("Paloma" if "band" in e else "Me", "19 · Observation 04" if "band" in e else "Name unknown", "Me", me, "paloma" if drawn else ""))
	if s.get("spoke_to_bell") or s.get("met_bell"):
		var june := [
			"The night nurse. She says she has sat with me every night for three weeks.",
			"She is shut in the night office in Records. When the bang came at two she pushed a filing cabinet across her door, fell, and broke her ankle. She can't stand, so she can't move it back.",
		]
		if s.get("met_bell"):
			june.append("She gave me her walkie-talkie. I can call her with R.")
		if s.get("power_call"):
			june.append("Once the power was back she radioed the mainland. A boat is coming at first light.")
		if int(s.get("testimony", 0)) > 0:
			june.append("She lied to me about Mara. The Q-12 shutter roll proved it.")
		if s.get("confessed"):
			june.append("For years she signed blank slips whenever a doctor took a child at night. She wrote Q-12 on Mara's to cover for Dr Okafor.")
		found.append(person("June Bell", "Night nurse", "Alive · trapped in the night office", june, "june" if drawn else ""))
	if named or "mara_bed" in e or "surf" in e or "transfer" in e or drawn:
		var mara := []
		var where := "Missing · June says she is safe in Q-12"
		if named:
			mara.append("June says she's the little one in bed six: eleven, always humming, and fond of me.")
		if s.get("learned_mara"):
			mara.append("Play her a tune once and she hums it back perfectly. June says that's why the Institute brought her here.")
			mara.append("She followed me about from the day I arrived.")
		if "mara_bed" in e:
			mara.append("Hers is the only bed in Residence that was slept in. The blanket is thrown back, as if she got up in a hurry.")
		if drawn:
			mara.append("She drew the people on the ward and pinned them over her bed: Nurse June, Tom, me, herself and Dr O.")
		if "transfer" in e:
			mara.append("Her transfer slip says June took her to Q-12 at six.")
		if "surf" in e:
			mara.append("Her tape player recorded her at 18:15, humming along to the sea knocking in the pipes.")
		if int(s.get("testimony", 0)) > 0:
			mara.append("Q-12 was sealed at 17:40 and never opened again. She never went in.")
			where = "Missing · not in Q-12"
		if s.get("confessed"):
			mara.append("Dr Okafor took her to the listening room in the north wing at 18:30. She never came back.")
			where = "Missing · taken to the listening room"
		if s.get("speakers"):
			mara.append("When the power came back, the ward speakers played her humming for a moment, then went dead.")
		if s.get("finished"):
			mara.append("Her listening lesson is on the reel from drawer 04. It was copied into me.")
		found.append(person("Mara V.", "Bed 06 · age 11", where, mara, "mara" if drawn or "mara_bed" in e else ""))
	if "inez_bed" in e or s.get("glass_started") or s.get("learned_inez"):
		var inez := []
		if "inez_bed" in e:
			inez.append("Bed 09, made tight. She left a drawing of herself with a fern on her blanket, and a real frond pressed flat.")
			inez.append("Her bed card says she has a glasshouse pass and presses ferns.")
		if s.get("learned_inez"):
			inez.append("June says she can tell any two ferns apart at a glance, and photographs every one she presses.")
		if "specimen" in e or "envelope" in e:
			inez.append("She pressed and printed the ferns in the glasshouse, and left notes for whoever handled them next.")
		if s.get("glass_done"):
			inez.append("Her way of looking was copied into me. I found her print of the fern without trying.")
		found.append(person("Inez R.", "Bed 09 · age 10", "In Q-12 with the other children, June says", inez, "inez" if "inez_bed" in e else ""))
	if named or "rook" in e:
		var tom := []
		if named:
			tom.append("June says he was on his rounds when the power went.")
		if "rook" in e:
			tom.append("He is lying dead in the hall. Someone pulled a sheet over his face.")
		if s.get("learned_tom"):
			tom.append("He carried the little ones to breakfast on his back, every morning.")
			tom.append("June found him when the bang came and covered him, then ran back and barricaded her door.")
		found.append(person("Tom Rook", "Orderly", "Dead · in the hall" if "rook" in e else "Not answering since two", tom, "tom" if drawn else ""))
	if named or "price" in e or "price_note" in e or s.get("learned_price"):
		var evan := []
		if named:
			evan.append("June says he went to see to the fuses when the power failed.")
		if "price_note" in e:
			evan.append("His note on the relay table says he went to fetch a spare fuse.")
		if "price" in e:
			evan.append("He died in the relay with the spare fuse still in his hand.")
		if s.get("learned_price"):
			evan.append("Forty years on boats before he came here. He told June he'd be ten minutes.")
		if "shutter" in e:
			evan.append("He checked the Q-12 seal at six, at handover. It was intact.")
		found.append(person("Evan Price", "Maintenance engineer", "Dead · in the coastal relay" if "price" in e else "Not answering since two", evan, "price"))
	if named or "okafor" in e or s.get("confessed") or drawn:
		var okafor := []
		if named:
			okafor.append("June says he was working late in the north wing.")
		if drawn:
			okafor.append("Mara drew him as \"Dr O\": big headphones, black eyes, a storm cloud over his head.")
		if s.get("learned_okafor"):
			okafor.append("June says the children don't like him. She told Mara not to let him see her drawing.")
		if s.get("confessed"):
			okafor.append("He took Mara from her bed at 18:30 for a \"listening lesson\", and had June sign the slip blank.")
		if "okafor" in e:
			okafor.append("The gallery's safety shutter came down on him on his way back out.")
		found.append(person("Dr S. Okafor", "Ran the listening studies", "Dead · in the walking gallery" if "okafor" in e else "In the north wing, June thinks", okafor, "okafor" if drawn else ""))
	if named or "lund" in e or s.get("learned_lund"):
		var helen := []
		if named:
			helen.append("June says she was in the archive.")
		if "lund" in e:
			helen.append("She sat down against the archive wall and never got up. Her belt held the keys to the accession drawers.")
		if s.get("learned_lund"):
			helen.append("She kept every child's tapes in drawers filed by bed number, and brought June magazines from the mainland.")
		found.append(person("Helen Lund", "Archivist", "Dead · in the archive" if "lund" in e else "Not answering since two", helen, "lund"))
	if named or "chart" in e or s.get("learned_director"):
		var director := []
		if named:
			director.append("June says he was working late in the north wing with Dr Okafor.")
		if "chart" in e:
			director.append("My chart says I had a session with him at 02:00. Nothing was written after it.")
		if s.get("learned_director"):
			director.append("Nobody uses his name. He built the machine they teach the children with.")
			director.append("He hardly ever came down to the ward. Last night he wrote me in for two o'clock, and then the bang came.")
		found.append(person("The Director", "Runs the Institute", "Unknown · nobody has heard from him", director, "director"))
	return found


static func person(name: String, role: String, where: String, facts: Array, picture: String) -> Dictionary:
	return {"name": name, "role": role, "where": where, "facts": facts, "picture": picture}


## Conversations with June Bell, the night nurse. Each beat has lines to say, then either
## choices or the next beat. A choice is [words, next beat] or [words, next beat, condition],
## and a line may end with a condition too, so a beat says only what fits the order in which
## Paloma did things (whether she opened her door first, or read her band).
## A hub lists questions; a question already answered drops out of its list. "do" names an
## effect the beat has on the game when it is reached.
const TALKS := {
	"intercom":
	{
		"open":
		{
			"say":
			[
				["", "The intercom crackles. A woman's voice, hoarse, very close to the speaker."],
				["BELL", "Hello? Obs Four? I'm ringing round every room on the ward. Is anybody in there? Paloma, is that you, pet?", "!stage:noticed_ward_door&!stage:ward_door"],
				["BELL", "Hello? Obs Four? I heard your door rattle from across the hall. Paloma, is that you, pet?", "stage:noticed_ward_door&!stage:ward_door"],
				["BELL", "Hello? Obs Four? My board says your door's standing open. Paloma, is that you, pet?", "stage:ward_door"]
			],
			"ask": [["Yes. I'm here. Who is that?", "name"], ["Please help me. I don't know where I am.", "name"]]
		},
		"name":
		{
			"say":
			[
				["BELL", "It's June. June Bell, the night nurse. I've sat with you every night for three weeks."],
				["PALOMA", "I don't remember you. I don't remember anything. The band on the bed says my name is Paloma.", "seen:band"],
				["PALOMA", "I don't remember you. I don't remember anything. Not even my own name.", "!seen:band"],
				["BELL", "...Oh, pet. It's Paloma. Your name's Paloma. All right, don't panic. We'll sort it out together, one thing at a time.", "!seen:band"],
				["BELL", "...Oh, pet. All right. Don't panic. We'll sort it out together, one thing at a time.", "seen:band"]
			],
			"do": "spoke_to_bell",
			"then": "stuck"
		},
		"stuck":
		{
			"say":
			[
				["PALOMA", "Can you come and get me? The door's locked.", "!stage:ward_door"],
				["PALOMA", "I got my door open. Where are you? Can you come to me?", "stage:ward_door"],
				["BELL", "I can't, love. I'm stuck in the night office, across the hall in Records."],
				["BELL", "When the bang came at two, I panicked. I shoved a filing cabinet across my door, then I fell over it. My ankle's broken. I can't stand, and I can't move the cabinet back."]
			],
			"then": "hub"
		},
		"hub":
		{
			"say": [],
			"ask":
			[
				["What bang? What happened?", "what"],
				["Where am I?", "where"],
				["Is anyone else here?", "alive"],
				["Why can't I remember anything?", "memory"],
				["How do I get out of this room?", "out", "!stage:ward_door"],
				["Where do I find you?", "come", "stage:ward_door"]
			]
		},
		"what":
		{
			"say":
			[
				["BELL", "Something in the north wing, where the doctors work. A bang like a door slamming, only huge. The power died, and every door in the ward locked itself."],
				["BELL", "I heard shouting from up there. Then nothing at all."]
			],
			"do": "learn:bang",
			"then": "hub"
		},
		"where":
		{
			"say":
			[
				["BELL", "The ECHO Institute, on the island. A ward for children. They teach them here with a machine that copies what one person has learned into somebody else."],
				["BELL", "You came three weeks ago to help with the lessons. You were proud of it."]
			],
			"do": "learn:place",
			"then": "hub"
		},
		"alive":
		{
			"say":
			[
				["BELL", "Dr Okafor and the Director were working late in the north wing. Tom Rook, the orderly, was on his rounds. Evan Price, the engineer, went to see to the fuses. Helen Lund was in the archive."],
				["BELL", "Not one of them has answered me since two."],
				["PALOMA", "And the children?"],
				["BELL", "Safe. They were all moved to the quiet room before the storm. Q-12, in the middle of the island: no windows, one steel shutter."],
				["BELL", "Mara too. She's the little one in bed six. Eleven, and never stops humming. She's taken a real shine to you, pet."],
				["BELL", "I walked her down to Q-12 myself at six o'clock, tape player and all. She won't sleep without it."]
			],
			"do": "named_people",
			"then": "hub"
		},
		"memory":
		{
			"say":
			[
				["BELL", "..."],
				["BELL", "I don't know, pet. You had a session last night. Maybe that's it. It'll come back."],
				["", "She doesn't sound sure."]
			],
			"then": "hub"
		},
		"out":
		{
			"say":
			[
				["BELL", "Every door has a manual release beside it, behind a red cover. The cover's screwed on. Then there's a handle behind it."],
				["BELL", "Then come to me. Records is across the hall, the doorway on the right. Look for the lamp in the glass booth."]
			],
			"do": "heard_bell"
		},
		"come":
		{
			"say":
			[
				["BELL", "Records, across the hall. The doorway on the right. Look for the lamp in the glass booth, that's me."],
				["BELL", "Mind how you go, pet. It's dark out there, and... just mind how you go."]
			],
			"do": "heard_bell"
		},
	},
	"hatch":
	{
		"open":
		{
			"say":
			[
				["", "Behind the frosted glass, a shadow leans toward the hatch. The pane slides up a hand's width. Lamp light, and the smell of antiseptic."],
				["BELL", "Paloma! You got out. Let me look at you..."],
				["", "A woman of sixty or so, in a navy cardigan over her uniform, grey hair coming loose from its pins. Her right foot is propped on a box, bound up in a pillowcase."],
				["BELL", "I've been buzzing your room since I heard you moving about. Didn't you hear me?", "!stage:spoke_to_bell"],
				["PALOMA", "I don't know you. I don't remember anything.", "!stage:spoke_to_bell"],
				["BELL", "...It's June, pet. June Bell, the night nurse. I've sat with you every night for three weeks.", "!stage:spoke_to_bell"],
				["BELL", "And you're Paloma. Oh, love.", "!stage:spoke_to_bell&!seen:band"],
				["BELL", "When the bang came at two I panicked. I shoved that cabinet across my door, and fell over it. My ankle's broken.", "!stage:spoke_to_bell"],
				["BELL", "Oh, pet. You've still got the tape on your temples."]
			],
			"do": "heard_bell",
			"ask": [["Let me get you out of there.", "door"], ["How bad is your ankle?", "door"]]
		},
		"door":
		{
			"say":
			[
				["BELL", "Don't bother with the door, I've tried. The cabinet's jammed right across it, and I can't put any weight on this foot to shift it."],
				["BELL", "The lock's dead anyway, like every lock in the ward. Nothing opens properly until the power's back."]
			],
			"then": "plan"
		},
		"plan":
		{
			"say":
			[
				["BELL", "Listen to me. The backup generator is in the coastal relay, behind the steel door at the north end of the hall. Get it running and I can call the mainland on the big radio."],
				["BELL", "That door's motor is dead like all the rest, so you'll have to force it somehow. And it's black as pitch in the relay."],
				["BELL", "Take my torch, for what it's worth. I left it on all night and the batteries are flat."],
				["", "A walkie-talkie and a heavy rubber torch slide through the slot under the glass."],
				["BELL", "The walkie's on channel two. Press R and talk to me, wherever you are. Ask me anything."]
			],
			"do": "give_radio",
			"then": "hub"
		},
		"hub":
		{
			"say": [],
			"ask":
			[
				["What happened here?", "what", "!stage:learned_bang"],
				["Where am I?", "where", "!stage:learned_place"],
				["Is anyone else here?", "alive", "!stage:named_people"],
				["I woke up holding a paper star signed M. Who is M?", "star", "!stage:asked_star"],
				["Who is the man under the sheet in the hall?", "tom", "seen:rook"],
				["Where are the children?", "children", "!stage:confessed"],
				["Why did you lie to me about Mara?", "lied", "stage:confessed"],
				["What did they do to me last night?", "session"],
				["I'll get the power back.", "bye"]
			]
		},
		# Bell knows the star at once, and that it means Mara was frightened. She shuts the
		# question down with the same story she will tell about Q-12: the first sign she lies.
		"star":
		{
			"say":
			[
				["", "I hold the paper star up to the glass. She looks at it a long moment."],
				["BELL", "...That's Mara's. She folds those for anyone she's taken a shine to."],
				["PALOMA", "It says don't let them take me. Take her where, June?"],
				["BELL", "Oh, she's eleven, pet. Everything's the end of the world at eleven. A storm, a new lesson, a bad dream."],
				["BELL", "She's safe in Q-12 with the others. I walked her down myself at six. Put it away now."],
				["", "She didn't ask what the star said. She already knew."]
			],
			"do": "star",
			"then": "hub"
		},
		"what":
		{
			"say":
			[
				["BELL", "Something in the north wing, where the doctors work. A bang like a door slamming, only huge. The power died, and every door in the ward locked itself."],
				["BELL", "I heard shouting from up there. Then nothing at all."]
			],
			"do": "learn:bang",
			"then": "hub"
		},
		"where":
		{
			"say":
			[
				["BELL", "The ECHO Institute, on the island. A ward for children. They teach them here with a machine that copies what one person has learned into somebody else."],
				["BELL", "You came three weeks ago to help with the lessons. You were proud of it."]
			],
			"do": "learn:place",
			"then": "hub"
		},
		"alive":
		{
			"say":
			[
				["BELL", "Dr Okafor and the Director were working late in the north wing. Tom Rook, the orderly, was on his rounds. Evan Price, the engineer, went to see to the fuses. Helen Lund was in the archive."],
				["BELL", "Not one of them has answered me since two."],
				["PALOMA", "And the children?"],
				["BELL", "Safe. They were all moved to the quiet room before the storm. Q-12, in the middle of the island: no windows, one steel shutter."],
				["BELL", "Mara too. She's the little one in bed six. Eleven, and never stops humming. She's taken a real shine to you, pet."],
				["BELL", "I walked her down to Q-12 myself at six o'clock, tape player and all. She won't sleep without it."]
			],
			"do": "named_people",
			"then": "hub"
		},
		"tom":
		{
			"say":
			[
				["BELL", "Tom Rook. The orderly. He carried the little ones to breakfast on his back, every morning."],
				["BELL", "When the bang came I ran out into the hall, and he was already lying there. I pulled the sheet over him. I couldn't leave him looking at the ceiling like that."],
				["BELL", "Then I ran back in here and dragged the cabinet across the door. That's when I fell."]
			],
			"do": "learn:tom",
			"then": "hub"
		},
		"children":
		{
			"say":
			[
				["BELL", "Safe. They were all moved to the quiet room before the storm. Q-12, right in the middle of the island. No windows. Nothing can get at them in there."],
				["BELL", "Mara too. I walked her down myself at six, tape player and all.", "stage:named_people"],
				["BELL", "Mara too, the little one in bed six. Eleven, and never stops humming. I walked her down myself at six, tape player and all.", "!stage:named_people"]
			],
			"do": "named_people",
			"then": "hub"
		},
		"session":
		{
			"say":
			[
				["BELL", "I'm a nurse, pet. They don't tell me what the sessions are. They tell me when to wake you and when not to."],
				["BELL", "Last night it was: don't wake her before two."]
			],
			"then": "hub"
		},
		"lied":
		{
			"say":
			[
				["BELL", "Because I was frightened, pet. Of Okafor, of the Director, of losing the only job on this island."],
				["BELL", "And because they always came back. Sleepy, a bit quiet, but they came back. I told myself it was only lessons."],
				["BELL", "Find her, Paloma. Then you can hate me all you like."]
			],
			"then": "hub"
		},
		"bye": {"say": [["BELL", "Be careful. And Paloma... come back and tell me what you find."]]},
		"again": {"say": [["BELL", "You're back. What is it, pet?"]], "then": "hub"},
	},
	"power":
	{
		"open":
		{
			"say":
			[
				["", "The walkie-talkie crackles in my pocket."],
				["BELL", "Paloma! The lights! Every lamp on my board just came on!"],
				["BELL", "Hold on, pet. I'm on the big radio now. Mainland, mainland, this is the ECHO ward on the island, do you hear me..."],
				["", "Minutes of static. Then her voice again, shaking."],
				["BELL", "They heard me. There's a boat coming at first light. Help is coming, love."],
				["BELL", "And the doors answer my desk again. I can open anything in the ward from here."]
			],
			"do": "power_call",
			"then": "speakers"
		},
		# With the power back, the ward speakers play a moment of Mara's tape on their own.
		# Nobody explains it yet; it is what makes Paloma ask where Mara is.
		"speakers":
		{
			"say":
			[
				["", "Overhead, the ward speakers click on by themselves. A hiss of tape, then a child humming: four notes, a little off, then right."],
				["BELL", "...That's Mara. That's Mara's tune. Where's that coming from?"],
				["", "The humming stops in the middle of a note. The speakers hiss, then go dead."]
			],
			"do": "speakers",
			"ask": [["June, where is Mara?", "mara"]]
		},
		"mara":
		{
			"say":
			[
				["BELL", "Mara? She's safe in Q-12 with the others, pet. I told you."],
				["PALOMA", "Then why is her tune on the speakers? Tell me exactly what happened to her last night. All of it.", "!seen:surf"],
				["PALOMA", "Her tape player is still on her bed, June. Tell me exactly what happened to her last night. All of it.", "seen:surf"],
				["BELL", "...If it'll put your mind at rest."]
			],
			"testify": true
		},
	},
	"testimony":
	{
		"q12":
		{
			"say":
			[
				["PALOMA", "The Q-12 shutter came down at 17:40, June. Price checked the seal at six, at handover, and it was intact."],
				["PALOMA", "The roll marks every lift, and there's no other mark all night. Nobody walked into Q-12 at six o'clock. Not you, and not Mara."],
				["", "A long silence on the channel."],
				["BELL", "...Evan and his bloody roll."],
				["BELL", "All right. She didn't go to Q-12. She never went."]
			],
			"do": "testimony_next",
			"testify": true
		},
		"q12_tape":
		{
			"say":
			[
				["PALOMA", "You said she took her tape player down to Q-12. She won't sleep without it, you said."],
				["PALOMA", "It's on her bed, June. In Residence. And it was recording her, humming, at a quarter past six."],
				["", "A long silence on the channel."],
				["BELL", "...She always forgot it. Always."],
				["BELL", "All right. She didn't go to Q-12. She never went."]
			],
			"do": "testimony_next",
			"testify": true
		},
		"tape":
		{
			"say":
			[
				["PALOMA", "Mara's tape player was recording at a quarter past six. She was wide awake. She was humming, and she asked someone to leave the tape on while she slept."],
				["BELL", "Stop it. Please."],
				["", "When she speaks again, her voice is very small."],
				["BELL", "Dr Okafor came for her at half past six. He said the Director wanted her for a listening lesson in the north wing. The listening room, past the walking gallery."],
				["BELL", "He had me sign the slip blank. I wrote Q-12 on it after he'd gone. Like the other times. They always brought them back by morning, Paloma. Always."],
				["BELL", "She didn't come back."],
				["BELL", "I'm opening the north wing for you now. Go and find her. Please."]
			],
			"do": "confess"
		},
	},
	"radio":
	{
		"open":
		{
			"say": [["", "Static, then the click of her handset."], ["BELL", "I'm here, pet. What do you need?"]],
			"then": "hub"
		},
		# Each question about a person appears once Paloma has a reason to ask it, and goes
		# away once Bell has answered: what she said is kept on that person's notebook page.
		"hub":
		{
			"say": [],
			"ask":
			[
				["June, tell me again what happened to Mara.", "mara", "stage:power_call&!stage:confessed"],
				["Tell me about Mara.", "who_mara", "!stage:learned_mara&!stage:confessed"],
				["Who is M, June? The star I woke up holding.", "star", "!stage:asked_star&!stage:confessed"],
				["Who is Inez?", "who_inez", "seen:inez_bed&!stage:learned_inez"],
				["Who was the man under the sheet in the hall?", "who_tom", "seen:rook&!stage:learned_tom"],
				["Who was the man in the relay?", "who_price", "seen:price&!stage:learned_price"],
				["Who is Dr Okafor?", "who_okafor", "seen:drawings&!stage:learned_okafor"],
				["Who is the Director?", "who_director", "seen:chart&!stage:learned_director"],
				["Who was the woman in the archive?", "who_lund", "seen:lund&!stage:learned_lund"],
				["What should I do next?", "advice"],
				["Over and out.", "bye"]
			]
		},
		"mara":
		{
			"say": [["BELL", "Mara again? ...Go on, then. Ask me whatever you want."]],
			"testify": true
		},
		"star":
		{
			"say":
			[
				["PALOMA", "I woke up holding a paper star, June. Signed M. It says don't let them take me."],
				["", "The channel goes quiet for a moment too long."],
				["BELL", "...That's Mara's. She folds those for anyone she's taken a shine to."],
				["BELL", "Oh, she's eleven, pet. Everything's the end of the world at eleven. She's safe in Q-12 with the others. I walked her down myself at six."],
				["", "She didn't ask what else the star said. She already knew."]
			],
			"do": "star",
			"then": "hub"
		},
		"who_mara":
		{
			"say":
			[
				["BELL", "Mara Vance. Eleven years old, bed six, by the window. She came over from the mainland last spring."],
				["BELL", "Play her a tune once and she'll hum it back to you perfect. That's why the Institute wanted her. She tapes the sea every night and hums along to the pipes knocking."],
				["BELL", "She took to you the minute you arrived, pet. Followed you about like a duckling. She's safe in Q-12 with the others, don't you fret."]
			],
			"do": "learn:mara",
			"then": "hub"
		},
		"who_inez":
		{
			"say":
			[
				["BELL", "Inez Ruiz. Ten. Bed nine. Serious as a judge, that one."],
				["BELL", "She can tell two ferns apart at a glance when you or I would swear they were the same. She presses every one she finds and photographs it in the glasshouse."],
				["BELL", "She went down to Q-12 with the others before the storm."]
			],
			"do": "learn:inez",
			"then": "hub"
		},
		"who_tom":
		{
			"say":
			[
				["BELL", "Tom Rook. The orderly. He carried the little ones to breakfast on his back, every morning."],
				["BELL", "When the bang came I ran out into the hall, and he was already lying there. I pulled the sheet over him. I couldn't leave him looking at the ceiling like that."],
				["BELL", "Then I ran back in here and dragged the cabinet across the door. That's when I fell."]
			],
			"do": "learn:tom",
			"then": "hub"
		},
		"who_price":
		{
			"say":
			[
				["BELL", "In the relay? That'll be Evan. Evan Price, our engineer. Forty years on boats before he came here."],
				["BELL", "He went down for a spare fuse when the lights went. Said he'd be ten minutes."],
				["", "The channel stays open. I can hear her breathing."],
				["BELL", "...Oh, Evan."]
			],
			"do": "learn:price",
			"then": "hub"
		},
		"who_okafor":
		{
			"say":
			[
				["BELL", "Dr Okafor runs the listening studies, up in the north wing. Always in those big headphones."],
				["BELL", "The children don't much like him. Mara drew him with a storm cloud over his head. She showed me, and I told her not to let him see it."]
			],
			"do": "learn:okafor",
			"then": "hub"
		},
		"who_director":
		{
			"say":
			[
				["BELL", "Nobody here uses his name, pet. He's just the Director. He built the machine they teach the children with."],
				["BELL", "He hardly ever comes down to the ward. Last night he wrote you in for two o'clock. Then the bang came."]
			],
			"do": "learn:director",
			"then": "hub"
		},
		"who_lund":
		{
			"say":
			[
				["BELL", "Helen. Helen Lund, the archivist. She keeps every child's tapes in her drawers, filed by bed number."],
				["BELL", "She used to bring me magazines back from the mainland. ...Oh, Helen."]
			],
			"do": "learn:lund",
			"then": "hub"
		},
		"advice": {"say": [["BELL", "{advice}"]], "then": "hub"},
		"bye": {"say": [["BELL", "Mind how you go."]]},
	},
}


## What passes over the walkie-talkie when Paloma finds something while she carries it:
## she tells Bell, and Bell answers. It plays in a corner of the screen without stopping
## her, once for each find.
const CHATTER := {
	"mara_bed":
	[
		["PALOMA", "June, I'm at Mara's bed. It's been slept in. The blanket's thrown back."],
		["BELL", "...She'll have got up before I came for her. She was always up and down, that one."]
	],
	"drawings":
	[
		["PALOMA", "Mara drew me, June. I'm holding her hand."],
		["BELL", "She drew you the day you came, and pinned it up herself. Tom wasn't allowed to touch it."]
	],
	"surf":
	[
		["PALOMA", "I've found Mara's tape player. She's humming on the tape."],
		["BELL", "She tapes the sea every night. Says she can hear tunes in it."]
	],
	"photo":
	[
		["PALOMA", "There's a photograph of the children at breakfast. Six of them, and seven cups."],
		["BELL", "Sunday breakfast. You took that one, pet. That's your writing on the back."]
	],
	"transfer":
	[
		["PALOMA", "June, there's a transfer slip here for Mara. Your name's on it."],
		["BELL", "I sign a hundred of those a week, pet. Don't fret over a bit of carbon paper."]
	],
	"shutter":
	[
		["PALOMA", "There's a drum in Records that marks every time the Q-12 shutter moves."],
		["BELL", "Evan's contraption. It sticks half the time. Don't go reading tea leaves in it."]
	],
	"okafor":
	[
		["PALOMA", "June, Okafor's dead. The gallery shutter came down on him."],
		["BELL", "...God forgive me, I can't be sorry. Is Mara with him? ...No. Keep going, pet."]
	],
}


## What Paloma notices does not fit Bell's story about Mara, once she holds both halves of it:
## what Bell told her, and a record or a place that says otherwise. Each is
## [condition, what she thinks the moment she notices, the line kept in her notebook, the
## record it rests on].
const DOUBTS := {
	"tape_player":
	[
		"stage:named_people&seen:surf",
		"June said Mara took her tape player down to Q-12 at six, that she won't sleep without it. It's here, on her bed. And it was taping her, humming, at a quarter past six.",
		"Her tape player is still on her bed, and it recorded her here at 18:15. June says she took it to Q-12 at six.",
		"surf"
	],
	"sealed":
	[
		"stage:named_people&seen:shutter",
		"Q-12 was sealed at 17:40, and the roll says it never opened again all night. June says she walked Mara in at six. The door was already shut.",
		"Q-12 was sealed at 17:40 and never opened again. June says she walked Mara in at six.",
		"shutter"
	],
	"bed":
	[
		"stage:named_people&seen:mara_bed",
		"June says Mara spent the night in Q-12. Then who slept in this bed?",
		"Mara's bed was slept in. June says Mara spent the night in Q-12.",
		"mara_bed"
	],
	"slip":
	[
		"seen:transfer",
		"Only June's signature went through to the carbon. The time and the room were written on afterwards. She signed it blank.",
		"Only June's signature came through on Mara's slip. The time and the room were written in later.",
		"transfer"
	],
}


## June Bell's account of where Mara went, in two rounds. Paloma can press her on each
## statement, or hold a record from her notebook up against it. "breaks" lists the records
## that prove a statement false, and "broken" the beat in which Bell answers each of them.
const TESTIMONY := [
	{
		"title": "Where is Mara?",
		"broken": {"shutter": "q12", "surf": "q12_tape"},
		"near": "This record matters, but not against these words. Which statement says when Mara went into Q-12?",
		"statements":
		[
			{
				"say": "Every child on the ward went into Q-12 before the storm. It's the safest room on the island: one shutter, no windows.",
				"press": "Evan checks the seal himself. Nothing gets in or out of Q-12 once that shutter's down."
			},
			{
				"say": "Mara was the last. I walked her down myself at six o'clock, tape player and all, and signed her slip at the door.",
				"press": "Six on the dot. She had her blanket under her arm, and that tape player of hers. She won't sleep without it.",
				"breaks": ["shutter", "surf"]
			},
			{
				"say": "Then I came back up to my desk. That's the last I saw of her.",
				"press": "I had the night reports to write. I didn't leave the office again."
			},
		],
	},
	{
		"title": "Where is Mara, really?",
		"broken": {"surf": "tape"},
		"near": "This record matters, but not against these words. Which statement says what Mara was doing in the evening?",
		"statements":
		[
			{
				"say": "She'd a temperature, so I kept her back in her own bed in Residence. Bed six, by the window.",
				"press": "I wrote Q-12 on the slip so the day staff wouldn't fuss. That's all it was."
			},
			{
				"say": "She was fast asleep by six. Not a peep out of her all evening.",
				"press": "Out like a light, poor lamb. I looked in on her myself.",
				"breaks": ["surf"]
			},
			{
				"say": "When the bang came at two, I was here at my desk. I couldn't get to her.",
				"press": "Every door locked at once. I couldn't get to anybody."
			},
		],
	},
]

## What Bell answers when Paloma holds up a record that doesn't break her statement, and
## what Paloma thinks then. Records not listed get the last pair.
const REPLIES := {
	"transfer":
	[
		"That's my signature on it, pet. Six o'clock, Q-12, just like I said.",
		"The slip only says what somebody wrote on it. I need something that recorded Q-12 by itself."
	],
	"price_note":
	[
		"Evan was a good man. What's he got to do with Mara?",
		"Price looked after the machines in this place. The generator, the fuses... and the shutters."
	],
	"price":
	[
		"Oh, Evan. Don't. What's he got to do with Mara?",
		"Price looked after the machines in this place. The generator, the fuses... and the shutters."
	],
	"rook": ["Don't, pet. Not Tom. Not now.", "Tom has nothing to do with what she just said."],
	"photo": ["Sunday breakfast. You took that picture yourself, love.", "I don't remember holding a camera. And it doesn't touch what she said."],
	"band": ["That's your name, pet. I know who you are.", "That's about me, not about Mara."],
	"chart": ["That's your chart, love, not Mara's.", "That's about me, not about Mara."],
	"": [
		"What's that got to do with what I just said?",
		"That doesn't touch these words. I need a record about the same place, or the same time."
	],
}


## What Bell says over the radio when asked what to do next, by the current lead. She
## points Paloma at the problem, the way someone who knows the ward would, and leaves the
## working out to her; the hints (H) are there for the exact steps. While she is still
## lying about Mara she will not help Paloma check her story. Leads without an entry fall
## back to the objective and its first hint.
const ADVICE := {
	"extinguisher":
	"That door won't shift without a lever, and the only crowbar I know of is behind glass in the fire point beside it. You'll want something heavy to break it.",
	"case": "Break that glass, then. Turn your face away when you do.",
	"crowbar": "Mind the broken glass when you take the bar out.",
	"lever": "There's always a gap at the edge of those doors. Get the flat end in and lean.",
	"batteries": "My torch takes two of the big round cells, pet. I've none in the office. Think where you've seen anything that runs on them.",
	"combine": "Well, put them in. The cap on the end unscrews.",
	"fuse": "Evan went for a spare fuse when it all went dark, and he never came back up. Find Evan and you'll find the fuse.",
	"board": "Evan labels everything. Look for the board that says MAIN FUSE.",
	"dryer": "Did Evan leave a note? He leaves notes everywhere. Read it before you start anything.",
	"generator": "Then it's only the engine left. Pull the cord like you mean it.",
	"radio_call": "Give me a minute, pet. I'm trying the mainland.",
	"shutter": "Get some rest, pet. Mara's safe. The boat will be here at first light.",
	"testimony": "Mara's safe, I've told you. Leave those old papers alone.",
	"testimony_tape": "I've told you all I know, pet. Please.",
	"okafor": "The archive door takes a staff card, and Okafor never went anywhere without his. And mind that lamp in the gallery.",
	"card": "His card will open the archive door. Hold it to the reader.",
	"lund": "Helen wears the drawer keys on her belt. Always has.",
	"drawers": "The drawers go by bed number, pet. Yours is 04.",
	"recorder": "Whatever's on that reel... I want to know too.",
	"glass_door": "Wherever that shutter goes, go carefully. I'm here.",
	"rinse": "That's Inez's glasshouse. She always says people look at things without seeing them.",
	"specimen": "That's Inez's glasshouse. She always says people look at things without seeing them.",
	"envelope": "Inez leaves notes for whoever handles her ferns next. She's very particular.",
	"balance": "Inez weighs everything. Says the scale never lies to her.",
	"lightframe": "She matches every fern to its print. Look properly, the way she would.",
	"done": "Come back to me, pet. The boat's nearly here.",
}


## Each object: its name, what Paloma notices about it, and what she thinks as she takes it.
## What Paloma leaves alone until she has a reason to touch it, with the condition that gives
## her one and what she thinks while she has none. It keeps the ward in the story's order:
## she finds Bell before she forces doors or breaks glass, reads Price's note before she
## throws his switches, and knows what she is looking for before she opens sealed sleeves.
const NOT_YET := {
	"relay_door":
	[
		"stage:met_bell",
		"A steel door with a dead motor. Whatever is behind it can wait. I need to find someone awake in this place first."
	],
	"fire_case":
	[
		"stage:met_bell",
		"A crowbar behind glass. I'm not smashing anything until I know what's going on here."
	],
	"extinguisher": ["stage:met_bell", "An empty fire extinguisher, heavy as a stone. I've no use for it."],
	"dryer_switch":
	[
		"seen:price_note|stage:shorted",
		"A heavy lever marked DRYING CABINET. I don't know what it feeds, and I won't throw switches blind in a plant room."
	],
	"balance": ["seen:envelope", "Six sealed sleeves on a balance. I don't know what I'm looking for in them yet."],
}

const ITEMS := {
	"plan":
	[
		"Evacuation plan",
		"The ward's fire evacuation plan, out of its frame by my door. Every room, north at the top. Press M to read it.",
		"A plan of the whole ward. Now I know where the rooms are."
	],
	"spoon":
	[
		"Spoon",
		"A steel spoon from the supper tray I never touched. The handle is thin and flat.",
		"A spoon. Thin and flat. It could turn a screw."
	],
	"radio":
	[
		"Walkie-talkie",
		"June Bell's spare handset, set to channel two. Press R to talk to her.",
		"Bell's walkie-talkie. Channel two."
	],
	"dead_torch":
	[
		"Dead torch",
		"Bell's heavy rubber torch. She left it on all night, and its two big round batteries are flat.",
		"Bell's torch. The batteries are flat."
	],
	"extinguisher":
	[
		"Fire extinguisher",
		"A steel fire extinguisher from the wall in Records. Empty, but heavy as a stone.",
		"A fire extinguisher. Empty, but heavy enough to break glass."
	],
	"crowbar":
	[
		"Crowbar",
		"A steel crowbar from the fire point in the hall. One end is flat enough to force into a gap.",
		"A crowbar. Strong enough to force a door."
	],
	"batteries":
	[
		"Batteries",
		"Two fat batteries from Mara's tape player.",
		"Two batteries from Mara's tape player. They should fit Bell's torch."
	],
	"torch":
	[
		"Torch",
		"Bell's torch, running on the batteries from Mara's tape player. Press F to switch it on or off.",
		"The torch works."
	],
	"card":
	[
		"Okafor's card",
		"Dr Okafor's staff card, on a lanyard. ACCESS: ARCHIVE / LISTENING ROOM.",
		"I unclip the card from his lanyard. ARCHIVE / LISTENING ROOM."
	],
	"keys":
	[
		"Lund's keys",
		"A ring of small brass keys from the archivist's belt. Each is stamped with a drawer number, 01 to 12.",
		"I unhook the ring of keys from her belt. Small brass keys, stamped 01 to 12."
	],
	"tape_reel":
	[
		"Reel 06 → 04",
		"A small tape reel in a card box from drawer 04. On the lid, in grease pencil: MARA V. 06 → PALOMA 04. LISTENING. 21:30.",
		"The reel from drawer 04: MARA V. 06 → PALOMA 04."
	],
	"fuse":
	[
		"Fuse",
		"A white ceramic fuse marked 3 A. Evan Price was holding it when he died.",
		"I take the fuse out of his hand. He was bringing it back to the board."
	],
}

## What the reel from drawer 04 holds, part by part: the sound it plays, the part named on
## the edit sheet, and what Paloma hears.
const PLAYBACK := [
	["duct", "REFERENCE", "The sea, close by, knocking in a pipe. Four uneven knocks, then the same four again."],
	["room_tone", "ACQUISITION", "A girl hums the four knocks back, a little off, then right. It's Mara."],
	["recall", "RECALL", "No sea now. A small, dry room. A young woman hums the same four knocks, perfectly, the first time."],
]
const PLAYBACK_END := "That's my voice. I know that tune the way you know a stair in the dark. But it was never mine. It was Mara's."

## Two carried objects that go together: what they make, and what Paloma says as she does it.
## Keys list the two ids in alphabetical order, joined by "+".
const COMBOS := {
	"batteries+dead_torch":
	[
		"torch",
		"I unscrew the cap and drop Mara's batteries into the torch. It flickers, then holds.  [F] switches it on and off."
	],
}

## Each fitting that takes an object: the object that works on it, what Paloma thinks
## when she carries nothing that fits, and what she thinks when she tries the wrong one.
const FITTINGS := {
	"release_panel":
	{
		"item": "spoon",
		"name": "release panel",
		"need": "Four slotted screws hold the cover on. I need something thin and flat to turn them.",
		"wrong": "That won't turn a slotted screw. I need something thin and flat."
	},
	"fire_case":
	{
		"item": "extinguisher",
		"name": "fire point",
		"need": "A crowbar hangs behind the glass, but the little hammer that should hang on the chain is gone. I need something heavy to break the glass.",
		"wrong": "That isn't heavy enough to break the glass."
	},
	"relay_door":
	{
		"item": "crowbar",
		"name": "relay door",
		"need": "The door's motor is dead, but there's a finger's gap at its edge. A strong lever could force it along its track.",
		"wrong": "That won't shift a steel door. I need a strong lever."
	},
	"archive_door":
	{
		"item": "card",
		"name": "archive door",
		"need": "A card reader beside the door, its lamp red. It wants a staff card with archive access.",
		"wrong": "The reader wants a staff card."
	},
	"drawers":
	{
		"item": "keys",
		"name": "accession drawers",
		"need": "Twelve steel drawers, one for each bed, each with its own lock. Drawer 04 is mine.",
		"wrong": "That won't turn a drawer lock."
	},
	"recorder":
	{
		"item": "tape_reel",
		"name": "accession recorder",
		"need": "A reel recorder with both spindles empty. It needs a reel.",
		"wrong": "That isn't a tape reel."
	},
	"fuse_board":
	{
		"item": "fuse",
		"name": "main fuse board",
		"need": "The MAIN FUSE holder is empty. Nothing on the line can work without a fuse in it.",
		"wrong": "That doesn't fit the fuse holder."
	},
}
