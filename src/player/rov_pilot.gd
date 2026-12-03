class_name RovPilot
extends Node3D
## Operation 001: the work-class ROV TETHYS. Owns the vehicle's whole cycle:
## on its cradle in the wet porch, winched down through the moon pool,
## piloted outside through its camera (full screen), recalled along its
## tether and winched back up, or lost when the tether parts. Simple
## kinematic flight with seabed and rig clearance; the tether is the
## TetherModel approximation drawn as a curve through its snag points.
## Operation wires the events into wear, the journal and the notices.

signal event(kind: String, data: Dictionary)

enum State { STOWED, LAUNCHING, OUT, RETURNING, RECOVERING, LOST }

const SCALE := 0.62
const CRADLE_Y := 0.12          ## porch frame
const POOL_Y := -1.6            ## hanging under the moon pool (porch frame)
const RADIUS := 0.45
const CAM := Vector3(0.0, -0.08, -0.66)
const TETHER_PT := Vector3(0.0, 0.42, 0.19)
const WINCH_SPEED := 0.35

var state := State.STOWED
var piloting := false
var input_enabled := true       ## false while a panel covers the feed
var failed := false             ## no thrust (ROV or its tether failed): R winches it home
var station: Station
var seabed: Seabed
var site_depth := 1500.0        ## metres at y = 0
var body: Node3D
var camera: Camera3D
var light_level := 0            ## 0 off, 1 low, 2 high
var zoom := 1.0
var tether := TetherModel.new()
var samples: Array = []         ## aboard: {kind, depth, time}
var winch_y := CRADLE_Y
var speed := 1.8
var rating := 6500.0
var loaner := false          ## O002: leased loaner ROV (slower, dimmer, 2-sample basket, no zoom)
var _base_speed := 1.8
var _pivot: Node3D
var _lights: Array[SpotLight3D] = []
var _fill: OmniLight3D
var _mesh: MeshInstance3D
var _arm: Node3D
var _arm_t := -1.0
var _arm_cb := Callable()
var _cable: MeshInstance3D
var _cable_t := 0.0
var _strain_step := 0          ## O002: last strain tenth that creaked
var _yaw := -PI * 0.5
var _tilt := -0.22
var _vel := Vector3.ZERO
var _hit_cd := 0.0
var _limit_cd := 0.0
var _route: Array[Vector3] = []
var _route_snags := 0           ## leading route points that are snag points
var _stuck_t := 0.0
var _stuck_p := Vector3.ZERO
var _lost_t := 0.0
var _shake := 0.0
var _t := 0.0


func setup(p_station: Station) -> void:
	station = p_station
	speed = GameConfig.num("rov", "speed", 1.8)
	_base_speed = speed
	rating = GameConfig.num("rov", "depth_rating", 6500.0)
	body = Node3D.new()
	body.name = "Tethys"
	add_child(body)
	var prop := RigProps.spawn(body, "rov", Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * SCALE), Vector3(0, -0.34, 0)), Station.LAYER_EXT)
	_mesh = RigProps.mesh_of(prop)
	_pivot = Node3D.new()
	_pivot.position = CAM
	body.add_child(_pivot)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.05
	camera.far = 220.0
	camera.cull_mask = Station.LAYER_EXT
	_pivot.add_child(camera)
	for p in [Vector3(-0.26, -0.02, -0.6), Vector3(0.26, -0.02, -0.6)]:
		var l := SpotLight3D.new()
		l.position = p
		l.light_color = Color(0.88, 0.94, 1.0)
		l.spot_angle = 34.0
		l.spot_attenuation = 1.2
		l.light_cull_mask = Station.LAYER_EXT
		l.light_volumetric_fog_energy = 1.4
		l.shadow_enabled = p.x < 0.0
		body.add_child(l)
		_lights.append(l)
	_fill = OmniLight3D.new()
	_fill.position = Vector3(0, 0.0, -0.9)
	_fill.light_color = Color(0.6, 0.75, 0.9)
	_fill.omni_range = 4.0
	_fill.light_cull_mask = Station.LAYER_EXT
	_fill.light_volumetric_fog_energy = 0.2
	body.add_child(_fill)
	_build_arm()
	_cable = MeshInstance3D.new()
	_cable.name = "TetherCable"
	_cable.layers = Station.LAYER_EXT
	_cable.extra_cull_margin = 200.0
	add_child(_cable)
	_set_lights(0)
	body.visible = false
	_cable.visible = false


