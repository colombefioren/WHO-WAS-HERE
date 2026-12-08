# WHO WAS HERE

*I remember a life I never lived.*

**The Listening Ward** is the playable opening chapter of a fully navigable 3D psychological detective adventure. Paloma wakes on an isolated research island with no memory of her own name. She wakes holding a child's paper star: DON'T LET THEM TAKE ME. — M. A night nurse trapped behind frosted glass says the child, Mara, is safe in a sealed room. The records Paloma finds say otherwise.

![The Listening Ward title screen](docs/screenshots/title.jpg)

## Play

The v0.4.0 project continues beyond the glasshouse. Run it in Godot or build the Linux and Windows ZIPs with the packaging command below. The [earlier v0.3.0 download](https://github.com/colombefioren/WHO-WAS-HERE/releases/tag/v0.3.0) contains the opening milestone. Extract the whole archive and launch the executable beside its PCK. Each download also includes an OpenGL Compatibility launcher.

Move with WASD or arrows. Look with the mouse. The dot at the centre of the screen opens into a ring when it rests on something Paloma can handle, without naming it. Use **E** to interact or to use a carried object on something, and **V** to change perspective. **I** opens what Paloma carries, where two objects can be combined. Everything she picks up appears on screen with its picture, then stays in a tray at the bottom right. **R** talks to June Bell on the walkie-talkie once she has given it to you; ask her about anyone you find, and her answer is kept on their notebook page, and **F** switches the torch on once it works. **M** reads the ward's fire evacuation plan once Paloma has taken it from the wall beside her door; a pencil ring marks where she stands. In a conversation, the number keys pick a reply, and **Space** or a click finishes the line being spoken. Hold **C** to crouch or **Shift** to sprint. **Tab** opens the notebook with Paloma's questions, the people she knows of, with their pictures, and her records. The goal at the top left says what Paloma is trying to do and ticks off what she has noticed it needs. **H** opens hints for the next step. Its final level names the exact keys, and **Show me where** marks the route through the ward. **Esc** closes hints or pauses. The game starts full screen; **F11** or the Display settings switch to a window. Movement keys can be rebound in Settings.

Paloma restores the ward's power with tools she finds, breaks the nurse's account of the night with the records, and follows Mara's trail through the walking gallery to the archive. Beyond it, the archive shutter opens into Inez’s glasshouse, with a rinse rack, a two-pan balance and a photographic contact frame. The balance has six possible setups. A fresh investigation draws one and keeps it across checkpoints. Saves stay on the player's machine.

After filing Inez’s print, choose **Follow the sea wall to the sounding house**. A completed glasshouse checkpoint opens on that choice. The next four chapters take Paloma through the tide station, night office, recovery wing and transfer lab. The notebook and H hints travel with her. The south gate leads back to the original ward before the final choice.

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

The second test plays through the chapter, including the exposure failure and recovery, using a dedicated save. A real display driver can capture frames when the test is given `-- --shots=/absolute/existing/directory`.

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
