class_name Soundscape
extends Node
## Spatial sound for the station. Interior machinery and ventilation are
## positioned emitters that follow mains power (they spin down in a
## blackout); the ocean is heard muffled through the hull and opens up when
## the inspection camera is outside. Random hull creaks, pings and pressure
## groans come from the structure around the listener; rare distant calls
## and the movement of something large come from the dark. Topside radio
## calls play from the comms set with subtitles. Every sound resolves through
## AssetResolver (custom/audio overrides, else the packaged recordings).

signal subtitle(speaker: String, text: String, seconds: float, label: String)

const RADIO_LINES := [
	"Haldane Station, this is Meridian topside. Comms check, how do you read? Over.",
	"Haldane, Meridian. Surface conditions holding at sea state four. Next supply drop in thirty six hours. Over.",
	"Haldane, topside. We're showing a small pressure fluctuation on your number two ballast line. Have a look when you get a minute. Over.",
	"Haldane Station, Meridian. Sonar had a large return pass east of your position about ten minutes ago. Probably biologic. Just keep us posted. Over.",
	"Haldane, topside. Weather's turning up here. We may lose the relay for a few hours tonight. Sit tight. Meridian out.",
	"Haldane, Meridian. Your ROV telemetry is coming through clean. Nice work today. Over.",
	"Morning, Haldane. Daily check-in. Scrubber readings look nominal from up here. Over.",
	"Haldane Station, routine call. Dive control would like a status report at nineteen hundred. Meridian standing by.",
]

var res := AssetResolver.shared()
var director: LightingDirector
var station: Station
var outside := false        ## the listener is the exterior camera
var _machines: Array = []   ## [player, base_db]
var _ocean: AudioStreamPlayer
var _alarm: AudioStreamPlayer3D
var _radio: AudioStreamPlayer3D
var _radio_queue: Array = []
var _office: AudioStreamPlayer3D   ## Japanese office chatter under topside lines (owner-supplied recordings)
var _radio_index := 0
var _next_radio := 28.0
var _next_creak := 6.0
var _next_groan := 40.0
var _next_call := 75.0
var _rng := RandomNumberGenerator.new()
var _bus_int := -1
var _bus_ext := -1
var _listener_pos := Vector3.ZERO
var scenario := Scenario.DEEP
var _beds: Array = []          ## per-depth ambient beds
var _creak_gap := Vector2(8.0, 24.0)
var _groan_gap := Vector2(45.0, 110.0)
var _call_gap := Vector2(80.0, 170.0)
var _radio_gap := Vector2(120.0, 210.0)
var _radio_fx: AudioEffect
var _ocean_db := -4.0
var tape_on := false
var extra_alarm := false     ## Operation 001: conventional alarms (CO2, ROV, tether) independent of EMMA
var machinery_db := 0.0      ## Operation 001: silent running lowers the machinery
var _tape: AudioStreamPlayer3D


