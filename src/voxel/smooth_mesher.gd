class_name SmoothMesher
extends RefCounted
## Selective smoothing: naive Surface Nets over a DensityGrid. One vertex per
## surface cell (the mean of its edge crossings), shared by the quads of the
## four cells around every sign-changing grid edge, so the surface is smooth
## and indexed. Normals come from the density gradient; colour and shading
## kind from the densest corner. Used for what should be round (tanks,
## pipes, cushions, rocks, life); everything else stays sharp (VoxelMesher).
## Winding follows VoxelMesher (u x v = n, clockwise front faces).

const CORNER_OFF := [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0),
	Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)]
const EDGES := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]


static func build_arrays(g: DensityGrid, pivot: Vector3 = Vector3.ZERO, iso: float = 0.5) -> Array:
	var sx := g.sx
	var sy := g.sy
	var sz := g.sz
	var d := g.d
	var vs := g.vs
	var sxz := sx * sz
	var off := PackedInt32Array()
	for k in 8:
		var o: Vector3 = CORNER_OFF[k]
		off.append(int(o.x) + int(o.z) * sx + int(o.y) * sxz)
	var vidx := PackedInt32Array()
	vidx.resize(sx * sy * sz)
	vidx.fill(-1)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var org := g.origin - pivot
	var cv := PackedFloat32Array()
	cv.resize(8)
	for y in sy - 1:
		for z in sz - 1:
			var row := (y * sz + z) * sx
			for x in sx - 1:
				var i := row + x
				var mask := 0
				for k in 8:
					var v := d[i + off[k]]
					cv[k] = v
					if v > iso:
						mask |= 1 << k
				if mask == 0 or mask == 255:
					continue
				var acc := Vector3.ZERO
				var cnt := 0
				for e in EDGES:
					var a: int = e[0]
					var b: int = e[1]
					var ia := (mask >> a) & 1
					var ib := (mask >> b) & 1
					if ia == ib:
						continue
					var t := (iso - cv[a]) / (cv[b] - cv[a])
					acc += (CORNER_OFF[a] as Vector3).lerp(CORNER_OFF[b], t)
					cnt += 1
				acc /= float(cnt)
				var gx := (cv[1] - cv[0]) + (cv[3] - cv[2]) + (cv[5] - cv[4]) + (cv[7] - cv[6])
				var gy := (cv[2] - cv[0]) + (cv[3] - cv[1]) + (cv[6] - cv[4]) + (cv[7] - cv[5])
				var gz := (cv[4] - cv[0]) + (cv[5] - cv[1]) + (cv[6] - cv[2]) + (cv[7] - cv[3])
				var n := -Vector3(gx, gy, gz)
				n = n.normalized() if n.length_squared() > 1e-10 else Vector3.UP
				var best := 0
				for k in range(1, 8):
					if cv[k] > cv[best]:
						best = k
				var bi := i + off[best]
				vidx[i] = verts.size()
				verts.append(org + (Vector3(x, y, z) + acc) * vs)
				norms.append(n)
				cols.append(Color.hex((g.col[bi] << 8) | 0xff))
				uvs.append(Vector2(g.kind[bi], 0.0))
	var inds := PackedInt32Array()
	for y in range(1, sy - 1):
		for z in range(1, sz - 1):
			var row := (y * sz + z) * sx
			for x in range(1, sx - 1):
				var i := row + x
				var inside := d[i] > iso
				# X edge: (x,y,z)->(x+1,y,z); cells around it vary in y, z (u = Y, v = Z)
				if inside != (d[i + 1] > iso):
					_quad(inds, vidx, i - sxz - sx, i - sx, i, i - sxz, inside)
				# Y edge: cells vary in z, x (u = Z, v = X)
				if inside != (d[i + sxz] > iso):
					_quad(inds, vidx, i - sx - 1, i - 1, i, i - sx, inside)
				# Z edge: cells vary in x, y (u = X, v = Y)
				if inside != (d[i + sx] > iso):
					_quad(inds, vidx, i - 1 - sxz, i - sxz, i, i - 1, inside)
	if inds.is_empty():
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = inds
	return arrays


## c0..c3: the cells at (-u,-v), (+u,-v), (+u,+v), (-u,+v) around the edge.
static func _quad(inds: PackedInt32Array, vidx: PackedInt32Array, c0: int, c1: int, c2: int, c3: int, outward_pos: bool) -> void:
	var a := vidx[c0]
	var b := vidx[c1]
	var c := vidx[c2]
	var e := vidx[c3]
	if a < 0 or b < 0 or c < 0 or e < 0:
		return
	if outward_pos:
		inds.append_array([a, c, b, a, e, c])
	else:
		inds.append_array([a, b, c, a, c, e])


static func build_mesh(g: DensityGrid, material: Material, pivot: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var a := build_arrays(g, pivot)
	if not a.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(0, material)
	return mesh
