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
const TRENCH_X := 36.0      ## 6,000 m site: where the trench edge starts (starboard)
const TRENCH_DROP := 150.0  ## and how far it falls
## Scanned ground per site: [texture, repeats per metre, strength]
const GROUND_TEX := {
	Scenario.SHELF: ["coral_gravel", 0.5, 0.9],
	Scenario.DEEP: ["rock_ground", 0.45, 0.85],
	Scenario.ABYSSAL: ["rock_ground", 0.28, 0.5],   # fine ooze: only a faint grain
}

var scenario := Scenario.DEEP
var organisms: Array = []    ## Operation 001: catalogued sessile life {id, pos, size}
var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _n3 := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _rock_mat: ShaderMaterial
var _rock_cells := {}   ## Vector2i (3 m cells) -> true where a sizeable rock lies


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
	var pad := Vector2((x - 0.8) / 7.5, z / 11.0).length()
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
		Scenario.ABYSSAL:
			# Operation 001: a manganese-nodule abyssal plain at 5,940 m; to
			# starboard the edge of a trench falls away in rocky terraces,
			# within reach of the ROV's tether and below the rig's rating
			h += _n2.get_noise_2d(x, z) * (0.05 + 0.2 * wild) + _n1.get_noise_2d(x, z) * 0.7 * wild
			var ax := x + _n1.get_noise_2d(0.0, z * 0.8) * 7.0
			var fall := smoothstep(TRENCH_X, TRENCH_X + 70.0, ax)
			h -= fall * (TRENCH_DROP + _n1.get_noise_2d(x * 0.6, z * 0.6) * 14.0)
			h += fall * (1.0 - fall) * floor(_n2.get_noise_2d(x * 0.45, z * 0.45) * 3.0) * 3.0
	return h


func build() -> void:
	_terrain()
	_rocks()
	_outcrops()
	if scenario == Scenario.ABYSSAL:
		_nodules()
	_life()


## Operation 001 (ROV tether): rocky ground where a tether can snag -
## a placed rock nearby, or a steep slope.
func rocky(x: float, z: float) -> bool:
	if _rock_cells.has(Vector2i(floori(x / 3.0), floori(z / 3.0))):
		return true
	var h := height(x, z)
	return absf(height(x + 1.0, z) - h) + absf(height(x, z + 1.0) - h) > 0.9


## A manganese-nodule field: fist-sized black lumps half-buried in the ooze.
func _nodules() -> void:
	var mat := _rock_mat.duplicate() as ShaderMaterial
	mat.set_shader_parameter("fouling", 0.25)
	var meshes: Array[ArrayMesh] = []
	for i in 3:
		meshes.append(_rock_mesh(40 + i, 0.7, Color(0.09, 0.075, 0.06).lerp(Color(0.16, 0.12, 0.08), i / 2.0)))
	var xf: Array = [[], [], []]
	var tries := 0
	var placed := 0
	while placed < 2400 and tries < 9000:
		tries += 1
		var p := Vector2(_rng.randf_range(-60, 70), _rng.randf_range(-55, 95))
		if _near_rig(p, 1.0):
			continue
		var h := height(p.x, p.y)
		if absf(height(p.x + 1.0, p.y) - h) > 0.35:
			continue
		var sc := _rng.randf_range(0.05, 0.13)
		xf[placed % 3].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc, sc * 0.7, sc)), Vector3(p.x, h - sc * 0.25, p.y)))
		placed += 1
	for i in 3:
		var mm := _multi(meshes[i], xf[i], "Nodules%d" % i)
		mm.material_override = mat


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
	# scanned ground (Poly Haven CC0): biogenic gravel on the shelf, fine
	# gravelly sediment in the deep; talus and rock face everywhere
	var tex := GROUND_TEX[scenario] as Array
	for m in [["ground", tex[0]], ["talus", "gray_rocks"], ["rock", "rock_face_03"]]:
		mat.set_shader_parameter(m[0] + "_albedo", PropLibrary.texture(m[1], "diff"))
		mat.set_shader_parameter(m[0] + "_normal", PropLibrary.texture(m[1], "nor_gl"))
	mat.set_shader_parameter("ground_arm", PropLibrary.texture(tex[0], "arm"))
	mat.set_shader_parameter("ground_scale", tex[1])
	mat.set_shader_parameter("ground_amount", tex[2])
	mat.set_shader_parameter("use_textures", 1.0)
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
	var sd := Scenario.get_data(scenario)
	_rock_mat = _scanned_rock_mat("rock_face_03", false)
	_rock_mat.set_shader_parameter("fouling", [0.5, 0.85, 0.95][scenario])
	_rock_mat.set_shader_parameter("sediment_color", sd.mud)
	var base_c: Color = sd.rock
	var meshes: Array[ArrayMesh] = []
	for i in 7:
		meshes.append(_rock_mesh(i, 0.6 + 0.6 * (i % 3) / 2.0, base_c.lerp(base_c * 0.8, _rng.randf())))
	var xforms: Array = []
	for i in meshes.size():
		xforms.append([])
	var count: int = [320, 260, 220][scenario]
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
		elif scenario == Scenario.ABYSSAL and slope < 0.3 and _rng.randf() < 0.7:
			continue   # the trench floor is mostly bare ooze
		if p.length() < 24.0 and s > 1.4:
			s = 1.2
		var b := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.25, 0.25))
		var k := _rng.randi() % meshes.size()
		var sink := 0.15 if slope < 0.6 else 0.25 + slope * 0.35
		xforms[k].append(Transform3D(b.scaled(Vector3.ONE * s), Vector3(p.x, h - sink * s, p.y)))
		if s > 0.6:
			_rock_cells[Vector2i(floori(p.x / 3.0), floori(p.y / 3.0))] = true
		placed += 1
	for k in meshes.size():
		_multi(meshes[k], xforms[k], "Rocks%d" % k)