func setup(p_station: Station, p_director: LightingDirector) -> void:
	station = p_station
	director = p_director
	_rng.randomize()
	_buses()
	for s in station.sounds:
		var p := AudioStreamPlayer3D.new()
		p.stream = _loop(s.name)
		p.volume_db = s.db
		p.unit_size = s.size
		p.max_distance = s.max
		p.bus = s.bus
		p.attenuation_filter_cutoff_hz = 6000.0
		p.position = s.pos
		station.add_child(p)
		p.autoplay = true
		if p.stream:
			p.play(_rng.randf() * 4.0)
		if String(s.name).begins_with("interior/"):
			_machines.append([p, float(s.db)])
	_ocean = AudioStreamPlayer.new()
	_ocean.stream = _loop("exterior/ocean_loop")
	_ocean.bus = "Exterior"
	_ocean.volume_db = -4.0
	add_child(_ocean)
	_ocean.play()
	_alarm = AudioStreamPlayer3D.new()
	_alarm.stream = _loop("foley/alarm_loop")
	_alarm.bus = "SFX"
	_alarm.volume_db = -10.0
	_alarm.unit_size = 4.0
	station.add_child(_alarm)
	_alarm.global_position = station.radio_pos + Vector3(0, 0.5, -3.0)
	_radio = AudioStreamPlayer3D.new()
	_radio.bus = "Radio"
	_radio.unit_size = 3.5
	_radio.max_distance = 30.0
	station.add_child(_radio)
	_radio.global_position = station.radio_pos
	_radio.finished.connect(_radio_next)
	# O002: the operations office behind topside's transmissions: Japanese
	# chatter from radio/jp_office recordings (custom/audio/radio/jp_office*.
	# ogg / wav), far under the voice, randomized; silent without recordings
	_office = AudioStreamPlayer3D.new()
	_office.bus = "Radio"
	_office.unit_size = 3.5
	_office.max_distance = 30.0
	station.add_child(_office)
	_office.global_position = station.radio_pos
	# the operator's cassette deck (battery powered: it plays on in a blackout)
	_tape = AudioStreamPlayer3D.new()
	_tape.stream = _loop("interior/tape_loop")
	_tape.bus = "Interior"
	_tape.volume_db = -9.0
	_tape.unit_size = 1.6
	_tape.max_distance = 14.0
	_tape.attenuation_filter_cutoff_hz = 9000.0
	station.add_child(_tape)
	_tape.global_position = station.tape_pos
	director.cue.connect(func(sound: String, pos: Vector3) -> void: play(sound, pos, 0.0, "SFX", pos == Vector3.ZERO))


func _buses() -> void:
	for nm in ["Interior", "Exterior", "SFX", "Radio"]:
		if AudioServer.get_bus_index(nm) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nm)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	UserSettings.apply_audio()   # route into the Effects / Ambient / Voice volume buses
	_bus_int = AudioServer.get_bus_index("Interior")
	_bus_ext = AudioServer.get_bus_index("Exterior")
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.35
	rv.damping = 0.6
	rv.wet = 0.12
	rv.dry = 1.0
	AudioServer.add_bus_effect(_bus_int, rv)
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(_bus_int, lp)
	var lpe := AudioEffectLowPassFilter.new()
	lpe.cutoff_hz = 600.0
	AudioServer.add_bus_effect(_bus_ext, lpe)
	var rve := AudioEffectReverb.new()
	rve.room_size = 0.9
	rve.damping = 0.3
	rve.wet = 0.35
	rve.dry = 0.8
	AudioServer.add_bus_effect(_bus_ext, rve)
	var sfx := AudioServer.get_bus_index("SFX")
	var rs := AudioEffectReverb.new()
	rs.room_size = 0.3
	rs.wet = 0.1
	AudioServer.add_bus_effect(sfx, rs)
	var radio := AudioServer.get_bus_index("Radio")
	var rr := AudioEffectReverb.new()
	rr.room_size = 0.25
	rr.wet = 0.08
	AudioServer.add_bus_effect(radio, rr)
	# acoustic-modem degradation, enabled in the trench
	var dist := AudioEffectDistortion.new()
	dist.mode = AudioEffectDistortion.MODE_LOFI
	dist.drive = 0.35
	dist.post_gain = -4.0
	AudioServer.add_bus_effect(radio, dist)
	_radio_fx = dist


func _loop(logical: String) -> AudioStream:
	var s := res.get_audio(logical)
	if s:
		AssetResolver.set_looping(s)
	return s


## A one-shot. flat: non-positional (UI-like, e.g. the breaker heard where you are).
func play(logical: String, pos: Vector3, db: float = 0.0, bus := "SFX", flat := false, pitch := 1.0) -> void:
	var s := res.get_audio(logical)
	if s == null:
		return
	var p: Node
	if flat:
		var a := AudioStreamPlayer.new()
		a.stream = s
		a.volume_db = db - 3.0
		a.bus = bus
		a.pitch_scale = pitch
		add_child(a)
		a.play()
		a.finished.connect(a.queue_free)
		p = a
	else:
		var a3 := AudioStreamPlayer3D.new()
		a3.stream = s
		a3.volume_db = db
		a3.bus = bus
		a3.unit_size = 4.0
		a3.max_distance = 60.0
		a3.pitch_scale = pitch
		station.add_child(a3)
		a3.global_position = pos
		a3.play()
		a3.finished.connect(a3.queue_free)
		p = a3


