# Consolidated baseline — before / after

Each image is **before** (Operation 002, `2c9798c`) | **after** (`claude/consolidated-baseline`), rendered
from the same viewpoint on the same software renderer (lavapipe, 1280×720, default preset); grain in the
frames comes from the software renderer. Regenerate with
`godot --path . -- --shots=<dir> --only=compare [--pick=i0,A_e,d_B]` on each commit.

This folder holds a representative selection (28 of the tour's 48 views); the command renders all of them.

- `i*` — interior: control and viewport, ROV station, wet lab, lab bench, bunk, galley and table, living area
  to bow, engineering, workbench, switchboard, wet porch with the ROV, porch aft wall, porch to door,
  overhead services, porch diver hatch.
- `d_<A|B|C>_dome` — the seat at the dome viewport at each site.
- `<A|B|C>_e*` — exterior inspection camera: overview, seabed ahead, wide port, wide aft, a close view of
  the new formations (`e5`).
- `<A|B|C>_g*` — each site's geology feature (sampling locations unchanged).
- `<A|B|C>_v*` — rig exterior: bow; at B also the porch side, stern, ROV cradle and a hull close-up.

A = Hachijo shelf 100 m, B = Myojin Knoll caldera 1,500 m, C = Izu-Ogasawara Trench rim 6,000 m.
