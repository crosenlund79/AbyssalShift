class_name MarineLife
extends Node3D
## Moving life outside the station: fish schools drawn to the floodlit
## water, slow solitary bottom fish, drifting glowing jellyfish, the marine
## snow around the viewer, and - rarely - something very large passing beyond
## the reach of the lights (Silhouettes, a separate child).

signal visitor(kind: String, pos: Vector3)   ## a large animal passes close (sound cue)

var seabed: Seabed
var volumes: Array = []
var scenario := Scenario.DEEP
var _schools: Array = []   ## {mm, center, radius, speed, phase, fish: [offsets], y}
var _solos: Array = []
var _jellies: Array = []
var _swarms: Array = []
var _snow: GPUParticles3D
var _kelp: Array = []
var _tag := ""               ## Operation 001: journal species id for what is being created
# Operation 001 reactions: set by Operation every frame
var calm := 0.0              ## 0 normal .. 1 silent running (animals come closer)
var floods := true           ## the rig's floodlights are on (shy animals hold back)
var disturbers: Array[Vector3] = []   ## ROV / diver: nearby animals move away
var lure := Vector3.INF      ## ROV lights close to the bottom: scavengers gather
var _density := 1.0
var _activity := 1.0
var _encounters := 1.0
const APPROACH := Vector3(0.0, 1.8, 14.5)   ## in front of the dome
var _visitor := {}          ## the depth's one large, recognisable animal on rare passes
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func build(p_seabed: Seabed, p_volumes: Array, p_scenario: int = Scenario.DEEP) -> void:
	seabed = p_seabed
	volumes = p_volumes
	scenario = p_scenario
	_rng.seed = 2024 + scenario
	var key: String = Scenario.get_data(scenario).key
	_density = GameConfig.wildlife(key, "density")
	_activity = GameConfig.wildlife(key, "activity")
	_encounters = GameConfig.wildlife(key, "encounters")
	match scenario:
		Scenario.SHELF:
			# O002 (Izu shelf): jack mackerel and amberjack in the floodlit
			# water, red tilefish and alfonsino near the bottom, stingrays on
			# the mud, drifting kelp, and now and then a Bryde's whale
			_tag = "herring"
			_make_schools(_fish_mesh(0.3, Color(0.52, 0.64, 0.62), Color(0.92, 0.92, 0.86)), 9, 24, 3.5, 7.0, [Vector3(0.0, 2.0, 11.0), Vector3(-10.0, 1.5, 17.0), Vector3(9.0, 0.5, 19.0), Vector3(-13.0, 0.0, -10.0), Vector3(3.0, -1.0, 25.0), Vector3(13.0, 2.5, 6.0), Vector3(-14.0, 3.0, 4.0), Vector3(0.0, 5.0, 15.0), Vector3(-5.0, 3.5, 22.0)])
			_tag = "saithe"
			_make_schools(_fish_mesh(0.55, Color(0.34, 0.44, 0.48), Color(0.86, 0.84, 0.66)), 3, 9, 5.0, 5.0, [Vector3(6.0, 1.0, 13.0), Vector3(-8.0, 0.5, 11.0), Vector3(2.0, 0.0, 20.0)])
			_tag = "cod"
			_solo(_fish_mesh(0.6, Color(0.78, 0.42, 0.38), Color(0.93, 0.76, 0.66)), 0.6, 5, 2.5, 0.6)
			_tag = ""
			_solo(_fish_mesh(0.45, Color(0.75, 0.55, 0.2), Color(0.9, 0.8, 0.55)), 0.45, 7, 6.0, 1.5)
			_tag = "thornback_ray"
			_solo(_ray_mesh(), 1.5, 3, 1.8, 0.12, 3, 0.07)
			_tag = "lions_mane"
			_jellyfish(3, false)
			_tag = ""
			_drift_kelp(9)
			_make_visitor(_whale_mesh(), "whale", 8.0, 4, 0.9, 0.5, 1.6, Vector2(16.0, 30.0), Vector2(3.0, 8.0), 12.0, Vector2(60.0, 120.0))
		Scenario.DEEP:
			# a few lanternfish in the light, rattails hanging head-down over
			# the ooze, glowing jellies, and rarely a sixgill shark
			_tag = ""
			_make_schools(_fish_mesh(0.28, Color(0.62, 0.64, 0.66), Color(0.85, 0.85, 0.82)), 3, 14, 4.0, 7.0, [Vector3(1.0, 1.5, 12.0), Vector3(-10.0, 1.5, 17.0), Vector3(9.0, 0.5, 19.0)])
			_tag = "grenadier"
			_solo(_grenadier_mesh(), 0.62, 8, 3.0, 0.45, 0, 0.62 * 0.09, 0.45)
			_tag = "atolla"
			_jellyfish(9, true)
			_make_visitor(_sixgill_mesh(), "shark", 3.9, 0, 1.3, 0.16, 0.75, Vector2(7.0, 13.0), Vector2(0.8, 2.2), 25.0, Vector2(70.0, 140.0), 0.25)
		Scenario.ABYSSAL:
			# the trench stays nearly empty: scavengers and snailfish only
			_tag = "amphipod"
			_amphipods()
			_tag = "snailfish"
			_solo(_snailfish_mesh(), 0.28, 8, 2.0, 0.25)
			_tag = "atolla"
			_jellyfish(2, true)
	_tag = ""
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


