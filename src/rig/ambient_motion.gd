class_name AmbientMotion
extends Node
## VP004: the small motion that makes the rig feel inhabited while the player
## does nothing. Station builds the parts and lists them; this node moves
## them every frame:
##   fans       - a clip fan spins up on mains power, oscillates, coasts down
##                in a blackout; its airflow is a cone the other parts feel
##   pendulums  - hanging charms and tags: damped pendulums pushed by the fan
##                and by slow ventilation drafts
##   swayers    - foliage bent and fluttered in the surface shader (`sway`,
##                `wind` instance uniforms) from the local airflow
##   reels      - cassette reels turning while the tape plays
## No physics bodies: everything is a few lines of maths per part.

const GRAVITY := 9.81
const FAN_SPEED := 31.0         ## blade rad/s at full speed (reads as a fan, not a strobe)
const FAN_REACH := 3.4          ## metres the airflow carries
const DAMPING := 0.9

var station: Station
var power := 1.0
var tape_playing := false
var _t := 0.0
var game_minutes := -1.0     ## Operation 001: the shift clock (game time); <0 = real UTC


func setup(p_station: Station) -> void:
	station = p_station
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for p in station.pendulums:
		p["sx"] = rng.randf_range(-0.02, 0.02)
		p["sz"] = rng.randf_range(-0.02, 0.02)
		p["vx"] = 0.0
		p["vz"] = 0.0
		p["ph"] = rng.randf() * TAU
	for f in station.fans:
		f["spin"] = 1.0
		f["osc"] = 0.0


## Airflow (m/s, world) at a point from every running fan.
func airflow(p: Vector3) -> Vector3:
	var w := Vector3.ZERO
	for f in station.fans:
		var head: Node3D = f.head
		var dir := (head.global_basis * Vector3.BACK).normalized()
		var v := p - head.global_position
		var d := v.length()
		if d < 0.05 or d > FAN_REACH:
			continue
		var cone := smoothstep(0.8, 0.97, v.dot(dir) / d)
		w += dir * float(f.spin) * cone * (1.0 - d / FAN_REACH) * 1.4
	return w


## Slow ventilation drafts: a small wandering push everywhere (m/s²).
func _draft(ph: float) -> Vector2:
	return Vector2(sin(_t * 0.31 + ph) + 0.6 * sin(_t * 0.83 + ph * 2.1), cos(_t * 0.27 + ph * 1.7) + 0.6 * sin(_t * 0.71 + ph)) * 0.05


func update(dt: float, p_power: float, p_tape: bool) -> void:
	power = p_power
	tape_playing = p_tape
	dt = minf(dt, 0.1)
	_t += dt
	for f in station.fans:
		# spin up quickly on power, coast down slowly without it
		var target := clampf(power, 0.0, 1.0)
		f.spin = move_toward(f.spin, target, dt * (0.8 if target > f.spin else 0.25))
		f.osc += dt * 0.42 * f.spin
		var head: Node3D = f.head
		head.rotation.y = f.yaw0 + f.sweep * sin(f.osc)
		var blades: Node3D = f.blades
		blades.rotate_object_local(Vector3.BACK, FAN_SPEED * f.spin * dt)
	var steps := 2
	var h := dt / steps
	for p in station.pendulums:
		var node: Node3D = p.node
		var bob: Vector3 = node.global_position + Vector3(p.sx, -1.0, p.sz) * float(p.len)
		var air := airflow(bob)
		var dr := _draft(p.ph)
		var ax := air.x * 2.2 * float(p.react) + dr.x
		var az := air.z * 2.2 * float(p.react) + dr.y
		# small-angle pendulum: angle'' = -(g/L) angle - c angle' + a/L
		var w2 := GRAVITY / float(p.len)
		for i in steps:
			p.vx += (-w2 * p.sx - DAMPING * p.vx + ax / float(p.len)) * h
			p.vz += (-w2 * p.sz - DAMPING * p.vz + az / float(p.len)) * h
			p.sx += p.vx * h
			p.sz += p.vz * h
		p.sx = clampf(p.sx, -0.5, 0.5)
		p.sz = clampf(p.sz, -0.5, 0.5)
		node.global_basis = Basis(Vector3.BACK, p.sx) * Basis(Vector3.RIGHT, -p.sz) * Basis(Vector3.UP, float(p.yaw))
	for s in station.swayers:
		var mi: GeometryInstance3D = s.mi
		var air := airflow(mi.global_position + Vector3(0, -0.2, 0))
		var local := mi.global_basis.inverse() * (air * 0.035)
		mi.set_instance_shader_parameter("wind", Vector4(local.x, local.y, local.z, 0.0015 + air.length() * 0.006))
	_clock()
	if tape_playing:
		for r in station.tape_reels:
			(r as Node3D).rotate_object_local(Vector3.BACK, -3.2 * dt)


## The wall clock keeps ship's time (UTC); the second hand steps with a
## small overshoot like a quartz movement.
func _clock() -> void:
	if station.clock_hands.size() < 3:
		return
	var unix := Time.get_unix_time_from_system() if game_minutes < 0.0 else game_minutes * 60.0
	var sec := fmod(unix, 60.0)
	var whole := floorf(sec)
	var step := clampf((sec - whole) / 0.12, 0.0, 1.0)
	var tick := whole - 1.0 + step + sin(step * PI) * 0.15
	var mins := fmod(unix / 60.0, 60.0)
	var hours := fmod(unix / 3600.0, 12.0)
	var hands := station.clock_hands
	hands[0].rotation.z = -TAU * hours / 12.0
	hands[1].rotation.z = -TAU * mins / 60.0
	hands[2].rotation.z = -TAU * tick / 60.0


## Total fan speed (smoke test / sound).
func fan_spin() -> float:
	var s := 0.0
	for f in station.fans:
		s += float(f.spin)
	return s
