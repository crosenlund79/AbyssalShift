class_name LightingDirector
extends Node
## Drives every light state change: exterior floodlights (switch, metal-halide
## warm-up), interior lighting modes, the desk / work lamps, monitors and the
## blackout demonstration (breaker trips, floods and interior lights flicker
## out, fans spin down, red emergency lighting, then power restores).
## Each group's level is a keyframe track evaluated per frame; lights keep
## their designed energy as `base` and are scaled by their group's level.

signal cue(sound: String, pos: Vector3)      ## one-shot sounds for Soundscape
signal status(text: String)                   ## short on-screen notices

const BLACKOUT_AUTO_RESTORE := 26.0
const INTERIOR_MODES := [1.0, 0.32, 0.0]
const INTERIOR_NAMES := ["INTERIOR LIGHTS: NORMAL", "INTERIOR LIGHTS: NIGHT", "INTERIOR LIGHTS: OFF"]

var station: Station
var floods_on := true
var blackout := false
var interior_mode := 0
var desk_on := true
var work_on := true
var power := 1.0          ## mains power to machinery (fans, pumps): read by Soundscape
var alarm := false        ## the soft alarm loop should play
var silent := false       ## Operation 001: silent running (red night lighting, floods off)
var _floods_before := true
var _base_col := {}       ## interior Light3D -> designed colour

var _now := 0.0
var _tracks := {}         ## group -> Array of [t, v, ramp]
var _base := {}           ## Light3D -> base energy
var _offset := {}         ## Light3D / lamp -> per-unit delay (s)
var _rng := RandomNumberGenerator.new()
var _blackout_t := -1.0


func setup(p_station: Station) -> void:
	station = p_station
	_rng.randomize()
	for l in station.interior_lights + station.flood_lights + station.emergency_lights:
		_base[l] = l.light_energy
		_offset[l] = _rng.randf_range(0.0, 0.7)
	if station.desk_lamp:
		_base[station.desk_lamp] = station.desk_lamp.light_energy
	for l in station.interior_lights:
		_base_col[l] = l.light_color
	for k in ["flood", "interior", "emerg", "screens", "power", "silent"]:
		_tracks[k] = [[0.0, 0.0 if k in ["emerg", "silent"] else 1.0, false]]
	_apply()


func _key(group: String, keys: Array) -> void:
	# keys: [[dt, value, ramp_into_this_key], ...] relative to now; replaces the future
	var tr: Array = [[_now, level(group), false]]
	for k in keys:
		tr.append([_now + k[0], k[1], k.size() > 2 and k[2]])
	_tracks[group] = tr


func level(group: String, at: float = -1.0) -> float:
	var x := _now if at < 0.0 else at
	var tr: Array = _tracks[group]
	var v: float = tr[0][1]
	for i in tr.size():
		var k: Array = tr[i]
		if k[0] <= x:
			v = k[1]
			continue
		if k[2]:
			var prev: Array = tr[i - 1]
			var u := clampf((x - prev[0]) / maxf(k[0] - prev[0], 1e-4), 0.0, 1.0)
			v = lerpf(prev[1], k[1], u)
		break
	return v


# --- controls ------------------------------------------------------------------

func toggle_floods() -> void:
	if blackout:
		status.emit("NO MAINS POWER")
		return
	floods_on = not floods_on
	if floods_on:
		cue.emit("foley/lights_on", Vector3.ZERO)
		_key("flood", [[0.15, 0.25], [0.22, 0.0], [0.4, 0.35], [0.5, 0.15], [3.8, 1.0, true]])
		status.emit("EXTERIOR FLOODLIGHTS ON")
	else:
		cue.emit("foley/lights_off", Vector3.ZERO)
		_key("flood", [[0.05, 0.6], [0.12, 0.2], [0.2, 0.4], [0.9, 0.0, true]])
		status.emit("EXTERIOR FLOODLIGHTS OFF")


func cycle_interior() -> void:
	if blackout:
		status.emit("NO MAINS POWER")
		return
	interior_mode = (interior_mode + 1) % INTERIOR_MODES.size()
	_key("interior", [[0.05, INTERIOR_MODES[interior_mode]]])
	status.emit(INTERIOR_NAMES[interior_mode])


## Silent running: floodlights off, interior on dim red night lighting.
## Ending it brings the floods back if they were on before.
func set_silent(on: bool) -> void:
	if on == silent:
		return
	silent = on
	_key("silent", [[1.6, 1.0 if on else 0.0, true]])
	if on:
		_floods_before = floods_on
		if floods_on:
			toggle_floods()
	elif _floods_before and not floods_on:
		toggle_floods()


func toggle_desk() -> void:
	desk_on = not desk_on


func toggle_work() -> void:
	work_on = not work_on


func toggle_blackout() -> void:
	if blackout:
		restore_power()
	else:
		start_blackout()