func _make_schools(small: ArrayMesh, n_schools: int, per: int, spread: float, beat: float, centers: Array = []) -> void:
	n_schools = _scaled(n_schools)
	if _tag == "":   # O002 A2: decorative schools only; research species keep their numbers
		per = maxi(4, int(per * float(GraphicsSettings.value("school"))))
	for s in small.get_surface_count():
		small.surface_set_material(s, _creature_mat(0, 0.28, beat + 2.0, 0.035))
	if centers.is_empty():
		centers = [Vector3(-10.0, 1.5, 17.0), Vector3(9.0, 0.5, 19.0), Vector3(-13.0, 0.0, -10.0), Vector3(3.0, -1.0, 25.0), Vector3(13.0, 2.5, 6.0), Vector3(-14.0, 3.0, 4.0), Vector3(0.0, 5.0, 15.0)]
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
		mmi.set_instance_shader_parameter("bio", 0.8)
		add_child(mmi)
		var offs := []
		for i in per:
			offs.append(Vector3(_rng.randf_range(-1.0, 1.0) * spread * 0.4, _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.0, 1.0) * spread * 0.4))
		_schools.append({"mm": mm, "c": c, "r": _rng.randf_range(4.0, 7.0), "w": _rng.randf_range(0.08, 0.14) * (1 if _rng.randf() < 0.5 else -1), "ph": _rng.randf() * TAU, "o": offs, "sp": _tag, "cur": c})



## Solitary fish cruising slow loops just above the bottom.
func _solo(big: ArrayMesh, len_m: float, count: int, beat: float, above: float, mode: int = 0, amt: float = -1.0, pitch: float = 0.0) -> void:
	count = _scaled(count)
	for s in big.get_surface_count():
		big.surface_set_material(s, _creature_mat(mode, len_m, beat, len_m * 0.11 if amt < 0.0 else amt))
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = big
		mi.layers = Station.LAYER_EXT
		mi.set_instance_shader_parameter("bio", 0.85)
		add_child(mi)
		var a := _rng.randf() * TAU
		_solos.append({"n": mi, "c": Vector3(cos(a) * _rng.randf_range(8, 30), 0, sin(a) * _rng.randf_range(8, 30) + 8.0), "r": _rng.randf_range(5, 12), "w": _rng.randf_range(0.03, 0.06) * (2.0 if len_m < 0.5 else 1.0), "ph": _rng.randf() * TAU, "above": above, "pitch": pitch, "sp": _tag, "len": len_m})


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
	var centers := [Vector3(-3.0, 0, 14.0), Vector3(3.0, 0, 12.0), Vector3(-5.5, 0, 9.5)]
	var per := _scaled(90)
	for c0 in centers:
		if per <= 0:
			break
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = per
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.layers = Station.LAYER_EXT
		mmi.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
		mmi.set_instance_shader_parameter("bio", 0.55)
		add_child(mmi)
		var offs := []
		for i in per:
			offs.append(Vector3(_rng.randf_range(-2.5, 2.5), 0.0, _rng.randf_range(-2.5, 2.5)))
		_swarms.append({"mm": mm, "c": c0, "home": c0, "o": offs, "ph": _rng.randf() * TAU, "sp": _tag})


