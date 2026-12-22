# Milestone log

- Established the private repository, pinned Godot 4.5.1 and wrote the canonical story bible before adapting the opening.
- Validated evidence deduplication, pair selection, electrical capacity and file round trips before integrating the 3D world.
- Built and launched seven connected rooms and a movable procedural Paloma. Checked both the engine parser and actual scene instantiation.
- Integrated the title, inspection camera, notebook, acoustic survey, distribution rack, observer feed, arrest shutter, archive recorder and chapter ending.
- Walked the critical path using movement inputs and live collisions. The test also rejects false hypotheses and overloads, survives resume and restores a completed checkpoint.
- Inspected rendered frames. Corrected the surveillance camera being obscured by its housing and widened the physical monitor's interaction tolerance.

## Release verification — v0.1.0

Godot 4.5.1 imported the project and exported both x86-64 release presets. The source case-file test and full gameplay route passed. The same route passed from independently extracted Linux and Windows ZIPs, outside the source tree. Linux ran natively on Intel Iris Xe. The Windows executable ran under 64-bit Wine 11.0. The checks included all five puzzles, the three cameras, optional evidence and recording, two hint levels, invalid answers, shutter detection, checkpoint recovery and the ending.

Rendered the title, awakening, observation room, surveillance feed and acoustic comparator in the packaged Linux game with both Forward+ and OpenGL Compatibility. Four release screenshots are in docs/screenshots. Both archives passed ZIP integrity checks and include the executable, its matching PCK, a Compatibility launcher, instructions and notices.

## Salt Glass release verification — v0.2.0

The archive now opens onto the conservatory. Its three linked experiments test spatial routing, inference from equal-pan comparisons and botanical print registration. The balance can be investigated in any number of readings. Inez’s optional two-weighing challenge works for all six sleeve placements. The main menu now looks across a physical workbench and the notebook opens to two paper pages. The conservatory uses a coastal sky panorama, scanned plants and fixtures, cloth shades and a rigged Paloma.

The source, extracted Linux game and extracted Windows game all passed a continuous input-driven walkthrough from the title to the second accession. The Windows check ran under Wine 11. A regression test saves midway through each of the first two benches and restores both. It also rejects dry linen, an unproven sleeve, a disproven sleeve and wrong or reversed impressions. A separate case-file test verifies the two-weighing strategy for every possible glass sleeve. Both release ZIPs passed integrity checks. Captured the released Linux executable with Forward+ and OpenGL Compatibility. Inspected the fitted character at rest, in stride and crouched. The face uses the source mesh and maps without a facial animation rig.

## Observation tunic and walking hands

Paloma wears a washable cotton observation tunic over the ward trousers. The yoke opens at the shoulder for access to recording leads, and the back closes beside the spine so the fastenings sit clear of her back when she lies down. The hem and sleeves follow her existing skeleton. The cloth has its own surface and texture maps, so footwear and trousers can be dressed independently.

The walk, sneak and run clips have a softer elbow swing, a slight delay through each wrist and separate finger curls. The index finger rests more open than the little finger. The exposed left wrist uses the avatar’s bare forearm geometry. [Walk and hand detail](docs/screenshots/paloma-hands.webp) · [Front and back of the tunic](docs/screenshots/observation-tunic.jpg)

Checked the same outfit on the standing, walking, sneaking, running and deep crouch poses in Godot. The hem is skinned to the pelvis and thighs and can crease sharply in the deepest crouch. The chapter walkthrough passed from both exported ZIPs on Linux and under Wine. The tunic also rendered alongside the separate lace-up shoe changes in an integration checkout.

## Night call register — v0.3.0

