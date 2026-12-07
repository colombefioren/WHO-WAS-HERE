# Runtime architecture

Open project.godot in Godot 4.5.1. The entry scene is scenes/main.tscn. Its coordinator constructs the ward on New or Continue and routes menu actions, puzzle outcomes and checkpoint events.

- **Player** uses CharacterBody3D, an independently rotating look pivot, SpringArm3D, and a replaceable articulated visual child. First-person inspection retracts the spring arm. OBS–02 is a Camera3D installed in the world and maps movement to the camera's floor axes.
- **World** separates reusable material/mesh primitives, furniture, atmosphere and room layout. Box geometry is instanced per material. Static physics hulls remain independent of render geometry. Door colliders and their visible leaves share state.
- **Investigation** loads a custom Godot Resource containing evidence, objectives and tiered thoughts. Pure rules validate capacity and contradictions. The surveillance sampler has a deterministic twelve-second cycle. Its visual and written warnings use the same phase.
- **Presentation** uses Godot Controls and keyboard-focusable buttons. A shared typesetter draws the title, notebook, evidence plates and machinery. Investigation UI sends choices back to the coordinator. Evidence inspection, pause and machine use suspend movement and exposure timers.
- **Audio** routes positioned sources and archival playback through Ambient, Effects, Dialogue and Music buses under Master. Essential acoustic data is also transcribed and plotted.
- **Persistence** writes a versioned JSON checkpoint through a sibling temporary file before renaming it. Position, heading, inventory, records, links, switch positions, doors, contact count, progression, personal recording and hint use persist. Objectives derive from progress flags. Preferences and movement bindings are separate ConfigFiles. Later campaign rescue and ending data will need a versioned migration.
- **Rendering** targets Forward+ with volumetric fog, dynamic window shadows and occlusion around objects. The low setting reduces render resolution and expensive effects. Launchers for the Compatibility renderer ship with both distributions.

## Verification
The headless route test walks the rooms using movement actions and physics. It operates actual interactables and menu callbacks, tries incorrect puzzle states and reloads checkpoints. It can also capture four frames with a genuine display driver and a writable directory supplied after `-- --shots=/path`. The test uses a dedicated save filename. Production presets export gameplay resources and exclude tests, tools, campaign documentation and packaging output.

## Glasshouse

SaltHouse extends the existing ward builder to share the physical archive threshold. Scanned props and the skinned Paloma are imported glTF scenes. Colliders are simple, separate shapes. The title camera uses the same greenhouse as exploration. An illustrated two-page notebook shares the evidence resources with world inspections.

The glasshouse puzzle module traces connected elbows and filters candidate sleeves from physical comparisons. The bench controls save rotations, pan assignments, weighing history, the sealed sleeve, print orientation and completion into the existing versioned checkpoint. Older files acquire the additional fields when the player uses each station. H selects the current station’s three thoughts and returns to the working controls.

Paloma uses the Rocketbox Female Adult 08 bind skeleton. The GLB embeds five in-place clips, and `tools/bake_brisk_walk.gd` adds a sixth from Rocketbox's brisk walking capture. An AnimationTree plays the walk, brisk walk and run on one shared cycle that starts as her left foot lands. The walker's ground speed picks the blend between them and the cadence, using each clip's measured stride, and the model signals a footfall at each heel strike. The tunic's hem hangs from twelve spring chains added by `tools/fit_observation.py`, simulated by a SpringBoneSimulator3D in her own frame with a capsule on each thigh. The original asset and license are linked in the asset register.

Guidance selects a lead from discovered evidence, door states and the open puzzle. Its last hint computes an actionable move from saved bench settings. The optional marker routes through the current wing’s doorway before moving to the next threshold. The night call register uses two parallel plug circuits. Each plug contributes its lamps to a shared reading. Its filed evidence and plugged cords use the existing save format.

The paper facsimiles share their transcripts with the notebook. Regenerate them with `python tools/make_ward_records.py`. The sea shader displaces a grid with four crossing swells. Grid spacing increases past the near shore.