func _jellyfish(count: int, glowing: bool) -> void:
	count = _scaled(count)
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
		mi.set_instance_shader_parameter("bio", 0.45)
		add_child(mi)
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(9.0, 26.0)
		var base := Vector3(cos(a) * r, _rng.randf_range(1.0, 9.0), sin(a) * r + 4.0)
		mi.position = base
		_jellies.append({"n": mi, "p": base, "v": Vector3(_rng.randf_range(-0.08, 0.08), 0, _rng.randf_range(-0.08, 0.08)), "ph": _rng.randf() * TAU, "sp": _tag})


func _marine_snow() -> void:
	_snow = GPUParticles3D.new()
	_snow.name = "MarineSnow"
	var sd := Scenario.get_data(scenario)
	_snow.amount = maxi(200, int(sd.snow * float(GraphicsSettings.value("decor"))))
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
	var rdt := dt
	dt *= _activity
	_t += dt
	if _snow:
		_snow.global_position = cam_pos
	for s in _schools:
		var a: float = s.ph + _t * s.w
		s.pull = move_toward(float(s.get("pull", 0.0)), calm * 0.6 - (0.12 if floods and calm < 0.5 else 0.0), rdt * 0.03)
		var home: Vector3 = (s.c as Vector3).lerp(APPROACH, s.pull)
		var c: Vector3 = home + Vector3(cos(a), 0.0, sin(a)) * s.r + _flee(s, home, rdt)
		c.y = home.y + sin(_t * 0.2 + s.ph) * 1.2
		s.cur = c
		var tangent := Vector3(-sin(a), 0, cos(a)) * signf(s.w)
		var mm: MultiMesh = s.mm
		for i in mm.instance_count:
			var o: Vector3 = s.o[i]
			var wob := Vector3(sin(_t * 0.7 + i), sin(_t * 0.5 + i * 1.7) * 0.4, cos(_t * 0.6 + i * 0.9)) * 0.35
			var p := c + o + wob
			if absf(p.x) < 6.0 and p.z > -9.5 and p.z < 9.5 and p.y < 4.0:
				p = Station.push_out(p, 0.3)
			var b := Basis.looking_at(-(tangent + wob * 0.15).normalized(), Vector3.UP)
			mm.set_instance_transform(i, Transform3D(b, p))
	for s in _solos:
		var a: float = s.ph + _t * s.w
		var c: Vector3 = s.c + Vector3(cos(a), 0, sin(a)) * s.r
		c += _flee(s, c, rdt)
		c.y = seabed.height(c.x, c.z) + float(s.get("above", 0.35))
		var tangent := Vector3(-sin(a), 0, cos(a))
		var n: Node3D = s.n
		n.global_transform = Transform3D(Basis.looking_at(-tangent, Vector3.UP) * Basis(Vector3.RIGHT, float(s.get("pitch", 0.0))), c)
	for sw in _swarms:
		var to_home: Vector3 = sw.home
		if lure != Vector3.INF and Vector2(lure.x - sw.home.x, lure.z - sw.home.z).length() < 15.0:
			to_home = Vector3(lure.x, 0.0, lure.z)
		sw.c = (sw.c as Vector3).move_toward(to_home, rdt * 0.12)
		var mm: MultiMesh = sw.mm
		for i in mm.instance_count:
			var o: Vector3 = sw.o[i]
			var hop := maxf(0.0, sin(_t * 3.0 + i * 1.7 + sw.ph)) * 0.12
			var p: Vector3 = sw.c + o + Vector3(sin(_t * 0.4 + i) * 0.6, 0, cos(_t * 0.33 + i * 0.7) * 0.6)
			p.y = seabed.height(p.x, p.z) + 0.02 + hop
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _t * 0.5 + i), p))
	for kp in _kelp:
		var n: Node3D = kp.n
		var p: Vector3 = kp.p + kp.v * _t
		p.x = wrapf(p.x, -26.0, 26.0)
		p.z = wrapf(p.z, -6.0, 34.0)
		p.y = seabed.height(p.x, p.z) + float(kp.above) + sin(_t * 0.2 + kp.ph) * 0.4
		n.position = p
		n.rotation = Vector3(sin(_t * 0.13 + kp.ph) * 0.6, _t * float(kp.spin) + kp.ph, cos(_t * 0.11 + kp.ph) * 0.5)
	_update_visitor(dt)
	for j in _jellies:
		var n: Node3D = j.n
		var p: Vector3 = j.p + j.v * _t
		p.y += sin(_t * 0.35 + j.ph) * 0.6
		n.position = p
		n.rotation = Vector3(sin(_t * 0.2 + j.ph) * 0.15, _t * 0.05, cos(_t * 0.17 + j.ph) * 0.15)