## Rock material with scanned detail (Poly Haven CC0): triplanar on the
## smooth-voxel boulders (vertex colour = site colour), or the mesh's own UVs.
func _scanned_rock_mat(id: String, uv: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/rock.gdshader")
	if not uv:
		m.set_shader_parameter("rock_albedo", PropLibrary.texture(id, "diff"))
		m.set_shader_parameter("rock_normal", PropLibrary.texture(id, "nor_gl"))
		m.set_shader_parameter("rock_arm", PropLibrary.texture(id, "arm"))
	m.set_shader_parameter("use_uv", 1.0 if uv else 0.0)
	m.set_shader_parameter("use_vertex_color", 0.0 if uv else 1.0)
	return m


## A scanned rock outcrop (Poly Haven coast_rocks_03, 21 x 28 m, decimated
## to 81 k triangles) sunk into the floor at each site, clear of the rig, the
## power site and the ROV's usual ground; its footprint counts as rocky
## ground for the tether.
const OUTCROPS := {
	Scenario.SHELF: [Vector3(-26.0, 0.0, 30.0), 0.6, 1.1],
	Scenario.DEEP: [Vector3(24.0, 0.0, -18.0), 2.2, 1.0],
	Scenario.ABYSSAL: [Vector3(-30.0, 0.0, 26.0), -0.9, 0.9],
}

func _outcrops() -> void:
	const ID := "coast_rocks_03"
	if not PropLibrary.has_model(ID) or not OUTCROPS.has(scenario):
		return
	var o: Array = OUTCROPS[scenario]
	var at: Vector3 = o[0]
	var n := PropLibrary.instance(ID, Station.LAYER_EXT)
	n.name = "Outcrop"
	var sd := Scenario.get_data(scenario)
	var m := _scanned_rock_mat(ID, true)
	for map in ["diff", "nor_gl", "arm"]:
		m.set_shader_parameter({"diff": "rock_albedo", "nor_gl": "rock_normal", "arm": "rock_arm"}[map], PropLibrary.model_texture(ID, map))
	m.set_shader_parameter("base_color", (sd.rock as Color).lerp(sd.mud as Color, 0.25))
	m.set_shader_parameter("hue_keep", 0.1)
	m.set_shader_parameter("fouling", [0.35, 0.7, 0.85][scenario])
	m.set_shader_parameter("sediment_color", sd.mud)
	for mi in PropLibrary.meshes(n):
		mi.material_override = m
	var s: float = o[2]
	var half := Vector2(14.0, 14.0) * s   # rocky-ground cells: any heading
	# seat the scan's base (1.44 m below its origin) just under the lowest
	# ground of its footprint, so it rises from the sediment and never floats;
	# heights exaggerated 1.5x, so the low coastal shelf reads as an outcrop
	var low := INF
	var rot := Basis(Vector3.UP, o[1])
	for fx in 7:
		for fz in 7:
			# the scan spans x -9.6..11.5, z -14.9..13.4 m in its own frame
			var q := at + rot * (Vector3(lerpf(-9.6, 11.5, fx / 6.0), 0.0, lerpf(-14.9, 13.4, fz / 6.0)) * s)
			low = minf(low, height(q.x, q.z))
	var sy := s * 1.5
	n.transform = Transform3D(rot * Basis.from_scale(Vector3(s, sy, s)), Vector3(at.x, low - 0.25 + 1.44 * sy, at.z))
	add_child(n)
	for gx in range(floori((at.x - half.x) / 3.0), floori((at.x + half.x) / 3.0) + 1):
		for gz in range(floori((at.z - half.y) / 3.0), floori((at.z + half.y) / 3.0) + 1):
			_rock_cells[Vector2i(gx, gz)] = true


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


## Inside the rig's footprint (skid, legs, wet porch, viewport), plus a margin.
func _near_rig(p: Vector2, margin: float) -> bool:
	if absf(p.x) < 3.4 + margin and p.y > -7.6 - margin and p.y < 7.4 + margin:
		return true
	if Vector2(p.x - Station.BAY_C.x, p.y - Station.BAY_C.z).length() < 2.3 + margin:
		return true
	return false


## Sessile life per depth.
func _life() -> void:
	var kinds: Array = []
	match scenario:
		Scenario.SHELF:
			# coral patches with Japanese red coral trees among white and
			# orange stony corals, tall sea-pen meadows on the mud
			_reefs()
			kinds = [[_sponge(Color(0.85, 0.65, 0.3)), 60], [_sea_fan(Color(0.85, 0.35, 0.25)), 45], [_sea_fan(Color(0.9, 0.75, 0.55)), 35], [_anemone(), 70], [_star(Color(0.85, 0.4, 0.2)), 50], [_cucumber(Color(0.45, 0.32, 0.25)), 25], [_swaying(_tall_pen(Color(0.86, 0.78, 0.82)), 0.09, 1.0), 90], [_brittle(Color(0.75, 0.55, 0.45)), 70]]
		Scenario.DEEP:
			# VP004: sparser and stranger - glass sponges, bamboo coral, sea
			# lilies on their stalks, brittle stars, sea pens
			kinds = [[_glass_sponge(), 22, "glass_sponge"], [_pen(), 55], [_cucumber(Color(0.7, 0.35, 0.38)), 35], [_brittle(Color(0.82, 0.7, 0.62)), 55], [_swaying(_bamboo_coral(), 0.05, 0.8), 14, "bamboo_coral"], [_swaying(_sea_lily(), 0.06, 0.7), 26]]
		Scenario.ABYSSAL:
			kinds = [[_xenophyophore(), 55, "xenophyophore"], [_cucumber(Color(0.85, 0.6, 0.62)), 30, "sea_pig"]]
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
		var lm := _multi(kd[0], xf, "Life")
		lm.set_instance_shader_parameter("bio", 0.3)
		if kd.size() <= 2:
			lm.set_meta("decor", true)
			# O002 A2: decorative (not a journal species): thinned on Low
			lm.multimesh.visible_instance_count = xf.size() if float(GraphicsSettings.value("decor")) >= 1.0 else int(xf.size() * float(GraphicsSettings.value("decor")))
		if kd.size() > 2:
			for t in xf:
				organisms.append({"id": kd[2], "pos": t.origin + Vector3(0, 0.25, 0), "size": 0.6})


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


# --- VP004 additions ------------------------------------------------------------------

## Duplicate a mesh's smooth material with the bottom-current sway on.
func _swaying(mesh: ArrayMesh, amount: float, h: float) -> ArrayMesh:
	for i in mesh.get_surface_count():
		var m := (mesh.surface_get_material(i) as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("sway", amount)
		m.set_shader_parameter("sway_h", h)
		mesh.surface_set_material(i, m)
	return mesh


## Branching colony grown by recursive forks (coral, gorgonian). planar keeps
## it a fan across the current; knobs = swollen tips; nodes = dark joints.
func _branching(seed_i: int, c: Color, c_tip: Color, height: float, gens: int, r0: float, spread: float, planar := false, knobs := false, nodes := Color(0, 0, 0, 0)) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var vs := clampf(r0 * 0.9, 0.012, 0.025)
	var m := VoxModel.new(Vector3(height, height, height), vs)
	var segs := [[Vector3.ZERO, Vector3.UP, height * 0.28, r0]]
	for g in gens:
		var next := []
		var col := c.lerp(c_tip, float(g) / maxf(gens - 1, 1))
		for sg in segs:
			var a: Vector3 = sg[0]
			var dir: Vector3 = sg[1]
			var b: Vector3 = a + dir * float(sg[2])
			var r: float = sg[3]
			m.capsule(a, b, maxf(r, vs * 0.6), col, Vox.K_ORGANIC, maxf(r * 0.8, vs * 0.55))
			if nodes.a > 0.0:
				m.sphere(b, maxf(r * 1.25, vs * 0.7), nodes, Vox.K_ORGANIC)
			if g == gens - 1:
				if knobs:
					m.sphere(b, maxf(r * 1.7, vs), c_tip, Vox.K_ORGANIC)
				continue
			var kids := 2 if rng.randf() < 0.7 else 3
			for i in kids:
				var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.5), 0.0 if planar else rng.randf_range(-1, 1))
				var nd := (dir + off * spread).normalized()
				nd.y = maxf(nd.y, 0.25)
				if planar:
					nd.z *= 0.15
				next.append([b, nd.normalized(), float(sg[2]) * rng.randf_range(0.68, 0.86), r * 0.72])
		segs = next
	return m.build()


