class_name TransportVessel
extends Node3D
## O002 stage D: the supply transport, an autonomous cargo shuttle (TS-3
## "Wadatsumi") lowered from the support ship. It follows fixed paths: down
## from astern and above to module bay 4 on the starboard quarter, and away
## ahead and up when it leaves. Logistics (game time) says where along the
## path it is; this node only places and lights it. No physics.

const LENGTH := 4.2
const RADIUS := 0.55

var station: Station
var _lights: Array[SpotLight3D] = []
var _hum: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _shown := ""


## Docked position (station local): alongside the bay 4 plate, nose forward.
static func dock_local() -> Vector3:
	return Vector3(3.3, -0.45, -2.9)


func setup(p_station: Station, res: AssetResolver) -> void:
	station = p_station
	var body := Node3D.new()
	body.name = "Body"
	add_child(body)
	var k := MeshKit.new()
	# pressure-tolerant syntactic-foam hull, nose towards -Z (lathe axis Y -> -Z)
	var prof := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var y := t * LENGTH
		var r := RADIUS * sqrt(clampf(1.0 - pow((t - 0.5) * 2.0, 6.0), 0.02, 1.0))
		prof.append(Vector2(r, y))
	prof.append(Vector2(0.0, LENGTH))
	var hull := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, LENGTH * 0.5))
	k.lathe(hull, prof, "paint", RigProps.ORANGE, 24)
	k.push(hull)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, LENGTH * 0.42, 0)), PackedVector2Array([Vector2(RADIUS + 0.012, 0.0), Vector2(RADIUS + 0.012, 0.22)]), "paint", RigProps.WHITE, 24)
	k.pop()
	# cargo frame and two crates under the hull
	k.box(Vector3(0, -RADIUS - 0.05, 0), Vector3(0.9, 0.06, LENGTH * 0.7), "metal", RigProps.STEEL, 0.01)
	for z in [-0.6, 0.6]:
		k.box(Vector3(0, -RADIUS - 0.33, z), Vector3(0.7, 0.5, 0.8), "paint", RigProps.LIGHT_GREY, 0.02)
		k.box(Vector3(0.352, -RADIUS - 0.33, z), Vector3(0.004, 0.12, 0.5), "paint", RigProps.YELLOW, 0.001)
	for s in [-1.0, 1.0]:
		k.cyl(Vector3(s * 0.4, -RADIUS - 0.6, -LENGTH * 0.35), Vector3(s * 0.4, -RADIUS - 0.6, LENGTH * 0.35), 0.035, "metal", RigProps.STEEL, 8)
		# thruster shrouds aft
		k.ring(Vector3(s * 0.62, 0.0, LENGTH * 0.42), Vector3(s * 0.62, 0.0, LENGTH * 0.42 + 0.22), 0.17, 0.025, "paint", RigProps.DARK, 16)
	# docking probe: local +X faces the rig when docked (nose forward)
	k.cyl(Vector3(RADIUS - 0.05, -0.2, 0.0), Vector3(RADIUS + 0.25, -0.35, 0.0), 0.06, "metal", RigProps.STEEL, 12)
	k.cyl(Vector3(RADIUS + 0.25, -0.35, 0.0), Vector3(RADIUS + 0.3, -0.37, 0.0), 0.11, "paint", RigProps.YELLOW, 16)
	# consolidated baseline: bolted segment bands on the foam hull, handrails
	# and lifting eyes on top, an access hatch, thruster guards, protected
	# cable runs to the cargo frame, anodes and the docking-side markings
	for t in [0.24, 0.5, 0.76]:
		var zc: float = (t - 0.5) * LENGTH
		var rr: float = RADIUS * sqrt(clampf(1.0 - pow((t - 0.5) * 2.0, 6.0), 0.02, 1.0)) + 0.008
		k.ring(Vector3(0, 0, zc - 0.03), Vector3(0, 0, zc + 0.03), rr, 0.01, "paint", RigProps.DARK, 24)
		var bolts := []
		for i in 16:
			var a := i * TAU / 16.0
			bolts.append(Vector3(cos(a) * (rr + 0.004), sin(a) * (rr + 0.004), zc))
		k.screws(bolts, Vector3.BACK, 0.01, "metal", RigProps.STEEL, true)
	for s in [-1.0, 1.0]:
		k.tube(MeshKit.bend([Vector3(s * 0.22, RADIUS - 0.02, -1.0), Vector3(s * 0.22, RADIUS + 0.12, -0.95), Vector3(s * 0.22, RADIUS + 0.12, 0.95), Vector3(s * 0.22, RADIUS - 0.02, 1.0)], 0.06), 0.016, "paint", RigProps.YELLOW, 8)
	for z in [-1.3, 1.3]:
		k.torus(Vector3(0, RADIUS * 0.96 + 0.06, z), Vector3.RIGHT, 0.05, 0.014, "metal", RigProps.STEEL, 14, 6)
	k.cyl(Vector3(0, RADIUS - 0.02, 0.35), Vector3(0, RADIUS + 0.03, 0.35), 0.2, "paint", RigProps.LIGHT_GREY, 24, 0.01)
	k.torus(Vector3(0, RADIUS + 0.05, 0.35), Vector3.UP, 0.1, 0.012, "metal", RigProps.STEEL, 16, 6)
	for s in [-1.0, 1.0]:
		var tc := Vector3(s * 0.62, 0.0, LENGTH * 0.42 + 0.23)
		for i in 3:
			k.box(tc + Vector3(0, (i - 1) * 0.1, 0), Vector3(0.34, 0.01, 0.01), "metal", RigProps.STEEL, 0.0)
		k.box(tc, Vector3(0.01, 0.34, 0.01), "metal", RigProps.STEEL, 0.0)
		k.cyl(Vector3(s * RADIUS * 0.7, -RADIUS * 0.72, -1.2), Vector3(s * 0.38, -RADIUS - 0.08, -1.25), 0.025, "rubber", RigProps.BLACK, 8)
		k.box(Vector3(s * 0.3, -RADIUS - 0.09, 0.0), Vector3(0.05, 0.04, LENGTH * 0.6), "plastic", Color(0.12, 0.12, 0.12), 0.01)
		k.box(Vector3(s * 0.45, -RADIUS - 0.62, 1.2), Vector3(0.14, 0.05, 0.07), "metal", Color(0.6, 0.62, 0.64), 0.01)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.layers = Station.LAYER_EXT
	body.add_child(mi)
	var dl := Label3D.new()
	dl.text = "DOCKING PROBE  ·  BAY 4"
	dl.font = RigProps.label_font()
	dl.font_size = 48
	dl.pixel_size = 0.0025
	dl.modulate = Color(0.1, 0.1, 0.1)
	dl.position = Vector3(RADIUS + 0.025, -0.12, -0.55)
	dl.rotation.y = PI * 0.5
	dl.layers = Station.LAYER_EXT
	body.add_child(dl)
	for s in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "TS-3  WADATSUMI  わだつみ"
		l.font = RigProps.label_font()
		l.font_size = 64
		l.pixel_size = 0.0035
		l.modulate = Color(0.1, 0.1, 0.1)
		l.position = Vector3(s * (RADIUS + 0.02), 0.18, 0.0)
		l.rotation.y = s * PI * 0.5
		l.layers = Station.LAYER_EXT
		body.add_child(l)
	for x in [-0.25, 0.25]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(x, 0.1, -LENGTH * 0.5 - 0.05)
		sp.light_energy = 3.0
		sp.spot_range = 22.0
		sp.spot_angle = 28.0
		sp.light_color = Color(0.9, 0.95, 1.0)
		sp.shadow_enabled = false
		sp.light_volumetric_fog_energy = 0.6
		sp.layers = Station.LAYER_EXT
		sp.light_cull_mask = Station.LAYER_EXT
		body.add_child(sp)
		_lights.append(sp)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, RADIUS + 0.1, 0.4)
	_lamp.light_color = Color(1.0, 0.65, 0.2)
	_lamp.light_energy = 1.4
	_lamp.omni_range = 5.0
	_lamp.light_cull_mask = Station.LAYER_EXT
	body.add_child(_lamp)
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = res.get_audio("exterior/rov_loop")
	_hum.bus = "Exterior"
	_hum.pitch_scale = 0.62
	_hum.volume_db = -6.0
	_hum.unit_size = 6.0
	add_child(_hum)
	visible = false