func footstep(pos: Vector3) -> void:
	play("foley/step", pos + Vector3(0, 0.05, 0), -4.0, "SFX", false, _rng.randf_range(0.92, 1.06))


## Depth profile: ambient beds, hull sounds, distant sounds, radio link.
func set_scenario(i: int) -> void:
	scenario = i
	for b in _beds:
		b.queue_free()
	_beds.clear()
	match i:
		Scenario.SHELF:
			_bed("shallow/reef_loop", "Exterior", -8.0)
			_bed("shallow/ship_loop", "Exterior", -13.0)
			_ocean_db = -3.0
			_ocean.pitch_scale = 1.12
			_creak_gap = Vector2(30.0, 70.0)
			_groan_gap = Vector2(150.0, 300.0)
			_call_gap = Vector2(60.0, 140.0)
			_radio_gap = Vector2(80.0, 140.0)
		Scenario.DEEP:
			_ocean_db = -4.0
			_ocean.pitch_scale = 1.0
			_creak_gap = Vector2(10.0, 26.0)
			_groan_gap = Vector2(50.0, 120.0)
			_call_gap = Vector2(80.0, 170.0)
			_radio_gap = Vector2(120.0, 210.0)
		Scenario.ABYSSAL:
			_bed("hadal/resonance_loop", "Interior", -15.0)
			_ocean_db = -10.0
			_ocean.pitch_scale = 0.78
			_creak_gap = Vector2(5.0, 14.0)
			_groan_gap = Vector2(100.0, 220.0)
			_call_gap = Vector2(110.0, 240.0)
			_radio_gap = Vector2(200.0, 320.0)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Radio"), 1, i == Scenario.ABYSSAL)
	_next_creak = _rng.randf_range(_creak_gap.x, _creak_gap.y) * 0.5
	_next_groan = _rng.randf_range(_groan_gap.x, _groan_gap.y)
	_next_call = _rng.randf_range(_call_gap.x, _call_gap.y) * 0.6
	_next_radio = minf(_next_radio, _rng.randf_range(_radio_gap.x, _radio_gap.y) * 0.4)


