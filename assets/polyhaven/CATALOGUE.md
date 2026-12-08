# Poly Haven asset library — manifest

All assets: **CC0 1.0 (public domain)** — "All assets (HDRIs, textures, models)
are CC0" ([polyhaven.com/license](https://polyhaven.com/license), checked
2026-12-07). No attribution is required; authors are credited below anyway.
Acquired 2026-12-07 (first 28) and 2026-12-08 (consolidated baseline, the
remaining 62) through the public Poly Haven API with `tools/polyhaven_fetch.py`
(MD5-verified; `sources.json` records name, resolution and authors). No asset
is downloaded at runtime: everything ships as imported resources.
Viewing: `docs/screenshots/assets/contact_sheet.jpg` (every model and material).

**Library: 64 models, 26 tiling materials.** "Integrated" = used in the game;
"Prepared, unused" = downloaded, optimised and importable through
`PropLibrary`, but excluded from the Windows export (`export_presets.cfg`) so
the build does not carry it.

## Code access and conventions

- **One entry point:** `src/assets/prop_library.gd` (`PropLibrary`):
  `instance(id)`, `part(id, component)` (one kit component at the origin,
  shared mesh), `material(id, …)`, `texture(id, map)` / `model_texture(id, map)`,
  `lamp(…)`, `retone(…)`. Callers never hardcode file paths.
- **Layout:** `models/<id>/<id>_<res>.gltf` + `.bin` + `textures/` (JPG
  diffuse, OpenGL normal, ARM = AO / roughness / metalness);
  `materials/<id>/<id>_{diff,nor_gl,arm}_<res>.jpg`.
- **Units / axes:** metres, Y up, as shipped (verified per model in the
  gallery: `tools/asset_gallery.gd`). Wall-mounted items have their back at
  z ≈ 0 and face +Z; hand tools (wrenches, pliers) stand upright in the XY
  plane, ready to hang; straight pipes run along +Y, duct sections along +Z.