static func _bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3


## Station-local path point: inbound u 0 -> 1 ends docked; departing u 0 -> 1
## leaves the dock.
static func path_point(departing: bool, u: float) -> Vector3:
	var d := dock_local()
	if departing:
		return _bezier(d, d + Vector3(0.6, 0.4, 5.0), d + Vector3(6.0, 8.0, 18.0), d + Vector3(14.0, 26.0, 40.0), u)
	return _bezier(d + Vector3(16.0, 24.0, -42.0), d + Vector3(8.0, 8.0, -20.0), d + Vector3(0.8, 0.8, -7.0), d, u)


## Place the shuttle for a logistics phase ("away", "inbound", "docked",
## "departing") and progress u.
func set_state(phase: String, u: float) -> void:
	var show := phase != "away"
	visible = show
	if not show:
		if _hum.playing:
			_hum.stop()
		_shown = phase
		return
	var dep := phase == "departing"
	var uu := smoothstep(0.0, 1.0, u) if phase != "docked" else 1.0
	var p := path_point(dep, uu)
	var ahead := path_point(dep, clampf(uu + 0.02, 0.0, 1.0)) - p
	if ahead.length() < 0.001:
		ahead = path_point(dep, uu) - path_point(dep, clampf(uu - 0.02, 0.0, 1.0))
	if phase == "docked" or ahead.length() < 0.001:
		ahead = Vector3(0, 0, 1)
	global_transform = station.global_transform * Transform3D(Basis.looking_at(ahead.normalized(), Vector3.UP), p)
	var moving := phase != "docked"
	if moving and not _hum.playing and _hum.stream:
		_hum.play()
	elif not moving and _hum.playing:
		_hum.stop()
	for l in _lights:
		l.light_energy = 3.0 if moving else 1.2
	_shown = phase
