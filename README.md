# Abyssal Shift

> **Working baseline:** this branch, `claude/consolidated-baseline`, is the
> authoritative version for all further work (Operation 002 "A Purpose
> Beneath" + the Poly Haven integration + the consolidated asset commission,
> 2026-12-08). See `docs/PROJECT_BRIEF.md`.

**Operation 001 — "First Research Shift".** MRV-1 *Haldane* is a compact,
mobile deep-sea research rig. You are its only inhabitant and operator: you
live in it, run its laboratory and its ROV, keep its machinery alive, and the
rig is lowered to ever more hostile sites. Reality first, mystery second;
horror through vulnerability, never monsters.

Operation 001 turns the visual prototypes into a first playable research
shift:

- **A shift with a clock.** Main menu (New Shift at a chosen site, Continue,
  Quit), game time at 1:10 on the onboard clocks, one autosave (with a
  warning before a new shift overwrites it), an operating manual, a systems
  overview (Tab) and inspection panels for each piece of equipment.
- **Three sites:** A — continental shelf, 100 m; B — deep ocean, 1,500 m;
  C — abyssal plain, 5,940 m, with manganese nodules and a trench edge to
  starboard.
- **Power you depend on.** Primary, supplemental and emergency reserves. At
  100 m a solar platform feeds the rig; at B and C a seabed heat exchanger
  sits over a dim hydrothermal fracture with a thermal feed tether. A
  playtest switch on the power panel disconnects supplemental power.
- **Wear and tear.** Equipment wears while it runs; service it, or order a
  replacement and wait for the delivery. The CO2 scrubber keeps the air
  breathable.
- **ROV operations.** Launch the ROV from the pilot station, fly it on its
  full-screen camera feed (lights, zoom), take samples with the manipulator,
  and bring it home. 150 m of tether, 6,500 m depth rating. The tether is an
  approximation: every few seconds the rig checks the terrain under it, rock
  records a snag point, and descending past a snag raises the risk — warning,
  damage, then the tether parts and the vehicle is lost (a free replacement
  is delivered). Backing up to a snag clears it. The cable is drawn as a
  sagging curve through its snag points.
- **Diving** at the 100 m site, from the diver hatch on the wet porch.
- **Research journal** (J): 16 species across the three sites, documented
  (Q) from the dome seat, through the ROV camera or while diving. Each
  sighting saves a real photograph; returned samples go to the sample log.
- **Biosignature overlay** (H, seated at the dome): a shimmer, then a
  holographic thermal highlight of living things — only through the dome
  glass. About 90 s of reserve, recharging only on supplemental power.
- **Wildlife that notices you.** Fish shy away from floodlights, movement
  and noise and come closer when the rig is quiet; density, encounters and
  activity are configurable per site.
- **Silent running** (Z): floodlights off, red interior light, quieter
  machinery. Animals approach.
- **EMMA**, the rig's assistant: event-driven announcements assembled from
  103 prerecorded fragments (`docs/EMMA_VOCABULARY.md`) with priorities and
  cooldowns, greetings on start and resume, and on the low-power circuit a
  spoken "AI assistant offline." every five minutes. Conventional alarms are
  independent of her. **No voice has been recorded yet** — each line appears
  as a subtitle until approved recordings are dropped in.

Tuning values live in `config/operation.cfg` (next to the exe in a build).
Economy, weather, topside communications, survival needs, relocation and
modules are deliberately not implemented. Earlier prototypes are preserved
at commits `bb9db24` (VP001), `2b9bacb` (VP002), `0c22ab9` (VP003) and
`7185042` (VP004), each with its Windows build.

<p align="center">
<img src="docs/screenshots/op001/43_rov_pilot_feed_B.jpg" width="49%" alt="The ROV camera feed at 1,500 m">
<img src="docs/screenshots/op001/45c_dome_overlay_online_B.jpg" width="49%" alt="The biosignature overlay through the dome">
<img src="docs/screenshots/op001/48b_diving_A.jpg" width="49%" alt="Diving at the 100 m site">
<img src="docs/screenshots/op001/46_silent_running_control.jpg" width="49%" alt="Silent running: red night lighting">
</p>

All screenshots: `docs/screenshots/op001/` (earlier: `vp004/`, `vp003/`)
(software-rendered; colours, fog and shadows will differ somewhat on a real
GPU).

## Play

Download the Windows x64 build from the latest **Windows build** run in the
Actions tab (artifact `AbyssalShift_OP001_Windows_x64_v<version>_<commit>`),
extract it and run `AbyssalShift.exe`. Click into the window to capture the
mouse.

| Key | |
|---|---|
| WASD, mouse | move, look (Shift: brisk walk) |
| E | interact, sit at the bow viewport, stand up |
| F | handheld torch |
| Tab / J | systems overview (T: wait 6 hours) / research journal |
| Q | document an organism (dome seat, ROV camera, diving) |
| H / Z | biosignature overlay (dome seat) / silent running |
| L / B / N | exterior floodlights / blackout demonstration / interior lights |
| C | exterior inspection camera (WASD, Space/Ctrl, Shift fast, R lamp, C return) |
| ROV | WASD, Space/Ctrl, mouse; F lights, G manipulator, R recall, + / − zoom, E leave |
| Diving | WASD where you look, Space/Ctrl; F suit lamp; E at the hatch to lock in |
| F1 / F12 / Esc | key help / screenshot / pause menu |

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

## Three sites

