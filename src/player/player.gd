class_name Player
extends CharacterBody3D
## First-person station walker: mouse look, WASD, a handheld torch (F),
## footsteps on steel decks, and seating (the observation dome chairs).

signal footstep(pos: Vector3)

const WALK := 1.7
const BRISK := 2.8
const EYE := 1.62
const SENS := 0.0022

var camera: Camera3D
var torch: SpotLight3D
var seated := false
var frozen := false          ## Operation 001: an inspection panel holds the player still
var _yaw := 0.0
var _pitch := 0.0
var _seat_yaw := 0.0
var _step_acc := 0.0
var _bob := 0.0
var _stand_xf := Transform3D.IDENTITY


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	camera = Camera3D.new()
	camera.position.y = EYE
	camera.fov = 72.0
	camera.near = 0.05
	camera.far = 400.0
	add_child(camera)
	torch = SpotLight3D.new()
	torch.position = Vector3(0.18, -0.2, 0.0)
	torch.light_color = Color(1.0, 0.95, 0.85)
	torch.light_energy = 3.0
	torch.spot_range = 14.0
	torch.spot_angle = 26.0
	torch.spot_attenuation = 1.4
	torch.shadow_enabled = true
	torch.light_volumetric_fog_energy = 1.0
	torch.visible = false
	camera.add_child(torch)
	floor_snap_length = 0.3


func place(xf: Transform3D) -> void:
	global_position = xf.origin
	_yaw = xf.basis.get_euler().y
	_pitch = 0.0
	_apply_look()


func look_angles() -> Vector2:
	return Vector2(_yaw, _pitch)


func set_look(yaw: float, pitch: float) -> void:
	_yaw = yaw
	_pitch = pitch
	_apply_look()


func _apply_look() -> void:
	rotation.y = _yaw if not seated else 0.0
	camera.rotation = Vector3(_pitch, 0.0 if not seated else _yaw, 0.0)


func mouse_look(rel: Vector2) -> void:
	_yaw -= rel.x * SENS
	_pitch = clampf(_pitch - rel.y * SENS, -1.45, 1.45)
	if seated:
		_yaw = _seat_yaw + clampf(angle_difference(_seat_yaw, _yaw), -2.0, 2.0)
	_apply_look()


func sit(eye: Vector3, yaw: float) -> void:
	seated = true
	_stand_xf = global_transform
	_seat_yaw = yaw + PI
	global_position = eye - Vector3(0, EYE, 0)
	rotation.y = 0.0
	_yaw = _seat_yaw
	_pitch = 0.05
	_apply_look()
	velocity = Vector3.ZERO


func stand() -> void:
	if not seated:
		return
	seated = false
	global_position = _stand_xf.origin
	_apply_look()


func toggle_torch() -> void:
	torch.visible = not torch.visible


func _physics_process(dt: float) -> void:
	if seated:
		return
	var input := Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not frozen:
		input = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var speed := BRISK if Input.is_physical_key_pressed(KEY_SHIFT) else WALK
	var dir := (global_basis * Vector3(input.x, 0, input.y))
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.ZERO
	var target := dir * speed
	var accel := 9.0 if dir != Vector3.ZERO else 12.0
	velocity.x = move_toward(velocity.x, target.x, accel * dt)
	velocity.z = move_toward(velocity.z, target.z, accel * dt)
	if not is_on_floor():
		velocity.y -= 9.8 * dt
	else:
		velocity.y = -0.5
	move_and_slide()
	var hs := Vector2(velocity.x, velocity.z).length()
	if hs > 0.3 and is_on_floor():
		_step_acc += hs * dt
		_bob += hs * dt * 4.2
		var stride := 0.78 if speed == WALK else 0.95
		if _step_acc > stride:
			_step_acc = 0.0
			footstep.emit(global_position)
	else:
		_bob = lerpf(_bob, roundf(_bob / PI) * PI, dt * 6.0)
	camera.position.y = EYE + sin(_bob) * 0.018
	camera.position.x = cos(_bob * 0.5) * 0.008
