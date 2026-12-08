# Poly Haven integration — screenshots

> **Consolidated baseline (2026-12-08):** `contact_sheet.jpg` now shows the complete library (64 models,
> 26 materials). The `compare/` views and the table below are the historical record of the Poly Haven branch
> (2026-12-07); the current integrated / unused status is in `assets/polyhaven/CATALOGUE.md`, and the
> consolidated before / after views are in `docs/screenshots/consolidated/`.

Asset catalogue: `assets/polyhaven/CATALOGUE.md` (source links, licence, components, status).

- `contact_sheet.jpg` — every prepared asset (consolidated: 64 models, 26 materials).
- `compare/*.jpg` — before (Operation 001, `ae5513e`) | after, from identical viewpoints. Regenerate with
  `godot --path . -- --shots=<dir> --only=assets [--pick=a04,c_seabed_B]`, once on each commit.
  - `a01`–`a13` interior: control and dome, ROV station, wet lab, microscope bench, bunk, galley and table,
    engineering, switchboard and workbench, wet porch, trunk, workbench, overhead services, porch to door.
  - `b_dome_<A|B|C>` the seat at the dome viewport; `c_overview_*`, `c_seabed_*`, `c_stern_*` exterior
    inspection camera at the three sites (A 100 m shelf, B 1,500 m, C 6,000 m).
- `outcrop_<A|B|C>.jpg` — the scanned rock outcrop added at each site (new; no before view exists).

## Integrated vs prepared

| | Integrated | Prepared, unused (kept in the library, excluded from the export) |
|---|---|---|
| Models | modular_pipes, modular_electric_cables, modular_airduct_rectangular_01, power_box_01, industrial_microscope, metal_toolbox, korean_fire_extinguisher_01, fire_alarm, industrial_wall_sconce, desk_lamp_arm_01, potted_plant_04, binder_notebook (closed), coast_rocks_03 | modular_industrial_pipes_01 (plant-scale), modular_airduct_circular_01 (would clash with the existing riser), tool_cart, worn_metal_rack, metal_office_desk (no floor space in the 1.2 m engineering aisle or the 0.75 m porch walkway without blocking routes) |
| Materials | metal_plate, rubber_tiles, rusty_metal_02, rusty_metal_06, coral_gravel, rock_ground, rock_face_03, gray_rocks | rusty_metal_sheet, rusty_metal_grid (would push the rig toward derelict) |

## Performance notes (measured in this container: CPU Vulkan / lavapipe, no GPU)

- World build: 2.4 s → 2.8 s headless, 3.1 s → 3.2 s rendered (glTF scenes loaded once and cached).
- Imported textures (VRAM-compressed, mipmapped): ~160 MB for what ships, ~92 MB more for the unused
  assets, which `export_presets.cfg` excludes. Small modular kits are imported at 1K; the 1K props stay 1K.
- Geometry: the coast_rocks_03 scan decimated to 81 k triangles (one per site); props 2.7–24 k triangles
  each (fire alarm 2.7 k, power box 21 k, arm lamp 24 k); kit pieces (pipes, conduit, duct) are a few
  hundred to a few thousand triangles each, and only the pieces used are instanced.
- Frame rate could not be measured meaningfully on the software renderer; the Windows playtest is the
  reference. The added draw calls are a few dozen interior meshes, one outcrop, and the seabed shader
  now samples scanned ground, talus and rock-face maps (triplanar on slopes).
