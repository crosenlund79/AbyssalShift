class_name Vox
extends RefCounted
## Shared voxel constants and helpers.
## Reused from VoxelRacing (src/voxel/vox.gd): material ids, the per-voxel hash.
## Abyssal Shift works in metres; each model picks its own voxel size.

## Material ids of a VoxelGrid cell (sharp voxels, VoxelMesher).
const AIR := 0
const SOLID := 1      ## painted steel / plastic (matte)
const GLASS := 2      ## glossy dark (screens off, glass)
const LAMP := 3       ## emissive: warm lamp (lamp_glow)
const LED := 4        ## emissive in its own colour (indicator_glow)
const ALARM := 5      ## emissive red: emergency (alarm_glow)
const METAL := 6      ## glossy bare metal
const RUBBER := 7     ## very matte (hoses, mats, cushions)

## Smooth shading kinds (SmoothMesher / smooth_model.gdshader, UV.x).
const K_PAINT := 0
const K_METAL := 1
const K_ROCK := 2
const K_ORGANIC := 3
const K_GLOW := 4
const K_RUBBER := 5
const K_SEDIMENT := 6


## Deterministic 0..1 hash of three integers (per-voxel colour jitter).
static func hash3(x: int, y: int, z: int) -> float:
	var h := (x * 374761393 + y * 668265263 + z * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h & 0xffff) / 65535.0
