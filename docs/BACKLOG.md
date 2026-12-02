# Deferred observations — not approved tasks

Record only observations found during approved work. An item here is **not** permission to implement or add to the current objective.

| Date | Observation | Context |
| --- | --- | --- |
| 2026-12-02 | VoxelRacing contains no selective-smoothing mesher; VP001 added one (`DensityGrid` + `SmoothMesher`, Surface Nets). It could be shared back to VoxelRacing / a common voxel library. | VP001 reuse review |
| 2026-12-02 | Startup builds every mesh in GDScript (several seconds on a fast CPU). Caching built meshes as resources, or building on a worker thread, would shorten start-up. | VP001 |
| 2026-12-02 | Visual quality was only judged from software-rendered (lavapipe) screenshots; tuning of exposure, fog density and floodlight energy on real Windows GPUs is still needed, plus a quality / performance setting (volumetric fog size, shadows, SSR). | VP001 |
| 2026-12-02 | Graphics are fully procedural, so the `custom/graphics/` override has nothing to replace in VP001; only `custom/audio/` overrides are implemented. Override verification against the exported Windows build is pending (not run here). | VP001 asset contract |
| 2026-12-02 | Player collision is approximate (box walls, no collision on small props such as chairs); the outer airlock hatch never opens. | VP001 |
