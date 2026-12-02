class_name MarineLife
extends Node3D
## Moving life outside the station: fish schools drawn to the floodlit
## water, slow solitary bottom fish, drifting glowing jellyfish, the marine
## snow around the viewer, and - rarely - something very large passing beyond
## the reach of the lights (Silhouettes, a separate child).

var seabed: Seabed
var volumes: Array = []
var _schools: Array = []   ## {mm, center, radius, speed, phase, fish: [offsets], y}
var _solos: Array = []
var _jellies: Array = []
var _snow: GPUParticles3D
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func build(p_seabed: Seabed, p_volumes: Array) -> void:
	seabed = p_seabed
	volumes = p_volumes
	_rng.seed = 2024
	_fish()
	_jellyfish()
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


func _fish() -> void:
	var small := _fish_mesh(0.28, Color(0.62, 0.64, 0.66), Color(0.85, 0.85, 0.82))
	small.surface_set_material(0, _creature_mat(0, 0.28, 9.0, 0.035))
	var centers := [Vector3(-12.0, 1.5, 20.0), Vector3(10.0, 0.5, 22.0), Vector3(-15.0, 0.0, -14.0), Vector3(4.0, -6.0, 30.0)]
	for c in centers:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = small
		mm.instance_count = 16
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.layers = Station.LAYER_EXT
		mmi.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
		add_child(mmi)
		var offs := []
		for i in 16:
			offs.append(Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.5, 1.5)))
		_schools.append({"mm": mm, "c": c, "r": _rng.randf_range(4.0, 7.0), "w": _rng.randf_range(0.08, 0.14) * (1 if _rng.randf() < 0.5 else -1), "ph": _rng.randf() * TAU, "o": offs})
	# solitary rattail-like bottom fish, long and slow
	var big := _fish_mesh(0.7, Color(0.45, 0.44, 0.42), Color(0.6, 0.58, 0.55))
	big.surface_set_material(0, _creature_mat(0, 0.7, 3.5, 0.08))
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = big
		mi.layers = Station.LAYER_EXT
		add_child(mi)
		var a := _rng.randf() * TAU
		_solos.append({"n": mi, "c": Vector3(cos(a) * _rng.randf_range(8, 30), 0, sin(a) * _rng.randf_range(8, 30) + 8.0), "r": _rng.randf_range(5, 12), "w": _rng.randf_range(0.03, 0.06), "ph": _rng.randf() * TAU})


func _jellyfish() -> void:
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
	for i in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.layers = Station.LAYER_EXT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter("phase", _rng.randf() * TAU)
		mi.set_instance_shader_parameter("glow", _rng.randf_range(0.2, 0.9) if i % 3 == 0 else 0.05)
		add_child(mi)
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(9.0, 26.0)
		var base := Vector3(cos(a) * r, _rng.randf_range(1.0, 9.0), sin(a) * r + 10.0)
		mi.position = base
		_jellies.append({"n": mi, "p": base, "v": Vector3(_rng.randf_range(-0.08, 0.08), 0, _rng.randf_range(-0.08, 0.08)), "ph": _rng.randf() * TAU})


func _marine_snow() -> void:
	_snow = GPUParticles3D.new()
	_snow.name = "MarineSnow"
	_snow.amount = 4000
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
		c.y = seabed.height(c.x, c.z) + 0.35
		var tangent := Vector3(-sin(a), 0, cos(a))
		var n: Node3D = s.n
		n.global_transform = Transform3D(Basis.looking_at(-tangent, Vector3.UP), c)
	for j in _jellies:
		var n: Node3D = j.n
		var p: Vector3 = j.p + j.v * _t
		p.y += sin(_t * 0.35 + j.ph) * 0.6
		n.position = p
		n.rotation = Vector3(sin(_t * 0.2 + j.ph) * 0.15, _t * 0.05, cos(_t * 0.17 + j.ph) * 0.15)
