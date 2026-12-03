# Deferred observations — not approved tasks

Record only observations found during approved work. An item here is **not** permission to implement or add to the current objective.

| Date | Observation | Context |
| --- | --- | --- |
| 2026-12-02 | VoxelRacing contains no selective-smoothing mesher; VP001 added one (`DensityGrid` + `SmoothMesher`, Surface Nets). It could be shared back to VoxelRacing / a common voxel library. | VP001 reuse review |
| 2026-12-02 | Startup builds every mesh in GDScript (several seconds on a fast CPU). Caching built meshes as resources, or building on a worker thread, would shorten start-up. | VP001 |
| 2026-12-02 | Visual quality was only judged from software-rendered (lavapipe) screenshots; tuning of exposure, fog density and floodlight energy on real Windows GPUs is still needed, plus a quality / performance setting (volumetric fog size, shadows, SSR). | VP001 |
| 2026-12-02 | Graphics are fully procedural, so the `custom/graphics/` override has nothing to replace in VP001; only `custom/audio/` overrides are implemented. Override verification against the exported Windows build is pending (not run here). | VP001 asset contract |
| 2026-12-02 | Player collision is approximate (box walls, no collision on small props such as chairs); the outer airlock hatch never opens. | VP001 |
| 2026-12-02 | The baseline tag `stable-vp001` could not be pushed from the cloud environment (tag pushes and API ref writes are refused); VP001 is preserved at commit `bb9db24`. | VP002 |
| 2026-12-02 | VP002 interiors still use the VP001 hull shell shader (painted panels) and voxel bulkheads; the hull walls lack the fidelity of the new equipment (insulation panels, hull penetrations, frames with brackets). | VP002 |
| 2026-12-02 | No graphics quality / performance setting yet; 13 live displays, ~40 lights, volumetric fog and SSR may be heavy on modest GPUs. | VP002 |
| 2026-12-02 | The ROV can be lowered into the moon pool but is not simulated beyond that; tether is a straight cylinder. | VP002 |
| 2026-12-02 | Label3D markings use system fonts (Bahnschrift on Windows, DejaVu fallbacks elsewhere); packaging a licensed condensed industrial font would make them consistent. | VP002 |
| 2026-12-02 | Two faint dark hairline curves are visible on the node's walls above the port and aft doors in software-rendered screenshots; cause not yet identified (not the node lamp's shadow). | VP002 |
| 2026-12-02 | The open web frames are sharp voxels (4 cm): the rounded doorway corners show visible steps up close. Smoothing these corners (or building the frames with MeshKit) would look more engineered. | VP003 |
| 2026-12-02 | The thick bow viewport (refraction, tint, Fresnel) and the floodlight backscatter in front of it were tuned only on software-rendered screenshots; check on a real GPU (the viewport shader samples the screen texture, so it also costs a copy pass). | VP003 |
| 2026-12-02 | The wet porch is open to the sea through the moon pool while the hull is at one atmosphere, separated only by a hinged door; physically it would need to be a pressure lock (same simplification as VP002). | VP003 |
| 2026-12-02 | The porch walkway between the moon-pool railing and the wall is about 0.75 m: walkable, but tight with the current capsule; walking straight along the curve slides against the rail. | VP003 |
| 2026-12-02 | Smoke thresholds were lowered for the compact rig (one viewport seat, 5 emergency lights, ≥ 8 displays, ≥ 15 interior lights). A scripted passage walk-through (doors, frames, trunk, porch, viewport platform) was run once from the scratchpad and is not part of the smoke test. | VP003 |
| 2026-12-03 | The handwritten notes use a system handwriting font (Ink Free / Segoe Print on Windows); elsewhere they fall back to DejaVu Sans. Packaging a licensed handwriting font would make them consistent. | VP004 |
| 2026-12-03 | Fan, plant, charm and reel motion was verified numerically in smoke only; screenshots cannot show it. Sway strength, draft and fan-gust coefficients (`ambient_motion.gd`) may want tuning after a hands-on look. | VP004 |
| 2026-12-03 | The cassette track is synthesized (procedural electric piano through a tape model, 90 s loop); a real recording could replace it via `custom/audio/interior/tape_loop.ogg`. Only one tape plays; the labelled cassettes are decoration. | VP004 |
| 2026-12-03 | The 100 m scenario has cold-water coral, sea pens and drifting kelp but no rooted kelp forest (kelp does not grow at 100 m in the light it would need). The whale and sixgill shark are scripted passes on a fixed path, without avoidance of the rig's light cones or reaction to the player. | VP004 |
| 2026-12-03 | Exterior life counts were raised (several hundred extra coral / pen / brittle-star meshes at 100 m and 1,500 m); start-up and frame rate on modest GPUs are untested. | VP004 |
| 2026-12-03 | The ROV and the diver collide only with the seabed height field and the rig (`Station.push_out`); rocks, reef mounds and coral are passed through. The tether's snag points come from a terrain check, not from geometry. | Operation 001 |
| 2026-12-03 | The diver and ROV cameras see the exterior layer only, so the rig's interior is not visible through the bow viewport from outside. | Operation 001 |
| 2026-12-03 | EMMA has no recorded voice: 103 fragments (2,740 characters, `docs/EMMA_VOCABULARY.md`) await the owner's approval of the ElevenLabs budget; meanwhile lines are subtitles with a reading-time placeholder. **Resolved in Operation 002** (127 fragments recorded). | Operation 001 |
| 2026-12-03 | The species catalogue has 16 entries (commission: about 12–15); Atolla also counts at site C. The minke whale and sixgill shark can only be documented during their rare passes. | Operation 001 |
| 2026-12-03 | The biosignature overlay's holographic look, its shimmer and the silent-running red light were tuned on software-rendered screenshots only. | Operation 001 |
| 2026-12-03 | Wildlife reactions are steering forces on schools and solos (flee from lit / noisy disturbers, drift toward a quiet rig); jellies and the scripted visitors only change timing and distance. | Operation 001 |
| 2026-12-03 | EMMA's recordings were checked only by measurement (duration per character, loudness, trimming); nobody has listened to them in this environment. A take that mispronounces a word can be replaced by deleting its raw take and rerunning `tools/emma` (cost: that fragment's characters). | Operation 002 |
| 2026-12-03 | The O001 vocabulary keys keep their original species names (`EMMA_Species_Herring` speaks "Japanese jack mackerel", journal ids `herring`, `cod`, ...); renaming the keys would need a save migration of journal ids. | Operation 002 |
| 2026-12-03 | The menu backdrop is a software-rendered (lavapipe) capture of the rig; a capture on real GPU hardware would look better. | Operation 002 |
| 2026-12-03 | Graphics presets were measured on the software renderer only (relative frame times); the owner's laptop is the real test. | Operation 002 |
| 2026-12-03 | The transport shuttle follows fixed Bézier paths without obstacle avoidance; at site C the path is not checked against the trench-edge terrain. | Operation 002 |
| 2026-12-03 | Topside office chatter reuses the existing radio / chatter recordings; there are no new Japanese voice lines (generation needs separate approval). | Operation 002 |
