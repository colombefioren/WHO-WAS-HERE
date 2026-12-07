# WHO WAS HERE

*I remember a life I never lived.*

**The Listening Ward** is the playable opening chapter of a fully navigable 3D psychological detective adventure. Paloma wakes on an isolated research island. A transfer register places a child in a sealed room. A reel made fifteen minutes later contains the sound of waves.

![The Listening Ward title screen](docs/screenshots/title.jpg)

## Play

Download the Linux or Windows x86-64 ZIP from the [private milestone release](https://github.com/colombefioren/WHO-WAS-HERE/releases/tag/v0.3.0). Extract the whole archive and launch the executable beside its PCK. Each download also includes an OpenGL Compatibility launcher.

Move with WASD or arrows. Look with the mouse, use **E** to interact, **V** to change perspective, and **F** for the flashlight. Hold **C** to crouch or **Shift** to sprint. **Tab** opens the notebook. **H** opens hints for the next reachable clue. Its final level names an action, and **Show me where** marks the route through the ward. **Esc** closes hints or pauses. Movement keys can be rebound in Settings.

Beyond the seven-room ward, the archive shutter opens into Inez’s glasshouse. Its rinse rack, two-pan balance and photographic contact frame extend the five original puzzles. The balance has six possible setups. A fresh investigation draws one and keeps it across checkpoints. The shutter roll also holds an optional call-board puzzle. Reconstruct the two handsets that shared a line at 18:16. A completed v0.1.0 save opens at the archive with the new route available. Saves stay on the player's machine.

![Paloma in the glasshouse, rendered by Godot](docs/screenshots/paloma.jpg)

[Walking animation](docs/screenshots/paloma-walk.webp) · [Coastal window](docs/screenshots/coast.jpg) · [Transfer slip](docs/screenshots/transfer.jpg)

## Develop

Use Godot **4.5.1 stable**, standard GDScript edition. Import [project.godot](project.godot) and press F6 on the main scene or F5 for the project. From a terminal in this directory:

```sh
godot --headless --editor --import
godot --headless --script tests/case_file_test.gd
godot --headless --fixed-fps 60 --script tests/chapter_walk.gd
godot
```

The second test plays through the chapter, including the exposure failure and recovery, using a dedicated save. A real display driver can capture frames when the test is given `-- --shots=/absolute/existing/directory`.

## Package for itch.io

Install the matching Godot 4.5.1 export templates, then run the following on a machine with Bash, zip and unzip. Set `GODOT` to the editor executable if needed.

```sh
tools/package.sh
```

The two uploadable archives appear in `dist/`. Choose a **Downloadable** project in itch.io, attach the ZIPs, mark their respective platforms and identify them as demo downloads. The screenshot folder contains frames captured from the game. The release remains private on GitHub until the owner publishes it elsewhere. [itch.io creator guide](https://itch.io/docs/creators/getting-started)

## Project notes

- [Game design](GAME_DESIGN.md) describes the opening investigation and threat.
- [Story bible — full campaign spoilers](STORY_BIBLE.md) preserves character identities, scientific rules and all three canonical endings.
- [Architecture](ARCHITECTURE.md) describes the scene, persistence and interaction systems.
- [Development plan](DEVELOPMENT_PLAN.md) tracks the later campaign.
- [Progress and limitations](PROGRESS.md) records verification and unfinished work.
- [Asset and license register](ASSET_LICENSES.md) lists original, generated and third-party material.
