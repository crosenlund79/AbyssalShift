# Abyssal Shift

**Visual Prototype 004 — "Make the Rig Feel Lived In".** MRV-1 *Haldane* is a
compact, mobile deep-sea research rig. You are its only inhabitant and
operator: you live in it, run its laboratory and its ROV, keep its machinery
alive, and the rig is lowered to ever more hostile sites. Reality first,
mystery second; horror through vulnerability, never monsters.

VP004 makes the compact VP003 rig somebody's home: a knitted throw, a mug
and a sightings log at the bow viewport, charms on a cord across the window,
a toy rabbit on the bunk, slippers, fairy lights, a hoodie on a hook, a clip
fan that sways the hanging pothos and the charms, a ship's clock, a cassette
player with a hand-labelled tape (E to play), sticky notes, a tool left out.
Outside, the 100 m shelf gains cold-water coral, sea pens, rays, more
schools, drifting kelp and a passing whale; 1,500 m gains glass sponges,
bamboo coral, sea lilies, grenadiers and a slow sixgill shark; the trench
stays almost empty.

VP003 compressed the VP002 rig into **one 3.0 m pressure hull**, 11 m long,
with no corridors and a **thick, bolted spherical viewport** in the bow.

This is a visual and atmospheric prototype. Assignments, progression,
relocation, construction, ROV piloting, survival needs, combat and story are
deliberately not implemented. Earlier prototypes are preserved at commits
`bb9db24` (VP001), `2b9bacb` (VP002) and `0c22ab9` (VP003), each with its
Windows build.

<p align="center">
<img src="docs/screenshots/vp004/14_quarters_bunny.jpg" width="49%" alt="The bunk with the toy rabbit, slippers and crates">
<img src="docs/screenshots/vp004/18_dome_couch.jpg" width="49%" alt="The couch at the bow viewport with throw, mug and thermos">
<img src="docs/screenshots/vp004/17_tape_deck.jpg" width="49%" alt="Cassette player and the hanging pothos">
<img src="docs/screenshots/vp004/20_dome_A_continental_shelf.jpg" width="49%" alt="The bow viewport at 100 m">
</p>

All screenshots: `docs/screenshots/vp004/` (earlier: `vp003/`) (software-rendered; colours, fog
and shadows will differ somewhat on a real GPU).

## Play

Download the Windows x64 build from the latest **Windows build** run in the
Actions tab (artifact `AbyssalShift_VP004_Windows_x64_v<version>_<commit>`),
extract it and run `AbyssalShift.exe`. Click into the window to capture the
mouse.

| Key | |
|---|---|
| WASD, mouse | move, look (Shift: brisk walk) |
| E | interact, sit at the bow viewport, stand up, play / stop the cassette |
| F | handheld torch |
| L / B / N | exterior floodlights / blackout demonstration / interior lights |
| 1 / 2 / 3 | depth: continental shelf 100 m / deep ocean 1,500 m / Challenger Deep 10,935 m (also the selector on the systems console) |
| C | exterior inspection camera (WASD, Space/Ctrl, Shift fast, R lamp, C return) |
| F1 / F12 / Esc | key help / screenshot / release the mouse |

## The rig

One horizontal pressure hull (1.5 m inner radius, hemispherical aft end cap)
divided by deep **web frames** and a watertight bulkhead, from bow to stern:

- **Observation sphere** — the signature: a 200 mm sapphire-PMMA laminate
  hemisphere (1.35 m inner radius) seated on the hull's end flange and
  clamped by a heavy retaining ring with 36 studs, seals, gussets, witness
  marks and an inspection placard. It refracts and reflects like thick
  acrylic, shows its thickness at the rim, and is lit by a dim warm cove.
  One reclining couch on a pedestal, a knee rail, a gooseneck reading light.
- **Control station** — two built-in consoles facing each other across the
  aisle: ROV pilot (camera, telemetry, sonar, hand controllers) and systems
  (comms, diagnostics, navigation, depth, main breaker).
- **Wet lab** — one integrated bench: freezer drawers, microscope,
  instruments, specimen jars, utility rail; curved overhead lockers.
- **Living** — a bunk recessed into the hull (drawers, curtain, shelf,
  reading lamp), a compact galley with espresso machine, a hinged fold-down
  table with a wall jump seat, the personal pin board.
