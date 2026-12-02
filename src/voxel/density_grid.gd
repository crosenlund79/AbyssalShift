class_name DensityGrid
extends RefCounted
## Scalar voxel field for the selective smoothing pass (SmoothMesher).
## Each cell holds a density 0..1 (inside > 0.5), a colour and a shading kind
## (Vox.K_*). Shapes are written as signed distance fields converted to
## density over one voxel, so curved machinery comes out round and accurate;
## sharp VoxelGrid cells can also be blurred into it (from_voxels) - the
## selective smoothing of chosen materials of an ordinary voxel model.
## Index = (y * sz + z) * sx + x. The outer layer of cells stays empty.

var sx: int
var sy: int
var sz: int
var vs: float
var origin: Vector3
var d := PackedFloat32Array()
var col := PackedInt32Array()
var kind := PackedByteArray()


## size: number of cells; origin: world position of cell (0, 0, 0).
func _init(size: Vector3i, voxel_size: float, p_origin: Vector3) -> void:
	sx = size.x
	sy = size.y
	sz = size.z
	vs = voxel_size
	origin = p_origin
	var n := sx * sy * sz
	d.resize(n)
	col.resize(n)
	kind.resize(n)


## A grid that covers the box [lo, hi] (plus a margin) at voxel size vs.
static func around(lo: Vector3, hi: Vector3, voxel_size: float) -> DensityGrid:
	var m := Vector3.ONE * voxel_size * 2.0
	var size := ((hi - lo + m * 2.0) / voxel_size).ceil()
	return DensityGrid.new(Vector3i(size) + Vector3i.ONE, voxel_size, lo - m)


static func _pack(c: Color) -> int:
	return (int(clampf(c.r, 0.0, 1.0) * 255.0) << 16) | (int(clampf(c.g, 0.0, 1.0) * 255.0) << 8) | int(clampf(c.b, 0.0, 1.0) * 255.0)


func cell_pos(x: int, y: int, z: int) -> Vector3:
	return origin + Vector3(x, y, z) * vs


## Union of a shape given as a signed distance per cell (callable(p) -> sdf),
## evaluated over the cells of [lo, hi] only. Generic but slower: the specific
## shapes below are inlined.
func _range(lo: Vector3, hi: Vector3) -> Array:
	var a := ((lo - origin) / vs).floor() - Vector3.ONE * 2.0
	var b := ((hi - origin) / vs).ceil() + Vector3.ONE * 2.0
	return [maxi(1, int(a.x)), maxi(1, int(a.y)), maxi(1, int(a.z)),
		mini(sx - 2, int(b.x)), mini(sy - 2, int(b.y)), mini(sz - 2, int(b.z))]


func _put(i: int, sdf: float, c: int, k: int, subtract: bool) -> void:
	var v := clampf(0.5 - sdf / vs, 0.0, 1.0)
	if subtract:
		var cut := 1.0 - v
		if cut < d[i]:
			d[i] = cut
		return
	if v > d[i]:
		d[i] = v
		if v > 0.2:
			col[i] = c
			kind[i] = k


func sphere(c: Vector3, r: float, color: Color, k: int = Vox.K_PAINT, subtract := false) -> void:
	ellipsoid(c, Vector3(r, r, r), color, k, subtract)


func ellipsoid(c: Vector3, radii: Vector3, color: Color, k: int = Vox.K_PAINT, subtract := false) -> void:
	var rg := _range(c - radii, c + radii)
	var pc := _pack(color)
	var rmin := minf(radii.x, minf(radii.y, radii.z))
	for y in range(rg[1], rg[4] + 1):
		for z in range(rg[2], rg[5] + 1):
			for x in range(rg[0], rg[3] + 1):
				var p := cell_pos(x, y, z) - c
				var q := Vector3(p.x / radii.x, p.y / radii.y, p.z / radii.z)
				var sdf := (q.length() - 1.0) * rmin
				_put((y * sz + z) * sx + x, sdf, pc, k, subtract)


## Capsule / rounded rod between a and b (pipes, rails, limbs).
func capsule(a: Vector3, b: Vector3, r: float, color: Color, k: int = Vox.K_PAINT, subtract := false, r_b: float = -1.0) -> void:
	if r_b < 0.0:
		r_b = r
	var rr := maxf(r, r_b)
	var rg := _range(Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)) - Vector3.ONE * rr,
		Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)) + Vector3.ONE * rr)
	var pc := _pack(color)
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 1e-8)
	for y in range(rg[1], rg[4] + 1):
		for z in range(rg[2], rg[5] + 1):
			for x in range(rg[0], rg[3] + 1):
				var p := cell_pos(x, y, z) - a
				var h := clampf(p.dot(ab) / l2, 0.0, 1.0)
				var sdf := (p - ab * h).length() - lerpf(r, r_b, h)
				_put((y * sz + z) * sx + x, sdf, pc, k, subtract)