## The manipulator: a two-segment arm with a claw under the camera, in view
## at the bottom of the feed; it reaches out and down when G is pressed.
func _build_arm() -> void:
	_arm = Node3D.new()
	_arm.position = Vector3(0.18, -0.3, -0.42)
	body.add_child(_arm)
	var k := MeshKit.new()
	var steel := Color(0.62, 0.63, 0.64)
	k.cyl(Vector3.ZERO, Vector3(0, -0.04, -0.26), 0.03, "metal", steel, 12)
	k.sphere(Vector3(0, -0.04, -0.26), 0.035, "metal", Color(0.3, 0.3, 0.32), 10)
	k.cyl(Vector3(0, -0.04, -0.26), Vector3(-0.04, -0.1, -0.48), 0.025, "metal", steel, 12)
	for s in [-1.0, 1.0]:
		k.box(Vector3(-0.04 + s * 0.025, -0.11, -0.53), Vector3(0.012, 0.02, 0.09), "metal", Color(0.2, 0.2, 0.21), 0.003, Basis(Vector3.UP, s * 0.25))
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.layers = Station.LAYER_EXT
	_arm.add_child(mi)


# --- world positions ------------------------------------------------------------

func dock() -> Vector3:
	return station.to_global(Station.BAY_C + Vector3(0, POOL_Y, 0))


func anchor() -> Vector3:
	return station.to_global(Station.BAY_C + Vector3(0, -0.95, 0))


func is_out() -> bool:
	return state in [State.LAUNCHING, State.OUT, State.RETURNING, State.RECOVERING]


func depth() -> float:
	return site_depth - body.global_position.y


func altitude() -> float:
	var p := body.global_position
	return p.y - seabed.height(p.x, p.z)


func state_name() -> String:
	return ["stowed", "launching", "out", "returning", "recovering", "lost"][state]


# --- commands ----------------------------------------------------------------------

## Winch down through the moon pool. Returns "" or the reason it cannot.
func launch() -> String:
	if state == State.LOST:
		return "No vehicle on the cradle: the ROV was lost. Buy a new one or lease a loaner on the ROV panel."
	if failed:
		return "The ROV is out of service. Service it on the ROV panel first."
	if state != State.STOWED:
		return ""
	state = State.LAUNCHING
	event.emit("rov_launching", {})
	return ""


## R: recall along the tether and winch it back up.
func recall() -> void:
	if state != State.OUT:
		return
	_route.clear()
	for i in range(tether.snags.size() - 1, -1, -1):
		_route.append(tether.snags[i] + Vector3(0, 0.6, 0))
	_route_snags = _route.size()
	var d := dock()
	var outside := d + Vector3(3.6, 0, 0)
	var from := body.global_position if _route.is_empty() else _route[-1]
	if _blocked(from, outside):
		_route.append(Vector3(from.x, 5.5, from.z))
		_route.append(Vector3(outside.x, 5.5, outside.z))
	_route.append(outside)
	_route.append(d)
	_stuck_t = 0.0
	_stuck_p = body.global_position
	state = State.RETURNING
	event.emit("rov_returning", {"failed": failed})


func _blocked(a: Vector3, b: Vector3) -> bool:
	for i in 12:
		var p := a.lerp(b, i / 11.0)
		if Station.push_out(p, RADIUS).distance_to(p) > 0.05:
			return true
	return false


func cycle_lights() -> int:
	_set_lights((light_level + 1) % 3)
	return light_level


