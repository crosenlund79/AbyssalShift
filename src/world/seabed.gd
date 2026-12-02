class_name Seabed
extends Node3D
## The sea floor for the current depth scenario: a procedural heightfield
## with a levelled pad under the rig's landing legs, noise-displaced
## smooth-voxel rocks (DensityGrid + SmoothMesher, reused from VP001) and
## sessile life, all instanced.
##   A shelf  - rippled sand, low rocky reef outcrops, sponges, soft corals
##   B deep   - grey sediment plain falling away into a trench ahead
##   C hadal  - pale ooze floor between steep, rocky trench walls

const SIZE := 300.0
const STEP := 1.0
const CENTER := Vector3(0.0, 0.0, 20.0)

var scenario := Scenario.DEEP
var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _n3 := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _rock_mat: ShaderMaterial


func _init(p_scenario: int = Scenario.DEEP) -> void:
	scenario = p_scenario
	_n1.seed = 61 + scenario * 17
	_n1.frequency = 0.012
	_n1.fractal_octaves = 4
	_n2.seed = 7 + scenario * 5
	_n2.frequency = 0.08
	_n2.fractal_octaves = 3
	_n3.seed = 19
	_n3.frequency = 0.03
	_rng.seed = 612 + scenario * 101


## Seabed height at a point (world metres).
func height(x: float, z: float) -> float:
	var base := Station.SEABED_Y - 0.08
	# levelled pad under the rig (an ellipse around the landing legs)
	var pad := Vector2(x / 11.0, (z - 2.5) / 17.0).length()
	var wild := smoothstep(0.9, 1.9, pad)
	var h := base
	match scenario:
		Scenario.SHELF:
			h += _n1.get_noise_2d(x, z) * 2.2 * wild + _n2.get_noise_2d(x, z) * (0.1 + 0.35 * wild)
			# low reef ridges
			var ridge := absf(_n3.get_noise_2d(x * 1.3, z * 1.3))
			h += smoothstep(0.65, 1.0, 1.0 - ridge) * 1.6 * wild
			h -= smoothstep(30.0, 90.0, z) * 8.0
		Scenario.DEEP:
			h += _n1.get_noise_2d(x, z) * 5.0 * wild + _n2.get_noise_2d(x, z) * (0.12 + 0.5 * wild)
			var edge := 26.0 + _n3.get_noise_2d(x * 1.5, 0.0) * 6.0 + absf(x) * 0.12
			var fall := smoothstep(edge, edge + 26.0, z)
			h -= fall * (34.0 + _n1.get_noise_2d(x * 0.5, z * 0.5) * 10.0)
			h += smoothstep(edge - 2.0, edge + 6.0, z) * (1.0 - fall) * _n2.get_noise_2d(x * 2.0, z * 2.0) * 2.5
			h += smoothstep(40.0, 12.0, Vector2(x + 32.0, z + 26.0).length()) * 5.0
		Scenario.HADAL:
			h += _n2.get_noise_2d(x, z) * (0.06 + 0.25 * wild) + _n1.get_noise_2d(x, z) * 0.8 * wild
			# the trench walls: steep, terraced, rising out of the light
			var ax := absf(x + _n1.get_noise_2d(0.0, z) * 8.0)
			var wall := smoothstep(26.0, 48.0, ax)
			h += wall * (55.0 + _n1.get_noise_2d(x * 0.7, z * 0.7) * 18.0)
			h += wall * floor(_n2.get_noise_2d(x * 0.5, z * 0.5) * 3.0) * 1.5
			h += z * 0.015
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
	verts.resize(n * n)
	norms.resize(n * n)
	for j in n:
		for i in n:
			var k := j * n + i
			verts[k] = Vector3(x0 + i * STEP, hs[k], z0 + j * STEP)
			var hl := hs[j * n + maxi(i - 1, 0)]
			var hr := hs[j * n + mini(i + 1, n - 1)]
			var hd := hs[maxi(j - 1, 0) * n + i]
			var hu := hs[mini(j + 1, n - 1) * n + i]
			norms[k] = Vector3(hl - hr, 2.0 * STEP, hd - hu).normalized()
	var inds := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			inds.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = inds
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/world/shaders/seabed.gdshader")
	var sd := Scenario.get_data(scenario)
	mat.set_shader_parameter("mud", sd.mud)
	mat.set_shader_parameter("mud_dark", sd.mud_dark)
	mat.set_shader_parameter("rock", sd.rock)
	mat.set_shader_parameter("caustics", sd.caustics)
	mat.set_shader_parameter("ripples", 1.0 if scenario == Scenario.SHELF else 0.35)
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	mi.layers = Station.LAYER_EXT
	add_child(mi)