## Flat-capped cylinder between a and b with rounded rim (tanks, drums, ducts).
func cylinder(a: Vector3, b: Vector3, r: float, color: Color, k: int = Vox.K_PAINT, rim: float = 0.0, subtract := false) -> void:
	var rg := _range(Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)) - Vector3.ONE * r,
		Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)) + Vector3.ONE * r)
	var pc := _pack(color)
	var ab := b - a
	var len := ab.length()
	var ax := ab / maxf(len, 1e-6)
	var mid := (a + b) * 0.5
	for y in range(rg[1], rg[4] + 1):
		for z in range(rg[2], rg[5] + 1):
			for x in range(rg[0], rg[3] + 1):
				var p := cell_pos(x, y, z) - mid
				var along := p.dot(ax)
				var radial := (p - ax * along).length()
				var qx := radial - (r - rim)
				var qy := absf(along) - (len * 0.5 - rim)
				var sdf := Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - rim
				_put((y * sz + z) * sx + x, sdf, pc, k, subtract)


## Rounded box (centre, half extents, corner radius) with an optional yaw.
func round_box(c: Vector3, half: Vector3, radius: float, color: Color, k: int = Vox.K_PAINT, subtract := false, basis := Basis.IDENTITY) -> void:
	var ext := half.length()
	var rg := _range(c - Vector3.ONE * ext, c + Vector3.ONE * ext)
	var pc := _pack(color)
	var inv := basis.inverse()
	var h := half - Vector3.ONE * radius
	for y in range(rg[1], rg[4] + 1):
		for z in range(rg[2], rg[5] + 1):
			for x in range(rg[0], rg[3] + 1):
				var p := inv * (cell_pos(x, y, z) - c)
				var q := p.abs() - h
				var sdf := Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - radius
				_put((y * sz + z) * sx + x, sdf, pc, k, subtract)


## Torus around `axis` through c (handwheels, collars, ring frames).
func torus(c: Vector3, axis: Vector3, big_r: float, small_r: float, color: Color, k: int = Vox.K_PAINT) -> void:
	var e := big_r + small_r
	var rg := _range(c - Vector3.ONE * e, c + Vector3.ONE * e)
	var pc := _pack(color)
	var ax := axis.normalized()
	for y in range(rg[1], rg[4] + 1):
		for z in range(rg[2], rg[5] + 1):
			for x in range(rg[0], rg[3] + 1):
				var p := cell_pos(x, y, z) - c
				var along := p.dot(ax)
				var radial := (p - ax * along).length()
				var sdf := Vector2(radial - big_r, along).length() - small_r
				_put((y * sz + z) * sx + x, sdf, pc, k, false)


## Noise-displaced ellipsoid (rocks, boulders, sponges, sediment mounds):
## the noise is added to the signed distance, so lumps can be many voxels deep.
func blob(c: Vector3, radii: Vector3, color: Color, k: int, noise: Noise, amount: float, freq: float = 1.0, subtract := false) -> void:
	var rg := _range(c - radii - Vector3.ONE * amount, c + radii + Vector3.ONE * amount)
	var pc := _pack(color)
	var rmin := minf(radii.x, minf(radii.y, radii.z))
	for y in range(rg[1], rg[4] + 1):
		for z in range(rg[2], rg[5] + 1):
			for x in range(rg[0], rg[3] + 1):
				var w := cell_pos(x, y, z)
				var p := w - c
				var q := Vector3(p.x / radii.x, p.y / radii.y, p.z / radii.z)
				var sdf := (q.length() - 1.0) * rmin
				if sdf > amount + vs * 2.0:
					continue
				var f := w * freq
				sdf += noise.get_noise_3d(f.x, f.y, f.z) * amount
				_put((y * sz + z) * sx + x, sdf, pc, k, subtract)


## Selective smoothing: the cells of `g` whose material is flagged in `smooth`
## become density (box-blurred `passes` times) with their own colours.
func from_voxels(g: VoxelGrid, smooth: PackedByteArray, k: int, passes: int = 1) -> void:
	var gs := g.size()
	for y in gs.y:
		for z in gs.z:
			for x in gs.x:
				var m := g.get_m(x, y, z)
				if m == 0 or smooth[m] == 0:
					continue
				var p := g.origin + Vector3(x + 1.5, y + 1.5, z + 1.5) * g.vs
				var c := Vector3i(((p - origin) / vs).floor())
				if c.x < 1 or c.y < 1 or c.z < 1 or c.x >= sx - 1 or c.y >= sy - 1 or c.z >= sz - 1:
					continue
				var i := (c.y * sz + c.z) * sx + c.x
				d[i] = 1.0
				col[i] = g.col[((y + 1) * g.sz + z + 1) * g.sx + x + 1]
				kind[i] = k
	for p in passes:
		blur()


## One 3x3x3 box blur of the density (colours stay).
func blur() -> void:
	var src := d.duplicate()
	var sxy := sx * sz
	for axis in 3:
		var step := 1 if axis == 0 else (sx if axis == 1 else sxy)
		var tmp := src.duplicate()
		for y in range(1, sy - 1):
			for z in range(1, sz - 1):
				var row := (y * sz + z) * sx
				for x in range(1, sx - 1):
					var i := row + x
					tmp[i] = (src[i - step] + src[i] + src[i + step]) / 3.0
		src = tmp
	d = src