- Replaced the earlier figure and procedural gait with a textured Rocketbox character, adapted shoes and a native walk, run, idle, crouch and slow stride. Inspected the side profile and recorded a walking sequence from the game.
- The current objective and the H shortcut are visible during exploration. Each new lead has three hint levels. The strongest hints use the actual elbow positions, pan results, circuit switches and contact-frame settings. The optional direction marker follows the ward’s doorways.
- Eight evidence items have printed facsimiles and expandable transcripts. The shutter roll offers a ninth, optional puzzle. Reconstructing the two telephone connections files a separate night-watch entry.
- The main menu uses a single transport key to start. Scanned furniture and equipment, turned greenhouse pots, displaced ocean swells, breaking foam and intertidal rock shelves are in the playable ward.
- The case-file checks and the complete input walkthrough passed. The same walkthrough passed from freshly extracted native Linux and Windows-under-Wine ZIPs, including an invalid plug pair, the correct call, progressive hints, a world marker, file persistence and both chapter codas. Both ZIPs passed integrity checks. Runtime frames and the walking animation are under docs/screenshots. Forward+ and OpenGL Compatibility both rendered the coast on Intel Iris Xe. A secondary-viewport OpenGL capture logged two texture allocations at shutdown. The normal Quit button exited cleanly.

## Walking pace and camera clearance

The Controls tab saves normal walking pace from 70% to 140%. At 100%, Paloma crosses 2.35 metres per second. Shift runs at 3.75 m/s and crouch moves at 0.90 m/s. Turns follow her actual ground movement, including when she slides along a wall. On leaving inspection, the shoulder offset eases out and her model reappears once the lens clears her head.

## Ward surfaces, casualties and title

The screen no longer carries film grain or lens fringing. The ward has no signposts: words appear only where a real building puts them, on fittings, equipment and hazard plates, and they take the room's light rather than glowing. Paloma finds her way with the fire evacuation plan framed beside her door, which she can take and read with M. Paloma wears worn black lace-ups over charcoal socks.

Every fabricated wall, beam, sill and cabinet has chamfered edges. One world-space shader ages the scanned surfaces with rising damp, water streaks, soot and standing water, and blends in a second sampling scale so the tiles do not visibly repeat. Indoor floors no longer reflect the sky's sun, and the ceiling lights no longer leave hard glints on glass and wet floors.

The fallen staff have slack jaws, half-closed eyes, grey skin and soiled clothes. Blood has soaked through their clothes and through the sheet over the covered body, which now has a soiled linen texture. Flies circle each body and can be heard close by. A lamp sways on its cable above the covered body, and the title frames that body from a low position beside it. The children are still never shown.

The case-file checks and the complete input walkthrough passed from the source tree after each change. Inspected rendered frames of every wing, the title, Paloma's shoes and close views of each body. The release ZIPs were not rebuilt.

## Paloma's drape and gait

The observation tunic now hangs from Paloma's bust, shoulder blades and hips and spans the hollow of her waist, instead of flaring out from a tight shirt. The cloth is subdivided once, with soft vertical folds that open toward the hem, and its texture no longer copies the source shirt's creases. Twelve short spring chains carry the hem. Godot simulates them in her own frame, so the hem sways with her hips and capsules on her thighs push it aside instead of the hem riding on her legs.

At her default pace she walks with Rocketbox's brisk walking capture instead of a casual walk played almost twice as fast. The casual walk, brisk walk and run share one cycle that starts as her left foot lands, so they blend in step as her speed changes. At 2.35 m/s she takes about 164 steps a minute and her planted feet slip by about 0.1 m/s at most. Footstep sounds play as each heel lands. She takes about a step to reach her pace or to stop, turns through a short arc and leans slightly into it.

Inspected frames of the walk, run, crouch and crouched walk from the side, front and behind, and probed foot contact, foot slip and step timing at each pace. The case-file checks and the complete input walkthrough passed after each change. The release ZIPs were not rebuilt.

## People, story and physical puzzles

Playtest feedback said the ward had no people, no story at the start and puzzles that were riddles or locked doors between rooms. Paloma carried nothing, and the hints were vague. The chapter was rebuilt around that feedback, after reading how Return of the Obra Dinn, The Case of the Golden Idol, Ace Attorney, Firewatch and Professor Layton handle the same problems. [Research notes](docs/RESEARCH.md)

