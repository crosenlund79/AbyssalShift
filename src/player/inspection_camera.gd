class_name InspectionCamera
extends Node3D
## The optional exterior inspection camera: a free-flying remote camera
## (think a camera on a long boom / a tethered eyeball ROV) with its own
## lamp, for evaluating the environment. WASD + mouse, Space / Ctrl or E / Q
## up and down, Shift faster, R lamp on / off.

const SENS := 0.0022
var camera: Camera3D
var lamp: SpotLight3D
var fill: OmniLight3D
var _yaw := 0.0
var _pitch := 0.0
var _vel := Vector3.ZERO


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.near = 0.05
	camera.far = 500.0
	add_child(camera)
	lamp = SpotLight3D.new()
	lamp.position = Vector3(0.3, -0.2, 0)
	lamp.light_color = Color(0.85, 0.93, 1.0)
	lamp.light_energy = 5.0
	lamp.spot_range = 22.0
	lamp.spot_angle = 30.0
	lamp.shadow_enabled = true
	lamp.light_volumetric_fog_energy = 1.6
	lamp.light_cull_mask = Station.LAYER_EXT
	camera.add_child(lamp)
	fill = OmniLight3D.new()
	fill.light_color = Color(0.6, 0.75, 0.9)
	fill.light_energy = 0.12
	fill.omni_range = 5.0
	fill.light_cull_mask = Station.LAYER_EXT
	fill.light_volumetric_fog_energy = 0.3
	camera.add_child(fill)
	set_active(false)


func place(pos: Vector3, look: Vector3) -> void:
	global_position = pos
	var d := (look - pos).normalized()
	_yaw = atan2(-d.x, -d.z)
	_pitch = asin(clampf(d.y, -1.0, 1.0))
	_apply()


func _apply() -> void:
	rotation = Vector3(0, _yaw, 0)
	camera.rotation = Vector3(_pitch, 0, 0)


func set_active(on: bool) -> void:
	lamp.visible = on
	fill.visible = on
	if on:
		camera.make_current()
	set_physics_process(on)


func mouse_look(rel: Vector2) -> void:
	_yaw -= rel.x * SENS
	_pitch = clampf(_pitch - rel.y * SENS, -1.5, 1.5)
	_apply()


func toggle_lamp() -> void:
	lamp.visible = not lamp.visible


func heading_deg() -> float:
	return fposmod(rad_to_deg(-_yaw) + 180.0, 360.0)


func _physics_process(dt: float) -> void:
	var k := func(key: Key) -> float: return 1.0 if Input.is_physical_key_pressed(key) else 0.0
	var mv := Vector3(k.call(KEY_D) - k.call(KEY_A), max(k.call(KEY_SPACE), k.call(KEY_E)) - max(k.call(KEY_CTRL), k.call(KEY_Q)), k.call(KEY_S) - k.call(KEY_W))
	var spd := 9.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.0
	var wish := (camera.global_basis * Vector3(mv.x, 0, mv.z)) + Vector3(0, mv.y, 0)
	_vel = _vel.lerp(wish.limit_length(1.0) * spd, 1.0 - exp(-dt * 2.5))
	global_position += _vel * dt
	global_position.y = clampf(global_position.y, -45.0, 40.0)
