class_name MarineLife
extends Node3D
## Moving life outside the station: fish schools drawn to the floodlit
## water, slow solitary bottom fish, drifting glowing jellyfish, the marine
## snow around the viewer, and - rarely - something very large passing beyond
## the reach of the lights (Silhouettes, a separate child).

var seabed: Seabed
var volumes: Array = []
var scenario := Scenario.DEEP
var _schools: Array = []   ## {mm, center, radius, speed, phase, fish: [offsets], y}
var _solos: Array = []
var _jellies: Array = []
var _swarms: Array = []
var _snow: GPUParticles3D
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func build(p_seabed: Seabed, p_volumes: Array, p_scenario: int = Scenario.DEEP) -> void:
	seabed = p_seabed
	volumes = p_volumes
	scenario = p_scenario
	_rng.seed = 2024 + scenario
	match scenario:
		Scenario.SHELF:
			_make_schools(_fish_mesh(0.3, Color(0.7, 0.74, 0.76), Color(0.92, 0.92, 0.88)), 7, 24, 3.5, 7.0)
			_solo(_fish_mesh(0.95, Color(0.42, 0.36, 0.28), Color(0.62, 0.55, 0.45)), 0.95, 4, 2.5, 0.6)
			_solo(_fish_mesh(0.45, Color(0.75, 0.55, 0.2), Color(0.9, 0.8, 0.55)), 0.45, 6, 6.0, 1.5)
			_jellyfish(3, false)
		Scenario.DEEP:
			_make_schools(_fish_mesh(0.28, Color(0.62, 0.64, 0.66), Color(0.85, 0.85, 0.82)), 4, 16, 4.0, 7.0)
			_solo(_fish_mesh(0.7, Color(0.45, 0.44, 0.42), Color(0.6, 0.58, 0.55)), 0.7, 6, 3.5, 0.35)
			_jellyfish(9, true)
		Scenario.HADAL:
			_amphipods()
			_solo(_snailfish_mesh(), 0.28, 5, 2.0, 0.25)
			_jellyfish(2, true)
	_marine_snow()


func _creature_mat(mode: int, len_m: float, spd: float, amt: float, jelly := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/jelly.gdshader" if jelly else "res://src/world/shaders/creature.gdshader")
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("length_m", len_m)
	m.set_shader_parameter("speed", spd)
	m.set_shader_parameter("amount", amt)
	return m


func _fish_mesh(len_m: float, c: Color, belly: Color) -> ArrayMesh:
	var m := VoxModel.new(Vector3(len_m * 0.6, len_m * 0.5, len_m * 1.3), len_m / 22.0)
	var h := len_m * 0.25
	m.ellipsoid(Vector3(0, h, len_m * 0.05), Vector3(len_m * 0.11, len_m * 0.15, len_m * 0.42), c, Vox.K_ORGANIC)
	m.ellipsoid(Vector3(0, h - len_m * 0.05, len_m * 0.08), Vector3(len_m * 0.09, len_m * 0.08, len_m * 0.3), belly, Vox.K_ORGANIC)
	m.rbox(Vector3(0, h, -len_m * 0.45), Vector3(len_m * 0.015, len_m * 0.14, len_m * 0.08), len_m * 0.01, c, Vox.K_ORGANIC)
	m.rbox(Vector3(0, h + len_m * 0.15, 0.0), Vector3(len_m * 0.012, len_m * 0.05, len_m * 0.12), len_m * 0.008, c, Vox.K_ORGANIC)
	var mesh := m.build()
	return mesh


func _make_schools(small: ArrayMesh, n_schools: int, per: int, spread: float, beat: float) -> void:
	for s in small.get_surface_count():
		small.surface_set_material(s, _creature_mat(0, 0.28, 9.0, 0.035))
	var centers := [Vector3(-12.0, 1.5, 24.0), Vector3(10.0, 0.5, 26.0), Vector3(-15.0, 0.0, -14.0), Vector3(4.0, -1.0, 32.0), Vector3(16.0, 2.5, 10.0), Vector3(-18.0, 3.0, 8.0), Vector3(0.0, 6.0, 22.0)]
	for ci in n_schools:
		var c: Vector3 = centers[ci % centers.size()]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = small
		mm.instance_count = per
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.layers = Station.LAYER_EXT
		mmi.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
		add_child(mmi)
		var offs := []
		for i in per:
			offs.append(Vector3(_rng.randf_range(-1.0, 1.0) * spread * 0.4, _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.0, 1.0) * spread * 0.4))
		_schools.append({"mm": mm, "c": c, "r": _rng.randf_range(4.0, 7.0), "w": _rng.randf_range(0.08, 0.14) * (1 if _rng.randf() < 0.5 else -1), "ph": _rng.randf() * TAU, "o": offs})



