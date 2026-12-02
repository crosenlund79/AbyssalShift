# Abyssal Shift

**Visual Prototype 001 — "Beneath the Surface".** A first-person walk through
Haldane Station, a small deep-sea research habitat at 612 m where one person
lives and works alone. Reality first, mystery second: a warm, cramped,
practical sanctuary surrounded by cold, enormous, mostly unknown darkness.

This is a visual and atmospheric prototype, not a production milestone: no
progression, economy, survival needs, crafting, combat or story.

<p align="center">
<img src="docs/screenshots/vp001/01_control_room.jpg" width="49%" alt="Control room">
<img src="docs/screenshots/vp001/12_exterior_station_overview.jpg" width="49%" alt="The station from outside">
<img src="docs/screenshots/vp001/05_moon_pool_rov.jpg" width="49%" alt="Moon pool and the tethered ROV">
<img src="docs/screenshots/vp001/10_blackout_control_room.jpg" width="49%" alt="Blackout: emergency lighting">
<img src="docs/screenshots/vp001/04_engineering_workshop.jpg" width="49%" alt="Engineering workshop">
<img src="docs/screenshots/vp001/15_exterior_drop_off.jpg" width="49%" alt="Fish over the drop-off">
</p>

All screenshots: `docs/screenshots/vp001/` (rendered with a software Vulkan
driver; colours and fog will differ somewhat on a real GPU).

## Play

Download the Windows x64 build from the latest **Windows build** run in the
Actions tab (artifact `AbyssalShift_VP001_Windows_x64_v<version>_<commit>`),
extract it and run `AbyssalShift.exe`. Click into the window to capture the
mouse.

| Key | |
|---|---|
| WASD, mouse | move, look (Shift: brisk walk) |
| E | interact, sit in an observation-dome chair, stand up |
| F | handheld torch |
| L | exterior floodlights on / off (also the switch on the dive-control console) |
| B | blackout demonstration (also the breaker on the console; again to restore early) |
| N | interior lights: normal / night / off (also a switch in the control room) |
| C | exterior inspection camera (WASD, Space/Ctrl or E/Q up/down, Shift fast, R lamp, C return) |
| F1 / F12 / Esc | key help / screenshot / release the mouse |

Things to find: the dive-control console (floodlights, breaker, camera
feed), the topside radio, the desk lamp in the quarters, the work lamp and
ballast valve in engineering, the ROV winch over the moon pool, the airlock
hatch and its pressure-test cycle, and the two chairs under the dome. Sit
there a while.

## The station

| Module | Contents |
|---|---|
| Hub | junction, lockers, status panel, signage |
| Control room (north) | dive-control console under the north porthole, ballast / life-support and comms consoles, CRT monitors (sonar sweep, waveforms, data, a live exterior camera feed), equipment racks, topside radio |
| Living quarters (west) | galley, table, shelf of books, desk with lamp, bunk, lockers, a plant |
| Airlock (west end) | inner hatch, sealed outer hatch, dive suit and helmet, status lamps |
| Engineering (east) | generator, horizontal pressure vessel, workbench and tool wall, spares rack, gas bottles, valve risers |
| Moon pool bay (east end) | open water at habitat pressure, winch gantry, the tethered research ROV |
| Observation dome (south) | glass hemisphere over the drop-off, two chairs, dim warm uplights |
| Exterior | legs, ballast spheres, floodlight masts, beacons, umbilicals, pipe run, sample baskets, junction box; a sediment shelf that falls away into a trench; rocks, sponges, sea pens, sea cucumbers, brittle stars, fish, jellyfish, marine snow |

Occasionally something very large passes beyond the reach of the lights.

## How it is built

Godot **4.7.2**, Forward+. Everything is generated at start-up from code (no
imported meshes or textures); the only packaged assets are the sounds.

- **Voxel technology reused from VoxelRacing** (`src/voxel/`): `VoxelGrid`,
  the face-culled `VoxelMesher` with baked per-vertex AO and quad-diagonal
  selection, the `Vox` hash / material ids and the `voxel_model` shader
  (vertex colour + AO, emissive kinds, bevel that fades with screen size).
  Change: the bevel is now **edge-aware** — flat runs of voxels read as one
  continuous panel, only real edges and colour seams get the chamfer — so
  sharp industrial geometry no longer looks like toy blocks.
- **Selective smoothing (new)**: `DensityGrid` (signed-distance shapes →
  density) and `SmoothMesher` (Surface Nets) turn chosen parts round —
  pressure vessels, pipes, cushions, the ROV's float, rocks, sea life,
  the silhouettes. `VoxModel` combines both in one prop: sharp voxels for
  consoles, racks, frames and furniture, smoothed shapes where things
  should be curved, and `smooth_cells()` smooths a model's own voxels of
  one material.
- **Procedural shells** (`src/world/shapes.gd`): pressure-hull tubes,
  vertical modules with door openings, decks, the dome, ring frames and
  swept pipes/cables, shaded with panel seams, rivets, grime, rust bleed and
  sediment dusting (`hull.gdshader`).
- **Lighting** (`src/lighting/lighting_director.gd`): volumetric fog with
  shadowed floodlight beams, negative fog volumes keeping the haze out of
  the hull, interior lights culled to the interior layer, reflection
  probes, SSR/SSAO/glow, CRT monitors, keyframed floodlight warm-up,
  interior modes, and the blackout sequence (breaker, flicker-out, fans
  spinning down, red emergency lighting, staged power restore).
- **Sound** (`src/audio/soundscape.gd`): positioned machinery and
  ventilation that follow mains power; hull-muffled ocean that opens up
  outside; random hull creaks, pings and pressure groans; rare distant
  calls; movement sounds tied to the silhouettes; topside radio calls with
  subtitles. All sounds resolve through `AssetResolver` (reused from
  VoxelRacing): drop files into `custom/audio/` (or next to the exported
  exe) to replace them without rebuilding.
- **Build**: `.github/workflows/windows-build.yml` (adapted from
  VoxelRacing's) exports `AbyssalShift.exe` on every push to `claude/**` /
  `main` and uploads it as an artifact.

## Sound credits

62 recordings generated with ElevenLabs for this prototype (sound effects
and two topside radio voices, processed to a radio band):
`tools/elevenlabs_generate.py`. Packaged as `assets/audio/**/template_*.ogg`.

## Verification

`godot --path . -- --smoke` builds the world and checks the key systems
(interaction points, lights, monitors, seats, terrain, every sound resolves,
custom-audio override precedence and invalid-file fallback, walking on the
deck, floodlight switching, blackout and restore, seating, the exterior
camera, a silhouette pass). `-- --shots=<dir>` renders the screenshot tour in
`docs/screenshots/vp001/`.

Development rules: `CLAUDE.md`, `docs/GODOT_CLAUDE_GUIDELINES.md`.