func _rock_mesh(seed_i: int, flat: float, c: Color) -> ArrayMesh:
	var nz := FastNoiseLite.new()
	nz.seed = 100 + seed_i + scenario * 31
	nz.frequency = 1.6
	nz.fractal_octaves = 3
	var radii := Vector3(0.8 + 0.3 * _rng.randf(), 0.5 * flat + 0.2 * _rng.randf(), 0.7 + 0.3 * _rng.randf())
	var dg := DensityGrid.around(-radii - Vector3.ONE * 0.4, radii + Vector3.ONE * 0.4, 0.075)
	dg.blob(Vector3.ZERO, radii, c, Vox.K_ROCK, nz, 0.28, 1.0)
	if _rng.randf() < 0.6:
		dg.blob(Vector3(0.4, 0.2, -0.2) * radii, radii * 0.55, c, Vox.K_ROCK, nz, 0.2, 1.3)
	return SmoothMesher.build_mesh(dg, _rock_mat)


func _rocks() -> void:
	VoxModel.materials()
	_rock_mat = VoxModel.smooth_material.duplicate()
	var sd := Scenario.get_data(scenario)
	_rock_mat.set_shader_parameter("fouling", [0.5, 0.85, 0.95][scenario])
	_rock_mat.set_shader_parameter("sediment_color", sd.mud)
	var base_c: Color = sd.rock
	var meshes: Array[ArrayMesh] = []
	for i in 7:
		meshes.append(_rock_mesh(i, 0.6 + 0.6 * (i % 3) / 2.0, base_c.lerp(base_c * 0.8, _rng.randf())))
	var xforms: Array = []
	for i in meshes.size():
		xforms.append([])
	var count: int = [320, 260, 120][scenario]
	var placed := 0
	var tries := 0
	while placed < count and tries < 5000:
		tries += 1
		var p := Vector2(_rng.randf_range(-110, 110), _rng.randf_range(-90, 130))
		if _near_rig(p, 3.0):
			continue
		var h := height(p.x, p.y)
		var slope := absf(height(p.x + 1.0, p.y) - h) + absf(height(p.x, p.y + 1.0) - h)
		var s := _rng.randf_range(0.25, 1.1)
		if slope > 0.6:
			s *= _rng.randf_range(1.6, 3.0)
		elif scenario == Scenario.SHELF and _rng.randf() < 0.3:
			s *= _rng.randf_range(1.5, 3.0)
		elif scenario == Scenario.HADAL and slope < 0.3 and _rng.randf() < 0.7:
			continue   # the trench floor is mostly bare ooze
		if p.length() < 24.0 and s > 1.4:
			s = 1.2
		var b := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.25, 0.25))
		var k := _rng.randi() % meshes.size()
		var sink := 0.15 if slope < 0.6 else 0.25 + slope * 0.35
		xforms[k].append(Transform3D(b.scaled(Vector3.ONE * s), Vector3(p.x, h - sink * s, p.y)))
		placed += 1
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


## Inside the rig's footprint (legs, hangar, dome), plus a margin.
func _near_rig(p: Vector2, margin: float) -> bool:
	if absf(p.x) < 4.5 + margin and p.y > -12.5 - margin and p.y < 17.5 + margin:
		return true
	if Vector2(p.x - Station.BAY_C.x, p.y).length() < 3.8 + margin:
		return true
	if absf(p.y) < 2.0 + margin and p.x > -7.0 - margin and p.x < 0.0:
		return true
	return false


## Sessile life per depth.
func _life() -> void:
	var kinds: Array = []
	match scenario:
		Scenario.SHELF:
			kinds = [[_sponge(Color(0.85, 0.65, 0.3)), 60], [_sea_fan(Color(0.85, 0.35, 0.25)), 45], [_sea_fan(Color(0.9, 0.75, 0.55)), 35], [_anemone(), 50], [_star(Color(0.85, 0.4, 0.2)), 50], [_cucumber(Color(0.45, 0.32, 0.25)), 25]]
		Scenario.DEEP:
			kinds = [[_sponge(Color(0.85, 0.8, 0.66)), 40], [_pen(), 70], [_cucumber(Color(0.7, 0.35, 0.38)), 45], [_star(Color(0.8, 0.6, 0.5)), 60]]
		Scenario.HADAL:
			kinds = [[_xenophyophore(), 55], [_cucumber(Color(0.85, 0.6, 0.62)), 30]]
	for kd in kinds:
		var xf: Array = []
		var tries := 0
		while xf.size() < kd[1] and tries < 3000:
			tries += 1
			var r := _rng.randf_range(5.0, 50.0)
			var a := _rng.randf() * TAU
			var p := Vector2(cos(a), sin(a)) * r + Vector2(0, 8)
			if _near_rig(p, 0.5):
				continue
			var h := height(p.x, p.y)
			if absf(height(p.x + 1.0, p.y) - h) > 0.5:
				continue
			var s := _rng.randf_range(0.7, 1.4)
			xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, h - 0.02, p.y)))
		_multi(kd[0], xf, "Life")


