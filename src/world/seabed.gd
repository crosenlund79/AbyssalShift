class_name Seabed
extends Node3D
## The sea floor around Haldane Station: a procedural heightfield (a level
## shelf where the station stands, rolling sediment, a steep drop-off into a
## trench south of the observation dome), noise-displaced smooth-voxel rocks
## and boulders (SmoothMesher) and sessile life, all instanced.

const SIZE := 300.0
const STEP := 1.0
const CENTER := Vector3(0.0, 0.0, 25.0)

var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _n3 := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _rock_mat: ShaderMaterial


func _init() -> void:
	_n1.seed = 61
	_n1.frequency = 0.012
	_n1.fractal_octaves = 4
	_n2.seed = 7
	_n2.frequency = 0.08
	_n2.fractal_octaves = 3
	_n3.seed = 19
	_n3.frequency = 0.03
	_rng.seed = 612


## Seabed height at a point (world metres).
func height(x: float, z: float) -> float:
	var base := Station.SEABED_Y - 0.12
	var d := Vector2(x, z - 2.0).length()
	var wild := smoothstep(16.0, 42.0, d)
	var h := base + _n1.get_noise_2d(x, z) * 5.0 * wild + _n2.get_noise_2d(x, z) * (0.12 + 0.5 * wild)
	# the drop-off: a ragged edge south of the dome, falling into the trench
	var edge := 19.0 + _n3.get_noise_2d(x * 1.5, 0.0) * 6.0 + absf(x) * 0.12
	var fall := smoothstep(edge, edge + 26.0, z)
	h -= fall * (34.0 + _n1.get_noise_2d(x * 0.5, z * 0.5) * 10.0)
	h += smoothstep(edge - 2.0, edge + 6.0, z) * (1.0 - fall) * _n2.get_noise_2d(x * 2.0, z * 2.0) * 2.5
	# a low rocky rise to the north-west
	h += smoothstep(40.0, 12.0, Vector2(x + 32.0, z + 26.0).length()) * 5.0
	return h


func build() -> void:
	_terrain()
	_rocks()
	_life()


func _terrain() -> void:
	var n := int(SIZE / STEP) + 1
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var x0 := CENTER.x - SIZE * 0.5
	var z0 := CENTER.z - SIZE * 0.5
	for j in n:
		for i in n:
			hs[j * n + i] = height(x0 + i * STEP, z0 + j * STEP)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(n * n)
	norms.resize(n * n)
	uvs.resize(n * n)
	for j in n:
		for i in n:
			var k := j * n + i
			verts[k] = Vector3(x0 + i * STEP, hs[k], z0 + j * STEP)
			var hl := hs[j * n + maxi(i - 1, 0)]
			var hr := hs[j * n + mini(i + 1, n - 1)]
			var hd := hs[maxi(j - 1, 0) * n + i]
			var hu := hs[mini(j + 1, n - 1) * n + i]
			norms[k] = Vector3(hl - hr, 2.0 * STEP, hd - hu).normalized()
			uvs[k] = Vector2(i, j)
	var inds := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			inds.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = inds
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/world/shaders/seabed.gdshader")
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	mi.layers = Station.LAYER_EXT
	add_child(mi)


## Smooth-voxel rocks: noise-displaced blobs, a few shapes, many instances.
func _rock_mesh(seed_i: int, flat: float) -> ArrayMesh:
	var nz := FastNoiseLite.new()
	nz.seed = 100 + seed_i
	nz.frequency = 1.6
	nz.fractal_octaves = 3
	var radii := Vector3(0.8 + 0.3 * _rng.randf(), 0.5 * flat + 0.2 * _rng.randf(), 0.7 + 0.3 * _rng.randf())
	var dg := DensityGrid.around(-radii - Vector3.ONE * 0.4, radii + Vector3.ONE * 0.4, 0.075)
	var c := Color(0.36, 0.34, 0.32).lerp(Color(0.28, 0.27, 0.27), _rng.randf())
	dg.blob(Vector3.ZERO, radii, c, Vox.K_ROCK, nz, 0.28, 1.0)
	if _rng.randf() < 0.6:
		dg.blob(Vector3(0.4, 0.2, -0.2) * radii, radii * 0.55, c, Vox.K_ROCK, nz, 0.2, 1.3)
	var mesh := SmoothMesher.build_mesh(dg, _rock_mat)
	return mesh


