class_name CinematicCamera
extends Camera3D
## O002 stage D: a reusable, skippable cinematic camera. play() takes a list
## of shots - {from, to (camera positions), seconds} - and a target node or
## point to look at; each shot eases from `from` to `to` while tracking the
## target. Esc or Space ends it (skip()); the previous camera comes back.
## Real time, independent of the game clock.

signal finished

var _shots: Array = []
var _i := 0
var _t := 0.0
var _target: Node3D
var _point := Vector3.ZERO
var _prev: Camera3D
var playing := false


func _ready() -> void:
	fov = 55.0
	far = 400.0
	current = false


## shots: [{from: Vector3, to: Vector3, seconds: float}] in global space.
func play(shots: Array, target: Node3D = null, point := Vector3.ZERO) -> void:
	if shots.is_empty():
		return
	_shots = shots
	_target = target
	_point = point
	_i = 0
	_t = 0.0
	_prev = get_viewport().get_camera_3d()
	playing = true
	_apply()
	make_current()


func skip() -> void:
	if not playing:
		return
	playing = false
	current = false
	if is_instance_valid(_prev):
		_prev.make_current()
	finished.emit()


func _process(dt: float) -> void:
	if not playing:
		return
	_t += dt
	if _t >= float(_shots[_i].seconds):
		_t = 0.0
		_i += 1
		if _i >= _shots.size():
			skip()
			return
	_apply()


func _apply() -> void:
	var s: Dictionary = _shots[_i]
	var u := smoothstep(0.0, 1.0, _t / maxf(float(s.seconds), 0.01))
	global_position = (s.from as Vector3).lerp(s.to, u)
	var at := _target.global_position if is_instance_valid(_target) and _target.visible else _point
	if global_position.distance_to(at) > 0.05:
		look_at(at, Vector3.UP)
