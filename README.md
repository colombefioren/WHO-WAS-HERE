# WHO WAS HERE

*I remember a life I never lived.*

**The Listening Ward** is the playable opening chapter of a fully navigable 3D psychological detective adventure. Paloma wakes on an isolated research island with no memory of her own name. She wakes holding a child's paper star: DON'T LET THEM TAKE ME. — M. A night nurse trapped behind frosted glass says the child, Mara, is safe in a sealed room. The records Paloma finds say otherwise.

![The Listening Ward title screen](docs/screenshots/title.jpg)

## Play

The v0.4.0 project continues beyond the glasshouse. Run it in Godot or build the Linux and Windows ZIPs with the packaging command below. The [earlier v0.3.0 download](https://github.com/colombefioren/WHO-WAS-HERE/releases/tag/v0.3.0) contains the opening milestone. Extract the whole archive and launch the executable beside its PCK. Each download also includes an OpenGL Compatibility launcher.

### Controls

| Key | What it does |
| --- | --- |
| WASD or arrows, mouse | Walk and look. Hold **Shift** to sprint, **C** to crouch. |
| **E** | Handle what the centre dot rests on, or use a carried object on it. |
| **V** | Switch between first and third person. |
| **I** | See what Paloma carries and combine two objects. |
| **Tab** | Open the notebook: questions, people with their pictures, and records. |
| **M** | Read the ward's fire evacuation plan, once Paloma has taken it from the wall beside her door. A pencil ring marks where she stands. |
| **R** | Talk to June Bell on the walkie-talkie, once she has handed it over. Ask her about anyone you find. |
| **F** | Switch the torch on, once it works. |
| **H** | Four levels of help, from a question to the next action. In the ward, **Show me where** can mark the route. |
| **1**–**9**, **Space** | Pick a reply in a conversation; finish the line being spoken. |
| **Esc**, **F11** | Pause or close a screen; switch between full screen and a window. |

Settings includes gameplay key rebinding, walking pace, larger text, spoken dialogue subtitles and reduced camera motion. Important sounds have a written or visual cue.

### How it plays

- **Nothing is labelled.** The dot at the centre of the screen opens into a ring over anything Paloma can handle, without naming it. The ward has no signposts either: the rooms are found with the evacuation plan, as in a real building.
- **One goal at a time.** The top left shows the goal in one line and, under it, the next thing Paloma has noticed it needs. It shows plainly when the goal changes, then fades back. The full list is in the notebook.
- **The story keeps its order.** Paloma leaves things alone until she has a reason to touch them. She finds Bell before she forces a door or breaks glass, reads the engineer's note before she throws his switches, and works a station only once she knows what it is for. When she is not ready, she says why.
- **Only the people she meets speak aloud.** Paloma's own thoughts are written on screen.
- **Things come back.** Mara's humming, her paper star and the batteries in her tape player each matter again later.

Paloma restores the ward's power with tools she finds, breaks the nurse's account of the night with the records, and follows Mara's trail through the walking gallery to the archive. Beyond it, the archive shutter opens into Inez’s glasshouse, with a rinse rack, a two-pan balance and a photographic contact frame. The balance has six possible setups. A fresh investigation draws one and keeps it across checkpoints. Saves stay on the player's machine.

After filing Inez’s print, choose **Follow the sea wall to the sounding house**. A completed glasshouse checkpoint opens on that choice. The next four chapters take Paloma across the island at night, under a storm, through the tide station, night office, recovery wing and transfer lab. Mara’s chalk marks and her humming lead the way, and she is waiting at the launch rail at the end. The notebook and H hints travel with her. The south gate leads back to the original ward before the final choice.

![The tide gauges below the glasshouse](docs/screenshots/sounding-house.jpg)

![Paloma in the glasshouse, rendered by Godot](docs/screenshots/paloma.jpg)

[Walking animation](docs/screenshots/paloma-walk.webp) · [Coastal window](docs/screenshots/coast.jpg) · [Transfer slip](docs/screenshots/transfer.jpg)

## Develop

Use Godot **4.5.1 stable**, standard GDScript edition. Import [project.godot](project.godot) and press F6 on the main scene or F5 for the project. From a terminal in this directory:

```sh
godot --headless --editor --import
godot --headless --script tests/case_file_test.gd
godot --headless --fixed-fps 60 --script tests/chapter_walk.gd
godot --headless --fixed-fps 60 --script tests/island_walk.gd
godot
```

The two walks cover the ward and glasshouse, then the island through all three endings, using separate test saves. A real display driver can capture frames from either walk with `-- --shots=/absolute/existing/directory`. On a software renderer, add `--disable-render-loop` to draw only at the capture points.

## Package for itch.io

Install the matching Godot 4.5.1 export templates, then run the following on a machine with Bash, zip and unzip. Set `GODOT` to the editor executable if needed.

```sh
tools/package.sh
```

The two uploadable archives appear in `dist/`. Choose a **Downloadable** project in itch.io, attach the ZIPs, mark their respective platforms and identify them as demo downloads. The screenshot folder contains frames captured from the game. [itch.io creator guide](https://itch.io/docs/creators/getting-started)

## Project notes

- [Game design](GAME_DESIGN.md) describes the opening investigation and threat.
- [Research notes](docs/RESEARCH.md) record what the chapter takes from other detective and adventure games.
- [Story bible — full campaign spoilers](STORY_BIBLE.md) preserves character identities, scientific rules and all three canonical endings.
- [Architecture](ARCHITECTURE.md) describes the scene, persistence and interaction systems.
- [Development plan](DEVELOPMENT_PLAN.md) tracks the later campaign.
- [Progress and limitations](PROGRESS.md) records verification and unfinished work.
- [Asset and license register](ASSET_LICENSES.md) lists original, generated and third-party material.