- **Texture resolution:** 2K for surfaces seen at arm's length and the rock
  scans, 1K for small props and background materials (Poly Haven offers no
  finer granularity that would pay off at the rig's scale).
- **Optimisation:** JPGs re-encoded at quality 88; imported as VRAM-compressed
  textures with mipmaps (BC1 / BC3, normal maps BC5 via
  `compress/normal_map=1`, set in the committed `.import` files because a
  headless import does not apply Godot's "detect 3D" step). Models import
  with Godot's automatic LODs and shadow meshes. Heavy scans decimated in
  Blender 4.2 (`tools/blender_decimate.py`, original maps kept, full-size
  binaries removed): `coast_rocks_03` 0.1 (0.8 M → 81 k triangles),
  `coast_rocks_02` 0.065 (1.26 M → 82 k), `sand_rocks_small_01` 0.08
  (739 k → 59 k), `boulder_01` 0.5, `namaqualand_boulder_04` 0.5, `stone_01` 0.4.
- **Instancing:** the small rubble is MultiMesh-instanced in 24 m cells (no
  shadows, faded out beyond 50 m, thinned on the Low preset with the other
  decorative instances); formations are individual instances so each gets
  its own LOD and culling.
- **Collision:** none on the props or rocks (the rig's collision is its own
  boxes, unchanged; the ROV and diver follow the terrain height). Every
  interior prop sits on a surface, against a wall or inside an existing
  collision volume.
- **Overrides:** imported resources, not `template_` fallbacks; not
  replaceable from `custom/` (see `docs/BACKLOG.md`).

## Substitutions and identifier checks (2026-12-08)

- Every identifier named in the commission exists on Poly Haven and was
  acquired under that id, except: `aerial_beach_01`, `dry_riverbed_rock` and
  `rock_face_04` are **textures**, not models (acquired as materials);
  `metal_plate` is the diamond tread plate already in use.
- **Brushed metal:** Poly Haven has no brushed-metal texture — substituted
  by `metal_plate_02` (riveted panels) and `blue_metal_plate` (clean painted
  steel); the procedural "metal" finish keeps covering brushed parts.
- **Desk fan, slippers:** none on Poly Haven (its only fan is a ceiling fan)
  — the procedural clip fan and slippers stay.
- **Painted steel / weathered:** `rusty_metal_03`, `rusty_metal_02`,
  `rusty_metal_grid` (used sparingly: the rig is maintained, not abandoned).
- **Concrete:** `garage_floor` (sealed concrete). **Rubber:**
  `rubberized_track`, `rubber_tiles`. **Industrial flooring:** `metal_plate`,
  `dashed_anti_skid_tiles`.


## Models (64)

| Asset (id) | Source · authors | Res. | Size m (x·y·z) | Triangles | Parts | Application | Status |
|---|---|---|---|---|---|---|---|
| Adjustable Wrench (`adjustable_wrench`) | [polyhaven.com/a/adjustable_wrench](https://polyhaven.com/a/adjustable_wrench) · Mateusz Sadek | 1K | 0.07·0.25·0.03 | 5,390 | 3 | Tools: Hand tools | Prepared, unused (the bench tool board already carries spanners) |
| Bench Vice 01 (`bench_vice_01`) | [polyhaven.com/a/bench_vice_01](https://polyhaven.com/a/bench_vice_01) · Antanas Kep, Yann Kervran | 1K | 0.20·0.29·0.40 | 2,864 | 4 | Tools: Workshop | **Integrated:** replaces the procedural vice at the front edge of the engineering bench |
| Drill 01 (`Drill_01`) | [polyhaven.com/a/Drill_01](https://polyhaven.com/a/Drill_01) · Fernando Quinn | 1K | 0.18·0.19·0.05 | 2,926 | 1 | Tools: Power tools | Prepared, unused |
| Measuring Tape 01 (`measuring_tape_01`) | [polyhaven.com/a/measuring_tape_01](https://polyhaven.com/a/measuring_tape_01) · Kuutti Siitonen | 1K | 0.04·0.07·0.17 | 2,868 | 1 | Tools: Hand tools | **Integrated:** on the engineering bench |
| Metal Toolbox (`metal_toolbox`) | [polyhaven.com/a/metal_toolbox](https://polyhaven.com/a/metal_toolbox) · Mateusz Sadek | 1K | 0.40·0.38·0.40 | 14,228 | 6 | Tools: Maintenance | **Integrated:** toolbox left open by the engineering bench |
| Pipe Wrench (`pipe_wrench`) | [polyhaven.com/a/pipe_wrench](https://polyhaven.com/a/pipe_wrench) · Will Evarts | 1K | 0.08·0.40·0.03 | 10,746 | 1 | Tools: Hand tools | Prepared, unused |
| Pliers (`pliers`) | [polyhaven.com/a/pliers](https://polyhaven.com/a/pliers) · PierreB3D | 1K | 0.06·0.18·0.02 | 4,540 | 3 | Tools: Hand tools | Prepared, unused |
| Retro Multimeter (`retro_multimeter`) | [polyhaven.com/a/retro_multimeter](https://polyhaven.com/a/retro_multimeter) · elli moeller | 1K | 0.22·0.28·0.20 | 8,948 | 7 | Tools: Test equipment | Prepared, unused (the procedural multimeter on leads stays on the bench) |
| Screwdrivers 02 (`screwdrivers_02`) | [polyhaven.com/a/screwdrivers_02](https://polyhaven.com/a/screwdrivers_02) · BKS | 1K | 0.10·0.03·0.27 | 3,548 | 2 | Tools: Hand tools | Prepared, unused |
| Small Oil Can 01 (`small_oil_can_01`) | [polyhaven.com/a/small_oil_can_01](https://polyhaven.com/a/small_oil_can_01) · Raven van de Werken | 1K | 0.27·0.24·0.10 | 16,746 | 1 | Tools: Maintenance | **Integrated:** on the engineering deck below the bench |
| Tool Cart (`tool_cart`) | [polyhaven.com/a/tool_cart](https://polyhaven.com/a/tool_cart) · Savva Zakharov | 2K | 1.27·0.96·0.75 | 29,394 | 1 | Tools: Workshop | Prepared, unused (no floor space) |
| Alarm Clock 01 (`alarm_clock_01`) | [polyhaven.com/a/alarm_clock_01](https://polyhaven.com/a/alarm_clock_01) · James Ray Cock, Yann Kervran | 1K | 0.13·0.17·0.07 | 8,985 | 4 | Personal: Belongings | **Integrated:** on the book crates by the bunk |
| Binder Notebook (`binder_notebook`) | [polyhaven.com/a/binder_notebook](https://polyhaven.com/a/binder_notebook) · DaDrood | 1K | 0.58·0.03·0.20 | 18,077 | 2 | Personal: Belongings | **Integrated:** the closed leather notebook on the fold table |
| Long Life Food (`long_life_food`) | [polyhaven.com/a/long_life_food](https://polyhaven.com/a/long_life_food) · Mia Pecina Zorko | 1K | 0.52·0.24·0.11 | 4,712 | 4 | Personal: Galley stores | **Integrated:** beans and tomatoes on the galley counter |
| Modified Thermos (`modified_thermos`) | [polyhaven.com/a/modified_thermos](https://polyhaven.com/a/modified_thermos) · Alex Weber | 1K | 0.14·0.31·0.10 | 11,576 | 1 | Personal: Belongings | **Integrated:** on the fold table |
| Potted Plant 01 (`potted_plant_01`) | [polyhaven.com/a/potted_plant_01](https://polyhaven.com/a/potted_plant_01) · Rico Cilliers | 1K | 0.59·1.35·0.63 | 176,226 | 4 | Personal: Belongings | Prepared, unused (176 k triangles) |
| Potted Plant 02 (`potted_plant_02`) | [polyhaven.com/a/potted_plant_02](https://polyhaven.com/a/potted_plant_02) · Rico Cilliers | 1K | 0.70·0.84·0.66 | 69,806 | 3 | Personal: Belongings | Prepared, unused (70 k triangles; the pothos and succulent suffice) |
| Potted Plant 04 (`potted_plant_04`) | [polyhaven.com/a/potted_plant_04](https://polyhaven.com/a/potted_plant_04) · James Ray Cock | 1K | 0.17·0.27·0.18 | 8,929 | 4 | Personal: Belongings | **Integrated:** succulent on the galley counter |
| Round Spectacles (`round_spectacles`) | [polyhaven.com/a/round_spectacles](https://polyhaven.com/a/round_spectacles) · Sean Buckley | 1K | 0.16·0.05·0.15 | 11,810 | 1 | Personal: Belongings | **Integrated:** the operator's spectacles on the fold table |
| Throw Pillows 01 (`throw_pillows_01`) | [polyhaven.com/a/throw_pillows_01](https://polyhaven.com/a/throw_pillows_01) · Serhii Khromov | 1K | 1.02·0.45·0.63 | 6,362 | 2 | Personal: Soft furnishings | **Integrated:** one pillow on the bunk (75 %) |
| Wicker Basket 02 (`wicker_basket_02`) | [polyhaven.com/a/wicker_basket_02](https://polyhaven.com/a/wicker_basket_02) · Kuutti Siitonen | 1K | 0.37·0.22·0.27 | 17,850 | 2 | Personal: Storage basket | Prepared, unused |
| Boulder 01 (`boulder_01`) | [polyhaven.com/a/boulder_01](https://polyhaven.com/a/boulder_01) · Rico Cilliers | 2K | 1.28·1.01·1.83 | 33,061 | 1 | Geology: Boulders | **Integrated:** site A (ten) and C (six dropstones) |
| Coast Rocks 02 (`coast_rocks_02`) | [polyhaven.com/a/coast_rocks_02](https://polyhaven.com/a/coast_rocks_02) · Rico Cilliers, Rob Tuytel | 2K | 45.97·3.18·49.47 | 81,927 | 1 | Geology: Rock ridge | **Integrated:** a low coastal ridge at site A (42 %) |
| Coast Rocks 03 (`coast_rocks_03`) | [polyhaven.com/a/coast_rocks_03](https://polyhaven.com/a/coast_rocks_03) · Rico Cilliers, Rob Tuytel | 2K | 21.12·3.20·28.27 | 81,345 | 1 | Geology: Sea-floor outcrops | **Integrated:** one outcrop per site, recoloured, sediment on top, rocky ground for the tether; relocated at B and C clear of the O002 geology |
| Lambis Shell (`lambis_shell`) | [polyhaven.com/a/lambis_shell](https://polyhaven.com/a/lambis_shell) · Kuutti Siitonen | 1K | 0.14·0.05·0.07 | 12,498 | 1 | Geology: Shells | Prepared, unused (a shallow-reef species, implausible at 100 m) |
| Moon Rock 01 (`moon_rock_01`) | [polyhaven.com/a/moon_rock_01](https://polyhaven.com/a/moon_rock_01) · Dario Barresi, Greg Zaal, Jenelle van Heerden, Rico Cilliers | 2K | 0.21·0.08·0.11 | 18,668 | 4 | Geology: Small scatter | **Integrated:** site B volcanic rubble |
| Moon Rock 03 (`moon_rock_03`) | [polyhaven.com/a/moon_rock_03](https://polyhaven.com/a/moon_rock_03) · Greg Zaal, Jenelle van Heerden, Rico Cilliers | 2K | 0.11·0.06·0.09 | 5,598 | 1 | Geology: Small scatter | **Integrated:** site B volcanic rubble |
| Moon Rock 05 (`moon_rock_05`) | [polyhaven.com/a/moon_rock_05](https://polyhaven.com/a/moon_rock_05) · Greg Zaal, Jenelle van Heerden, Rico Cilliers | 2K | 0.07·0.07·0.08 | 9,850 | 1 | Geology: Small scatter | **Integrated:** site C rubble |
| Namaqualand Boulder 04 (`namaqualand_boulder_04`) | [polyhaven.com/a/namaqualand_boulder_04](https://polyhaven.com/a/namaqualand_boulder_04) · Jenelle van Heerden | 2K | 2.52·1.90·2.49 | 29,533 | 1 | Geology: Boulders | **Integrated:** sites A and B |
| Rock 07 (`rock_07`) | [polyhaven.com/a/rock_07](https://polyhaven.com/a/rock_07) · Jenelle van Heerden | 2K | 0.17·0.14·0.32 | 14,844 | 1 | Geology: Small scatter | **Integrated:** site B rubble |
| Rock 09 (`rock_09`) | [polyhaven.com/a/rock_09](https://polyhaven.com/a/rock_09) · Jenelle van Heerden | 2K | 0.07·0.03·0.14 | 12,416 | 1 | Geology: Small scatter | **Integrated:** sites A and C rubble |
| Rock Face 01 (`rock_face_01`) | [polyhaven.com/a/rock_face_01](https://polyhaven.com/a/rock_face_01) · Dario Barresi | 2K | 4.95·3.56·3.83 | 20,174 | 1 | Geology: Jagged formations | **Integrated:** site B (nine) and C (four, 2.2–3.2x: imposing) |
| Rock Face 02 (`rock_face_02`) | [polyhaven.com/a/rock_face_02](https://polyhaven.com/a/rock_face_02) · Dario Barresi, Rico Cilliers | 2K | 2.71·2.47·2.13 | 29,566 | 1 | Geology: Jagged formations | **Integrated:** site B (twelve; seven mineral-stained around the vent field) and C (three, large) |
| Sand Rocks Small 01 (`sand_rocks_small_01`) | [polyhaven.com/a/sand_rocks_small_01](https://polyhaven.com/a/sand_rocks_small_01) · Rico Cilliers, Rob Tuytel | 2K | 4.63·0.54·3.88 | 59,157 | 1 | Geology: Low rock slabs in sand | **Integrated:** site A, eight slabs |
| Stone 01 (`stone_01`) | [polyhaven.com/a/stone_01](https://polyhaven.com/a/stone_01) · Dario Barresi, Rico Cilliers | 1K | 0.15·0.07·0.09 | 21,408 | 1 | Geology: Small scatter | **Integrated:** site A rubble (instanced, faded beyond 50 m, thinned on Low) |
| Circuit Board (`circuit_board`) | [polyhaven.com/a/circuit_board](https://polyhaven.com/a/circuit_board) · Benny Weimer | 1K | 0.40·0.08·0.40 | 14,430 | 1 | Electrical / spares: Spare boards, repairs | Prepared, unused (the bench already holds a thruster motor under repair) |
| Lightbulb Led (`lightbulb_led`) | [polyhaven.com/a/lightbulb_led](https://polyhaven.com/a/lightbulb_led) · Josh Dean | 1K | 0.06·0.10·0.06 | 6,420 | 1 | Electrical / spares: Spare lamps | Prepared, unused |
| Clipboard (`clipboard`) | [polyhaven.com/a/clipboard](https://polyhaven.com/a/clipboard) · ProgrammerOnCoffee | 1K | 0.23·0.04·0.34 | 6,176 | 1 | Research: Paperwork | **Integrated:** at the aft end of the wet-lab bench |
| Magnifying Glass 01 (`magnifying_glass_01`) | [polyhaven.com/a/magnifying_glass_01](https://polyhaven.com/a/magnifying_glass_01) · Nazar Borodavka | 1K | 0.13·0.27·0.03 | 7,240 | 1 | Research: Hand lens | **Integrated:** beside the clipboard on the wet-lab bench |
| Office Notepads (`office_notepads`) | [polyhaven.com/a/office_notepads](https://polyhaven.com/a/office_notepads) · Ulan Cabanilla | 1K | 1.10·0.02·0.66 | 666 | 10 | Research: Paperwork | Prepared, unused |
| Stationery Supplies (`stationery_supplies`) | [polyhaven.com/a/stationery_supplies](https://polyhaven.com/a/stationery_supplies) · Mateusz Sadek | 1K | 0.30·0.16·0.08 | 4,412 | 9 | Research: Desk supplies | Prepared, unused |
| Desk Lamp Arm 01 (`desk_lamp_arm_01`) | [polyhaven.com/a/desk_lamp_arm_01](https://polyhaven.com/a/desk_lamp_arm_01) · Kuutti Siitonen, Yann Kervran | 1K | 0.20·0.89·0.61 | 24,102 | 1 | Lighting: Task lighting | **Integrated:** clamped on the engineering bench; the bench spot light sits in its shade |
| Industrial Caged Sconce (`industrial_caged_sconce`) | [polyhaven.com/a/industrial_caged_sconce](https://polyhaven.com/a/industrial_caged_sconce) · Ulan Cabanilla | 1K | 1.21·0.91·0.39 | 26,576 | 11 | Lighting: Caged wall light kit | Prepared, unused |
| Industrial Wall Lamp (`industrial_wall_lamp`) | [polyhaven.com/a/industrial_wall_lamp](https://polyhaven.com/a/industrial_wall_lamp) · Kuutti Siitonen | 1K | 0.27·0.43·0.14 | 4,446 | 1 | Lighting: Wall light | Prepared, unused (existing bulkhead lights kept) |
| Industrial Wall Sconce (`industrial_wall_sconce`) | [polyhaven.com/a/industrial_wall_sconce](https://polyhaven.com/a/industrial_wall_sconce) · Ulan Cabanilla | 1K | 0.15·0.34·0.25 | 9,826 | 1 | Lighting: Personal light fitting | **Integrated:** bunk reading light, glows with the interior lights |
| Mounted Fluorescent Lights (`mounted_fluorescent_lights`) | [polyhaven.com/a/mounted_fluorescent_lights](https://polyhaven.com/a/mounted_fluorescent_lights) · Ulan Cabanilla | 1K | 0.91·0.04·0.65 | 17,820 | 7 | Lighting: Ceiling fluorescent kit | Prepared, unused (existing ceiling lamps kept) |
| Fire Alarm (`fire_alarm`) | [polyhaven.com/a/fire_alarm](https://polyhaven.com/a/fire_alarm) · Slinc | 1K | 0.10·0.14·0.03 | 2,705 | 2 | Emergency: Safety | **Integrated:** manual call points at the control frame, engineering door, porch door |
| Korean Fire Extinguisher 01 (`korean_fire_extinguisher_01`) | [polyhaven.com/a/korean_fire_extinguisher_01](https://polyhaven.com/a/korean_fire_extinguisher_01) · UM JOORIN | 1K | 0.28·0.66·0.37 | 9,913 | 1 | Emergency: Safety | **Integrated:** wet lab, wet porch, engineering by the watertight door |
| Life Jacket (`life_jacket`) | [polyhaven.com/a/life_jacket](https://polyhaven.com/a/life_jacket) · PierreB3D | 1K | 0.70·0.99·0.18 | 8,968 | 1 | Emergency: Surface safety | **Integrated:** on a hook beside the diver hatch in the wet porch |
| Medical Box (`medical_box`) | [polyhaven.com/a/medical_box](https://polyhaven.com/a/medical_box) · Ulan Cabanilla | 1K | 0.53·0.10·0.35 | 3,718 | 5 | Emergency: First aid | Prepared, unused (the procedural emergency case stays in the lab) |
| Plastic Torch 6V (`pastic_torch_6v`) | [polyhaven.com/a/pastic_torch_6v](https://polyhaven.com/a/pastic_torch_6v) · James Cocks | 1K | 0.14·0.14·0.22 | 4,352 | 1 | Emergency: Emergency torch | **Integrated:** on the engineering deck by the bench |
| Industrial Microscope (`industrial_microscope`) | [polyhaven.com/a/industrial_microscope](https://polyhaven.com/a/industrial_microscope) · Lukas Walzer | 1K | 0.21·0.46·0.50 | 16,598 | 2 | Laboratory: Laboratory | **Integrated:** compound microscope on the wet-lab bench |
| Industrial Plastic Container (`industrial_pastic_container`) | [polyhaven.com/a/industrial_pastic_container](https://polyhaven.com/a/industrial_pastic_container) · Galo Benivegna | 1K | 0.48·0.42·0.63 | 7,118 | 3 | Storage: Stores containers | Prepared, unused (O002 delivery crates fill the porch floor) |
| Metal Office Desk (`metal_office_desk`) | [polyhaven.com/a/metal_office_desk](https://polyhaven.com/a/metal_office_desk) · Ulan Cabanilla | 2K | 2.00·0.79·0.95 | 6,898 | 9 | Storage: Office / topside | Prepared, unused |
| Plastic Crate 03 (`plastic_crate_03`) | [polyhaven.com/a/plastic_crate_03](https://polyhaven.com/a/plastic_crate_03) · Pacific Penguin | 1K | 0.48·0.27·0.26 | 21,740 | 1 | Storage: Stores crates | Prepared, unused |
| Worn Metal Rack (`worn_metal_rack`) | [polyhaven.com/a/worn_metal_rack](https://polyhaven.com/a/worn_metal_rack) · Luca B | 2K | 0.92·1.90·0.60 | 6,372 | 1 | Storage: Storage | Prepared, unused (no floor space; heavier wear than the rig) |
| Modular Airduct Circular 01 (`modular_airduct_circular_01`) | [polyhaven.com/a/modular_airduct_circular_01](https://polyhaven.com/a/modular_airduct_circular_01) · Riley Queen | 2K | 4.17·1.32·1.46 | 14,280 | 16 | Services: Exhaust / extraction runs | Prepared, unused (clashed with the scrubber riser) |
| Modular Airduct Rectangular 01 (`modular_airduct_rectangular_01`) | [polyhaven.com/a/modular_airduct_rectangular_01](https://polyhaven.com/a/modular_airduct_rectangular_01) · James Ray Cock | 2K | 7.66·1.26·2.59 | 45,090 | 18 | Services: Ventilation | **Integrated:** overhead supply duct the length of the hull (42 % scale) with registers and end grilles |
| Modular Electric Cables (`modular_electric_cables`) | [polyhaven.com/a/modular_electric_cables](https://polyhaven.com/a/modular_electric_cables) · Kuutti Siitonen | 2K | 2.08·0.76·0.21 | 42,078 | 49 | Services: Surface-mounted electrical fittings | **Integrated:** light switches with conduit (control, living), isolator (engineering), conduit to the porch power board |
| Modular Industrial Pipes 01 (`modular_industrial_pipes_01`) | [polyhaven.com/a/modular_industrial_pipes_01](https://polyhaven.com/a/modular_industrial_pipes_01) · Jorge Camacho | 2K | 1.40·1.95·0.31 | 12,340 | 8 | Services: Plant-scale piping | Prepared, unused (too large for the 3 m hull) |
| Modular Pipes (`modular_pipes`) | [polyhaven.com/a/modular_pipes](https://polyhaven.com/a/modular_pipes) · Kuutti Siitonen | 2K | 4.19·2.43·0.46 | 94,856 | 106 | Services: Hull piping, coolant and seawater lines | **Integrated:** two seawater-cooling lines with valves and clamps on the aft bulkhead (engineering) |
| Power Box 01 (`power_box_01`) | [polyhaven.com/a/power_box_01](https://polyhaven.com/a/power_box_01) · Rico Cilliers, Yann Kervran | 1K | 0.46·0.50·0.40 | 21,272 | 2 | Electrical: Distribution boards | **Integrated:** winch / ROV board DB-3 on the wet-porch wall (moved beside the O002 logistics panel) |
| Utility Box 01 (`utility_box_01`) | [polyhaven.com/a/utility_box_01](https://polyhaven.com/a/utility_box_01) · James Ray Cock | 1K | 0.52·1.12·0.43 | 4,404 | 1 | Electrical: Floor-standing electrical cabinet | Prepared, unused (no free wall run in the hull) |
| Rubber Boots (`rubber_boots`) | [polyhaven.com/a/rubber_boots](https://polyhaven.com/a/rubber_boots) · L | 1K | 0.89·0.37·0.27 | 56,128 | 4 | Wet porch: Diving / deck gear | **Integrated:** a pair (the dirty ones) below the life jacket |

## Tiling materials (26)

| Asset (id) | Source · authors | Res. | Application | Status |
|---|---|---|---|---|
| Aerial Beach 01 (`aerial_beach_01`) | [polyhaven.com/a/aerial_beach_01](https://polyhaven.com/a/aerial_beach_01) · Rob Tuytel | 2K | Ground: Rippled sand | **Integrated:** site A ground |
| Coast Sand 01 (`coast_sand_01`) | [polyhaven.com/a/coast_sand_01](https://polyhaven.com/a/coast_sand_01) · Rob Tuytel | 2K | Ground: Pebbly coastal sand | Prepared, unused (aerial_beach_01 reads better) |
| Coral Gravel (`coral_gravel`) | [polyhaven.com/a/coral_gravel](https://polyhaven.com/a/coral_gravel) · Rob Tuytel | 2K | Ground: Biogenic rubble | **Integrated:** site A gravel patches in the sand |
| Dark Rock (`dark_rock`) | [polyhaven.com/a/dark_rock](https://polyhaven.com/a/dark_rock) · Amal Kumar | 2K | Ground: Basalt pavement | **Integrated:** site B exposed fractured bedrock patches; site C talus |
| Dark Rock 02 (`dark_rock_02`) | [polyhaven.com/a/dark_rock_02](https://polyhaven.com/a/dark_rock_02) · Amal Kumar | 2K | Ground: Fractured basalt | **Integrated:** site B slopes and caldera wall |
| Dry Riverbed Rock (`dry_riverbed_rock`) | [polyhaven.com/a/dry_riverbed_rock](https://polyhaven.com/a/dry_riverbed_rock) · Amal Kumar | 2K | Ground: Jointed bedrock | Prepared, unused |
| Gray Rocks (`gray_rocks`) | [polyhaven.com/a/gray_rocks](https://polyhaven.com/a/gray_rocks) · Dimitrios Savva | 2K | Ground: Angular talus | **Integrated:** site B talus band |
| Ground Grey (`ground_grey`) | [polyhaven.com/a/ground_grey](https://polyhaven.com/a/ground_grey) · Rob Tuytel | 2K | Ground: Fine pale ooze | **Integrated:** site C ground (faint grain) |
| Low Tide Rocks (`low_tide_rocks`) | [polyhaven.com/a/low_tide_rocks](https://polyhaven.com/a/low_tide_rocks) · Dimitrios Savva | 2K | Ground: Gritty talus | **Integrated:** site A talus band |
| Rock Face 03 (`rock_face_03`) | [polyhaven.com/a/rock_face_03](https://polyhaven.com/a/rock_face_03) · Dario Barresi, Rico Cilliers | 2K | Ground: Exposed rock | **Integrated:** the smooth-voxel boulders and the fracture (all sites) |
| Rock Face 04 (`rock_face_04`) | [polyhaven.com/a/rock_face_04](https://polyhaven.com/a/rock_face_04) · Dimitrios Savva | 2K | Ground: Dark rock face | **Integrated:** site C slopes and trench wall |
| Rock Ground (`rock_ground`) | [polyhaven.com/a/rock_ground](https://polyhaven.com/a/rock_ground) · Rob Tuytel | 2K | Ground: Gravelly sediment | **Integrated:** site B ground |
| Seaside Rock (`seaside_rock`) | [polyhaven.com/a/seaside_rock](https://polyhaven.com/a/seaside_rock) · Dimitrios Savva | 2K | Ground: Smooth rock face | **Integrated:** site A slopes |
| Blue Metal Plate (`blue_metal_plate`) | [polyhaven.com/a/blue_metal_plate](https://polyhaven.com/a/blue_metal_plate) · Rob Tuytel | 2K | Surface: Clean painted steel | Prepared, unused |
| Dashed Anti Skid Tiles (`dashed_anti_skid_tiles`) | [polyhaven.com/a/dashed_anti_skid_tiles](https://polyhaven.com/a/dashed_anti_skid_tiles) · Amal Kumar | 2K | Surface: Anti-skid deck | Prepared, unused |
| Fabric Leather 02 (`fabric_leather_02`) | [polyhaven.com/a/fabric_leather_02](https://polyhaven.com/a/fabric_leather_02) · Rob Tuytel | 1K | Surface: Leather upholstery | Prepared, unused |
| Garage Floor (`garage_floor`) | [polyhaven.com/a/garage_floor](https://polyhaven.com/a/garage_floor) · Jenelle van Heerden | 1K | Surface: Sealed concrete | Prepared, unused |
| Metal Plate (`metal_plate`) | [polyhaven.com/a/metal_plate](https://polyhaven.com/a/metal_plate) · Rob Tuytel | 2K | Surface: Steel diamond plate | **Integrated:** deck in engineering and the wet porch |
| Metal Plate 02 (`metal_plate_02`) | [polyhaven.com/a/metal_plate_02](https://polyhaven.com/a/metal_plate_02) · Rob Tuytel | 2K | Surface: Riveted plate panels (substitute for "brushed metal") | Prepared, unused |
| Rubber Tiles (`rubber_tiles`) | [polyhaven.com/a/rubber_tiles](https://polyhaven.com/a/rubber_tiles) · Amal Kumar | 2K | Surface: Floor covering | **Integrated:** deck forward of the watertight bulkhead |
| Rubberized Track (`rubberized_track`) | [polyhaven.com/a/rubberized_track](https://polyhaven.com/a/rubberized_track) · Charlotte Baglioni | 1K | Surface: Rubber | Prepared, unused |
| Rusty Metal 02 (`rusty_metal_02`) | [polyhaven.com/a/rusty_metal_02](https://polyhaven.com/a/rusty_metal_02) · Rob Tuytel | 2K | Surface: Weathered paint | **Integrated:** exterior ring stiffeners (tinted grey) |
| Rusty Metal 03 (`rusty_metal_03`) | [polyhaven.com/a/rusty_metal_03](https://polyhaven.com/a/rusty_metal_03) · Amal Kumar | 2K | Surface: Painted steel with wear | Prepared, unused |
| Rusty Metal 06 (`rusty_metal_06`) | [polyhaven.com/a/rusty_metal_06](https://polyhaven.com/a/rusty_metal_06) · Amal Kumar | 2K | Surface: Rust streaks | **Integrated:** rust colour in the exterior hull seam bleed |
| Rusty Metal Grid (`rusty_metal_grid`) | [polyhaven.com/a/rusty_metal_grid](https://polyhaven.com/a/rusty_metal_grid) · Amal Kumar | 2K | Surface: Painted grid plating | Prepared, unused |
| Rusty Metal Sheet (`rusty_metal_sheet`) | [polyhaven.com/a/rusty_metal_sheet](https://polyhaven.com/a/rusty_metal_sheet) · Amal Kumar | 2K | Surface: Weathered sheet steel | Prepared, unused |

## Sites (consolidated baseline)

Set pieces are placed by `Seabed._set_pieces()` with fixed seeds, clear of
the rig and its pad, every O002 geology feature, sampling deposit (incl. the
rare finds), gas source and monitoring station, the heat exchanger with its
fracture and feed tether, the shelf reefs, the diver's routes to the stakes
and the transport's approach and departure lanes (`Seabed._clear_of_work`).
Sessile life (journal species included) is never placed inside a set piece.

- **A Hachijo shelf, 100 m:** rippled sand (`aerial_beach_01`) with gravel
  patches (`coral_gravel`), coastal rock on slopes (`seaside_rock`), low rock
  slabs, boulders, a low ridge and small rubble.
- **B Myojin Knoll caldera, 1,500 m:** dark volcanic gravel over patches of
  fractured basalt pavement (`dark_rock`), iron-oxide staining around the
  vent field, jagged formations (seven mineral-stained around the vents),
  volcanic rubble, colonies of anemones, brittle stars and sea pens at the
  foot of the formations.
- **C Izu-Ogasawara Trench rim, 6,000 m:** fine pale ooze (`ground_grey`,
  faint grain), the existing nodule field, a few large imposing formations
  and dropstone boulders, sparse rubble; dark rock on the trench wall.
