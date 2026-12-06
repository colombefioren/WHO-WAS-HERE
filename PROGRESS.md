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

## Known limitations

- This release contains the first chapter. The medical rescue, mother’s consent, full-body transfer and three campaign endings are specified in the story bible for later milestones.
- Paloma uses a replaceable articulated model and procedural movement. Facial acting, recorded dialogue and production character animation remain outstanding.
- The 15–25 minute duration is a design target. A blind human playtest and a native Windows hardware session remain outstanding.
- Keyboard and mouse are supported. The input actions can support a later controller pass. The current release provides movement rebinding.
- The saved checkpoint is local and single-slot. New Investigation asks before replacing it.