# --- VP004: more life, chosen per depth -------------------------------------------

## Skate gliding over the mud (wings undulate, mode 3).
func _ray_mesh() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.0, 0.16, 1.6), 0.025)
	var c := Color(0.5, 0.43, 0.34)
	m.ellipsoid(Vector3(0, 0.05, 0.15), Vector3(0.46, 0.03, 0.32), c, Vox.K_ORGANIC)
	m.ellipsoid(Vector3(0, 0.05, 0.48), Vector3(0.1, 0.025, 0.16), c, Vox.K_ORGANIC)
	m.ellipsoid(Vector3(0, 0.07, 0.12), Vector3(0.13, 0.04, 0.32), c * Color(0.9, 0.9, 0.9), Vox.K_ORGANIC)
	m.capsule(Vector3(0, 0.06, -0.12), Vector3(0, 0.055, -0.72), 0.035, c, Vox.K_ORGANIC, 0.008)
	for i in 7:
		var a := i * 2.1
		m.ellipsoid(Vector3(cos(a) * 0.25 * (0.4 + 0.1 * i), 0.072, 0.15 + sin(a) * 0.15), Vector3(0.03, 0.012, 0.03), Color(0.66, 0.6, 0.48), Vox.K_ORGANIC)
	for s in [-1.0, 1.0]:
		m.sphere(Vector3(s * 0.05, 0.08, 0.32), 0.016, Color(0.2, 0.18, 0.15), Vox.K_ORGANIC)
	return m.build()


## Grenadier (rattail): a big-eyed head, a body tapering to a whip tail.
func _grenadier_mesh() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.2, 0.2, 0.7), 0.01)
	var c := Color(0.52, 0.5, 0.46)
	m.ellipsoid(Vector3(0, 0.08, 0.19), Vector3(0.045, 0.055, 0.085), c, Vox.K_ORGANIC)
	m.ellipsoid(Vector3(0, 0.07, 0.27), Vector3(0.02, 0.02, 0.04), c * Color(1.1, 1.1, 1.1), Vox.K_ORGANIC)
	m.capsule(Vector3(0, 0.08, 0.12), Vector3(0, 0.08, -0.34), 0.045, c, Vox.K_ORGANIC, 0.003)
	m.rbox(Vector3(0, 0.14, 0.06), Vector3(0.004, 0.035, 0.03), 0.003, c * Color(0.85, 0.85, 0.85), Vox.K_ORGANIC)
	for s in [-1.0, 1.0]:
		m.sphere(Vector3(s * 0.033, 0.095, 0.225), 0.02, Color(0.1, 0.12, 0.14), Vox.K_ORGANIC)
	return m.build()


