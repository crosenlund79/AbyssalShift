# Abyssal Shift

**Visual Prototype 002 — "Into the Depths".** MRV-1 *Haldane* is a compact,
mobile deep-sea research rig. You are its only inhabitant and operator: you
live in it, run its laboratory and its ROV, keep its machinery alive, and
the rig is lowered to ever more hostile sites. Reality first, mystery
second; horror through vulnerability, never monsters.

This is a visual and atmospheric prototype. Assignments, progression,
relocation, construction, ROV piloting, survival needs, combat and story are
deliberately not implemented. The VP001 station prototype is preserved at
commit `bb9db24` (and its Windows build).

<p align="center">
<img src="docs/screenshots/vp002/01_control_room.jpg" width="49%" alt="Control room looking into the observation dome">
<img src="docs/screenshots/vp002/20_dome_B_deep_ocean.jpg" width="49%" alt="Observation dome at 1,500 m">
<img src="docs/screenshots/vp002/05_microscope_bench.jpg" width="49%" alt="Laboratory bench">
<img src="docs/screenshots/vp002/30_exterior_overview_B.jpg" width="49%" alt="The rig from outside">
</p>

All screenshots: `docs/screenshots/vp002/` (software-rendered; colours, fog
and shadows will differ somewhat on a real GPU).

## Play

Download the Windows x64 build from the latest **Windows build** run in the
Actions tab (artifact `AbyssalShift_VP002_Windows_x64_v<version>_<commit>`),
extract it and run `AbyssalShift.exe`. Click into the window to capture the
mouse.

| Key | |
|---|---|
| WASD, mouse | move, look (Shift: brisk walk) |
| E | interact, sit beneath the observation dome, stand up |
| F | handheld torch |
| L / B / N | exterior floodlights / blackout demonstration / interior lights |
| 1 / 2 / 3 | depth: continental shelf 100 m / deep ocean 1,500 m / Challenger Deep 10,935 m (also the selector on the nav console) |
| C | exterior inspection camera (WASD, Space/Ctrl, Shift fast, R lamp, C return) |
| F1 / F12 / Esc | key help / screenshot / release the mouse |

## The rig

Forward: **laboratory** (wet bench with microscope, centrifuge and
spectrometer, -80 °C sample freezer, specimen shelving with sediment cores),
**control room** (ROV pilot station with hand controllers and camera /
telemetry / sonar displays, communications and rig-systems station, navigation
and depth station, 19" equipment rack), opening into the **observation dome**
(3.6 m acrylic hemisphere on a bolted flange with box-section frames, two
reclining chairs, a side table with a reading lamp). Centre: the **node** with
the escape trunk, dive gear and the **diver lock** to port. Starboard: the
**ROV hangar** — moon pool, TMS winch on a gantry, ROV *TETHYS* on its tether,
HPU, spare thruster. Aft: **quarters** (bunk with curtain and reading lamp,
galley with espresso machine, dinette, locker, a pin board with a calendar,
photos and a child's drawing) and **engineering** (switchboard DB-1..3 with
lockout, maintenance bench and tool wall, seawater pump skid, CO2 scrubber,
battery bank).

Outside: syntactic-foam buoyancy, a skid frame on four hydraulic landing legs,
six ducted thrusters, nine pan-tilt floodlights, a forward multibeam sonar, a
comms mast (acoustic modem, USBL, strobe), cable harnesses, an ROV docking
guide under the moon pool, and **four standardised module bays** (a sampling
module and an auxiliary battery fitted, two free) for future engineered
replacement and upgrade modules.

## Three depths

| | A — Continental shelf, 100 m | B — Deep ocean, 1,500 m | C — Challenger Deep, 10,935 m |
|---|---|---|---|
| Light | filtered daylight from above, caustics on the sand, teal water | none but the rig's | absolute darkness, rare bioluminescence |
| Terrain | rippled sand, low rocky reef | sediment plain falling into a trench | pale ooze between trench walls that climb out of the light |
| Life | fish schools, groupers, sponges, sea fans, anemones, starfish | rattails, glowing jellyfish, glass sponges, sea pens | amphipod swarms, hadal snailfish, holothurians, xenophyophores |
| Unknown | large shapes passing in the haze | silhouettes beyond the lights | flashes in the dark; something knocking, far off |
| Sound | reef crackle, a distant ship, whale song, quiet hull | VP001 soundscape | deep hull resonance, frequent settling ticks, muffled ocean, degraded acoustic radio link |

## How it is built

Godot **4.7.2**, Forward+. Everything is generated from code at start-up
(about 3 s); the only packaged assets are sounds.

- **New: conventional procedural modelling** (`src/render/mesh_kit.gd`):
  bevelled boxes with true rounded edges, lathed parts, chamfered cylinders,
  swept tubes and sagging cables, screw / bolt heads, hinges, knobs, toggles,
  lit buttons, gauges, louvred grilles. One physically based surface shader
  (`surface.gdshader`) gives painted steel with worn edges, brushed metal,
  chrome, cast metal, rubber, plastic, fabric, leather, laminate, paper and
  emissive finishes. `src/rig/rig_props.gd` builds ~50 pieces of equipment and
  furniture with it, with legible Label3D markings.
- **Live displays** (`src/render/display_panel.gd`, `displays.gd`): every
  screen is a 2D UI rendered into its own viewport — sonar PPI with contacts,
  ROV telemetry, ROV camera feed from a real exterior camera, acoustic comms
  with a message log, power / life-support diagnostics that react to the
  blackout, bathymetry, spectral analysis, depth / pressure, hull strain.
- **Reused from VoxelRacing / VP001**: `VoxelGrid` + face-culled
  `VoxelMesher` (bulkheads), selective smoothing (`DensityGrid` +
  `SmoothMesher`: rocks, sea life, the silhouettes), procedural hull shells,
  `AssetResolver` (custom/audio overrides), the lighting director, the
  soundscape and the Windows build workflow.
- **Depth scenarios** (`src/world/scenario.gd`): water scattering, visibility,
  ambient and daylight, terrain, life, events and sound per depth.
- **The unknown** (`src/world/silhouettes.gd`): rare passes beyond the lights,
  sediment puffs, a shape crossing a beam, bioluminescent flashes.

## Sound credits

ElevenLabs recordings made for this prototype (`tools/elevenlabs_generate.py`,
usage in `tools/elevenlabs_usage.log`): 62 for VP001 (2,872 credits) and 22
for VP002 (1,078 credits): reef, distant ship, whale song, fish school, hadal
hull resonance and settling ticks, distant knocks, sediment against the hull,
centrifuge, espresso machine, ROV servo and thrusters.

## Verification

`godot --path . -- --smoke` builds the rig, checks interaction points,
lights, displays, every sound, the custom-audio override contract, the FPS
controls (real input events), floodlights, blackout and restore, seating, the
inspection camera, the ROV, all three depth scenarios and the ocean events.
`-- --shots=<dir>` renders the screenshot tour.

Development rules: `CLAUDE.md`, `docs/GODOT_CLAUDE_GUIDELINES.md`.
