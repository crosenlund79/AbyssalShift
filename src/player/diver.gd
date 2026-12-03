class_name Diver
extends Node3D
## Operation 001: personal diving at the 100 m site. A first-person swimmer
## outside the rig: swims where the view points (WASD), Space / Ctrl up and
## down, Shift faster, F suit lamp. Kept within range of the diver hatch,
## clear of the seabed and the rig. No physiology, no decompression.

signal event(kind: String, data: Dictionary)

const SENS := 0.0022
const RADIUS := 0.35

var active := false
var input_enabled := true
var camera: Camera3D
var lamp: SpotLight3D
var seabed: Seabed
var bag: Array = []       ## O002: samples carried this dive (at most [dive] samples)
var site_depth := 100.0
var hatch := Vector3.ZERO       ## just outside the diver hatch (world)
var range_m := 60.0
var speed := 1.6
var _glow: OmniLight3D
var _yaw := 0.0
var _pitch := 0.0
var _vel := Vector3.ZERO
var _t := 0.0
var _warned := false
var _breath_t := 2.0


func _ready() -> void:
	range_m = GameConfig.num("dive", "range", 60.0)
	speed = GameConfig.num("dive", "speed", 1.6)
	camera = Camera3D.new()
	camera.fov = 74.0
	camera.near = 0.05
	camera.far = 300.0
	camera.cull_mask = Station.LAYER_EXT
	add_child(camera)
	lamp = SpotLight3D.new()
	lamp.position = Vector3(0.22, 0.12, 0.0)
	lamp.light_color = Color(0.95, 0.97, 1.0)
	lamp.light_energy = 4.0
	lamp.spot_range = 18.0
	lamp.spot_angle = 24.0
	lamp.spot_attenuation = 1.3
	lamp.shadow_enabled = true
	lamp.light_volumetric_fog_energy = 1.2
	lamp.light_cull_mask = Station.LAYER_EXT
	camera.add_child(lamp)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.55, 0.7, 0.85)
	_glow.light_energy = 0.08
	_glow.omni_range = 3.0
	_glow.light_cull_mask = Station.LAYER_EXT
	camera.add_child(_glow)
	visible = false


## Lock out: start just outside the hatch, looking away from the rig.
func enter(p_hatch: Vector3, yaw: float) -> void:
	hatch = p_hatch
	global_position = p_hatch
	_yaw = yaw
	_pitch = -0.1
	_vel = Vector3.ZERO
	_warned = false
	bag = []
	_apply()
	active = true
	visible = true
	camera.make_current()


func leave() -> void:
	active = false
	visible = false


func near_hatch() -> bool:
	return global_position.distance_to(hatch) < 2.6


func distance_to_hatch() -> float:
	return global_position.distance_to(hatch)


func depth() -> float:
	return site_depth - global_position.y


func heading_deg() -> float:
	return fposmod(rad_to_deg(-_yaw), 360.0)


func toggle_lamp() -> bool:
	lamp.visible = not lamp.visible
	return lamp.visible


func mouse_look(rel: Vector2) -> void:
	_yaw -= rel.x * SENS
	_pitch = clampf(_pitch - rel.y * SENS, -1.4, 1.4)
	_apply()


func _apply() -> void:
	rotation = Vector3(0, _yaw, 0)
	camera.rotation = Vector3(_pitch, 0, sin(_t * 0.5) * 0.012)


func tick(dt: float) -> void:
	if not active:
		return
	_t += dt
	var mv := Vector3.ZERO
	if input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := func(key: Key) -> float: return 1.0 if Input.is_physical_key_pressed(key) else 0.0
		mv = Vector3(k.call(KEY_D) - k.call(KEY_A), k.call(KEY_SPACE) - k.call(KEY_CTRL), k.call(KEY_S) - k.call(KEY_W))
	var spd := speed * (1.7 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	# swim where the view points; vertical keys add a straight up / down
	var wish := camera.global_basis * Vector3(mv.x, 0, mv.z) + Vector3(0, mv.y, 0)
	var resp := 2.2 if wish.length() > 0.01 else 1.1     # kick in quickly, glide out
	_vel = _vel.lerp(wish.limit_length(1.0) * spd, 1.0 - exp(-dt * resp))
	var p := global_position + _vel * dt
	p.y += sin(_t * 1.3) * 0.02 * dt     # breathing: slight rise and fall
	var g := seabed.height(p.x, p.z) + 0.5
	if p.y < g:
		p.y = g
		_vel.y = maxf(_vel.y, 0.0)
	p = Station.push_out(p, RADIUS)
	p.y = minf(p.y, site_depth - 15.0)
	var off := p - hatch
	if off.length() > range_m:
		p = hatch + off.normalized() * range_m
		_vel *= 0.5
		if not _warned:
			_warned = true
			event.emit("dive_range", {})
	elif off.length() < range_m * 0.85:
		_warned = false
	global_position = p
	_apply()
	_breath_t -= dt
	if _breath_t <= 0.0:
		_breath_t = 4.2 + randf() * 1.2
		event.emit("dive_breath", {"pos": global_position + Vector3(0, 0.3, 0)})


func hud_text(clock_text: String) -> String:
	var t := "DIVE COMPUTER   %s\n" % clock_text
	t += "DEPTH %.1f M   HDG %03d°   HATCH %d M%s\n" % [depth(), int(heading_deg()), int(distance_to_hatch()), "  ·  RANGE LIMIT" if distance_to_hatch() > range_m * 0.9 else ""]
	t += "LAMP %s   SAMPLE BAG %d / %d" % ["ON" if lamp.visible else "OFF", bag.size(), int(GameConfig.num("dive", "samples", 2.0))]
	t += "\n[G] take a sample at a marked stake  ·  [Q] photograph  ·  [F] lamp"
	if near_hatch():
		t += "\n[E] lock in through the diver hatch"
	return t