func _set_lights(level: int) -> void:
	light_level = level
	for l in _lights:
		l.visible = level > 0
		l.light_energy = [0.0, 2.6, 6.5][level] * (0.5 if loaner else 1.0)
		l.spot_range = [0.0, 14.0, 24.0][level] * (0.7 if loaner else 1.0)
	_fill.visible = level > 0
	_fill.light_energy = 0.15 * level
	_mesh.set_instance_shader_parameter("lamp_glow", 1.0 if level > 0 else 0.0)


func set_zoom(z: float) -> void:
	zoom = 1.0 if loaner else clampf(z, 1.0, 4.0)
	camera.fov = 70.0 / zoom


func mouse_look(rel: Vector2) -> void:
	if failed or state != State.OUT:
		_tilt = clampf(_tilt - rel.y * 0.002, -1.1, 0.35)
	else:
		_yaw -= rel.x * 0.0016
		_tilt = clampf(_tilt - rel.y * 0.002, -1.1, 0.35)
	_apply_rot()


func _apply_rot() -> void:
	body.rotation = Vector3(0, _yaw, 0)
	_pivot.rotation = Vector3(_tilt, 0, 0)


func heading_deg() -> float:
	return fposmod(rad_to_deg(-_yaw), 360.0)


## G: reach with the arm; `cb` gets the sample kind ("" if nothing in reach)
## once the claw is out. The caller decides what was taken.
func grab(cb: Callable) -> bool:
	if _arm_t >= 0.0 or state != State.OUT or failed:
		return false
	_arm_t = 0.0
	_arm_cb = cb
	return true


## The point in front of the claw at full reach.
func claw_point() -> Vector3:
	return body.to_global(Vector3(0.14, -0.45, -1.05))


func basket_full() -> bool:
	return basket_count() >= basket_size()


## Samples in the basket (gas sampler bottles not counted).
func basket_count() -> int:
	var n := 0
	for s in samples:
		if not s.get("gas", false):
			n += 1
	return n


func gas_count() -> int:
	return samples.size() - basket_count()


func basket_size() -> int:
	return int(GameConfig.num("rov", "loaner_basket", 2.0)) if loaner else int(GameConfig.num("rov", "basket", 4.0))


## O002: the loaner ROV (while the lease lasts) or the operation's own.
func set_loaner(on: bool) -> void:
	loaner = on
	speed = _base_speed * (GameConfig.num("rov", "loaner_speed", 0.65) if on else 1.0)
	set_zoom(zoom)
	_set_lights(light_level)


## A new vehicle from a delivery replaces the lost one.
func replace_vehicle() -> void:
	state = State.STOWED
	body.visible = false
	_cable.visible = false
	winch_y = CRADLE_Y
	samples.clear()
	piloting = false


# --- per frame ---------------------------------------------------------------------

func tick(dt: float) -> void:
	_t += dt
	_hit_cd -= dt
	_limit_cd -= dt
	match state:
		State.STOWED:
			winch_y = move_toward(winch_y, CRADLE_Y, dt * WINCH_SPEED)
		State.LAUNCHING:
			winch_y = move_toward(winch_y, POOL_Y, dt * WINCH_SPEED)
			if is_equal_approx(winch_y, POOL_Y):
				_deploy(dock(), -PI * 0.5)
				event.emit("rov_launched", {})
		State.OUT:
			_drive(dt)
		State.RETURNING:
			_autopilot(dt)
		State.RECOVERING:
			winch_y = move_toward(winch_y, CRADLE_Y, dt * WINCH_SPEED)
			if is_equal_approx(winch_y, CRADLE_Y):
				state = State.STOWED
				event.emit("rov_stowed", {})
		State.LOST:
			_lost_t += dt
			var p := body.global_position
			var g := seabed.height(p.x, p.z) + 0.3
			if p.y > g:
				body.global_position.y = maxf(g, p.y - dt * 0.25)
				body.rotation.z = lerpf(body.rotation.z, 0.35, dt * 0.1)
	if state in [State.OUT, State.RETURNING]:
		_tether(dt)
		if _shake > 0.0:
			_shake -= dt
			_pivot.position = CAM + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.02 * _shake
		else:
			_pivot.position = CAM
	_update_arm(dt)
	_interior(dt)