- Paloma wakes in the dark with no name. Her first thoughts appear one at a time, and the notebook keeps her questions with what she has learned so far.
- June Bell, the night nurse, talks to Paloma through the observation intercom, the hatch of her frosted booth and a walkie-talkie. Her lamp throws her shadow onto the glass.
- Paloma carries objects and uses them on fittings. The power comes back through a chain of found tools: spoon, extinguisher, crowbar, tape-player batteries, Price's fuse, the dryer switch and the generator cord. CC0 field recordings cover the tools, radio, engine, weather and the building.
- Bell's account of Mara is a testimony. The Q–12 shutter roll and Mara's tape break it, and her confession opens the north wing. The earlier call switchboard, survey comparison and circuit routing are gone.
- Dr Okafor's card opens the archive in place of the overhead walking test. The gallery's exposure lamp stays as a hazard, explained by a notice and a poster. Lund's keys open drawer 04, whose reel replaces the tape-splicing riddle.
- Every lead's objective names the next physical step, and its last hint names the exact keys.

The case-file checks and the complete input walkthrough passed after each change. The walkthrough covers wrong objects, the dark relay, the short circuit, a wrong testimony record, the red lamp and resumed playback. Inspected rendered frames of the booth, fire point, relay in the dark and lit, generator corner, gallery, drawers and each new screen. The release ZIPs were not rebuilt.

## Who everyone is, less hand-holding and a readable interface

The next playtest said the story was still vague: who June Bell was, why she never came out of her office, and who Mara and Inez were. Every step was handed over, so the chapter played like a walkthrough. It was dull, and the interface was hard to read.

- **Bell.** Her first call says who she is and why she is stuck. When the bang came at two, she ran out, found Tom Rook dead in the hall and covered him. Then she barricaded her office with a filing cabinet, fell over it and broke her ankle. The night office door stands open a crack against that cabinet. Asked who else is here, she names the staff and Mara.
- **Mara and Inez.** Residence has four numbered beds. Mara's, by the window, is the only one slept in. Over it hang her crayon drawings of Nurse June, Tom, Paloma holding her hand, herself and "Dr O". Inez left a drawing of herself holding a fern on her bed, next to a pressed frond. Bed cards give each girl's name, age and habits.
- **People.** The notebook has a People page for everyone Paloma meets or hears of: a picture, who they are, whether they are alive, dead, missing or unaccounted for, and each fact as she learns it. Mara's drawings serve as portraits. Adults she never drew are shown by their staff badges.
- **The walkie-talkie.** Paloma can ask Bell about anyone she has found. When she finds something that matters, she tells Bell, and Bell answers in a box at the side of the screen while Paloma keeps walking. Some answers are warm and some are evasive.
- **No dictation.** Bell no longer tells Paloma where the crowbar or the batteries are. Asked what to do next, she points at the problem and leaves the solving to the player. While she is lying about Mara, she will not help Paloma check her story.
- **Goals.** The top-left card names what Paloma is trying to do, not the next button to press. It ticks off what she has noticed the goal needs, so it never gives away a solution. The exact steps are in the hints.
- **The opening and the power.** The game opens on a card naming the island school, the hour and the power cut. Any key hurries the waking along. When the generator starts, the ward speakers play a moment of Mara humming, then cut out, which is what makes Paloma ask where Mara is.
- **Interface.** Screens are worn steel plates, and records, statements and carried objects are paper cards. Whatever is pointed at warms to amber. Conversations play as voiced subtitles over the room, typed out line by line; Space or a click hurries a line along. The exploring keys sit small at the top right, and Paloma's thoughts at the foot of the screen. Settings use switches. The game starts full screen, and F11 toggles a window.

The case-file checks and the complete input walkthrough passed before every commit. Inspected rendered frames of Residence, the drawings, the night office door and cabinet, the People pages, the radio and chatter boxes, the goal card, the opening card and the settings. The release ZIPs were not rebuilt.

## The island crossing · v0.4.0

Four playable chapters follow the second accession. The route includes the pier counterweights, the three-clock incident, the fault recorder, the chair rescue and optional reserve transfer. The player can backtrack to the glasshouse or the office for missing evidence. A completed choice persists across Continue. The recovered daughter, the stranger and the mother’s chair each lead to their canonical ending.

The source case-file and ward walkthroughs passed. The island walkthrough restored a legacy glasshouse coda, returned on foot to the ward, reopened settings, restored partial puzzle positions, rejected incorrect answers and walked all three endings. It also passed from freshly extracted Linux and Windows ZIPs (Windows under Wine) and in a scratch checkout combined with the concurrent ward polish. Forward+ and OpenGL frames were inspected. The Linux title’s Quit button exited cleanly. A forced three-frame engine exit reported resources still in use during shutdown.