| | A — Continental shelf, 100 m | B — Deep ocean, 1,500 m | C — Abyssal plain, 5,940 m |
|---|---|---|---|
| Light | filtered daylight from above, caustics on the sand, teal water | none but the rig's | absolute darkness, rare bioluminescence |
| Terrain | rippled sand, low rocky reef | sediment plain falling into a trench | pale ooze strewn with manganese nodules; a trench edge falls away to starboard |
| Life | herring and saithe schools, cod, redfish, rays, jellyfish, drifting kelp; cold-water coral, sea pens, sponges, anemones, brittle stars; a passing whale | small schools, grenadiers, glowing jellyfish; glass sponges, bamboo coral, sea lilies, sea pens; a slow sixgill shark | amphipod swarms, snailfish, sea pigs, xenophyophores, drifting Atolla |
| Unknown | large shapes passing in the haze | silhouettes beyond the lights | flashes in the dark; something knocking, far off |
| Sound | reef crackle, a distant ship, whale song, quiet hull | VP001 soundscape | deep hull resonance, frequent settling ticks, muffled ocean, degraded acoustic radio link |

## How it is built

Godot **4.7.2**, Forward+. The rig is generated from code at start-up
(about 3 s); packaged assets are sounds and a library of CC0 Poly Haven
models and scanned materials.

- **New: Poly Haven asset library** (`assets/polyhaven/`, catalogue in
  [`assets/polyhaven/CATALOGUE.md`](assets/polyhaven/CATALOGUE.md), contact
  sheet `docs/screenshots/assets/contact_sheet.jpg`): 64 models and 26
  tiling materials (CC0; 37 prepared items are not yet used and are left out
  of the export), fetched and optimised by
  `tools/polyhaven_fetch.py`, reached through `src/assets/prop_library.gd`
  (`PropLibrary`: whole models, single components of the modular kits,
  tiling ORM materials, lamp surfaces). In the rig: a galvanised overhead
  supply duct with registers, light switches, conduit and an isolator,
  seawater-cooling lines with valves, the winch / ROV power board, fire
  extinguishers and manual call points, the wet-lab microscope, an open
  toolbox, the clamp-on bench lamp, a brass reading sconce in the bunk, a
  succulent and a leather notebook; rubber floor tiles forward of the
  watertight bulkhead and diamond plate aft and in the porch; scanned rust
  in the outer skin's seams. Outside: scanned gravel, sediment, talus and
  rock face on the sea floor (per site), textured boulders and a scanned
  rock outcrop at each site. Consolidated baseline: a distinct ground per
  site (rippled sand and gravel at A; dark gravel, basalt patches and vent
  staining at B; fine ooze at C), scanned rock formations and rubble placed
  clear of every geology and sampling site, colonies at B, engineering detail
  on the rig, ROV and transport, a few more fittings and belongings inside.
  Before / after: `docs/screenshots/consolidated/` (`--only=compare`).

- **Operation 001** (`src/game/`): `Operation` owns the shift (state,
  rules, input for panels and modes, save / load) and wires the pure-data
  models: `GameClock`, `GameConfig` (`config/operation.cfg`), `SaveGame`,
  `PowerSystem`, `Equipment` (wear / tear / service / deliveries),
  `TetherModel` (snag points and risk), `Journal` (species catalogue,
  sightings, samples) and `Emma` (templates, priority queue, cooldowns,
  fragment playback through `AssetResolver`). `src/player/rov_pilot.gd` flies
  the ROV (state machine, autopilot recovery along the snag route, drawn
  cable); `src/player/diver.gd` swims. `src/world/power_site.gd` builds the
  solar platform, heat exchanger, feed tether and fracture;
  `src/world/shaders/bio.gdshaderinc` adds the overlay's thermal emission to
  every organism shader, clipped to rays that leave through the dome glass.
  `src/ui/main_menu.gd`, `info_panel.gd` and `manual_text.gd` are the menu,
  the panels and the manual.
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
for VP002 (1,078 credits); VP003, VP004 and Operation 001 reuse them and generated none (EMMA's voice awaits approval): reef, distant ship, whale song, fish school, hadal
hull resonance and settling ticks, distant knocks, sediment against the hull,
centrifuge, espresso machine, ROV servo and thrusters. The cassette music
(`assets/audio/interior/template_tape_loop_1.ogg`) is synthesized for VP004
(no ElevenLabs credits); replace it with your own via
`custom/audio/interior/tape_loop.ogg`.

## Verification

`godot --path . -- --smoke` builds the rig and runs every check: headless
logic checks for Operation 001 (`src/game/logic_checks.gd`: clock, config,
power, equipment, saves, tether, journal, EMMA templates and queue), the
menu / shift / save / power / wear / delivery flow, ROV launch, driving,
contact, samples, documenting, snags and tether warnings, recovery, loss and
replacement, diving at 100 m, the overlay (seated only, drain, no recharge
without supplemental power), EMMA's offline reminder and interrupting
alarms, silent running and wildlife reaction, plus the earlier interaction,
lighting, display, sound, override, control and scenario checks.
`-- --smoke=logic` runs only the headless logic checks and `-- --smoke=signs`
only the overlay / EMMA / silent-running section (the full run takes about
40 minutes under software rendering). `-- --shots=<dir>` renders the
screenshot tour (`--only=4` and `--only=5` for the Operation 001 shots).

Development rules: `CLAUDE.md`, `docs/GODOT_CLAUDE_GUIDELINES.md`.
