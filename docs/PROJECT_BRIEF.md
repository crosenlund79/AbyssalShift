# Project Brief — Single design and task handoff record

This file **records** decisions and approvals for Abyssal Shift; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** Abyssal Shift
- **Godot version (pin minor, e.g. 4.x):** 4.7 (4.7.2-stable, Forward+), matching VoxelRacing
- **Premise / core player loop:** The player is the sole inhabitant and operator of a compact, mobile deep-sea research rig: operating, maintaining, repairing and upgrading it at increasingly challenging sites and depths (VP002). Not freeform base building; future progression uses engineered replacement / upgrade modules. VP004: the rig is somebody's home — industrial but personal, a little messy, solitary but warm inside, oppressive outside; the operator is a loner, not a caricature. VP003: every cubic metre of pressurised space is expensive — one compact pressure hull, no corridors, built-in fittings, a thick spherical bow viewport. Earlier (VP001): an isolated stationary research station. "Reality first. Mystery second." Atmospheric inspiration: The Abyss (1989) — believable industrial habitat, practical technology, oppressive exterior; no copyrighted assets.
- **Perspective / art direction:** First person. Grounded, detailed, slightly stylised industrial environment (not Minecraft, not cartoon, not generic sci-fi). Voxel technology where it suits (smoothing for organic / curved forms), combined with conventional meshes and detailed materials (VP002). Lighting is fundamental: warm interior vs cold, dark exterior.
- **Confirmed mechanics and constraints:** Basic movement and mouse look, interaction, seating at the observation viewport (one seat since VP003), interior / exterior lighting controls incl. blackout demo, inspecting the ROV and engineering equipment, a prototype depth selector (A 100 m, B 1,500 m, C 10,935 m), optional exterior inspection camera. ElevenLabs audio: VP001 ceiling 15,000 credits; no renewed allowance assumed for VP002 (VP002 used 1,078 within the original ceiling); VP003: no additional paid assets (user instruction); VP004: none unless truly necessary (none generated).
- **Explicitly out of scope:** Research gameplay / economics, assignment progression, rig piloting / relocation, freeform base construction, functional module purchasing / upgrading, full ROV piloting or tether physics, survival needs, combat, narrative campaigns, monsters or aliens, scripted jump scares, comprehensive automated testing.
- **Existing modules / boundaries:** `src/render` (MeshKit, Mats, surface / LCD shaders, DisplayPanel, Displays, RigData), `src/rig` (Station = the rig builder, RigProps equipment library incl. VP003 built-in fittings), `src/voxel` (voxel grid, sharp mesher, density grid, Surface Nets smoothing, VoxModel), `src/world` (Scenario, shapes, seabed, marine life, ocean events), `src/lighting` (LightingDirector), `src/audio` (Soundscape), `src/assets` (AssetResolver), `src/player` (Player, InspectionCamera), `src/ui` (Hud), `src/main` (Main: wiring, input, scenarios, smoke and screenshot modes). No autoloads.
- **Testing framework (GUT or GdUnit4) and commands:** Not adopted for VP001 (user asked for essential smoke and build verification only). Smoke: `godot --path . -- --smoke`; screenshots: `godot --path . -- --shots=<dir>`.
- **Target platforms:** Windows x64 (GitHub Actions builds approved by the user for VP001, VP002 and VP003).
- **Asset override notes:** Runtime `custom/audio/` overrides implemented (AssetResolver); all graphics are procedural, so there are no graphic files to override in VP001.

## Current approved development objective

**Status: Delivered for review (2026-12-03).**

- **User approval (reference / summary):** User message 2026-12-03, "ABYSSAL SHIFT — Visual Prototype 004 — Make the Rig Feel Lived In": personalise the interior (industrial but personal, functional but a little messy, solitary but warm) with believable belongings and signs of routine (trinkets near the windows, moderate clutter, a tape player if convincing, books, mugs, notes, boxes, clothing, slippers, a fluffy bunny on the bed), small believable motion (a fan, plant leaves in its airflow, swaying hanging objects, devices that feel operational), and a slight but meaningful exterior overhaul (more depth-appropriate plants, fish and larger creatures: richer shallow, sparser and stranger deep, never a cheerful aquarium). Preserve atmosphere, lighting, audio, controls, the compact identity and the inside-safe / outside-danger feeling; only add what can be made well.
- **Objective (one by default):** VP004 "Make the Rig Feel Lived In" visual prototype.
- **In scope:** Personal props in the dome, quarters, control and workshop; ambient motion (fan, airflow, pendulum charms, plant sway, cassette reels, clock); a playable cassette; depth-appropriate exterior flora and fauna incl. one rare large visitor at 100 m and 1,500 m; Windows x64 build via GitHub Actions; interior and exterior screenshots; summary with compromises; download link.
- **Out of scope:** Research, economy, survival, stress, ROV gameplay, modules, narrative events, voice, major UI; additional paid ElevenLabs assets unless truly necessary (none generated: the cassette track is synthesized).
- **Acceptance criteria / done when:** The user's hands-on playtest ("someone actually lives here"; the ocean more alive but still unsettling); Windows x64 build from GitHub Actions; screenshots; summary; clickable download link.
- **Relevant module tests:** Built-in smoke mode (`-- --smoke`), extended with fan / blackout coast-down, charm motion, plant, clock, cassette and reels, tape audio resolution, and life / visitor per depth.
- **Relevant integration/manual checks:** Screenshot tour (`-- --shots=<dir>`); the user's play-through on Windows hardware (motion is only visible in play).
- **Baseline:** VP003 preserved at commit `0c22ab9` with build artifact `AbyssalShift_VP003_Windows_x64_v0.3.0_0c22ab9` (run 46970466491); VP002 at `2b9bacb`; VP001 at `bb9db24`. Tag pushes are refused from this environment; tag locally with `git tag stable-vp003 0c22ab9` if wanted.

## Proposals awaiting user approval

None. Keep proposals clearly separate from confirmed decisions and active work. Do not promote them to tasks automatically.
