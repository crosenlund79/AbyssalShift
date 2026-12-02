class_name Silhouettes
extends Node3D
## Rare, silent passes of something very large beyond the floodlights'
## effective reach, seen from the observation dome. Three unidentified body
## plans (long and slender, broad and flat, heavy and tapered), smooth voxel
## shapes rendered near-black: visible only as a darker shape against the
## faintly lit water, or a brief grey flank where a beam ends. Timing,
## direction, depth, distance and form are random. No faces, no eyes.

signal passed(position: Vector3, kind: int)

const VIEW := Vector3(0.0, 1.5, 10.5)     ## the dome
var _forms: Array[MeshInstance3D] = []
var _active := -1
var _t := 0.0
var _dur := 0.0
var _p0 := Vector3.ZERO
var _p1 := Vector3.ZERO
var _bend := Vector3.ZERO
var _next := 0.0
var _rng := RandomNumberGenerator.new()


func build() -> void:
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
	_next = _rng.randf_range(35.0, 70.0)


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


func update(dt: float) -> void:
	if _active >= 0:
		_t += dt
		var u := _t / _dur
		if u >= 1.0:
			_forms[_active].visible = false
			_active = -1
			_next = _rng.randf_range(55.0, 150.0)
		else:
			_place(u)
		return
	_next -= dt
	if _next <= 0.0:
		trigger()
