# Project Brief — Single design and task handoff record

This file **records** decisions and approvals for Abyssal Shift; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** Abyssal Shift
- **Godot version (pin minor, e.g. 4.x):** 4.7 (4.7.2-stable, Forward+), matching VoxelRacing
- **Premise / core player loop:** The player lives and works alone in an isolated deep-sea research station. "Reality first. Mystery second." Atmospheric inspiration: The Abyss (1989) — believable industrial habitat, practical technology, oppressive exterior; no copyrighted assets.
- **Perspective / art direction:** First person. Grounded, detailed industrial interiors built with the VoxelRacing voxel technology (smoothing where organic/curved, sharp industrial geometry elsewhere; no blocky look). Lighting is fundamental: warm interior vs cold, dark exterior.
- **Confirmed mechanics and constraints:** Basic movement, interaction, seating at the observation dome, lighting controls (incl. exterior floodlight blackout demo), optional exterior inspection camera. ElevenLabs audio within a 15,000-credit ceiling.
- **Explicitly out of scope:** Research progression, economics, survival needs, crafting, complex equipment simulation, combat, narrative campaign; explicit monsters or aliens; comprehensive automated testing.
- **Existing modules / boundaries:** `src/voxel` (voxel grid, sharp mesher, density grid, Surface Nets smoothing, VoxModel), `src/world` (shapes, props, station, seabed, marine life, silhouettes), `src/lighting` (LightingDirector), `src/audio` (Soundscape), `src/assets` (AssetResolver), `src/player` (Player, InspectionCamera), `src/ui` (Hud), `src/main` (Main: wiring, input, smoke and screenshot modes). No autoloads.
- **Testing framework (GUT or GdUnit4) and commands:** Not adopted for VP001 (user asked for essential smoke and build verification only). Smoke: `godot --path . -- --smoke`; screenshots: `godot --path . -- --shots=<dir>`.
- **Target platforms:** Windows x64 (GitHub Actions build approved by the user for VP001).
- **Asset override notes:** Runtime `custom/audio/` overrides implemented (AssetResolver); all graphics are procedural, so there are no graphic files to override in VP001.

## Current approved development objective

**Status: Delivered for review (2026-12-02).**

- **User approval (reference / summary):** User message 2026-12-02, "ABYSSAL SHIFT — Visual Prototype 001 — Beneath the Surface", authorising the prototype, autonomous technical/artistic decisions, up to 15,000 ElevenLabs credits, and a Windows x64 build via GitHub Actions.
- **Objective (one by default):** A small, convincing, freely explorable first-person deep-sea station prototype with extensive lighting and spatial audio.
- **In scope:** Control room, observation dome with seating, living area, engineering workshop, ROV docking with tethered vehicle, airlock and exterior infrastructure; seabed, particles, marine life, darkness; rare unidentified silhouettes; floodlights, scattering, emergency lighting and blackout demo; ElevenLabs sound; inspection camera; screenshots, reuse summary, credit report, build link.
- **Out of scope:** See "Explicitly out of scope" above.
- **Acceptance criteria / done when:** Playable Windows x64 build from GitHub Actions; screenshots; concise reuse summary; actual ElevenLabs credit consumption; clickable download link.
- **Relevant module tests:** Built-in smoke mode (`-- --smoke`).
- **Relevant integration/manual checks:** Screenshot tour (`-- --shots=<dir>`); look-and-feel of lighting and audio needs the user's own play-through on Windows hardware.

## Proposals awaiting user approval

None. Keep proposals clearly separate from confirmed decisions and active work. Do not promote them to tasks automatically.
