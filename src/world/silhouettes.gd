class_name Silhouettes
extends Node3D
## The unknown outside: rare, unscripted events at the edge of the light.
##   pass     - something very large glides past beyond the floodlights
##              (three unidentified body plans, near-black smooth voxels)
##   puff     - a brief cloud of sediment lifts where something touched down
##   occlude  - a shape crosses a flood beam close in, and is gone
##   flash    - bioluminescence: a few cold blue pulses drifting in the dark
## Timing, place and kind are random, weighted by depth. No faces, no eyes,
## no explanations.

signal passed(position: Vector3, kind: int)
signal event(kind: String, position: Vector3)

var scenario := Scenario.DEEP
var floods: Array = []           ## SpotLight3D list from the rig (for occlusions)
var seabed: Seabed
var _occluder: MeshInstance3D
var _occ_t := -1.0
var _occ_a := Vector3.ZERO
var _occ_b := Vector3.ZERO
var _flash: OmniLight3D
var _flash_t := -1.0
var _flash_p := Vector3.ZERO
var _flash_v := Vector3.ZERO

const VIEW := Vector3(0.0, 1.14, 5.3)     ## the bow viewport seat
var _forms: Array[MeshInstance3D] = []
var _active := -1
var _t := 0.0
var _dur := 0.0
var _p0 := Vector3.ZERO
var _p1 := Vector3.ZERO
var _bend := Vector3.ZERO
var _next := 0.0
var _rng := RandomNumberGenerator.new()


func build(p_scenario: int = Scenario.DEEP, p_floods: Array = [], p_seabed: Seabed = null) -> void:
	scenario = p_scenario
	floods = p_floods
	seabed = p_seabed
	_rng.randomize()
	var mat_long := _mat(26.0, 0.55, 1.2)
	var mat_broad := _mat(12.0, 0.35, 0.8)
	var mat_heavy := _mat(20.0, 0.4, 0.9)
	# 1. long, slender, tapering
	var dg := DensityGrid.around(Vector3(-2.0, -2.0, -14.0), Vector3(2.0, 2.0, 14.0), 0.3)
	dg.capsule(Vector3(0, 0, 9.0), Vector3(0, 0.1, 0.0), 1.1, Color.BLACK, Vox.K_ORGANIC, false, 1.25)
	dg.capsule(Vector3(0, 0.1, 0.0), Vector3(0, 0.0, -12.5), 1.25, Color.BLACK, Vox.K_ORGANIC, false, 0.15)
	dg.ellipsoid(Vector3(0, 1.1, 1.0), Vector3(0.2, 0.9, 3.0), Color.BLACK, Vox.K_ORGANIC)
	_forms.append(_form(dg, mat_long))
	# 2. broad and flat, wide fins
	dg = DensityGrid.around(Vector3(-8.0, -1.5, -7.0), Vector3(8.0, 1.5, 7.0), 0.3)
	dg.ellipsoid(Vector3(0, 0, 0.5), Vector3(7.0, 0.55, 3.6), Color.BLACK, Vox.K_ORGANIC)
	dg.ellipsoid(Vector3(0, 0.15, 1.5), Vector3(1.6, 0.9, 3.2), Color.BLACK, Vox.K_ORGANIC)
	dg.capsule(Vector3(0, 0, -2.5), Vector3(0, 0.1, -6.8), 0.35, Color.BLACK, Vox.K_ORGANIC, false, 0.05)
	_forms.append(_form(dg, mat_broad))
	# 3. heavy, tapered, a tall tail
	dg = DensityGrid.around(Vector3(-3.0, -3.5, -11.0), Vector3(3.0, 3.5, 11.0), 0.3)
	dg.ellipsoid(Vector3(0, 0, 2.0), Vector3(2.2, 2.4, 7.5), Color.BLACK, Vox.K_ORGANIC)
	dg.capsule(Vector3(0, 0, -4.0), Vector3(0, 0.3, -9.0), 1.4, Color.BLACK, Vox.K_ORGANIC, false, 0.4)
	dg.ellipsoid(Vector3(0, 0.4, -9.8), Vector3(0.2, 2.6, 0.9), Color.BLACK, Vox.K_ORGANIC)
	dg.ellipsoid(Vector3(2.2, -1.0, 3.5), Vector3(1.8, 0.25, 0.9), Color.BLACK, Vox.K_ORGANIC)
	dg.ellipsoid(Vector3(-2.2, -1.0, 3.5), Vector3(1.8, 0.25, 0.9), Color.BLACK, Vox.K_ORGANIC)
	_forms.append(_form(dg, mat_heavy))
	_occluder = MeshInstance3D.new()
	_occluder.mesh = _forms[0].mesh
	_occluder.layers = Station.LAYER_EXT
	_occluder.visible = false
	_occluder.scale = Vector3.ONE * 0.22
	add_child(_occluder)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(0.3, 0.75, 1.0)
	_flash.omni_range = 4.0
	_flash.light_energy = 0.0
	_flash.light_volumetric_fog_energy = 4.0
	_flash.light_cull_mask = Station.LAYER_EXT
	_flash.visible = false
	add_child(_flash)
	_next = _rng.randf_range(30.0, 60.0)