## Reef patches: clusters of white and orange stony-coral bushes with the odd
## red bubblegum-coral tree among them, and coral rubble around.
func _reefs() -> void:
	var white := _branching(31, Color(0.88, 0.86, 0.8), Color(0.97, 0.95, 0.9), 0.55, 5, 0.022, 0.75, false, true)
	var orange := _branching(47, Color(0.86, 0.55, 0.35), Color(0.95, 0.72, 0.5), 0.5, 5, 0.022, 0.8, false, true)
	var bubblegum := _swaying(_branching(59, Color(0.72, 0.2, 0.22), Color(0.9, 0.4, 0.42), 1.1, 4, 0.04, 0.6, true, true), 0.04, 1.1)
	var rubble := _branching(71, Color(0.62, 0.6, 0.55), Color(0.7, 0.68, 0.62), 0.25, 3, 0.02, 1.2, false, false)
	var lists := [[], [], [], []]
	var centres := [Vector2(-9, 16), Vector2(8, 21), Vector2(-15, 4), Vector2(14, 8), Vector2(-4, 28), Vector2(18, -6), Vector2(-17, -12), Vector2(3, 13)]
	for ci in centres.size():
		var cc: Vector2 = centres[ci]
		organisms.append({"id": "lophelia", "pos": Vector3(cc.x, height(cc.x, cc.y) + 0.3, cc.y), "size": 2.6})
		for i in 26:
			var p := cc + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _rng.randf_range(0.3, 2.8)
			if _near_rig(p, 1.0):
				continue
			var k := 0 if _rng.randf() < 0.55 else (1 if _rng.randf() < 0.6 else 3)
			if i < 4:
				k = 2   # O002: Japanese red coral trees (Corallium japonicum)
			var s := _rng.randf_range(0.7, 1.7) if k != 2 else _rng.randf_range(0.8, 1.3)
			var h := height(p.x, p.y)
			lists[k].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, h - 0.04, p.y)))
	var meshes := [white, orange, bubblegum, rubble]
	for k in 4:
		_multi(meshes[k], lists[k], "Reef").set_instance_shader_parameter("bio", 0.35 if k < 3 else 0.0)