func _deploy(at: Vector3, yaw: float) -> void:
	state = State.OUT
	body.global_position = at
	_yaw = yaw
	_vel = Vector3.ZERO
	_apply_rot()
	body.visible = true
	_cable.visible = true
	tether.reset(anchor(), at)
	_strain_step = 0
	_cable_t = 0.0


func _drive(dt: float) -> void:
	var mv := Vector3.ZERO
	if piloting and input_enabled and not failed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := func(key: Key) -> float: return 1.0 if Input.is_physical_key_pressed(key) else 0.0
		mv = Vector3(k.call(KEY_D) - k.call(KEY_A), k.call(KEY_SPACE) - k.call(KEY_CTRL), k.call(KEY_S) - k.call(KEY_W))
	var spd := speed * (1.8 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	var wish := Basis(Vector3.UP, _yaw) * Vector3(mv.x, 0, mv.z) + Vector3(0, mv.y * 0.7, 0)
	_vel = _vel.lerp(wish.limit_length(1.0) * spd, 1.0 - exp(-dt * 1.4))
	var p0 := body.global_position
	body.global_position = _constrain(p0, p0 + _vel * dt)
	body.rotation = Vector3(0, _yaw, -mv.x * 0.06 * absf(_vel.x + _vel.z) * 0.3)


## Seabed, rig, depth rating, surface and tether range.
func _constrain(p0: Vector3, p: Vector3) -> Vector3:
	var g := seabed.height(p.x, p.z) + 0.38
	if p.y < g:
		if _vel.length() > 0.7 and (g - p.y) > 0.01:
			_contact("seabed")
		p.y = g
		_vel.y = maxf(_vel.y, 0.0)
	var q := Station.push_out(p, RADIUS)
	if q.distance_to(p) > 0.01:
		if _vel.length() > 0.7:
			_contact("rig")
		_vel *= 0.5
		p = q
	var min_y := site_depth - rating
	if p.y < min_y:
		p.y = min_y
		if _limit_cd <= 0.0:
			_limit_cd = 6.0
			event.emit("rov_depth_limit", {})
	p.y = minf(p.y, site_depth - 25.0)
	p.x = clampf(p.x, -140.0, 140.0)
	p.z = clampf(p.z, -125.0, 165.0)
	var l1 := tether.path_length(p)
	if l1 > tether.length and l1 > tether.path_length(p0):
		p = p0
		_vel *= 0.2
		if _limit_cd <= 0.0:
			_limit_cd = 6.0
			event.emit("tether_limit", {})
	return p


func _contact(what: String) -> void:
	_shake = 0.6
	if _hit_cd > 0.0:
		return
	_hit_cd = 1.5
	event.emit("rov_contact", {"what": what})


func _autopilot(dt: float) -> void:
	if _route.is_empty():
		_arrive()
		return
	var target: Vector3 = _route[0]
	var p := body.global_position
	var to := target - p
	var spd := (0.7 if failed else speed * 1.2)
	if to.length() < (0.15 if _route.size() == 1 else 0.8):
		if _route_snags > 0:
			_route_snags -= 1
			tether.clear_last()
			event.emit("tether_cleared", {"snags": tether.snags.size()})
		_route.pop_front()
		return
	var step := to.normalized() * minf(to.length(), spd * dt)
	_vel = step / maxf(dt, 0.0001)
	var np := p + step
	if _route.size() > 1:
		var g := seabed.height(np.x, np.z) + 0.6
		np.y = maxf(np.y, g)
		np = Station.push_out(np, RADIUS)
	body.global_position = np
	var flat := Vector2(to.x, to.z)
	if flat.length() > 0.6 and not failed:
		_yaw = lerp_angle(_yaw, atan2(-flat.x, -flat.y), 1.0 - exp(-dt * 1.5))
	_apply_rot()
	# never get stuck on the way home: after a while, go straight
	_stuck_t += dt
	if _stuck_t > 6.0:
		if body.global_position.distance_to(_stuck_p) < 1.0:
			body.global_position = target
		_stuck_t = 0.0
		_stuck_p = body.global_position


func _arrive() -> void:
	state = State.RECOVERING
	body.visible = false
	_cable.visible = false
	winch_y = POOL_Y
	_arm_t = -1.0
	var brought := samples.duplicate()
	samples.clear()
	event.emit("rov_recovered", {"samples": brought})


func _tether(dt: float) -> void:
	var p := body.global_position
	if state == State.OUT:
		var rocky := seabed.rocky(p.x, p.z) and altitude() < 2.5
		for e in tether.update(dt, p, rocky):
			if e == "parted":
				_lose()
				return
			event.emit("tether_" + e, {"snags": tether.snags.size()})
		# O002 feedback: a creak each time the strain climbs another step
		var step := int(tether.strain() * 10.0)
		if step > _strain_step and step > 0:
			event.emit("tether_strain", {"strain": tether.strain()})
		_strain_step = step
	_cable_t -= dt
	if _cable_t <= 0.0:
		_cable_t = 0.2
		_draw_cable()


func _lose() -> void:
	state = State.LOST
	_lost_t = 0.0
	_cable.visible = false
	_set_lights(0)
	var lost := samples.size()
	samples.clear()
	event.emit("rov_lost", {"samples": lost})


## The tether as a sagging curve: anchor under the moon pool, the snag points
## on the bottom, the ROV.
func _draw_cable() -> void:
	var nodes: Array[Vector3] = [anchor()]
	for s in tether.snags:
		nodes.append(Vector3(s.x, seabed.height(s.x, s.z) + 0.06, s.z))
	nodes.append(body.to_global(TETHER_PT))
	var path := PackedVector3Array()
	for i in nodes.size() - 1:
		var a: Vector3 = nodes[i]
		var b: Vector3 = nodes[i + 1]
		var span := a.distance_to(b)
		var n := clampi(int(span / 1.5), 4, 24)
		for j in n:
			var u := float(j) / n
			var q := a.lerp(b, u)
			q.y -= sin(PI * u) * minf(span * 0.06, 3.0)
			q.y = maxf(q.y, seabed.height(q.x, q.z) + 0.05)
			path.append(q)
	path.append(nodes[-1])
	var k := MeshKit.new()
	# O002 feedback: the cable shows its state (orange clear, amber
	# obstructed, red damaged) and each snag point carries a marker lamp
	var col := RigProps.ORANGE
	if tether.stage >= 2:
		col = Color(0.85, 0.12, 0.08)
	elif tether.stage == 1:
		col = Color(1.0, 0.72, 0.1)
	k.tube(path, 0.016, "rubber", col, 6)
	for i in range(1, nodes.size() - 1):
		k.indicator(nodes[i] + Vector3(0, 0.05, 0), Vector3.UP, 0.07, Color(1.0, 0.25, 0.1) if i == nodes.size() - 2 else Color(1.0, 0.6, 0.15))
	_cable.mesh = k.build()


func _update_arm(dt: float) -> void:
	if _arm_t < 0.0:
		_arm.position = Vector3(0.18, -0.3, -0.42)
		_arm.rotation = Vector3.ZERO
		return
	_arm_t += dt
	var u := sin(clampf(_arm_t / 2.2, 0.0, 1.0) * PI)
	_arm.position = Vector3(0.18 - 0.05 * u, -0.3 - 0.08 * u, -0.42 - 0.38 * u)
	_arm.rotation = Vector3(-0.5 * u, 0.12 * u, 0)
	if _arm_t >= 1.1 and _arm_cb.is_valid():
		var cb := _arm_cb
		_arm_cb = Callable()
		cb.call()
	if _arm_t >= 2.2:
		_arm_t = -1.0


## The vehicle and tether inside the porch (cradle, winch, moon pool).
func _interior(dt: float) -> void:
	var inside := state in [State.STOWED, State.LAUNCHING, State.RECOVERING]
	station.rov.visible = inside
	station.rov.position.y = winch_y + sin(_t * 0.6) * 0.012
	station.rov.rotation.y = sin(_t * 0.13) * 0.04
	var top := station.tether_top
	var bot := station.rov.position + station.rov_tether if inside else Vector3(0, -1.0, 0)
	station.tether.visible = state != State.LOST
	station.tether.position = (top + bot) * 0.5
	station.tether.scale = Vector3(1, top.distance_to(bot), 1)
	var rl := 1.0 if light_level > 0 else 0.0
	for l in station.rov_lamps:
		if l is Light3D:
			l.visible = rl > 0.0 and inside
		else:
			(l as GeometryInstance3D).set_instance_shader_parameter("lamp_glow", rl)


## The pilot's overlay on the camera feed.
func hud_text(clock_text: String) -> String:
	if state == State.LOST:
		return "TETHYS  ROV CAM 1\n\n                    NO SIGNAL  ·  TETHER PARTED\n\n[E] leave the pilot station"
	var p := body.global_position if body.visible else dock()
	var t := ("LOANER ROV  CAM 1   ● REC   %s\n" if loaner else "TETHYS  ROV CAM 1   ● REC   %s\n") % clock_text
	t += "DEPTH %s M (RATED %d)   ALT %.1f M   HDG %03d°\n" % [DisplayPanel._thousands(site_depth - p.y), int(rating), altitude() if body.visible else 0.0, int(heading_deg())]
	var paid := int(tether.path_length(p)) if body.visible else 0
	t += "TETHER %d / %d M%s   SNAGS %d   STRAIN %s %d %%  %s\n" % [paid, int(tether.length), "  NEAR LIMIT" if paid > tether.length * 0.85 else "", tether.snags.size(), tether.strain_bar(), int(tether.strain() * 100.0), tether.risk_text()]
	if state == State.OUT and tether.advice(p) != "":
		t += "TETHER: %s\n" % tether.advice(p)
	t += "LIGHTS %s   ZOOM %s   BASKET %d / %d   GAS %d / %d" % [["OFF", "LOW", "HIGH"][light_level], "N/A (LOANER)" if loaner else "%.1f×" % zoom, basket_count(), basket_size(), gas_count(), int(GameConfig.num("rov", "gas_bottles", 2.0))]
	match state:
		State.LAUNCHING:
			t += "\nWINCH: LOWERING THROUGH THE MOON POOL"
		State.RETURNING:
			t += "\nRETURNING ALONG THE TETHER" + ("  ·  WINCH HAULING (NO THRUST)" if failed else "")
		State.RECOVERING:
			t += "\nWINCH: RECOVERING TO THE CRADLE"
		State.STOWED:
			t += "\nON THE CRADLE"
	if failed and state == State.OUT:
		t += "\nROV FAULT: NO THRUST  ·  [R] winch it home"
	if state == State.OUT:
		t += "\n[G] claw sample  ·  [V] gas sampler  ·  [Q] photograph  ·  [F] lights  ·  [R] recover  ·  [E] leave"
	return t


# --- save -------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var st := state_name()
	if state == State.LAUNCHING:
		st = "out"
	elif state == State.RECOVERING:
		st = "stowed"
	var p := body.global_position
	return {"state": st, "pos": [p.x, p.y, p.z], "yaw": _yaw, "tilt": _tilt, "lights": light_level, "samples": samples, "tether": tether.to_dict()}


func from_dict(d: Dictionary) -> void:
	replace_vehicle()
	_set_lights(int(d.get("lights", 0)))
	_tilt = float(d.get("tilt", -0.22))
	var st := String(d.get("state", "stowed"))
	if st in ["out", "returning"]:
		var a: Array = d.get("pos", [0, 0, 0])
		var at := Vector3(a[0], a[1], a[2])
		if st == "out" and at == Vector3.ZERO:
			at = dock()
		_deploy(at, float(d.get("yaw", -PI * 0.5)))
		tether.from_dict(d.get("tether", {}))
		samples = d.get("samples", [])
		if st == "returning":
			recall()
		_draw_cable()
	elif st == "lost":
		state = State.LOST
		winch_y = CRADLE_Y