## Solitary fish cruising slow loops just above the bottom.
func _solo(big: ArrayMesh, len_m: float, count: int, beat: float, above: float) -> void:
	for s in big.get_surface_count():
		big.surface_set_material(s, _creature_mat(0, len_m, beat, len_m * 0.11))
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = big
		mi.layers = Station.LAYER_EXT
		add_child(mi)
		var a := _rng.randf() * TAU
		_solos.append({"n": mi, "c": Vector3(cos(a) * _rng.randf_range(8, 30), 0, sin(a) * _rng.randf_range(8, 30) + 8.0), "r": _rng.randf_range(5, 12), "w": _rng.randf_range(0.03, 0.06) * (2.0 if len_m < 0.5 else 1.0), "ph": _rng.randf() * TAU, "above": above})


## Hadal snailfish: pale, translucent-looking, tadpole-shaped.
func _snailfish_mesh() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.12, 0.12, 0.34), 0.008)
	var c := Color(0.95, 0.82, 0.8)
	m.ellipsoid(Vector3(0, 0.05, 0.08), Vector3(0.035, 0.035, 0.06), c, Vox.K_ORGANIC)
	m.capsule(Vector3(0, 0.05, 0.06), Vector3(0, 0.05, -0.13), 0.03, c, Vox.K_ORGANIC, 0.006)
	m.rbox(Vector3(0, 0.05, -0.04), Vector3(0.004, 0.035, 0.1), 0.003, c * Color(1.0, 0.95, 0.95), Vox.K_ORGANIC)
	m.sphere(Vector3(0.022, 0.06, 0.12), 0.007, Color(0.15, 0.12, 0.12), Vox.K_ORGANIC)
	m.sphere(Vector3(-0.022, 0.06, 0.12), 0.007, Color(0.15, 0.12, 0.12), Vox.K_ORGANIC)
	return m.build()


## Amphipod swarms: thousands of scavengers in the real trench; here a few
## hundred pale shrimp-like specks hopping over the ooze near the lights.
func _amphipods() -> void:
	var m := VoxModel.new(Vector3(0.03, 0.02, 0.04), 0.0025)
	var c := Color(0.95, 0.9, 0.85)
	m.capsule(Vector3(0, 0.008, -0.012), Vector3(0, 0.01, 0.012), 0.005, c, Vox.K_ORGANIC, 0.004)
	m.capsule(Vector3(0, 0.01, 0.012), Vector3(0, 0.004, 0.018), 0.003, c, Vox.K_ORGANIC)
	var mesh := m.build()
	for s in mesh.get_surface_count():
		mesh.surface_set_material(s, _creature_mat(0, 0.03, 20.0, 0.002))
	var centers := [Vector3(-4.0, 0, 21.0), Vector3(3.5, 0, 19.0), Vector3(-7.0, 0, 12.0)]
	for c0 in centers:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = 90
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.layers = Station.LAYER_EXT
		mmi.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
		add_child(mmi)
		var offs := []
		for i in 90:
			offs.append(Vector3(_rng.randf_range(-2.5, 2.5), 0.0, _rng.randf_range(-2.5, 2.5)))
		_swarms.append({"mm": mm, "c": c0, "o": offs, "ph": _rng.randf() * TAU})


func _jellyfish(count: int, glowing: bool) -> void:
	var m := VoxModel.new(Vector3(0.6, 0.8, 0.6), 0.02)
	m.ellipsoid(Vector3(0, 0.6, 0), Vector3(0.2, 0.14, 0.2), Color(0.7, 0.8, 0.9), Vox.K_ORGANIC)
	m.cut_sphere(Vector3(0, 0.5, 0), 0.17)
	for i in 8:
		var a := i * TAU / 8.0
		var p := Vector3(cos(a) * 0.14, 0.52, sin(a) * 0.14)
		m.capsule(p, p + Vector3(cos(a + 0.6) * 0.04, -0.45 - 0.1 * (i % 3), sin(a + 0.6) * 0.04), 0.006, Color(0.8, 0.6, 0.7), Vox.K_ORGANIC, 0.003)
	var mesh := m.build()
	var mat := _creature_mat(1, 0.4, 1.6, 0.0, true)
	mat.set_shader_parameter("glow_tint", Color(0.35, 0.75, 1.0))
	for s in mesh.get_surface_count():
		mesh.surface_set_material(s, mat)
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.layers = Station.LAYER_EXT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter("phase", _rng.randf() * TAU)
		mi.set_instance_shader_parameter("glow", (_rng.randf_range(0.2, 0.9) if i % 3 == 0 else 0.05) if glowing else 0.0)
		add_child(mi)
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(9.0, 26.0)
		var base := Vector3(cos(a) * r, _rng.randf_range(1.0, 9.0), sin(a) * r + 10.0)
		mi.position = base
		_jellies.append({"n": mi, "p": base, "v": Vector3(_rng.randf_range(-0.08, 0.08), 0, _rng.randf_range(-0.08, 0.08)), "ph": _rng.randf() * TAU})