## Tall sea pen (Funiculina): a slender whip up to a metre with polyps.
func _tall_pen(c: Color) -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.24, 1.1, 0.24), 0.012)
	var prev := Vector3.ZERO
	for i in 10:
		var t := (i + 1) / 10.0
		var p := Vector3(sin(t * 2.2) * 0.05, t * 1.0, 0.0)
		m.capsule(prev, p, 0.008, c, Vox.K_ORGANIC, 0.007)
		if i > 3:
			m.sphere(p + Vector3(0.012 * (1 if i % 2 == 0 else -1), 0, 0.008), 0.008, c * Color(1.08, 1.05, 1.08), Vox.K_ORGANIC)
		prev = p
	return m.build()


## Brittle star: a small disc, five long thin curling arms.
func _brittle(c: Color) -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.45, 0.05, 0.45), 0.01)
	m.ellipsoid(Vector3(0, 0.012, 0), Vector3(0.028, 0.012, 0.028), c, Vox.K_ORGANIC)
	for i in 5:
		var a := i * TAU / 5.0
		var prev := Vector3(cos(a), 0, sin(a)) * 0.022 + Vector3(0, 0.01, 0)
		for j in 5:
			var aa := a + (j + 1) * 0.18 * (1 if i % 2 == 0 else -1)
			var p := Vector3(cos(aa), 0, sin(aa)) * (0.022 + (j + 1) * 0.034) + Vector3(0, 0.008 + 0.006 * sin(j * 1.3 + i), 0)
			m.capsule(prev, p, 0.0055 - j * 0.0007, c, Vox.K_ORGANIC)
			prev = p
	return m.build()


