# Poly Haven asset library — catalogue

All assets: **CC0 1.0 (public domain)** — "All assets (HDRIs, textures, models)
are CC0" ([polyhaven.com/license](https://polyhaven.com/license), checked
2026-12-07). No attribution is required; authors are credited below anyway.
Acquired 2026-12-07 through the public Poly Haven API with
`tools/polyhaven_fetch.py` (MD5-verified; `sources.json` records name,
resolution and authors). Viewing: `docs/screenshots/assets/contact_sheet.jpg`.

## Code access and conventions

- **One entry point:** `src/assets/prop_library.gd` (`PropLibrary`):
  `instance(id)`, `part(id, component)` (one kit component at the origin,
  shared mesh), `material(id, …)` (tiling ORM material, optional world
  triplanar), `texture(id, map)` / `model_texture(id, map)`, `lamp(…)`
  (turns a bulb surface into a lamp the LightingDirector dims). Callers never
  hardcode file paths.
- **Layout:** `models/<id>/<id>_<res>.gltf` + `.bin` + `textures/` (JPG
  diffuse, OpenGL normal, ARM = AO / roughness / metalness);
  `materials/<id>/<id>_{diff,nor_gl,arm}_<res>.jpg`.
- **Units / axes:** metres, Y up, as shipped. Wall-mounted items have their
  back at z ≈ 0 and face +Z (the RigProps convention); straight pipes run
  along +Y, rectangular / circular duct sections along +Z, wall cables along
  +Y on the XY plane.