func _mat(len_m: float, spd: float, amt: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/creature.gdshader")
	m.set_shader_parameter("mode", 2)
	m.set_shader_parameter("length_m", len_m)
	m.set_shader_parameter("speed", spd)
	m.set_shader_parameter("amount", amt)
	return m


func _form(dg: DensityGrid, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = SmoothMesher.build_mesh(dg, mat)
	mi.layers = Station.LAYER_EXT
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	return mi


## Start a pass now (debug key / screenshots); kind -1 = random.
func trigger(kind: int = -1, side: float = 0.0) -> void:
	if _active >= 0:
		_forms[_active].visible = false
	_active = kind if kind >= 0 else _rng.randi() % _forms.size()
	var dir := 1.0 if (side > 0.0 or (side == 0.0 and _rng.randf() < 0.5)) else -1.0
	var dist := _rng.randf_range(30.0, 44.0)
	var depth := _rng.randf_range(-7.0, 6.0)
	var ang := _rng.randf_range(-0.35, 0.35)
	var fwd := Vector3(sin(ang), 0, cos(ang))
	var right := Vector3(fwd.z, 0, -fwd.x)
	var mid := VIEW + fwd * dist + Vector3(0, depth, 0)
	_p0 = mid - right * dir * 75.0 + fwd * _rng.randf_range(-8.0, 8.0)
	_p1 = mid + right * dir * 75.0 + fwd * _rng.randf_range(-8.0, 8.0) + Vector3(0, _rng.randf_range(-4.0, 4.0), 0)
	_bend = fwd * _rng.randf_range(-6.0, 3.0)
	_dur = _rng.randf_range(32.0, 48.0)
	_t = 0.0
	_forms[_active].visible = true
	_place(0.0)
	passed.emit(mid, _active)


func is_active() -> bool:
	return _active >= 0


func _place(u: float) -> void:
	var p := _p0.lerp(_p1, u) + _bend * sin(u * PI)
	var q := _p0.lerp(_p1, minf(u + 0.01, 1.0)) + _bend * sin(minf(u + 0.01, 1.0) * PI)
	var f := _forms[_active]
	f.global_position = p
	var dir := (q - p).normalized()
	if dir.length() > 0.5:
		f.global_basis = Basis.looking_at(-dir, Vector3.UP)


func current_position() -> Vector3:
	return _forms[_active].global_position if _active >= 0 else Vector3.ZERO


## Pick and start the next event for this depth.
func trigger_random() -> void:
	var w: Dictionary
	match scenario:
		Scenario.SHELF: w = {"pass": 3.0, "puff": 3.0, "occlude": 2.0, "flash": 0.0}
		Scenario.DEEP: w = {"pass": 4.0, "puff": 2.0, "occlude": 2.0, "flash": 2.0}
		_: w = {"pass": 0.7, "puff": 2.5, "occlude": 1.5, "flash": 4.0}
	var total := 0.0
	for k in w:
		total += w[k]
	var r := _rng.randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0:
			match k:
				"pass": trigger(-1 if scenario != Scenario.ABYSSAL else 0)
				"puff": puff()
				"occlude": occlude()
				"flash": flash()
			return


## A cloud of sediment lifting off the bottom at the edge of the light.
func puff() -> void:
	var a := _rng.randf_range(-1.1, 1.1) + (PI * 0.5 if _rng.randf() < 0.7 else -PI * 0.5)
	var d := _rng.randf_range(17.0, 26.0)
	var p := Vector3(cos(a) * d, 0, sin(a) * d + 8.0)
	if seabed:
		p.y = seabed.height(p.x, p.z)
	var g := GPUParticles3D.new()
	g.amount = 260
	g.lifetime = 9.0
	g.one_shot = true
	g.explosiveness = 0.85
	g.layers = Station.LAYER_EXT
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.8
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 75.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0, -0.03, 0)
	pm.damping_min = 0.4
	pm.damping_max = 0.8
	pm.scale_min = 0.6
	pm.scale_max = 2.2
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.add_point(0.08, Color(1, 1, 1, 0.55))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Scenario.get_data(scenario).mud * Color(1.2, 1.2, 1.2)
	mat.albedo_texture = _soft_dot()
	mat.roughness = 1.0
	q.material = mat
	g.draw_pass_1 = q
	add_child(g)
	g.global_position = p + Vector3(0, 0.3, 0)
	g.emitting = true
	get_tree().create_timer(12.0).timeout.connect(g.queue_free)
	event.emit("puff", p)


static var _dot_tex: Texture2D


static func _soft_dot() -> Texture2D:
	if _dot_tex == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2.0))
		_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex


## Something crosses a flood beam, close, and is gone.
func occlude() -> void:
	var lit: Array = floods.filter(func(l: Light3D) -> bool: return l.visible and l.light_energy > 1.0 and l.spot_range > 25.0)
	if lit.is_empty():
		puff()
		return
	var l: SpotLight3D = lit[_rng.randi() % lit.size()]
	var dir := -l.global_basis.z
	var c := l.global_position + dir * _rng.randf_range(11.0, 18.0)
	var side := dir.cross(Vector3.UP).normalized()
	_occ_a = c - side * 9.0 + Vector3(0, _rng.randf_range(-1.0, 1.0), 0)
	_occ_b = c + side * 9.0 + Vector3(0, _rng.randf_range(-1.0, 1.0), 0)
	if _rng.randf() < 0.5:
		var tmp := _occ_a
		_occ_a = _occ_b
		_occ_b = tmp
	_occ_t = 0.0
	_occluder.visible = true
	event.emit("occlude", c)


## Bioluminescent pulses drifting in the dark.
func flash() -> void:
	var a := _rng.randf_range(0.4, 2.7)
	var d := _rng.randf_range(14.0, 30.0)
	_flash_p = Vector3(cos(a) * d, _rng.randf_range(-1.0, 5.0), sin(a) * d + 8.0)
	_flash_v = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.2, 0.4), _rng.randf_range(-1, 1)).normalized() * 0.6
	_flash_t = 0.0
	_flash.visible = true
	_flash.light_color = Color(0.25, 0.7, 1.0) if _rng.randf() < 0.8 else Color(0.4, 1.0, 0.6)
	event.emit("flash", _flash_p)


func update(dt: float) -> void:
	if _occ_t >= 0.0:
		_occ_t += dt / 2.6
		if _occ_t >= 1.0:
			_occ_t = -1.0
			_occluder.visible = false
		else:
			var p := _occ_a.lerp(_occ_b, _occ_t)
			_occluder.global_position = p
			_occluder.global_basis = Basis.looking_at(-(_occ_b - _occ_a).normalized(), Vector3.UP).scaled(Vector3.ONE * 0.22)
	if _flash_t >= 0.0:
		_flash_t += dt
		var pulse := 0.0
		for k in 4:
			var tk := _flash_t - k * 0.9
			if tk > 0.0 and tk < 0.6:
				pulse = maxf(pulse, sin(tk / 0.6 * PI))
		_flash.light_energy = pulse * 2.2
		_flash.global_position = _flash_p + _flash_v * _flash_t
		if _flash_t > 4.0:
			_flash_t = -1.0
			_flash.visible = false
	if _active >= 0:
		_t += dt
		var u := _t / _dur
		if u >= 1.0:
			_forms[_active].visible = false
			_active = -1
		else:
			_place(u)
		return
	_next -= dt
	if _next <= 0.0:
		var gap: Vector2 = Scenario.get_data(scenario).event_gap
		_next = _rng.randf_range(gap.x, gap.y)
		trigger_random()