## Glass sponge: a pale latticed vase on a short stalk.
func _glass_sponge() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.3, 0.6, 0.3), 0.012)
	var c := Color(0.88, 0.86, 0.78)
	m.capsule(Vector3(0, 0, 0), Vector3(0, 0.12, 0), 0.025, c, Vox.K_ORGANIC, 0.04)
	m.capsule(Vector3(0, 0.1, 0), Vector3(0, 0.48, 0), 0.045, c, Vox.K_ORGANIC, 0.075)
	m.cut_cylinder(Vector3(0, 0.2, 0), Vector3(0, 0.6, 0), 0.055)
	for i in 4:
		m.torus(Vector3(0, 0.2 + i * 0.08, 0), Vector3.UP, 0.05 + i * 0.007, 0.007, c * Color(1.04, 1.04, 1.04), Vox.K_ORGANIC)
	return m.build()


## Bamboo coral: a white fan with dark joints.
func _bamboo_coral() -> ArrayMesh:
	return _branching(83, Color(0.92, 0.9, 0.84), Color(0.96, 0.95, 0.9), 0.8, 4, 0.016, 0.55, true, false, Color(0.3, 0.22, 0.16))


## Stalked sea lily (crinoid): a thin stalk with whorls of cirri and a crown
## of feathery arms bent back into the current.
func _sea_lily() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.4, 0.8, 0.4), 0.012)
	var c := Color(0.85, 0.75, 0.55)
	var top := Vector3(0.02, 0.6, 0.0)
	m.capsule(Vector3.ZERO, Vector3(0.0, 0.3, 0.0), 0.009, c, Vox.K_ORGANIC, 0.007)
	m.capsule(Vector3(0.0, 0.3, 0.0), top, 0.007, c, Vox.K_ORGANIC, 0.006)
	for w in 3:
		var y := 0.15 + w * 0.15
		for i in 5:
			var a := i * TAU / 5.0 + w
			m.capsule(Vector3(0, y, 0), Vector3(cos(a) * 0.05, y - 0.02, sin(a) * 0.05), 0.0035, c * Color(0.9, 0.9, 0.9), Vox.K_ORGANIC)
	m.sphere(top, 0.02, c, Vox.K_ORGANIC)
	for i in 10:
		var a := i * TAU / 10.0
		var d := Vector3(cos(a), 0, sin(a))
		var p1 := top + d * 0.08 + Vector3(0, 0.07, 0)
		var p2 := top + d * 0.15 + Vector3(0.05, 0.08, 0)
		var p3 := top + d * 0.19 + Vector3(0.1, 0.02, 0)
		m.capsule(top, p1, 0.006, c, Vox.K_ORGANIC, 0.005)
		m.capsule(p1, p2, 0.005, c, Vox.K_ORGANIC, 0.004)
		m.capsule(p2, p3, 0.004, c * Color(1.05, 1.0, 0.95), Vox.K_ORGANIC, 0.003)
	return m.build()

