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

## Known limitations

- This release contains the first chapter. The medical rescue, mother’s consent, full-body transfer and three campaign endings are specified in the story bible for later milestones.
- Paloma uses a customized, rigged version of Mint’s Realistic Woman and a procedural skeletal gait. Facial acting, recorded dialogue and production character animation remain outstanding.
- The 15–25 minute duration is a design target. A blind human playtest and a native Windows hardware session remain outstanding.
- Keyboard and mouse are supported. The input actions can support a later controller pass. The current release provides movement rebinding.
- The saved checkpoint is local and single-slot. New Investigation asks before replacing it.