func _sponge(c: Color) -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.5, 0.8, 0.5), 0.025)
	m.cylinder(Vector3(0, 0, 0), Vector3(0, 0.6, 0), 0.12, c, Vox.K_ORGANIC, 0.05)
	m.ellipsoid(Vector3(0, 0.55, 0), Vector3(0.17, 0.12, 0.17), c, Vox.K_ORGANIC)
	m.cut_cylinder(Vector3(0, 0.3, 0), Vector3(0, 0.75, 0), 0.1)
	return m.build()


func _pen() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.3, 0.7, 0.3), 0.02)
	m.capsule(Vector3(0, 0, 0), Vector3(0, 0.55, 0), 0.012, Color(0.75, 0.45, 0.35), Vox.K_ORGANIC)
	m.ellipsoid(Vector3(0, 0.45, 0), Vector3(0.06, 0.18, 0.025), Color(0.9, 0.55, 0.4), Vox.K_ORGANIC)
	return m.build()


func _cucumber(c: Color) -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.3, 0.15, 0.4), 0.02)
	m.capsule(Vector3(0, 0.05, -0.12), Vector3(0, 0.06, 0.12), 0.05, c, Vox.K_ORGANIC, 0.04)
	for i in 5:
		m.capsule(Vector3(0.03 * (i % 2 * 2 - 1), 0.09, -0.08 + i * 0.04), Vector3(0.04 * (i % 2 * 2 - 1), 0.13, -0.08 + i * 0.04), 0.008, c * Color(1.1, 1.1, 1.1), Vox.K_ORGANIC)
	return m.build()


func _star(c: Color) -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.5, 0.06, 0.5), 0.015)
	m.sphere(Vector3(0, 0.02, 0), 0.035, c, Vox.K_ORGANIC)
	for i in 5:
		var a := i * TAU / 5.0
		m.capsule(Vector3(0, 0.02, 0), Vector3(cos(a) * 0.18, 0.015, sin(a) * 0.18), 0.018, c, Vox.K_ORGANIC, 0.006)
	return m.build()


func _sea_fan(c: Color) -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.8, 0.9, 0.2), 0.018)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c.r * 1000.0)
	var tips := [[Vector3(0, 0, 0), Vector3(0, 0.25, 0)]]
	for gen in 3:
		var next := []
		for seg in tips:
			var a: Vector3 = seg[1]
			for b in 2:
				var dir := Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.6, 1.0), rng.randf_range(-0.08, 0.08)).normalized()
				next.append([a, a + dir * (0.22 - gen * 0.04)])
		for seg in tips:
			m.capsule(seg[0], seg[1], 0.012 - 0.002 * gen, c, Vox.K_ORGANIC, 0.008)
		tips = next
	for seg in tips:
		m.capsule(seg[0], seg[1], 0.006, c, Vox.K_ORGANIC, 0.004)
	return m.build()


func _anemone() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.3, 0.3, 0.3), 0.012)
	m.cylinder(Vector3(0, 0, 0), Vector3(0, 0.1, 0), 0.05, Color(0.8, 0.5, 0.45), Vox.K_ORGANIC, 0.02)
	for i in 12:
		var a := i * TAU / 12.0
		m.capsule(Vector3(cos(a) * 0.04, 0.1, sin(a) * 0.04), Vector3(cos(a) * 0.1, 0.17, sin(a) * 0.1), 0.008, Color(0.95, 0.85, 0.75), Vox.K_ORGANIC, 0.004)
	return m.build()


## Xenophyophores: giant single-celled organisms, fragile lumpy mounds.
func _xenophyophore() -> ArrayMesh:
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 6.0
	var dg := DensityGrid.around(Vector3(-0.25, -0.05, -0.25), Vector3(0.25, 0.2, 0.25), 0.02)
	dg.blob(Vector3(0, 0.04, 0), Vector3(0.17, 0.09, 0.15), Color(0.82, 0.78, 0.68), Vox.K_ORGANIC, nz, 0.04, 1.0)
	return SmoothMesher.build_mesh(dg, VoxModel.smooth_material)