- **Engineering** (behind the watertight door) — the switchboard, a fold-down
  work bench with tool board and laptop, the CO2 scrubber, the escape trunk
  ladder, and the battery bank under an open deck hatch.

The overhead carries the ventilation duct and cable tray along the hull's
curve. A short starboard trunk with a hinged steel door leads to the **wet
porch**: a moon pool with the ROV *TETHYS*, its winch on a gantry, dive gear
and the diver hatch.

Outside, the vehicle is sized to what it contains: syntactic foam on saddles
over the hull, a skid frame on four landing legs, six thrusters, nine
pan-tilt floodlights, a bow sonar under the viewport, the escape trunk, a
comms mast, and **four standardised module bays** (sampler and auxiliary
battery fitted, two free) for future replacement / upgrade modules.

## Three depths

| | A — Continental shelf, 100 m | B — Deep ocean, 1,500 m | C — Challenger Deep, 10,935 m |
|---|---|---|---|
| Light | filtered daylight from above, caustics on the sand, teal water | none but the rig's | absolute darkness, rare bioluminescence |
| Terrain | rippled sand, low rocky reef | sediment plain falling into a trench | pale ooze between trench walls that climb out of the light |
| Life | herring and saithe schools, cod, redfish, rays, jellyfish, drifting kelp; cold-water coral, sea pens, sponges, anemones, brittle stars; a passing whale | small schools, grenadiers, glowing jellyfish; glass sponges, bamboo coral, sea lilies, sea pens; a slow sixgill shark | amphipod swarms, hadal snailfish, holothurians, xenophyophores |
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
- **New in VP003**: built-in fittings that follow the hull's curve
  (`rig_props.gd`, "VP003 compact fittings": consoles with leaning risers,
  hull-recessed bunk, galley, fold-down table and bench, lab bench,
  switchboard, open battery hatch, escape ladder); a thick-viewport shader
  (`src/world/shaders/viewport.gdshader`: refraction of what lies behind,
  Fresnel reflection, a tinted path through the laminate and a visible rim);
  a box clip in the hull shader where the trunk passes through both skins.
- **New in VP004**: `src/rig/personal_props.gd` (the operator's belongings,
  handwritten labels in a system handwriting font) and
  `src/rig/ambient_motion.gd` (the fan's spin and oscillation, an airflow
  cone, damped pendulums for the hanging charms, vertex sway of the plant in
  the surface shader, cassette reels, a clock on UTC). The fan coasts down in
  a blackout and the charms settle. Seabed (`seabed.gd`) adds branching
  coral, sea pens, brittle stars, glass sponges, bamboo coral and sea lilies
  that bend in a slow current; marine life (`marine_life.gd`) adds rays,
  grenadiers, drifting kelp and one rare large visitor per depth (whale at
  100 m, sixgill shark at 1,500 m) with its own sound cue.
- **Live displays** (`src/render/display_panel.gd`, `displays.gd`): every
  screen is a 2D UI rendered into its own viewport — sonar PPI with contacts,
  ROV telemetry, ROV camera feed from a real exterior camera, acoustic comms
  with a message log, power / life-support diagnostics that react to the
  blackout, bathymetry, spectral analysis, depth / pressure, hull strain.
- **Reused from VoxelRacing / VP001**: `VoxelGrid` + face-culled
  `VoxelMesher` (web frames and bulkheads), selective smoothing (`DensityGrid` +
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
for VP002 (1,078 credits); VP003 and VP004 reuse them and generated none: reef, distant ship, whale song, fish school, hadal
hull resonance and settling ticks, distant knocks, sediment against the hull,
centrifuge, espresso machine, ROV servo and thrusters. The cassette music
(`assets/audio/interior/template_tape_loop_1.ogg`) is synthesized for VP004
(no ElevenLabs credits); replace it with your own via
`custom/audio/interior/tape_loop.ogg`.

## Verification

`godot --path . -- --smoke` builds the rig, checks interaction points,
lights, displays, the viewport seat, every sound, the custom-audio override contract, the FPS
controls (real input events), floodlights, blackout and restore, seating, the
inspection camera, the ROV, all three depth scenarios and the ocean events,
and (VP004) the fan and its blackout coast-down, moving charms, plant, clock,
the cassette and its reels, and the life and large visitor at each depth.
`-- --shots=<dir>` renders the screenshot tour.

Development rules: `CLAUDE.md`, `docs/GODOT_CLAUDE_GUIDELINES.md`.