func start_blackout() -> void:
	blackout = true
	_blackout_t = 0.0
	cue.emit("foley/breaker", Vector3.ZERO)
	status.emit("BLACKOUT TEST: MAIN BREAKER OPEN")
	_key("flood", [[0.0, 0.0], [0.08, 0.8], [0.2, 0.0], [0.33, 0.5], [0.45, 0.1], [0.6, 0.3], [1.1, 0.0, true]])
	_key("interior", [[0.3, 0.0], [0.42, 0.6], [0.5, 0.05], [0.62, 0.35], [0.75, 0.0]])
	_key("screens", [[0.3, 0.0], [0.5, 0.25], [1.2, 0.35]])
	_key("power", [[0.6, 1.0], [3.6, 0.0, true]])
	_key("emerg", [[1.6, 0.0], [2.6, 1.0, true]])
	get_tree().create_timer(0.7).timeout.connect(func() -> void: cue.emit("foley/lights_off", Vector3.ZERO))
	get_tree().create_timer(1.8).timeout.connect(func() -> void: alarm = blackout)
	get_tree().create_timer(9.0).timeout.connect(func() -> void: alarm = false)


func restore_power() -> void:
	if not blackout:
		return
	blackout = false
	alarm = false
	_blackout_t = -1.0
	cue.emit("foley/breaker", Vector3.ZERO)
	status.emit("MAIN BREAKER CLOSED: POWER RESTORED")
	var target: float = INTERIOR_MODES[interior_mode]
	_key("interior", [[0.4, 0.0], [0.5, target * 0.7], [0.6, 0.0], [0.9, target * 0.5], [1.0, 0.1], [1.4, target]])
	_key("screens", [[0.4, 0.0], [1.2, 1.0]])
	_key("power", [[0.5, 0.0], [3.5, 1.0, true]])
	_key("emerg", [[2.5, 1.0], [3.5, 0.0, true]])
	if floods_on:
		get_tree().create_timer(1.5).timeout.connect(func() -> void: cue.emit("foley/lights_on", Vector3.ZERO))
		_key("flood", [[1.5, 0.0], [1.6, 0.3], [1.7, 0.0], [1.85, 0.2], [6.0, 1.0, true]])


# --- per frame ------------------------------------------------------------------

func _process(dt: float) -> void:
	_now += dt
	if _blackout_t >= 0.0:
		_blackout_t += dt
		if _blackout_t > BLACKOUT_AUTO_RESTORE:
			restore_power()
	_apply()


func _apply() -> void:
	var fl := level("flood")
	for l in station.flood_lights:
		var b: float = _base[l]
		var warm := clampf(fl, 0.0, 1.0)
		l.light_energy = b * fl
		l.light_color = Color(0.55, 0.7, 1.0).lerp(Color(0.82, 0.92, 1.0), warm)
		l.visible = fl > 0.005
	for m in station.flood_lamps:
		m.set_instance_shader_parameter("indicator_glow", fl * 1.6)
	var sl := level("silent")
	for l in station.interior_lights:
		var v := level("interior", _now - float(_offset[l]) * (1.0 if not blackout else 0.15))
		if l.name == "WorkLamp" and not work_on:
			v = 0.0
		v *= lerpf(1.0, 0.3, sl)
		if l.name == "WorkLamp" and station.work_lamp_mesh:
			station.work_lamp_mesh.set_instance_shader_parameter("lamp_glow", v)
		l.light_energy = float(_base[l]) * v
		l.light_color = (_base_col[l] as Color).lerp(Color(1.0, 0.13, 0.07), sl)
		l.visible = v > 0.005
	var iv := level("interior") * lerpf(1.0, 0.35, sl)
	for m in station.interior_lamps:
		m.set_instance_shader_parameter("lamp_glow", iv)
		m.set_instance_shader_parameter("glow", iv)
		m.set_instance_shader_parameter("tint", Color.WHITE.lerp(Color(1.0, 0.2, 0.14), sl))   # red diffusers
	if station.desk_lamp:
		var dv := clampf(level("power") * 1.5 - 0.5, 0.0, 1.0) if desk_on else 0.0
		station.desk_lamp.light_energy = float(_base[station.desk_lamp]) * dv
		station.desk_lamp.visible = dv > 0.005
		station.desk_lamp_mesh.set_instance_shader_parameter("glow", dv)
	var ev := level("emerg")
	var pulse := 0.65 + 0.35 * sin(_now * 2.4)
	for l in station.emergency_lights:
		l.light_energy = 1.1 * ev * pulse
		l.visible = ev > 0.005
	for m in station.emergency_lamps:
		m.set_instance_shader_parameter("alarm_glow", ev * pulse)
	var sv := level("screens")
	for s in station.screens:
		s.set_instance_shader_parameter("power", sv)
	power = level("power")
