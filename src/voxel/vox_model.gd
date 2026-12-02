class_name VoxModel
extends RefCounted
## One prop modelled in metres: sharp voxels (VoxelGrid -> VoxelMesher) and
## smooth shapes (DensityGrid -> SmoothMesher) in the same local space, built
## into one ArrayMesh with two surfaces. Local frame: x width, y up (0 =
## floor), z depth, front facing +Z. The smooth grid is fitted around the
## smooth shapes only, so it stays small.

var vs: float
var vs_smooth: float
var lo: Vector3
var g: VoxelGrid
var _ops: Array = []
var _smooth_lo := Vector3.INF
var _smooth_hi := -Vector3.INF
var _from_voxels: Array = []

static var sharp_material: ShaderMaterial
static var smooth_material: ShaderMaterial


static func materials() -> void:
	if sharp_material == null:
		sharp_material = ShaderMaterial.new()
		sharp_material.shader = load("res://src/voxel/shaders/voxel_model.gdshader")
		smooth_material = ShaderMaterial.new()
		smooth_material.shader = load("res://src/voxel/shaders/smooth_model.gdshader")


## size: bounding box in metres (x, y, z), centred on x/z, y from 0.
func _init(size: Vector3, voxel_size: float = 0.04, smooth_voxel: float = -1.0) -> void:
	vs = voxel_size
	vs_smooth = smooth_voxel if smooth_voxel > 0.0 else voxel_size
	lo = Vector3(-size.x * 0.5, 0.0, -size.z * 0.5)
	var cells := Vector3i((size / vs).ceil())
	g = VoxelGrid.new(cells, vs, lo)


func _cell(p: Vector3) -> Vector3i:
	return Vector3i(((p - lo) / vs).floor())


## Sharp box between corners a and b (metres, any order).
func box(a: Vector3, b: Vector3, c: Color, m: int = Vox.SOLID) -> void:
	var mn := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var mx := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	var c0 := Vector3i(((mn - lo) / vs + Vector3.ONE * 0.5).floor())
	var c1 := Vector3i(((mx - lo) / vs - Vector3.ONE * 0.5).ceil())
	c1 = Vector3i(maxi(c1.x, c0.x), maxi(c1.y, c0.y), maxi(c1.z, c0.z))
	g.box(c0, c1, m, c)


## Sharp box by centre and size.
func cbox(center: Vector3, size: Vector3, c: Color, m: int = Vox.SOLID) -> void:
	box(center - size * 0.5, center + size * 0.5, c, m)


## Carve a sharp box.
func carve(a: Vector3, b: Vector3) -> void:
	box(a, b, Color.BLACK, Vox.AIR)


## Flat disc in the XY plane (normal Z): bulkheads. Filled where the cell
## centre lies within r of (cx, cy), between z0 and z1. m = AIR carves.
func disc_z(cx: float, cy: float, r: float, z0: float, z1: float, c: Color, m: int = Vox.SOLID) -> void:
	var gs := g.size()
	for y in gs.y:
		var py := lo.y + (y + 0.5) * vs
		if absf(py - cy) > r:
			continue
		for x in gs.x:
			var px := lo.x + (x + 0.5) * vs
			if Vector2(px - cx, py - cy).length() > r:
				continue
			for z in gs.z:
				var pz := lo.z + (z + 0.5) * vs
				if pz >= z0 and pz <= z1:
					g.set_v(x, y, z, m, c)


## A row of small emissive indicators along x at height y, depth z.
func leds(x0: float, x1: float, y: float, z: float, colors: Array, step: float = 0.08, sz: float = 0.04) -> void:
	var n := int((x1 - x0) / step) + 1
	for i in n:
		var c: Color = colors[i % colors.size()]
		var x := x0 + i * step
		cbox(Vector3(x, y, z), Vector3(sz, sz, sz), c, Vox.LED)


func _grow(a: Vector3, b: Vector3) -> void:
	_smooth_lo = Vector3(minf(_smooth_lo.x, minf(a.x, b.x)), minf(_smooth_lo.y, minf(a.y, b.y)), minf(_smooth_lo.z, minf(a.z, b.z)))
	_smooth_hi = Vector3(maxf(_smooth_hi.x, maxf(a.x, b.x)), maxf(_smooth_hi.y, maxf(a.y, b.y)), maxf(_smooth_hi.z, maxf(a.z, b.z)))


