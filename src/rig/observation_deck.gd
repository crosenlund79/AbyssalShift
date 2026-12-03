class_name ObservationDeck
extends Node
## O002 stage A3: the protected observation deck. Two interlocked hatches
## close the isolation lock between the control room and the deck: a hatch
## opens only once the other is shut (asking for one shuts the other first).
## The exterior clamshell shutters open when the operator enters the deck and
## close after they leave; without main power they stay where they are. The
## biosignature overlay needs them open. Fiction: pressure compensation acts
## on the viewport structure and its ring; the deck is at one atmosphere and
## nothing about pressure is simulated.

signal shutters_moving(opening: bool)
signal shutters_stopped(open: bool)

const HATCH_SPEED := 2.4        ## rad/s
const SHUTTER_SECONDS := 6.0    ## shut to fully open
const LEAVE_DELAY := 2.0        ## seconds outside the deck before the shutters close

var station: Station
var sound: Soundscape
var hatch_open := [false, false]   ## requested state: aft, forward
var shutter := 0.0                 ## 0 shut .. 1 open
var _angles := [0.0, 0.0]
var _pending := -1                 ## hatch waiting for the other to shut
var _target := 0.0
var _moving := false
var _away_t := 0.0
var _servo_t := 0.0


func setup(p_station: Station, p_sound: Soundscape) -> void:
	station = p_station
	sound = p_sound
	_apply()


## Toggle a hatch; returns a status line. The interlock never lets both
## hatches stand open: opening one first shuts the other.
func request_hatch(i: int) -> String:
	if hatch_open[i]:
		hatch_open[i] = false
		_pending = -1 if _pending == i else _pending
		_hatch_sound(i, false)
		return "Hatch closing"
	var other := 1 - i
	if hatch_open[other] or _angles[other] < -0.01:
		hatch_open[other] = false
		_pending = i
		_hatch_sound(other, false)
		return "INTERLOCK: the %s hatch closes first" % ["aft", "forward"][other]
	hatch_open[i] = true
	_hatch_sound(i, true)
	return "Hatch opening"


func _hatch_sound(i: int, opening: bool) -> void:
	if sound:
		sound.play("foley/hatch_open" if opening else "foley/hatch_close", station.to_global(Vector3(0, 1.1, Station.LOCK_A if i == 0 else Station.LOCK_B)), -6.0)


## The operator is on the deck (forward of the lock).
static func on_deck(local_pos: Vector3) -> bool:
	return local_pos.z > Station.LOCK_B + 0.05 and absf(local_pos.x) < Station.R


func shutters_open() -> bool:
	return shutter >= 0.98


func hatch_angle(i: int) -> float:
	return _angles[i]


func tick(dt: float, player_local: Vector3, seated: bool, powered: bool) -> void:
	# hatches
	for i in 2:
		var want: float = Station.HATCH_OPEN if hatch_open[i] else 0.0
		_angles[i] = move_toward(_angles[i], want, HATCH_SPEED * dt)
	if _pending >= 0 and is_zero_approx(_angles[1 - _pending]):
		hatch_open[_pending] = true
		_hatch_sound(_pending, true)
		_pending = -1
	# shutters: open while the operator is on the deck
	if seated or on_deck(player_local):
		_away_t = 0.0
		_target = 1.0
	else:
		_away_t += dt
		if _away_t > LEAVE_DELAY:
			_target = 0.0
	var was := _moving
	_moving = powered and not is_equal_approx(shutter, _target)
	if _moving:
		shutter = move_toward(shutter, _target, dt / SHUTTER_SECONDS)
		_servo_t -= dt
		if _servo_t <= 0.0 and sound:
			_servo_t = 1.4
			sound.play("rov/servo", station.to_global(Station.DOME_C + Vector3(0, 1.9, 0)), -9.0, "SFX", false, 0.7)
	if _moving and not was:
		shutters_moving.emit(_target > 0.5)
		if sound:
			sound.play("foley/winch", station.to_global(Station.DOME_C + Vector3(0, 1.8, -0.5)), -10.0, "SFX", false, 0.8)
	elif was and not _moving:
		shutters_stopped.emit(shutter > 0.5)
		if sound:
			sound.play("structure/creak", station.to_global(Station.DOME_C + Vector3(0, 1.5, 0)), -8.0)
	_apply()


func _apply() -> void:
	if station == null:
		return
	for i in mini(2, station.deck_hatches.size()):
		station.deck_hatches[i].rotation.y = _angles[i]
	if station.shutter_lids.size() == 2:
		var a := smoothstep(0.0, 1.0, shutter) * PI * 0.5
		station.shutter_lids[0].rotation.x = -a
		station.shutter_lids[1].rotation.x = a


## Place hatches and shutters at once (start of a shift, verification).
func set_state(hatches: Array, p_shutter: float) -> void:
	hatch_open = [bool(hatches[0]), bool(hatches[1]) and not bool(hatches[0])]
	for i in 2:
		_angles[i] = Station.HATCH_OPEN if hatch_open[i] else 0.0
	shutter = p_shutter
	_target = p_shutter
	_pending = -1
	_apply()
