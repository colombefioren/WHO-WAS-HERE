# Assets and redistribution

The source repository is private. Original GDScript, story adaptation, field-note text, scene layouts, shader code, procedural meshes, authored print designs and synthesized recordings were created for Colombe Fioren's WHO WAS HERE. No commercial reference-game assets are included.

| Material | Provenance and status |
| --- | --- |
| Early title illustration, notebook paper, weathered concrete, breakfast photograph | Generated for this project with OpenAI image generation. The current title is a live 3D camera. The photograph is fictional in-world evidence. |
| Paloma and locomotion | Microsoft Rocketbox Female Adult 08, female neutral idle, walk and run, crouch idle and slow walk, and the brisk walk capture f_walk_fast_02 baked onto her rig with tools/bake_brisk_walk.gd. Adapted the skin, hair and clothes, subdivided the figure, replaced the shoes with Medical Female 02's worn lace-ups (tools/fit_shoes.py), baked the source animation in place and adapted the slow walk to a lowered stance. [Microsoft Rocketbox library](https://github.com/microsoft/Microsoft-Rocketbox) · [MIT notice included in both builds](licenses/Rocketbox-MIT.txt) |
| Rooms, fixtures, sea, rain, shutters and tape decks | Original room layouts, structures, puzzle props, shaders and weather, combined with the scanned assets below. |
| Fallen staff | Microsoft Rocketbox Medical Male 01, Medical Male 03 and Medical Female 02, posed as casualties with tools/pose_bodies.py in Blender, their faces slackened and their skin and clothes aged by the same script. One is draped with a simulated linen sheet whose soiled texture is procedural. The models are static meshes with no rig. The children are never shown. [Microsoft Rocketbox library](https://github.com/microsoft/Microsoft-Rocketbox) · [MIT notice included in both builds](licenses/Rocketbox-MIT.txt) |
| Blood, water, stain and crack decals | Original procedural textures made with tools/make_decals.py. |
| Enamel signs and stencilled wall markings | Original procedural textures made with tools/make_signs.py from Barlow Condensed and Allerta Stencil. |
| Field signage, crayon drawing, icon | Original designs. The generator is in tools/make_prints.py. |
| Ward evacuation plan and Mara's chalk marks | Original drawings made with tools/make_ward_plan.py and tools/make_chalk.py. |
| Tape tones, humming, recall and coda | Original synthesized recordings made with tools/make_sound.py. The undertone is synthesized with tools/make_dread.py, and the scanner beep and memory sting with tools/make_tool_sounds.py. The child’s hummed phrase is synthesized. |
| Rain, sea, ventilation, water, flies, footsteps, doors, tools, radio and machinery | Field and foley recordings from [Freesound](https://freesound.org), every one released under Creative Commons 0 (public domain). Fetched, trimmed, looped and levelled by tools/fetch_recorded_sounds.py; each recording and recordist is listed in [assets/audio/RECORDED_SOUNDS.md](assets/audio/RECORDED_SOUNDS.md). |
| Voice of June Bell | Synthetic speech, not performed by an actor. Every line is read by the Chatterbox text-to-speech model (Resemble AI, MIT License) in the timbre of a short reference clip, tools/voice_refs/bell.ogg, which was itself read by the Kokoro-82M model's bf_emma voice (Apache License 2.0). Each take is filtered like an intercom or walkie-talkie. Recorded by tools/make_voices.py from the lines tools/list_voice_lines.gd lists. Paloma is not voiced. |
| IM FELL English, Allerta Stencil, Barlow Condensed, IBM Plex Mono, Crimson Text | Google Fonts distributions under the SIL Open Font License 1.1. Allerta Stencil is baked into the painted wall markings. IM FELL English is the interface's heading and prose face; the other three remain on signage and printed records. The family-specific notices accompany the binaries in the licenses directory. Source font files and licenses live in assets/fonts. |
| Special Elite | Astigmatic's typewriter face from Google Fonts under the Apache License 2.0, used for interface prompts and records. The license accompanies the binaries in the licenses directory. |
| Godot Engine and bundled libraries | Godot 4.5.1 under MIT with third-party notices in licenses/Godot-LICENSE.txt and licenses/Godot-COPYRIGHT.txt. |

The release ZIPs carry the relevant notices. Godot's upstream source and copyright list are available at [godotengine/godot](https://github.com/godotengine/godot/tree/4.5.1-stable).

## Observation tunic and hand motion

The tunic uses the fitted Rocketbox torso, re-cut and subdivided so the cotton hangs from the bust and hips in soft folds, with an original cotton weave, seam pattern, fastenings and ward laundry mark. The bare left forearm is adapted from the same avatar. Walk, sneak and run use edited shoulder, elbow, wrist and finger rotations from the licensed Rocketbox clips. The pattern and fit are reproducible with tools/fit_observation.py and tools/sew_observation.py. [Rocketbox MIT notice](licenses/Rocketbox-MIT.txt)

## Poly Haven

Models, wood, metal, wall and tile scans, and the misty sky are distributed under CC0. Runtime assets use resized maps and optimized geometry. [Poly Haven asset license](https://polyhaven.com/license)

| Asset | Contributors |
| --- | --- |
| [Coast Rocks 02](https://polyhaven.com/a/coast_rocks_02) | Rob Tuytel, Rico Cilliers |
| [Fern 02](https://polyhaven.com/a/fern_02) | Rob Tuytel, Rico Cilliers |
| [Industrial Caged Sconce](https://polyhaven.com/a/industrial_caged_sconce) | Ulan Cabanilla |
| [Industrial Microscope](https://polyhaven.com/a/industrial_microscope) | Lukas Walzer |
| [Old Bed Frame](https://polyhaven.com/a/old_bed_frame) | Luca B |
| [Painted Wooden Chair 01](https://polyhaven.com/a/painted_wooden_chair_01) | Kuutti Siitonen |
| [Vintage Cabinet 01](https://polyhaven.com/a/vintage_cabinet_01) | Rico Cilliers |
| [Wheelchair 01](https://polyhaven.com/a/wheelchair_01) | Garreth Dean |
| [Dark Wooden Planks](https://polyhaven.com/a/dark_wooden_planks) | Amal Kumar |
| [Peeling Painted Wall](https://polyhaven.com/a/peeling_painted_wall) | Dimitrios Savva |
| [Rusty Metal 02](https://polyhaven.com/a/rusty_metal_02) | Rob Tuytel |
| [Worn Tile Floor](https://polyhaven.com/a/worn_tile_floor) | Dimitrios Savva |
| [Kloofendal 28d Misty Puresky](https://polyhaven.com/a/kloofendal_28d_misty_puresky) | Poly Haven |

The per-wing wall, floor and ceiling surfaces and the aftermath props were added for the ward's realism pass. tools/fetch_polyhaven.py downloads them at 1K and records their contributors in assets/polyhaven_credits.json.

| Asset | Contributors |
| --- | --- |
| [Cardboard Box 01](https://polyhaven.com/a/cardboard_box_01) | Rahul Chaudhary |
| [Chemistry Set](https://polyhaven.com/a/chemistry_set) | Jiří Ptáček |
| [Clipboard](https://polyhaven.com/a/clipboard) | ProgrammerOnCoffee |
| [Concrete Debris](https://polyhaven.com/a/concrete_debris) | Amal Kumar |
| [Concrete Floor Damaged 01](https://polyhaven.com/a/concrete_floor_damaged_01) | Rob Tuytel |
| [Concrete Wall 006](https://polyhaven.com/a/concrete_wall_006) | Dario Barresi, Charlotte Baglioni |
| [Decrepit Wallpaper](https://polyhaven.com/a/decrepit_wallpaper) | Rob Tuytel |
| [Fire Alarm](https://polyhaven.com/a/fire_alarm) | Slinc |
| [Korean Fire Extinguisher 01](https://polyhaven.com/a/korean_fire_extinguisher_01) | UM JOORIN |
| [Long White Tiles](https://polyhaven.com/a/long_white_tiles) | Jenelle van Heerden, Sergej Majboroda |
| [Medical Box](https://polyhaven.com/a/medical_box) | Ulan Cabanilla |
| [Old Linoleum Flooring 01](https://polyhaven.com/a/old_linoleum_flooring_01) | Charlotte Baglioni |
| [Old Wood Floor](https://polyhaven.com/a/old_wood_floor) | Guillaume Monsergent |
| [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall) | Amal Kumar |
| [Plastic Crate 01](https://polyhaven.com/a/plastic_crate_01) | PierreB3D |
| [Precast Concrete Wall](https://polyhaven.com/a/precast_concrete_wall) | Dimitrios Savva |
| [Rubber Duck Toy](https://polyhaven.com/a/rubber_duck_toy) | Plat251 |
| [School Chair 01](https://polyhaven.com/a/SchoolChair_01) | Ethan Place |
| [Terrazzo Tiles](https://polyhaven.com/a/terrazzo_tiles) | Amal Kumar |
| [Trashbag](https://polyhaven.com/a/trashbag) | Benny Weimer |
| [Vintage Crutches 01](https://polyhaven.com/a/vintage_crutches_01) | James Ray Cock |
| [Vintage Microscope](https://polyhaven.com/a/vintage_microscope) | Luis José Fernández Rodríguez |
| [Wall Clock](https://polyhaven.com/a/wall_clock) | PierreB3D |
| [Wet Floor Sign 01](https://polyhaven.com/a/WetFloorSign_01) | Fran Calvente |
| [White Plaster Rough 01](https://polyhaven.com/a/white_plaster_rough_01) | Rob Tuytel |
| [Worn Plaster Wall](https://polyhaven.com/a/worn_plaster_wall) | Dimitrios Savva |

Additional scans used in the ward and on the coast are [Painted Wooden Table](https://polyhaven.com/a/painted_wooden_table), [Portable Cassette Player](https://polyhaven.com/a/portable_cassette_player), [Rock Face 02](https://polyhaven.com/a/rock_face_02), [Security Camera 01](https://polyhaven.com/a/security_camera_01), [Television 02](https://polyhaven.com/a/television_02), [Watering Can Metal 01](https://polyhaven.com/a/watering_can_metal_01), [Worn Metal Rack](https://polyhaven.com/a/worn_metal_rack). All seven use the Poly Haven CC0 asset license.

The island rooms are furnished with these Poly Haven models (CC0), fetched by tools/fetch_polyhaven.py:

| Model | Author |
| --- | --- |
| [Lifebuoy](https://polyhaven.com/a/lifebuoy) | Hank Kaamura |
| [Ocean Buoy](https://polyhaven.com/a/ocean_buoy) | Mateusz Sadek |
| [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01) | James Ray Cock |
| [Lantern 01](https://polyhaven.com/a/Lantern_01) | Rajil Jose Macatangay |
| [Metal Toolbox](https://polyhaven.com/a/metal_toolbox) | Mateusz Sadek |
| [Wooden Bucket 01](https://polyhaven.com/a/wooden_bucket_01) | James Ray Cock |
| [Desk Lamp Arm 01](https://polyhaven.com/a/desk_lamp_arm_01) | Yann Kervran, Kuutti Siitonen |
| [Vintage Radio Transceiver](https://polyhaven.com/a/vintage_radio_transceiver) | Mateusz Sadek |
| [Wooden Bookshelf Worn](https://polyhaven.com/a/wooden_bookshelf_worn) | Ulan Cabanilla |
| [Drawer Cabinet](https://polyhaven.com/a/drawer_cabinet) | Ulan Cabanilla |
| [Binder Notebook](https://polyhaven.com/a/binder_notebook) | DaDrood |
| [Old Bed Frame](https://polyhaven.com/a/old_bed_frame) | Luca B |
| [Side Table 01](https://polyhaven.com/a/side_table_01) | James Ray Cock |
| [Industrial Storage Cart](https://polyhaven.com/a/industrial_storage_cart) | Jule Bielitz |
| [Bleach Bottle](https://polyhaven.com/a/bleach_bottle) | James Ray Cock |
| [Metal Stool 01](https://polyhaven.com/a/metal_stool_01) | Ulan Cabanilla |
| [Tool Cart](https://polyhaven.com/a/tool_cart) | Savva Zakharov |
| [Metal Tool Chest](https://polyhaven.com/a/metal_tool_chest) | Yann Kervran, John Hutcheson |
| [Hanging Industrial Lamp](https://polyhaven.com/a/hanging_industrial_lamp) | Kuutti Siitonen |

## Island crossing

The visitor uses Microsoft's Rocketbox Female Adult 14 with a seated pose made for the recovery chair. The authoring script is tools/pose_visitor.py. The tide gauges, pen traces, filing drum, lift and changeover board were made for these chapters. The wheelchair, coast and interior furnishings reuse the credited scans above. [Rocketbox source at the revision used](https://github.com/microsoft/Microsoft-Rocketbox/tree/0943055db6ec570bcef9f2c8b41c9e5467c808f9/Assets/Avatars/Adults/Female_Adult_14) · [MIT notice](licenses/Rocketbox-MIT.txt)
