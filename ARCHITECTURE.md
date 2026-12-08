# Runtime architecture

Open project.godot in Godot 4.5.1. The entry scene is scenes/main.tscn. Its coordinator constructs the ward on New or Continue and routes menu actions, puzzle outcomes and checkpoint events.

- **Player** uses CharacterBody3D, an independently rotating look pivot, SpringArm3D, and a replaceable articulated visual child. First-person inspection retracts the spring arm. Paloma's torch is a shadowed spotlight on the look pivot.
- **World** separates reusable material/mesh primitives, furniture, atmosphere and room layout. Box geometry is instanced per material. Static physics hulls remain independent of render geometry. Door colliders and their visible leaves share state.
- **Investigation** loads a custom Godot Resource containing evidence, objectives and tiered thoughts. `ward_script.gd` holds the chapter's words: Paloma's waking thoughts and questions, June Bell's conversations and testimony, carried objects, combinations and the fittings that take them. Case actions apply objects to fittings, and guidance derives the next lead from progress flags and what Paloma carries. The gallery's exposure sampler has a deterministic twelve-second cycle. Its visual and written warnings use the same phase.
- **Presentation** uses Godot Controls and keyboard-focusable buttons. A shared typesetter draws the title, notebook, evidence plates and machinery. It sets reading text in Crimson Text, labels and prompts in Barlow, and the ward's typed records in Special Elite, on solid dark panels with key caps for every key the player can press. Investigation UI sends choices back to the coordinator. Evidence inspection, pause and machine use suspend movement and exposure timers.
- **Audio** routes positioned sources and archival playback through Ambient, Effects, Dialogue and Music buses under Master. Essential acoustic data is also transcribed and plotted.
- **Persistence** writes a versioned JSON checkpoint through a sibling temporary file before renaming it. Position, heading, carried objects, records, doors, progression, Bell's testimony round, personal recording and hint use persist. Objectives derive from progress flags. Preferences and movement bindings are separate ConfigFiles. Later campaign rescue and ending data will need a versioned migration.
- **Rendering** targets Forward+ with volumetric fog, dynamic window shadows and occlusion around objects. The low setting reduces render resolution and expensive effects. Launchers for the Compatibility renderer ship with both distributions.

## Verification
The headless route test walks the rooms using movement actions and physics. It operates actual interactables and menu callbacks, tries incorrect puzzle states and reloads checkpoints. It can also capture four frames with a genuine display driver and a writable directory supplied after `-- --shots=/path`. The test uses a dedicated save filename. Production presets export gameplay resources and exclude tests, tools, campaign documentation and packaging output.

## Glasshouse

SaltHouse extends the existing ward builder to share the physical archive threshold. Scanned props and the skinned Paloma are imported glTF scenes. Colliders are simple, separate shapes. The title camera uses the same greenhouse as exploration. An illustrated two-page notebook shares the evidence resources with world inspections.

The glasshouse puzzle module traces connected elbows and filters candidate sleeves from physical comparisons. The bench controls save rotations, pan assignments, weighing history, the sealed sleeve, print orientation and completion into the existing versioned checkpoint. Older files acquire the additional fields when the player uses each station. H selects the current station’s three thoughts and returns to the working controls.

Paloma uses the Rocketbox Female Adult 08 bind skeleton. The GLB embeds five in-place clips, and `tools/bake_brisk_walk.gd` adds a sixth from Rocketbox's brisk walking capture. An AnimationTree plays the walk, brisk walk and run on one shared cycle that starts as her left foot lands. The walker's ground speed picks the blend between them and the cadence, using each clip's measured stride, and the model signals a footfall at each heel strike. The tunic's hem hangs from twelve spring chains added by `tools/fit_observation.py`, simulated by a SpringBoneSimulator3D in her own frame with a capsule on each thigh. The original asset and license are linked in the asset register.

Guidance selects a lead from discovered evidence, carried objects, door states and the open puzzle. Its last hint names the keys to press, and at the glasshouse benches it computes an actionable move from saved settings. The optional marker routes through the current wing’s doorway before moving to the next threshold.

The world builder's `lockdown.gd` layer holds the props that a carried object can change: the fire point, the relay's fuse board, drying cabinet, generator and fixture, the archive's card reader and the accession drawers. `set_lockdown` restores all of them from the saved flags on Continue. The relay has no window and a black-ambient reflection probe, so it is dark until the torch or the generator lights it.

Conversations are beats of lines with choices, an optional next beat and an optional effect on the game. Bell's testimony shows one statement at a time. Pressing a statement adds her answer. Presenting a record either breaks the statement, which plays a beat and moves her to the next account, or draws an in-character reply.

The paper facsimiles share their transcripts with the notebook. Regenerate them with `python tools/make_ward_records.py`. The sea shader displaces a grid with four crossing swells. Grid spacing increases past the near shore.

## Island chapters

The main scene runs campaign_game.gd, which extends the ward controller. Its interface extends the ward interface for the contact-frame exit and shares the settings screens. Each crossing loads one room and releases the previous room's geometry and positional audio. The ward and island use the same player, input map, preferences and case file.

Under scripts/island, rooms.gd builds the pier, office, recovery, laboratory and landing. Crossing.gd owns travel and interaction. Stations.gd handles the rescue and conversations. Crossing_ui.gd presents the mechanisms and notebook. The field_guide.tres resource carries the documents and progressive hints. Version-two saves without a crossing still enter through Inez's file. New progress lives under stages.crossing. The two desk mechanisms save their individual detents. Committing an ending saves the choice immediately and Continue restores the epilogue.