func _marine_snow() -> void:
	_snow = GPUParticles3D.new()
	_snow.name = "MarineSnow"
	var sd := Scenario.get_data(scenario)
	_snow.amount = sd.snow
	_snow.lifetime = 24.0
	_snow.preprocess = 24.0
	_snow.local_coords = false
	_snow.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	_snow.layers = Station.LAYER_EXT
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 10, 18)
	pm.gravity = Vector3(0, -0.018, 0)
	pm.direction = Vector3(0.3, -1, 0.1)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.06
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 6.0
	pm.turbulence_noise_speed_random = 0.3
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.06
	pm.scale_min = 0.4
	pm.scale_max = 1.6
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0))
	grad.add_point(0.1, Color(1, 1, 1, 1))
	grad.add_point(0.9, Color(1, 1, 1, 1))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	_snow.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.022)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://src/world/shaders/snow.gdshader")
	var va: Array[Vector4] = []
	var vb: Array[Vector4] = []
	for v in volumes:
		va.append(Vector4(v.a.x, v.a.y, v.a.z, v.r))
		vb.append(Vector4(v.b.x, v.b.y, v.b.z, 0.0))
	while va.size() < 12:
		va.append(Vector4(0, -1000, 0, 0))
		vb.append(Vector4(0, -1000, 0, 0))
	sm.set_shader_parameter("vol_a", va)
	sm.set_shader_parameter("vol_b", vb)
	sm.set_shader_parameter("vol_count", mini(volumes.size(), 12))
	sm.set_shader_parameter("flake", sd.snow_color)
	q.material = sm
	_snow.draw_pass_1 = q
	add_child(_snow)


## Follow the active camera with the snow volume; animate the life.
func update(dt: float, cam_pos: Vector3) -> void:
	_t += dt
	if _snow:
		_snow.global_position = cam_pos
	for s in _schools:
		var a: float = s.ph + _t * s.w
		var c: Vector3 = s.c + Vector3(cos(a), 0.0, sin(a)) * s.r
		c.y = s.c.y + sin(_t * 0.2 + s.ph) * 1.2
		var tangent := Vector3(-sin(a), 0, cos(a)) * signf(s.w)
		var mm: MultiMesh = s.mm
		for i in mm.instance_count:
			var o: Vector3 = s.o[i]
			var wob := Vector3(sin(_t * 0.7 + i), sin(_t * 0.5 + i * 1.7) * 0.4, cos(_t * 0.6 + i * 0.9)) * 0.35
			var p := c + o + wob
			var b := Basis.looking_at(-(tangent + wob * 0.15).normalized(), Vector3.UP)
			mm.set_instance_transform(i, Transform3D(b, p))
	for s in _solos:
		var a: float = s.ph + _t * s.w
		var c: Vector3 = s.c + Vector3(cos(a), 0, sin(a)) * s.r
		c.y = seabed.height(c.x, c.z) + float(s.get("above", 0.35))
		var tangent := Vector3(-sin(a), 0, cos(a))
		var n: Node3D = s.n
		n.global_transform = Transform3D(Basis.looking_at(-tangent, Vector3.UP), c)
	for sw in _swarms:
		var mm: MultiMesh = sw.mm
		for i in mm.instance_count:
			var o: Vector3 = sw.o[i]
			var hop := maxf(0.0, sin(_t * 3.0 + i * 1.7 + sw.ph)) * 0.12
			var p: Vector3 = sw.c + o + Vector3(sin(_t * 0.4 + i) * 0.6, 0, cos(_t * 0.33 + i * 0.7) * 0.6)
			p.y = seabed.height(p.x, p.z) + 0.02 + hop
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _t * 0.5 + i), p))
	for j in _jellies:
		var n: Node3D = j.n
		var p: Vector3 = j.p + j.v * _t
		p.y += sin(_t * 0.35 + j.ph) * 0.6
		n.position = p
		n.rotation = Vector3(sin(_t * 0.2 + j.ph) * 0.15, _t * 0.05, cos(_t * 0.17 + j.ph) * 0.15)