func _bed(logical: String, bus: String, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _loop(logical)
	p.bus = bus
	p.volume_db = db
	add_child(p)
	if p.stream:
		p.play(_rng.randf() * 3.0)
	_beds.append(p)


## Play / stop the cassette (resumes where it stopped, like a tape).
func toggle_tape() -> bool:
	tape_on = not tape_on
	if _tape.stream == null:
		return tape_on
	if tape_on:
		_tape.play(_tape.get_meta("at", 0.0))
	else:
		_tape.set_meta("at", _tape.get_playback_position())
		_tape.stop()
	return tape_on


func radio_playing() -> bool:
	return _radio.playing


## Ocean events: what the water carries back.
func ocean_event(kind: String, pos: Vector3) -> void:
	match kind:
		"whale":
			play("shallow/whale", pos, -4.0, "Exterior", false, _rng.randf_range(0.95, 1.05))
		"shark":
			play("exterior/movement", pos, -8.0, "Exterior", false, _rng.randf_range(0.85, 0.95))
		"puff":
			play("shallow/fish_school" if scenario == Scenario.SHELF else "exterior/sediment", pos, -4.0, "Exterior", false, _rng.randf_range(0.8, 1.0))
		"occlude":
			if _rng.randf() < 0.6:
				play("exterior/movement", pos, -6.0, "Exterior", false, _rng.randf_range(0.9, 1.1))
		"flash":
			pass


## Next topside call now (radio console), else on its own schedule.
func radio_call() -> void:
	if _radio.playing or not _radio_queue.is_empty():
		return
	var i := _radio_index % RADIO_LINES.size()
	_radio_index += 1
	_radio_queue = [res.get_audio("radio/static"), res.get_audio_variant("radio/topside", i), res.get_audio("radio/static")]
	subtitle.emit("TOPSIDE", RADIO_LINES[i], 9.0, ("TOPSIDE  ·  acoustic link, %.0f s delay" % (RigData.depth / 1500.0 * 2.0)) if scenario != Scenario.SHELF else "TOPSIDE")
	RigData.log_line("RX " + RADIO_LINES[i].substr(0, 42) + "...")
	if scenario == Scenario.ABYSSAL:
		_radio_queue.push_front(res.get_audio("radio/static"))
	_radio_next()
	_next_radio = _rng.randf_range(_radio_gap.x, _radio_gap.y)


func _radio_next() -> void:
	if _radio_queue.is_empty():
		return
	var s: AudioStream = _radio_queue.pop_front()
	if s == null:
		_radio_next()
		return
	_radio.stream = s
	_radio.volume_db = -2.0 if _radio_queue.size() == 1 else -9.0
	_radio.play()
	if _radio_queue.size() == 1:
		_office_chatter(s.get_length() + 0.6)
	elif _radio_queue.is_empty():
		_office.stop()


## O002 D: a text-only topside message (no new voice recordings): a burst
## of static on the acoustic link, the subtitle, and the office layer under
## it for a few seconds.
func topside_message(text: String) -> void:
	subtitle.emit("TOPSIDE", text, 10.0, ("TOPSIDE  ·  acoustic link, %.0f s delay" % (RigData.depth / 1500.0 * 2.0)) if scenario != Scenario.SHELF else "TOPSIDE")
	RigData.log_line("RX " + text.substr(0, 42) + "...")
	var st := res.get_audio("radio/static")
	if st and not _radio.playing:
		_radio.stream = st
		_radio.volume_db = -9.0
		_radio.play()
	_office_chatter(7.0)
	get_tree().create_timer(7.5).timeout.connect(func() -> void:
		if not _radio.playing or _radio_queue.is_empty():
			_office.stop())


## The office layer for one transmission: a random recording from a random
## point, well below the foreground voice (no subtitles: background only).
func _office_chatter(seconds: float) -> void:
	var v := res.get_audio_variants("radio/jp_office")
	if v.is_empty():
		return
	var st: AudioStream = v[_rng.randi_range(0, v.size() - 1)]
	_office.stream = st
	_office.volume_db = GameConfig.num("audio", "office_chatter_db", -16.0)
	var room := maxf(0.0, st.get_length() - seconds)
	_office.play(_rng.randf_range(0.0, room))


## Whether the office layer is playing (verification).
func office_playing() -> bool:
	return _office.playing


func set_listener(pos: Vector3, is_outside: bool) -> void:
	_listener_pos = pos
	outside = is_outside


func _process(dt: float) -> void:
	# interior / exterior balance: hull-muffled ocean inside, open water outside
	var lpe := AudioServer.get_bus_effect(_bus_ext, 0) as AudioEffectLowPassFilter
	var lpi := AudioServer.get_bus_effect(_bus_int, 1) as AudioEffectLowPassFilter
	var target_ext := 2600.0 if outside else 520.0
	lpe.cutoff_hz = lerpf(lpe.cutoff_hz, target_ext, 1.0 - exp(-dt * 3.0))
	lpi.cutoff_hz = lerpf(lpi.cutoff_hz, 380.0 if outside else 20000.0, 1.0 - exp(-dt * 3.0))
	AudioServer.set_bus_volume_db(_bus_ext, lerpf(AudioServer.get_bus_volume_db(_bus_ext), 2.0 if outside else -7.0, 1.0 - exp(-dt * 2.0)))
	_ocean.volume_db = lerpf(_ocean.volume_db, _ocean_db, 1.0 - exp(-dt * 1.0))
	AudioServer.set_bus_volume_db(_bus_int, lerpf(AudioServer.get_bus_volume_db(_bus_int), -12.0 if outside else 0.0, 1.0 - exp(-dt * 2.0)))
	# machinery follows mains power: fans and pumps spin down / up
	var pw := director.power
	for m in _machines:
		var p: AudioStreamPlayer3D = m[0]
		p.pitch_scale = lerpf(0.55, 1.0, pw)
		p.volume_db = float(m[1]) + linear_to_db(maxf(pw, 0.001)) + machinery_db
		if pw < 0.01 and p.playing:
			p.stream_paused = true
		elif pw >= 0.01 and p.stream_paused:
			p.stream_paused = false
	var alarm_on := director.alarm or extra_alarm
	if alarm_on and not _alarm.playing:
		_alarm.play()
	elif not alarm_on and _alarm.playing:
		_alarm.stop()
	# random structure sounds around the listener (inside the hull)
	# the structure: settling ticks, occasional creaks, rare deep groans
	_next_creak -= dt
	if _next_creak <= 0.0:
		_next_creak = _rng.randf_range(_creak_gap.x, _creak_gap.y)
		var off := Vector3(_rng.randf_range(-6, 6), _rng.randf_range(1.5, 3.2), _rng.randf_range(-6, 6))
		var r := _rng.randf()
		if scenario == Scenario.ABYSSAL and r < 0.6:
			play("hadal/settle", _listener_pos + off * 0.7, -9.0, "Interior", false, _rng.randf_range(0.8, 1.15))
		elif r < 0.75:
			play("structure/ping", _listener_pos + off * 0.6, -9.0 if scenario != Scenario.SHELF else -13.0, "Interior", false, _rng.randf_range(0.85, 1.1))
		else:
			play("structure/creak", _listener_pos + off, -6.0 if scenario != Scenario.SHELF else -11.0, "Interior", false, _rng.randf_range(0.75, 1.0) * (0.85 if scenario == Scenario.ABYSSAL else 1.0))
	_next_groan -= dt
	if _next_groan <= 0.0:
		_next_groan = _rng.randf_range(_groan_gap.x, _groan_gap.y)
		play("structure/groan", _listener_pos + Vector3(_rng.randf_range(-10, 10), 0, _rng.randf_range(-10, 10)), -5.0, "Interior", false, _rng.randf_range(0.75, 0.9))
	# the outside: whale song near the surface, calls at depth, knocks in the trench
	_next_call -= dt
	if _next_call <= 0.0:
		_next_call = _rng.randf_range(_call_gap.x, _call_gap.y)
		var a := _rng.randf() * TAU
		var where := _listener_pos + Vector3(cos(a), -0.3, sin(a)) * 45.0
		match scenario:
			Scenario.SHELF: play("shallow/whale", where, -8.0, "Exterior", false, _rng.randf_range(0.9, 1.05))
			Scenario.DEEP: play("exterior/distant_call", where, -6.0, "Exterior", false, _rng.randf_range(0.75, 0.95))
			_: play("hadal/knock", where, -7.0, "Exterior", false, _rng.randf_range(0.85, 1.0))
	_next_radio -= dt
	if _next_radio <= 0.0:
		radio_call()


## Something large passed by outside: its displacement, sometimes a call.
func silhouette_passed(pos: Vector3) -> void:
	get_tree().create_timer(_rng.randf_range(4.0, 9.0)).timeout.connect(func() -> void:
		play("exterior/movement", pos, -2.0, "Exterior", false, _rng.randf_range(0.7, 0.85)))
	if _rng.randf() < 0.35:
		get_tree().create_timer(_rng.randf_range(12.0, 20.0)).timeout.connect(func() -> void:
			play("exterior/distant_call", pos + Vector3(0, -5, 20), -8.0, "Exterior", false, 0.75))
	if _rng.randf() < 0.5:
		_next_groan = minf(_next_groan, _rng.randf_range(10.0, 18.0))