func sphere(c: Vector3, r: float, color: Color, k: int = Vox.K_PAINT) -> void:
	ellipsoid(c, Vector3(r, r, r), color, k)


func ellipsoid(c: Vector3, radii: Vector3, color: Color, k: int = Vox.K_PAINT) -> void:
	_grow(c - radii, c + radii)
	_ops.append(["ellipsoid", c, radii, color, k])


func capsule(a: Vector3, b: Vector3, r: float, color: Color, k: int = Vox.K_PAINT, r_b: float = -1.0) -> void:
	var rr := maxf(r, r_b)
	_grow(a - Vector3.ONE * rr, a + Vector3.ONE * rr)
	_grow(b - Vector3.ONE * rr, b + Vector3.ONE * rr)
	_ops.append(["capsule", a, b, r, color, k, r_b])


func cylinder(a: Vector3, b: Vector3, r: float, color: Color, k: int = Vox.K_PAINT, rim: float = 0.01) -> void:
	_grow(a - Vector3.ONE * r, a + Vector3.ONE * r)
	_grow(b - Vector3.ONE * r, b + Vector3.ONE * r)
	_ops.append(["cylinder", a, b, r, color, k, rim])


func rbox(c: Vector3, half: Vector3, radius: float, color: Color, k: int = Vox.K_PAINT, basis := Basis.IDENTITY) -> void:
	var e := Vector3.ONE * half.length()
	_grow(c - e, c + e)
	_ops.append(["rbox", c, half, radius, color, k, basis])


func torus(c: Vector3, axis: Vector3, big_r: float, small_r: float, color: Color, k: int = Vox.K_PAINT) -> void:
	var e := Vector3.ONE * (big_r + small_r)
	_grow(c - e, c + e)
	_ops.append(["torus", c, axis, big_r, small_r, color, k])


func cut_sphere(c: Vector3, r: float) -> void:
	_ops.append(["cut_sphere", c, r])


func cut_cylinder(a: Vector3, b: Vector3, r: float) -> void:
	_ops.append(["cut_cyl", a, b, r])


## Selective smoothing of this model's own sharp voxels: every cell of
## material `m` is removed from the sharp mesh and rebuilt smooth (blurred).
func smooth_cells(m: int, k: int = Vox.K_RUBBER) -> void:
	_from_voxels.append([m, k])
	var gs := g.size()
	_grow(lo, lo + Vector3(gs) * vs)


func build() -> ArrayMesh:
	materials()
	var mesh := ArrayMesh.new()
	var skip := PackedByteArray()
	if not _from_voxels.is_empty():
		skip.resize(16)
		for fv in _from_voxels:
			skip[fv[0]] = 1
	var a := VoxelMesher.build_arrays(g, Vector3.ZERO, 0.012, skip)
	if not a.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(mesh.get_surface_count() - 1, sharp_material)
	if _smooth_lo.x < INF:
		var dg := DensityGrid.around(_smooth_lo, _smooth_hi, vs_smooth)
		for fv in _from_voxels:
			var mask := PackedByteArray()
			mask.resize(16)
			mask[fv[0]] = 1
			dg.from_voxels(g, mask, fv[1], 1)
		for op in _ops:
			match op[0]:
				"ellipsoid": dg.ellipsoid(op[1], op[2], op[3], op[4])
				"capsule": dg.capsule(op[1], op[2], op[3], op[4], op[5], false, op[6])
				"cylinder": dg.cylinder(op[1], op[2], op[3], op[4], op[5], op[6])
				"rbox": dg.round_box(op[1], op[2], op[3], op[4], op[5], false, op[6])
				"torus": dg.torus(op[1], op[2], op[3], op[4], op[5], op[6])
				"cut_sphere": dg.sphere(op[1], op[2], Color.BLACK, 0, true)
				"cut_cyl": dg.cylinder(op[1], op[2], op[3], Color.BLACK, 0, 0.0, true)
		var b := SmoothMesher.build_arrays(dg)
		if not b.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			mesh.surface_set_material(mesh.get_surface_count() - 1, smooth_material)
	return mesh