## Torn kelp blades sinking from shallower water: ribbons with ruffled
## edges and a scrap of stipe, two-sided, slowly tumbling.
func _drift_kelp(count: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var L := 1.5
	var rows := []
	for i in n + 1:
		var t := float(i) / n
		var z := L * 0.5 - t * L
		var w := 0.03 + 0.11 * sin(PI * pow(t, 0.7))
		var ruffle := sin(t * 47.0) * 0.012 * smoothstep(0.1, 0.4, t)
		rows.append([Vector3(-w, ruffle, z), Vector3(0, 0.004 * sin(t * 9.0), z), Vector3(w, -ruffle, z)])
	var col := Color(0.38, 0.32, 0.13)
	for side in [1.0, -1.0]:
		for i in n:
			for j in 2:
				var q := [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]]
				var e1: Vector3 = q[1] - q[0]
				var e2: Vector3 = q[3] - q[0]
				var nrm: Vector3 = e1.cross(e2).normalized() * float(side)
				var order: Array = [0, 2, 1, 0, 3, 2] if float(side) > 0.0 else [0, 1, 2, 0, 2, 3]
				for kk in order:
					st.set_color(col)
					st.set_normal(nrm)
					st.add_vertex((q[kk] as Vector3) + nrm * 0.001)
	var mesh := st.commit()
	mesh.surface_set_material(0, _creature_mat(4, L, 1.4, 0.1))
	(mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("shine", 0.15)
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.layers = Station.LAYER_EXT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter("phase", _rng.randf() * TAU)
		mi.scale = Vector3.ONE * _rng.randf_range(0.7, 1.2)
		add_child(mi)
		var a := _rng.randf_range(-1.2, 1.2)
		var r := _rng.randf_range(7.0, 24.0)
		_kelp.append({"n": mi, "p": Vector3(sin(a) * r, 0, cos(a) * r + 4.0), "v": Vector3(_rng.randf_range(0.04, 0.12), 0, _rng.randf_range(-0.03, 0.03)), "above": _rng.randf_range(0.4, 3.0), "spin": _rng.randf_range(-0.05, 0.05), "ph": _rng.randf() * TAU})


## Minke whale: pointed rostrum, white belly and flipper bands, a small
## falcate dorsal fin far back, flukes beating up and down (mode 4).
func _whale_mesh() -> ArrayMesh:
	var dg := DensityGrid.around(Vector3(-2.2, -1.4, -4.6), Vector3(2.2, 1.4, 4.6), 0.11)
	var top := Color(0.2, 0.22, 0.24)
	var belly := Color(0.72, 0.72, 0.7)
	dg.capsule(Vector3(0, 0, 2.6), Vector3(0, 0.05, -1.8), 0.8, top, Vox.K_ORGANIC, false, 0.55)
	dg.ellipsoid(Vector3(0, -0.08, 3.0), Vector3(0.55, 0.42, 1.35), top, Vox.K_ORGANIC)
	dg.ellipsoid(Vector3(0, -0.32, 1.2), Vector3(0.62, 0.42, 2.6), belly, Vox.K_ORGANIC)
	dg.capsule(Vector3(0, 0.05, -1.8), Vector3(0, 0.1, -3.7), 0.5, top, Vox.K_ORGANIC, false, 0.14)
	dg.ellipsoid(Vector3(0.0, 0.08, -3.95), Vector3(1.15, 0.07, 0.32), top, Vox.K_ORGANIC)
	dg.ellipsoid(Vector3(0, 0.75, -1.45), Vector3(0.06, 0.3, 0.34), top, Vox.K_ORGANIC)
	for s in [-1.0, 1.0]:
		dg.ellipsoid(Vector3(s * 0.85, -0.42, 1.7), Vector3(0.6, 0.07, 0.2), belly, Vox.K_ORGANIC)
	var mesh := SmoothMesher.build_mesh(dg, null)
	return mesh


## Bluntnose sixgill shark: broad blunt head, pale eyeshine, one dorsal fin
## far back, a long upper tail lobe. Slow, heavy, entirely real.
func _sixgill_mesh() -> ArrayMesh:
	var dg := DensityGrid.around(Vector3(-1.0, -0.6, -2.6), Vector3(1.0, 0.8, 2.2), 0.06)
	var c := Color(0.25, 0.22, 0.19)
	var pale := Color(0.4, 0.36, 0.31)
	dg.capsule(Vector3(0, 0, 1.2), Vector3(0, 0.02, -0.9), 0.36, c, Vox.K_ORGANIC, false, 0.24)
	dg.ellipsoid(Vector3(0, -0.04, 1.5), Vector3(0.34, 0.22, 0.52), c, Vox.K_ORGANIC)
	dg.ellipsoid(Vector3(0, -0.18, 0.8), Vector3(0.3, 0.16, 0.9), pale, Vox.K_ORGANIC)
	dg.capsule(Vector3(0, 0.02, -0.9), Vector3(0, 0.12, -1.75), 0.22, c, Vox.K_ORGANIC, false, 0.07)
	dg.capsule(Vector3(0, 0.12, -1.75), Vector3(0, 0.42, -2.45), 0.07, c, Vox.K_ORGANIC, false, 0.02)
	dg.ellipsoid(Vector3(0, 0.02, -2.0), Vector3(0.03, 0.12, 0.2), c, Vox.K_ORGANIC)
	dg.ellipsoid(Vector3(0, 0.33, -0.95), Vector3(0.03, 0.16, 0.16), c, Vox.K_ORGANIC)
	for s in [-1.0, 1.0]:
		dg.ellipsoid(Vector3(s * 0.42, -0.2, 0.75), Vector3(0.34, 0.03, 0.17), c, Vox.K_ORGANIC)
		dg.ellipsoid(Vector3(s * 0.2, -0.2, -0.6), Vector3(0.16, 0.025, 0.1), c, Vox.K_ORGANIC)
		dg.sphere(Vector3(s * 0.25, 0.03, 1.72), 0.045, Color(0.82, 0.86, 0.72), Vox.K_ORGANIC)
	return SmoothMesher.build_mesh(dg, null)


func _make_visitor(mesh: ArrayMesh, kind: String, len_m: float, mode: int, beat: float, amt: float, speed: float, dist: Vector2, above: Vector2, first: float, gap: Vector2, shine := 0.0) -> void:
	var mat := _creature_mat(mode, len_m, beat, amt)
	mat.set_shader_parameter("shine", shine)
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.layers = Station.LAYER_EXT
	mi.visible = false
	mi.name = kind.capitalize()
	mi.set_instance_shader_parameter("bio", 1.0)
	add_child(mi)
	_visitor = {"n": mi, "kind": kind, "speed": speed, "dist": dist, "above": above, "gap": gap, "next": first / maxf(_encounters, 0.01), "t": -1.0, "dur": 1.0, "cued": false}


## Start a pass (or place one mid-pass, u in 0..1, for screenshots).
func visitor_pass(u := 0.0) -> void:
	if _visitor.is_empty():
		return
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var z := _rng.randf_range(_visitor.dist.x, _visitor.dist.y) * (1.0 - 0.35 * calm)
	_visitor.p0 = Vector3(-side * 36.0, 0, z + _rng.randf_range(-4.0, 4.0))
	_visitor.p1 = Vector3(side * 36.0, 0, z + _rng.randf_range(-4.0, 4.0))
	_visitor.bend = Vector3(0, 0, _rng.randf_range(-5.0, 3.0))
	_visitor.h = _rng.randf_range(_visitor.above.x, _visitor.above.y)
	_visitor.dur = 72.0 / float(_visitor.speed)
	_visitor.t = u * float(_visitor.dur)
	_visitor.cued = u > 0.5
	(_visitor.n as Node3D).visible = true
	_update_visitor(0.0)


func visitor_kind() -> String:
	return String(_visitor.get("kind", ""))


func visitor_active() -> bool:
	return not _visitor.is_empty() and float(_visitor.t) >= 0.0


func _visitor_at(u: float) -> Vector3:
	var p: Vector3 = (_visitor.p0 as Vector3).lerp(_visitor.p1, u) + (_visitor.bend as Vector3) * sin(PI * u)
	p.y = seabed.height(p.x, p.z) + float(_visitor.h) + sin(u * TAU) * 0.6
	return p


func _update_visitor(dt: float) -> void:
	if _visitor.is_empty():
		return
	var n: Node3D = _visitor.n
	if float(_visitor.t) < 0.0:
		_visitor.next = float(_visitor.next) - dt
		if float(_visitor.next) <= 0.0:
			visitor_pass()
		return
	_visitor.t = float(_visitor.t) + dt
	var u := float(_visitor.t) / float(_visitor.dur)
	if u >= 1.0:
		_visitor.t = -1.0
		_visitor.next = _rng.randf_range(_visitor.gap.x, _visitor.gap.y) / maxf(_encounters, 0.01) * (1.0 - 0.4 * calm)
		n.visible = false
		return
	var p := _visitor_at(u)
	var ahead := _visitor_at(minf(u + 0.01, 1.0)) - p
	if ahead.length() > 0.001:
		n.global_transform = Transform3D(Basis.looking_at(-ahead.normalized(), Vector3.UP), p)
	if not _visitor.cued and u > 0.42:
		_visitor.cued = true
		visitor.emit(String(_visitor.kind), p)



# --- Operation 001: what the journal can identify ------------------------------------

## Catalogued animals in the water right now: {id, pos, size}.
func organisms() -> Array:
	var r := []
	for s in _schools:
		if s.sp != "":
			r.append({"id": s.sp, "pos": s.cur, "size": 3.0})
	for s in _solos:
		if s.sp != "":
			r.append({"id": s.sp, "pos": (s.n as Node3D).global_position, "size": maxf(0.6, float(s.len))})
	for j in _jellies:
		if j.sp != "":
			r.append({"id": j.sp, "pos": (j.n as Node3D).global_position, "size": 0.8})
	for sw in _swarms:
		if sw.sp != "":
			r.append({"id": sw.sp, "pos": sw.c + Vector3(0, 0.1, 0), "size": 1.5})
	if not _visitor.is_empty() and float(_visitor.t) >= 0.0:
		var vid: String = {"whale": "minke", "shark": "sixgill"}.get(String(_visitor.kind), "")
		if vid != "":
			r.append({"id": vid, "pos": (_visitor.n as Node3D).global_position, "size": 5.0})
	return r


func _scaled(n: int) -> int:
	return maxi(0, int(round(n * _density)))


## Animals move off from the ROV / a diver close by; less so in silent running.
func _flee(d: Dictionary, pos: Vector3, dt: float) -> Vector3:
	var f: Vector3 = d.get("flee", Vector3.ZERO)
	for q in disturbers:
		var v := pos - q
		var dist := v.length()
		if dist < 5.0 and dist > 0.01:
			f += v / dist * (5.0 - dist) * dt * 1.2 * (1.0 - calm * 0.6)
	f *= exp(-dt * 0.35)
	f = f.limit_length(8.0)
	d.flee = f
	return f