func _rocks() -> void:
	VoxModel.materials()
	_rock_mat = VoxModel.smooth_material.duplicate()
	_rock_mat.set_shader_parameter("fouling", 0.85)
	var meshes: Array[ArrayMesh] = []
	for i in 7:
		meshes.append(_rock_mesh(i, 0.6 + 0.6 * (i % 3) / 2.0))
	var xforms: Array = []
	for i in meshes.size():
		xforms.append([])
	var placed := 0
	var tries := 0
	while placed < 260 and tries < 4000:
		tries += 1
		var p := Vector2(_rng.randf_range(-110, 110), _rng.randf_range(-90, 120))
		if _near_station(p, 5.0):
			continue
		var h := height(p.x, p.y)
		var slope := absf(height(p.x + 1.0, p.y) - h) + absf(height(p.x, p.y + 1.0) - h)
		var s := _rng.randf_range(0.25, 1.2)
		if slope > 0.6:
			s *= _rng.randf_range(2.0, 5.0)   # boulders tumble down the drop-off
		elif _rng.randf() < 0.12:
			s *= _rng.randf_range(1.8, 3.0)
		var d := p.length()
		if d < 22.0 and s > 1.3:
			s = 1.0
		var b := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.25, 0.25))
		b = b.scaled(Vector3.ONE * s)
		var k := _rng.randi() % meshes.size()
		xforms[k].append(Transform3D(b, Vector3(p.x, h - 0.15 * s, p.y)))
		placed += 1
	# a few hand-placed rocks around the station for composition
	var near := [Vector3(-8.5, 0, 6.5), Vector3(7.5, 0, 13.0), Vector3(-5.0, 0, 15.5), Vector3(11.0, 0, -9.0), Vector3(-12.0, 0, -6.5), Vector3(4.5, 0, 18.0)]
	for i in near.size():
		var p: Vector3 = near[i]
		var s := 0.6 + 0.4 * (i % 3)
		xforms[i % meshes.size()].append(Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * s), Vector3(p.x, height(p.x, p.z) - 0.1, p.z)))
	for k in meshes.size():
		_multi(meshes[k], xforms[k], "Rocks%d" % k)


func _multi(mesh: Mesh, xforms: Array, nm: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.name = nm
	mmi.layers = Station.LAYER_EXT
	add_child(mmi)
	return mmi


func _near_station(p: Vector2, margin: float) -> bool:
	if absf(p.x) < 3.2 + margin and p.y > -12.0 - margin and p.y < 3.0:
		return true
	if absf(p.y) < 3.2 + margin and p.x > -14.5 - margin and p.x < 19.5 + margin:
		return true
	if Vector2(p.x, p.y - 10.5).length() < 4.8 + margin:
		return true
	if absf(p.x) < 2.0 + margin and p.y > 0.0 and p.y < 8.0:
		return true
	return false


## Sessile life: glass sponges, sea pens, sea cucumbers, brittle stars.
func _life() -> void:
	var sponge := VoxModel.new(Vector3(0.5, 0.8, 0.5), 0.025)
	sponge.cylinder(Vector3(0, 0, 0), Vector3(0, 0.6, 0), 0.12, Color(0.85, 0.8, 0.66), Vox.K_ORGANIC, 0.05)
	sponge.ellipsoid(Vector3(0, 0.55, 0), Vector3(0.17, 0.12, 0.17), Color(0.86, 0.82, 0.7), Vox.K_ORGANIC)
	sponge.cut_cylinder(Vector3(0, 0.3, 0), Vector3(0, 0.75, 0), 0.1)
	var pen := VoxModel.new(Vector3(0.3, 0.7, 0.3), 0.02)
	pen.capsule(Vector3(0, 0, 0), Vector3(0, 0.55, 0), 0.012, Color(0.75, 0.45, 0.35), Vox.K_ORGANIC)
	pen.ellipsoid(Vector3(0, 0.45, 0), Vector3(0.06, 0.18, 0.025), Color(0.9, 0.55, 0.4), Vox.K_ORGANIC)
	var cuc := VoxModel.new(Vector3(0.3, 0.15, 0.4), 0.02)
	cuc.capsule(Vector3(0, 0.05, -0.12), Vector3(0, 0.06, 0.12), 0.05, Color(0.7, 0.35, 0.38), Vox.K_ORGANIC, 0.04)
	var star := VoxModel.new(Vector3(0.5, 0.06, 0.5), 0.015)
	star.sphere(Vector3(0, 0.02, 0), 0.03, Color(0.8, 0.6, 0.5), Vox.K_ORGANIC)
	for i in 5:
		var a := i * TAU / 5.0
		star.capsule(Vector3(0, 0.02, 0), Vector3(cos(a) * 0.2, 0.015, sin(a) * 0.2) + Vector3(0.03 * sin(a * 3.0), 0, 0), 0.01, Color(0.8, 0.6, 0.5), Vox.K_ORGANIC, 0.005)
	var kinds := [[sponge.build(), 40], [pen.build(), 70], [cuc.build(), 45], [star.build(), 60]]
	for kd in kinds:
		var xf: Array = []
		var tries := 0
		while xf.size() < kd[1] and tries < 2000:
			tries += 1
			var r := _rng.randf_range(6.0, 55.0)
			var a := _rng.randf() * TAU
			var p := Vector2(cos(a), sin(a)) * r + Vector2(0, 6)
			if _near_station(p, 1.0):
				continue
			var h := height(p.x, p.y)
			if absf(height(p.x + 1.0, p.y) - h) > 0.5:
				continue
			var s := _rng.randf_range(0.7, 1.4)
			xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, h - 0.02, p.y)))
		_multi(kd[0], xf, "Life")