- **Optimisation:** JPGs re-encoded at quality 88 (Poly Haven ships ~100;
  library 215 → 91 MB); imported as VRAM-compressed textures with mipmaps
  (BC1 / BC3, normal maps BC5 via `compress/normal_map=1`; set in the
  committed `.import` files because a headless import does not apply
  Godot's "detect 3D" step). Models import with Godot's automatic LODs.
  `coast_rocks_03` was decimated in Blender 4.2 (`tools/blender_decimate.py`,
  ratio 0.1: ~0.8 M → 81 k triangles, original maps kept).
- **Collision:** none on the props (the rig's collision is its own boxes,
  unchanged; every integrated prop sits inside an existing collision volume
  or against a wall). Add `StaticBody3D` boxes if a prop is ever placed in a
  walkway.
- **Overrides:** these are imported resources, not `template_` fallbacks;
  they are not replaceable from `custom/` (see `docs/BACKLOG.md`).

## Models

| Asset (id) | Source | Res. | Size (m, x·y·z) | Components | Intended applications | Status |
|---|---|---|---|---|---|---|
| Modular Industrial Pipes 01 (`modular_industrial_pipes_01`) | [link](https://polyhaven.com/a/modular_industrial_pipes_01) · Jorge Camacho | 2K | 1.40·1.96·0.31 | 8 flanged pipe pieces (`…_pipe01`–`08`, 0.2 m bore, valve wheel) | Plant-scale piping: power-site exchanger plumbing, a future machinery module | Prepared, unused (too large for the 3 m hull) |
| Modular Pipes (`modular_pipes`) | [link](https://polyhaven.com/a/modular_pipes) · Kuutti Siitonen | 2K | 4.19·2.44·0.46 | 106: metal and PVC; 10 cm pipes 5–200 cm, 6 cm thin pipes, T / X junctions, turns, S-curves, valves, chambers, supports | Hull piping, coolant and seawater lines | **Integrated:** two seawater-cooling lines with valves and clamps on the aft bulkhead (engineering) |
| Modular Electric Cables (`modular_electric_cables`) | [link](https://polyhaven.com/a/modular_electric_cables) · Kuutti Siitonen | 2K | 2.08·0.76·0.22 | 49: conduit runs, turns, junction boxes, light switches, sockets, isolator | Surface-mounted electrical fittings | **Integrated:** light switches with conduit (control, living), isolator switch (engineering), conduit to the porch power board |
| Modular Airduct Rectangular 01 (`modular_airduct_rectangular_01`) | [link](https://polyhaven.com/a/modular_airduct_rectangular_01) · James Ray Cock | 2K | 7.66·1.26·2.59 | 18: 0.6 / 1.2 / 1.8 m sections, bends, corners, splitter, transitions, vents, braces | Ventilation | **Integrated:** the overhead supply duct the length of the hull (42 % scale, 28 × 22 cm) with a register every 1.8 m and an end grille at each end — replaces the painted box duct; its galvanised material is lightened and made less metallic (`PropLibrary.retone`) so it reads against the painted interior without reflection probes |
| Modular Airduct Circular 01 (`modular_airduct_circular_01`) | [link](https://polyhaven.com/a/modular_airduct_circular_01) · Riley Queen | 2K | 4.17·1.32·1.46 | 16: spiral / smooth sections, bends, fans, braces, rectangular converter | Exhaust / extraction runs, fan units | Prepared, unused (a scrubber exhaust clashed with its existing riser) |
| Power Box 01 (`power_box_01`) | [link](https://polyhaven.com/a/power_box_01) · Rico Cilliers, Yann Kervran | 1K | 0.46·0.50·0.40 | box, door (ships open) | Distribution boards | **Integrated:** winch / ROV board DB-3 on the wet-porch wall, door closed (the door node pivots on its hinge) |
| Industrial Microscope (`industrial_microscope`) | [link](https://polyhaven.com/a/industrial_microscope) · Lukas Walzer | 1K | 0.22·0.46·0.50 | body, cable | Laboratory | **Integrated:** replaces the procedural microscope on the wet-lab bench |
| Metal Toolbox (`metal_toolbox`) | [link](https://polyhaven.com/a/metal_toolbox) · Mateusz Sadek | 1K | 0.40·0.35·0.29 | box, tray, lid (open), handle, latches | Maintenance | **Integrated:** replaces the procedural red toolbox left open by the engineering bench |
| Tool Cart (`tool_cart`) | [link](https://polyhaven.com/a/tool_cart) · Savva Zakharov | 2K | 1.27·0.97·0.75 | one mesh | Workshop, a larger maintenance space | Prepared, unused (no floor space: 1.2 m engineering aisle, 0.75 m porch walkway) |
| Worn Metal Rack (`worn_metal_rack`) | [link](https://polyhaven.com/a/worn_metal_rack) · Luca B | 2K | 0.92·1.90·0.60 | one mesh | Storage | Prepared, unused (no floor space; heavier wear than the rig's condition) |
| Fire Extinguisher (`korean_fire_extinguisher_01`) | [link](https://polyhaven.com/a/korean_fire_extinguisher_01) · UM JOORIN | 1K | 0.28·0.66·0.37 | extinguisher on its floor stand (label in Korean) | Safety | **Integrated:** wet lab and wet porch (replacing the procedural ones), engineering by the watertight door |
| Fire Alarm (`fire_alarm`) | [link](https://polyhaven.com/a/fire_alarm) · Slinc | 1K | 0.10·0.14·0.03 | body, lever | Safety | **Integrated:** manual call points at the control frame, the engineering side of the watertight door, the porch door |
| Industrial Wall Sconce (`industrial_wall_sconce`) | [link](https://polyhaven.com/a/industrial_wall_sconce) · Ulan Cabanilla | 1K | 0.15·0.34·0.25 | one mesh, bulb material | Personal light fitting | **Integrated:** the bunk reading light (brass and wood — the operator's own), glows with the interior lights |
| Desk Lamp Arm 01 (`desk_lamp_arm_01`) | [link](https://polyhaven.com/a/desk_lamp_arm_01) · Kuutti Siitonen, Yann Kervran | 1K | 0.20·0.89·0.61 | one mesh, light material | Task lighting | **Integrated:** clamped at the aft end of the engineering bench, reaching along it; the bench spot light sits in its shade and follows its switch |
| Potted Plant 04 (`potted_plant_04`) | [link](https://polyhaven.com/a/potted_plant_04) · James Ray Cock | 1K | 0.17·0.27·0.19 | ground, dirt, plant, pot | Personal belongings | **Integrated:** a succulent at the aft end of the galley counter |
| Binder Notebook (`binder_notebook`) | [link](https://polyhaven.com/a/binder_notebook) · DaDrood | 1K | 0.58·0.03·0.20 (both) | `binder_notebook` (open), `binder_notebook_closed` | Personal belongings | **Integrated:** the closed leather notebook on the fold table; the open one is prepared |
| Metal Office Desk (`metal_office_desk`) | [link](https://polyhaven.com/a/metal_office_desk) · Ulan Cabanilla | 2K | 2.00·0.79·0.95 | desk, 6 drawers, 2 trays | Office / topside spaces | Prepared, unused (the rig's desks are built into the hull curve) |
| Coast Rocks 03 (`coast_rocks_03`) | [link](https://polyhaven.com/a/coast_rocks_03) · Rob Tuytel, Rico Cilliers | 2K (decimated) | 21.1·3.2·28.3 | one scan | Sea-floor outcrops | **Integrated:** one outcrop per site (heights exaggerated 1.5x, base seated below the lowest ground of its footprint), recoloured to the site palette, sediment on top, counts as rocky ground for the ROV tether |

## Tiling materials

| Asset (id) | Source | Res. | Real size | Intended applications | Status |
|---|---|---|---|---|---|
| Metal Plate (`metal_plate`) | [link](https://polyhaven.com/a/metal_plate) · Rob Tuytel | 2K | 0.5 m | Steel diamond tread plate | **Integrated:** deck in engineering and the wet porch |
| Rubber Tiles (`rubber_tiles`) | [link](https://polyhaven.com/a/rubber_tiles) · Amal Kumar | 2K | 2 m | Floor covering | **Integrated:** deck forward of the watertight bulkhead (control, lab, living), lightened to a grey-blue |
| Rusty Metal Sheet (`rusty_metal_sheet`) | [link](https://polyhaven.com/a/rusty_metal_sheet) · Amal Kumar | 2K | 2 m | Weathered sheet steel | Prepared, unused |
| Rusty Metal 02 (`rusty_metal_02`) | [link](https://polyhaven.com/a/rusty_metal_02) · Rob Tuytel | 2K | 1 m | Weathered paint | **Integrated:** exterior ring stiffeners (tinted grey, world triplanar) |
| Rusty Metal 06 (`rusty_metal_06`) | [link](https://polyhaven.com/a/rusty_metal_06) · Amal Kumar | 2K | 1.7 m | Rust streaks | **Integrated:** source of the rust colour in the exterior hull's seam bleed (only the rusty parts of the scan) |
| Rusty Metal Grid (`rusty_metal_grid`) | [link](https://polyhaven.com/a/rusty_metal_grid) · Amal Kumar | 2K | 1.8 m | Painted grid / frame plating | Prepared, unused |
| Coral Gravel (`coral_gravel`) | [link](https://polyhaven.com/a/coral_gravel) · Rob Tuytel | 2K | 2 m | Biogenic rubble on the continental shelf | **Integrated:** ground at site A (100 m) |
| Rock Ground (`rock_ground`) | [link](https://polyhaven.com/a/rock_ground) · Rob Tuytel | 2K | 1.5 m | Fine gravelly sediment | **Integrated:** ground at sites B and C (faint at C: ooze) |
| Rock Face 03 (`rock_face_03`) | [link](https://polyhaven.com/a/rock_face_03) · Dario Barresi, Rico Cilliers | 2K | 2.7 m | Exposed rock | **Integrated:** slopes, fracture and trench walls; the boulders |
| Gray Rocks (`gray_rocks`) | [link](https://polyhaven.com/a/gray_rocks) · Dimitrios Savva | 2K | 1.8 m | Angular talus / basalt scree | **Integrated:** talus band at the foot of slopes |

The four rocky-ground picks (from the "rocky ground" collection,
[polyhaven.com/textures/ground-terrain/rocky-ground](https://polyhaven.com/textures/ground-terrain/rocky-ground);
46 candidates in the API's *terrain* / *rock* categories) were chosen for
plausibility on the sea floor: no soil, moss, grass, dunes or river pebbles.