## Someone to find, a lie to catch

- **A reason from the first minute.** Paloma wakes to a child humming somewhere and a paper star in her fist: DON'T LET THEM TAKE ME. — M. Her goal card asks who M is until the crayon matches Mara's drawings, or Bell names her, and Paloma says so aloud.
- **Bell's lie, made checkable.** Bell's story is concrete from the start: Mara went down to Q–12 at six, "tape player and all". She dodges the star the same way. Paloma notices each contradiction aloud once she holds both halves (the tape player still on Mara's bed, the shutter sealed at 17:40, the slept-in bed, the blank-signed slip), and the notebook keeps them under "Where is Mara?". The tape player now breaks Bell's first account as well as the shutter roll.
- **Testimony screen.** All of Bell's statements are laid out with "one of these is a lie"; the one being looked at is marked, and her answers come up below the statements instead of between them. The record picker shows what each record says and puts the ones Paloma already doubted first.
- **Aiming.** A centre reticle opens over something usable and never names it, in the ward and on the island.
- **Order-proof dialogue.** Intercom and hatch lines depend on what Paloma has already done: answering after opening the door, or reaching Bell without answering, no longer produces lines that assume the other order. A buzzer by the door gives the call its reason.
- **Darkness and backtracking.** The unpowered relay is pitch black without the torch. Mara's tape player keeps its batteries until Paloma carries a torch, so a player who found it early walks back for them. The duplicate hall extinguisher is gone.
- **Sound.** Paloma is no longer voiced; only Bell is. Mara's tune is now a hummed child's voice that glides between notes, rather than four bare tones. All 170 of Bell's lines are now recorded with the Chatterbox model, which reads with more feeling than Kokoro did; the voice is still synthetic.

The case-file, ward and island walkthroughs passed before every commit. Inspected rendered frames of the waking, the dark relay with and without the torch, and the testimony screens.

## A real place, in order

- **No signposts.** Floating labels and named door plates are gone from the ward and the island. Paloma finds her way with the fire evacuation plan framed beside her door, which she takes and reads with M; a pencil ring marks where she stands. Mara's chalk marks are drawn on the pier shelter wall.
- **The story keeps its order.** Paloma leaves the relay door, the fire point and the extinguisher alone until she has met Bell, the dryer switch until she has read Price's note, and the sealed sleeves until she has read Inez's note. On the island, the gate weights, the filing drum and the chair lift wait for what she needs to know. Each time she says why.
- **A forgiving reticle.** The ring opens when the line of sight lands anywhere near something usable, not only on one exact point, and her reach is a little longer. The jump of the cursor as the mouse is captured no longer spins the camera at the start of a chapter.
- **Quieter screens.** The goal card is one line and the next need, and fades back after a few seconds. Framed screens such as records and island stations are only as tall as what they hold. In conversations a speaker's name appears with their line, not before.
- **Furnished island.** Nineteen CC0 Poly Haven models furnish the pier, the night office, recovery and the laboratory; anything standing on the floor is solid.

## Known limitations

- The new chapters use written dialogue. The mother uses a static seated pose, and the rescue uses prop and power states. Their staging and the difficulty of the first blind playthrough still need human review.
- Paloma uses a customized Microsoft Rocketbox avatar and six baked locomotion clips. The face has no dialogue performance. In the ward only Bell is voiced, by a neural text-to-speech model, not by an actor, and every line is also subtitled. Paloma is not voiced. Lines added since the last recording run stay silent until tools/make_voices.py is run again.
- The 15–25 minute duration is a design target. A blind human playtest and a native Windows hardware session remain outstanding.
- Keyboard and mouse are supported. Controller play remains unverified.
- The saved checkpoint is local and single-slot. New Investigation asks before replacing it.

## Full-campaign playthrough and ranked findings

The scripted walks drive physics movement, aim at actual world targets and use the interaction handlers and menu callbacks. They supply their own destinations and answers, so they cannot measure blind discovery, reading pace, mouse feel or whether a scene lands emotionally. The visible Forward+ attempt captured the title on llvmpipe. Software rendering made the full walk impractical in that mode.

1. **The reveal does most of its work in prose.** Recovery asks which event matches a trace after the trace's transcript has already named it. The two interrupted lines, the borrowed memories and Paloma's own first experience deserve a comparison the player performs. The office moves straight from the director's signature to recovery, with little room for the wrong but reasonable theory to settle.
2. **The route makes the player repeat errands.** Finding Mara's tape before meeting Bell forces a second cross-ward walk for batteries the player has already seen. Recovery funnels a tool, a duplicated dryer fault, and a conversation through the same back-and-forth route. The filing drum and gate punish a wrong entry with almost identical advice regardless of what the player has got right.
3. **Hints lose track of the player.** Island leads send players back to papers they already read, use the generic room lead at optional stations and jump from a nudge to a recipe. Some ward hints also assume a single evidence order. Spoiler-sensitive help should point to the evidence and the operation.
4. **Camera and input have demonstrable rough edges.** Capture ignores the first look event even after the mouse has been held still for a while. The seated ending takes a different mouse path. Locomotion eases slowly enough to overshoot a close stop, and the reticle can change targets near a seam. The visible run also incurred a long first draw in software. Hardware frame pacing and native input latency need separate measurements.
5. **Accessibility settings are incomplete.** The subtitle switch has no runtime consumer, text size is fixed, and rebinding covers movement only. Reduced motion needs to affect camera transitions and the title drift as well as the shutter impact.

### Changes made in rank order

1. The recovery recorder now has three saved detents. Players compare the stopped pens, match AUX-04 to the attendant’s chit and mark their own first response. Mara's interval, Inez's torn frond, the director's pen and the lamp cord all have a second reading. The rescue dialogue leaves room for the woman to grieve. Bell's recorded lines still use their original words.
2. The cells can be taken on the first visit after filing Mara’s tape. The evacuation chair has a marked pump feed, the bridge has a local copy of its instructions, and wrong gate and clock settings report the part that still needs work. The ending switch saves the destination and choice together before the player leaves the lab.
3. Both campaigns now offer four on-demand hint levels. Island hints account for the current station, missing evidence and mechanism settings. At the recorder, the strongest hint explains how to use the marks and the chit. A hint can return to the record or mechanism it came from.
4. Mouse capture records the transition when it happens and uses physical screen movement. The seated route uses the same look handling. Paloma accelerates and stops sooner, and the reticle gives the current target a small preference while it remains visible and in reach. Starting from the title reuses its ward scene. The island discards the old camera arm extension on room entry before the next frame can show the inside of the wall. Low quality turns off multisampling and applies the island’s cheaper settings immediately. The Compatibility sky now passes its time value through the shader entry point.
5. Settings scale reading text and buttons from 100% to 130%, rebind common actions as well as movement, and apply the spoken-line subtitle preference without hiding essential written cues. Reduced motion holds the title camera and cuts directly to first-person inspection. The documented input walks exercise these settings, saved positions, wrong answers and all three committed endings.

### Verification commands

Verification used the official Godot 4.5.1 build (`4.5.1.stable.official.f62fdbde1`). The engine, isolated user data, logs and captures are under `.godot/director-pass`. Run from the repository root.

```sh
base="$PWD/.godot/director-pass"
engine="$base/Godot_v4.5.1-stable_linux.x86_64"
export XDG_DATA_HOME="$base/data" XDG_CONFIG_HOME="$base/config" XDG_CACHE_HOME="$base/cache"
"$engine" --version
timeout -k 5s 180s "$engine" --headless --editor --import
timeout -k 5s 90s "$engine" --headless --fixed-fps 60 --script tests/case_file_test.gd
timeout -k 5s 90s "$engine" --headless --fixed-fps 60 --script tests/chapter_walk.gd
timeout -k 5s 180s "$engine" --headless --fixed-fps 60 --script tests/island_walk.gd
git diff --check
```

Import, the case-file checks and both full routes exited 0. The final island run includes restoring the recorder's position on the strip, a hint during the live changeover, a failed write at the ending switch and the successful commit and reload of all three endings. A 90-second attempt on the final revision reached The Stranger and timed out. The 180-second retry completed. The original baseline also passed the three documented headless checks.

```sh
export XDG_DATA_HOME="$base/render-data"
for walk in chapter_walk island_walk; do
  timeout -k 5s 135s "$engine" --audio-driver Dummy --rendering-method gl_compatibility \
    --disable-render-loop --resolution 960x540 --fixed-fps 60 --script "tests/$walk.gd" \
    -- "--shots=$base/screenshots"
done
```

The initial Forward+ display attempt used `--audio-driver Dummy --resolution 960x540 --fixed-fps 60 --script tests/chapter_walk.gd -- --shots="$base/baseline"`. It captured the title before the time limit. Compatibility exposed a shader compilation error with a time value in the cloud helper. The repeat captured the title, display settings, observation room, gallery, pier, night office entry, first response, baseline reel and two epilogues. Both full visible runs reached their time limits on Mesa llvmpipe. The room-entry capture showed a wall clipping issue that led to a later camera correction.

All 27 underscore-prefixed diagnostics were also launched headless with the command below. These are inspection and capture scripts kept alongside the three documented checks.

```sh
export XDG_DATA_HOME="$base/probe-data"
for test in tests/_*.gd; do
  name="$(basename "$test" .gd)"
  case "$name" in
    _fbx|_fbx2|_fbx3|_fbx4) set -- "$base/fixtures/f_walk_fast_02.max.fbx" ;;
    _cap) set -- .13 .18 0 ;;
    _iso) set -- "--glb=$PWD/assets/models/paloma.glb" "--out=$base/probes/iso.jpg" ;;
    _shot|_title) set -- "--out=$base/probes" "--views=check:0,1,5,0,1,0" ;;
    _ui) set -- "--out=$base/probes" "--steps=stand" ;;
    *) set -- "--out=$base/probes" ;;
  esac
  timeout -k 5s 55s "$engine" --headless --fixed-fps 60 --quit-after 900 --script "$test" -- "$@"
done
for test in tests/_hem.gd tests/_sync.gd; do
  timeout -k 5s 55s "$engine" --headless --fixed-fps 60 --quit-after 900 --script "$test"
done
```

The FBX fixture is the existing MIT-licensed Rocketbox brisk walk source, downloaded to the ignored QA folder from the revision credited in the asset register. Nine probes emitted errors despite exiting 0. `_bones`, `_fbx2` and `_feet` reported invalid model inspection calls. `_mats` references a missing barrel prop. `_gait`, `_isl`, `_iso`, `_st` and `_title` reported resource leaks at dummy-renderer shutdown. Capture probes require a display for image output. The `_time` probe measured 5,888 ms for headless ward construction on this machine. That figure covers scene construction only.

The final repeat of the three documented checks used `timeout -k 5s 180s "$engine" --headless --fixed-fps 60 --script "tests/$test.gd"` for each of `case_file_test`, `chapter_walk` and `island_walk`. All three exited 0 with their route assertions passing and no engine errors in those logs.

The follow-up Compatibility capture used the same display flags as the visible routes, with the isolated `"$base/verify-display.gd"` script and a 145-second time limit. It captured and filed the first response, and measured the office camera before the first physics tick and after the room settled. The old spring still reached z=8.320 on the first tick. The back wall begins at z=7.870. The second correction resets both the lens position and spring length and the final island walk asserts its first-tick clearance. The capture program exited 0 and logged two GL texture allocations at shutdown.

```sh
export XDG_DATA_HOME="$base/render-data"
timeout -k 5s 110s "$engine" --audio-driver Dummy --rendering-method gl_compatibility \
  --disable-render-loop --resolution 960x540 --fixed-fps 60 --script "$base/verify-entry.gd" \
  -- "--shots=$base/screenshots"
```

The final Compatibility office-entry check exited 0. The first-tick lens position was z=6.667 and the capture shows the room from inside the wall. Compatibility screenshot checks still logged two GL texture allocations at shutdown.

Blind investigation pacing, twist reception, native mouse and frame pacing on a hardware renderer, live audio playback and native Windows remain unverified.
