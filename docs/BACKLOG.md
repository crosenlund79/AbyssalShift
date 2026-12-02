# Deferred observations — not approved tasks

Record only observations found during approved work. An item here is **not** permission to implement or add to the current objective.

| Date | Observation | Context |
| --- | --- | --- |
| 2026-12-02 | VoxelRacing contains no selective-smoothing mesher; VP001 added one (`DensityGrid` + `SmoothMesher`, Surface Nets). It could be shared back to VoxelRacing / a common voxel library. | VP001 reuse review |
| 2026-12-02 | Startup builds every mesh in GDScript (several seconds on a fast CPU). Caching built meshes as resources, or building on a worker thread, would shorten start-up. | VP001 |
| 2026-12-02 | Visual quality was only judged from software-rendered (lavapipe) screenshots; tuning of exposure, fog density and floodlight energy on real Windows GPUs is still needed, plus a quality / performance setting (volumetric fog size, shadows, SSR). | VP001 |
| 2026-12-02 | Graphics are fully procedural, so the `custom/graphics/` override has nothing to replace in VP001; only `custom/audio/` overrides are implemented. Override verification against the exported Windows build is pending (not run here). | VP001 asset contract |
| 2026-12-02 | Player collision is approximate (box walls, no collision on small props such as chairs); the outer airlock hatch never opens. | VP001 |
| 2026-12-02 | The baseline tag `stable-vp001` could not be pushed from the cloud environment (tag pushes and API ref writes are refused); VP001 is preserved at commit `bb9db24`. | VP002 |
| 2026-12-02 | VP002 interiors still use the VP001 hull shell shader (painted panels) and voxel bulkheads; the hull walls lack the fidelity of the new equipment (insulation panels, hull penetrations, frames with brackets). | VP002 |
| 2026-12-02 | No graphics quality / performance setting yet; 13 live displays, ~40 lights, volumetric fog and SSR may be heavy on modest GPUs. | VP002 |
| 2026-12-02 | The ROV can be lowered into the moon pool but is not simulated beyond that; tether is a straight cylinder. | VP002 |
| 2026-12-02 | Label3D markings use system fonts (Bahnschrift on Windows, DejaVu fallbacks elsewhere); packaging a licensed condensed industrial font would make them consistent. | VP002 |
| 2026-12-02 | Two faint dark hairline curves are visible on the node's walls above the port and aft doors in software-rendered screenshots; cause not yet identified (not the node lamp's shadow). | VP002 |
| 2026-12-02 | The open web frames are sharp voxels (4 cm): the rounded doorway corners show visible steps up close. Smoothing these corners (or building the frames with MeshKit) would look more engineered. | VP003 |
| 2026-12-02 | The thick bow viewport (refraction, tint, Fresnel) and the floodlight backscatter in front of it were tuned only on software-rendered screenshots; check on a real GPU (the viewport shader samples the screen texture, so it also costs a copy pass). | VP003 |
| 2026-12-02 | The wet porch is open to the sea through the moon pool while the hull is at one atmosphere, separated only by a hinged door; physically it would need to be a pressure lock (same simplification as VP002). | VP003 |
| 2026-12-02 | The porch walkway between the moon-pool railing and the wall is about 0.75 m: walkable, but tight with the current capsule; walking straight along the curve slides against the rail. | VP003 |
| 2026-12-02 | Smoke thresholds were lowered for the compact rig (one viewport seat, 5 emergency lights, ≥ 8 displays, ≥ 15 interior lights). A scripted passage walk-through (doors, frames, trunk, porch, viewport platform) was run once from the scratchpad and is not part of the smoke test. | VP003 |
