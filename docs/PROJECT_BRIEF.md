# Project Brief — Single design and task handoff record

This file **records** decisions and approvals for Abyssal Shift; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** Abyssal Shift
- **Godot version (pin minor, e.g. 4.x):** 4.7 (4.7.2-stable, Forward+), matching VoxelRacing
- **Premise / core player loop:** The player is the sole inhabitant and operator of a compact, mobile deep-sea research rig: operating, maintaining, repairing and upgrading it at increasingly challenging sites and depths (VP002). Not freeform base building; future progression uses engineered replacement / upgrade modules. Earlier (VP001): an isolated stationary research station. "Reality first. Mystery second." Atmospheric inspiration: The Abyss (1989) — believable industrial habitat, practical technology, oppressive exterior; no copyrighted assets.
- **Perspective / art direction:** First person. Grounded, detailed, slightly stylised industrial environment (not Minecraft, not cartoon, not generic sci-fi). Voxel technology where it suits (smoothing for organic / curved forms), combined with conventional meshes and detailed materials (VP002). Lighting is fundamental: warm interior vs cold, dark exterior.
- **Confirmed mechanics and constraints:** Basic movement and mouse look, interaction, seating beneath the observation dome, interior / exterior lighting controls incl. blackout demo, inspecting the ROV and engineering equipment, a prototype depth selector (A 100 m, B 1,500 m, C 10,935 m), optional exterior inspection camera. ElevenLabs audio: VP001 ceiling 15,000 credits; no renewed allowance assumed for VP002 (VP002 used 1,078 within the original ceiling).
- **Explicitly out of scope:** Research gameplay / economics, assignment progression, rig piloting / relocation, freeform base construction, functional module purchasing / upgrading, full ROV piloting or tether physics, survival needs, combat, narrative campaigns, monsters or aliens, scripted jump scares, comprehensive automated testing.
- **Existing modules / boundaries:** `src/render` (MeshKit, Mats, surface / LCD shaders, DisplayPanel, Displays, RigData), `src/rig` (Station = the rig builder, RigProps equipment library), `src/voxel` (voxel grid, sharp mesher, density grid, Surface Nets smoothing, VoxModel), `src/world` (Scenario, shapes, seabed, marine life, ocean events), `src/lighting` (LightingDirector), `src/audio` (Soundscape), `src/assets` (AssetResolver), `src/player` (Player, InspectionCamera), `src/ui` (Hud), `src/main` (Main: wiring, input, scenarios, smoke and screenshot modes). No autoloads.
- **Testing framework (GUT or GdUnit4) and commands:** Not adopted for VP001 (user asked for essential smoke and build verification only). Smoke: `godot --path . -- --smoke`; screenshots: `godot --path . -- --shots=<dir>`.
- **Target platforms:** Windows x64 (GitHub Actions builds approved by the user for VP001 and VP002).
- **Asset override notes:** Runtime `custom/audio/` overrides implemented (AssetResolver); all graphics are procedural, so there are no graphic files to override in VP001.

## Current approved development objective

**Status: Delivered for review (2026-12-02).**

- **User approval (reference / summary):** User message 2026-12-02, "ABYSSAL SHIFT — Visual Prototype 002 — Into the Depths": redesign as a compact mobile research rig with substantially higher graphical fidelity; three depth scenarios; depth-aware audio; rare unknown events; prototype interactions; Windows x64 build via GitHub Actions; autonomous technical / artistic decisions within scope.
- **Objective (one by default):** VP002 "Into the Depths" visual prototype.
- **In scope:** Observation dome (signature location), control room, research laboratory, engineering workshop, personal quarters, ROV facilities, external infrastructure; convincing equipment and materials; lighting; depth scenarios A / B / C with selector; audio depth; unknown events; screenshots incl. dome at all depths; reuse / limitations summary; ElevenLabs consumption; build link.
- **Out of scope:** See "Explicitly out of scope" above.
- **Acceptance criteria / done when:** The user's hands-on experience (primary); Windows x64 build from GitHub Actions; representative interior / exterior screenshots and dome screenshots at all three depths; summary; credit report; clickable download link.
- **Relevant module tests:** Built-in smoke mode (`-- --smoke`).
- **Relevant integration/manual checks:** Screenshot tour (`-- --shots=<dir>`); the user's play-through on Windows hardware for look, feel and performance.
- **Baseline:** VP001 preserved at commit `bb9db24` (tag push not permitted from this environment; tag locally with `git tag stable-vp001 bb9db24` if wanted).

## Proposals awaiting user approval

None. Keep proposals clearly separate from confirmed decisions and active work. Do not promote them to tasks automatically.
