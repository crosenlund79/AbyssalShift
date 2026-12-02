# Project Brief — Single design and task handoff record

This file **records** decisions and approvals for Abyssal Shift; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** Abyssal Shift
- **Godot version (pin minor, e.g. 4.x):** 4.7 (4.7.2-stable, Forward+), matching VoxelRacing
- **Premise / core player loop:** The player is the sole inhabitant and operator of a compact, mobile deep-sea research rig: operating, maintaining, repairing and upgrading it at increasingly challenging sites and depths (VP002). Not freeform base building; future progression uses engineered replacement / upgrade modules. VP003: every cubic metre of pressurised space is expensive — one compact pressure hull, no corridors, built-in fittings, a thick spherical bow viewport. Earlier (VP001): an isolated stationary research station. "Reality first. Mystery second." Atmospheric inspiration: The Abyss (1989) — believable industrial habitat, practical technology, oppressive exterior; no copyrighted assets.
- **Perspective / art direction:** First person. Grounded, detailed, slightly stylised industrial environment (not Minecraft, not cartoon, not generic sci-fi). Voxel technology where it suits (smoothing for organic / curved forms), combined with conventional meshes and detailed materials (VP002). Lighting is fundamental: warm interior vs cold, dark exterior.
- **Confirmed mechanics and constraints:** Basic movement and mouse look, interaction, seating at the observation viewport (one seat since VP003), interior / exterior lighting controls incl. blackout demo, inspecting the ROV and engineering equipment, a prototype depth selector (A 100 m, B 1,500 m, C 10,935 m), optional exterior inspection camera. ElevenLabs audio: VP001 ceiling 15,000 credits; no renewed allowance assumed for VP002 (VP002 used 1,078 within the original ceiling); VP003: no additional paid assets (user instruction).
- **Explicitly out of scope:** Research gameplay / economics, assignment progression, rig piloting / relocation, freeform base construction, functional module purchasing / upgrading, full ROV piloting or tether physics, survival needs, combat, narrative campaigns, monsters or aliens, scripted jump scares, comprehensive automated testing.
- **Existing modules / boundaries:** `src/render` (MeshKit, Mats, surface / LCD shaders, DisplayPanel, Displays, RigData), `src/rig` (Station = the rig builder, RigProps equipment library incl. VP003 built-in fittings), `src/voxel` (voxel grid, sharp mesher, density grid, Surface Nets smoothing, VoxModel), `src/world` (Scenario, shapes, seabed, marine life, ocean events), `src/lighting` (LightingDirector), `src/audio` (Soundscape), `src/assets` (AssetResolver), `src/player` (Player, InspectionCamera), `src/ui` (Hud), `src/main` (Main: wiring, input, scenarios, smoke and screenshot modes). No autoloads.
- **Testing framework (GUT or GdUnit4) and commands:** Not adopted for VP001 (user asked for essential smoke and build verification only). Smoke: `godot --path . -- --smoke`; screenshots: `godot --path . -- --shots=<dir>`.
- **Target platforms:** Windows x64 (GitHub Actions builds approved by the user for VP001, VP002 and VP003).
- **Asset override notes:** Runtime `custom/audio/` overrides implemented (AssetResolver); all graphics are procedural, so there are no graphic files to override in VP001.

## Current approved development objective

**Status: Delivered for review (2026-12-02).**

- **User approval (reference / summary):** User message 2026-12-02, "ABYSSAL SHIFT — Visual Prototype 003 — Every Cubic Metre": compress the VP002 rig (every cubic metre of pressurised space is expensive): smaller interior and exterior, no corridors, combined compartments, built-in industrial fittings, curved pressure-hull geometry; a pressure-resistant spherical observation viewport (thick material, heavy rings, seals, distortion, visible thickness, inspection markings) that remains the signature seat; a coherent exterior the interior plausibly fits inside. Preserve VP002 fidelity, audio, lighting, atmosphere, controls and the three depth scenarios.
- **Objective (one by default):** VP003 "Every Cubic Metre" visual prototype.
- **In scope:** Interior compression; bow viewport; exterior consistency (keep ROV facilities, floodlights, airlock / diver hatch, module mounting points); Windows x64 build via GitHub Actions; representative interior and exterior screenshots; concise change summary; download link.
- **Out of scope:** Additional paid ElevenLabs assets (none generated); new gameplay, research, progression, relocation or construction systems; see "Explicitly out of scope" above.
- **Acceptance criteria / done when:** The user's hands-on playtest (primary); Windows x64 build from GitHub Actions; interior / exterior screenshots; summary; clickable download link.
- **Relevant module tests:** Built-in smoke mode (`-- --smoke`), thresholds adjusted to the compact rig (one viewport seat).
- **Relevant integration/manual checks:** Screenshot tour (`-- --shots=<dir>`); the user's play-through on Windows hardware.
- **Baseline:** VP002 preserved at commit `2b9bacb` with build artifact `AbyssalShift_VP002_Windows_x64_v0.2.0_2b9bacb` (run 46935017582); VP001 at `bb9db24`. Tag pushes are refused from this environment; tag locally with `git tag stable-vp002 2b9bacb` if wanted.

## Proposals awaiting user approval

None. Keep proposals clearly separate from confirmed decisions and active work. Do not promote them to tasks automatically.
