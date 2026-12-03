class_name Geology
extends Node3D
## O002 stage B: the geology of each site, its sampling locations and the
## survey targets used by the research assignments.
##   A 100 m    - a cold seep: bacterial mats, seep carbonate crust, a gas
##                bubble stream, barite crystals and seep clams; marked
##                sampling stakes S1-S4 within diving range
##   B 1,500 m  - a hydrothermal vent field: sulfide / barite chimneys with a
##                shimmering orifice, a barite mound with quartz crystals and a
##                cobalt-rich crust outcrop on the mound to port
##   C 6,000 m  - a weak seep near the trench edge, a crust-covered terrace
##                below the edge and a marked nodule survey plot
## Every site has two benthic monitoring stations (M1, M2) and one unmarked
## rare find for the curious. Positions are seabed x / z (metres from the rig)
## and all lie within the ROV tether's reach (and the dive range at A).
## Nothing here is simulated: the features are scenery plus lookup tables.

const SITES := {
	Scenario.SHELF: {
		"features": [
			{"id": "seep_mat", "name": "Cold seep bacterial mat", "pos": Vector2(-16.0, -20.0), "size": 3.0},
			{"id": "seep_carbonate", "name": "Seep carbonate crust", "pos": Vector2(-11.0, -24.0), "size": 2.2},
			{"id": "seep_vent", "name": "Seep gas bubble stream", "pos": Vector2(-15.2, -19.4), "size": 1.6},
		],
		"deposits": [
			{"kind": "barite", "pos": Vector2(-14.6, -21.6), "r": 1.3, "marker": "S1"},
			{"kind": "microbial_mat", "pos": Vector2(-17.6, -18.6), "r": 1.5, "marker": "S2"},
			{"kind": "carbonate", "pos": Vector2(-10.6, -23.4), "r": 1.5, "marker": "S3"},
			{"kind": "seep_clams", "pos": Vector2(-18.4, -21.8), "r": 1.3, "marker": "S4"},
			{"kind": "fossil_slab", "pos": Vector2(-25.0, -14.5), "r": 1.1, "rare": true},
		],
		"gas": [{"kind": "gas_seep", "pos": Vector2(-15.2, -19.4)}],
		"stations": [{"id": "M1", "pos": Vector2(11.0, 15.0)}, {"id": "M2", "pos": Vector2(-7.0, 24.0)}],
	},
	Scenario.DEEP: {
		"features": [
			{"id": "chimneys", "name": "Sulfide chimney cluster", "pos": Vector2(20.0, -16.0), "size": 4.0},
			{"id": "barite_mound", "name": "Barite mound", "pos": Vector2(16.5, -20.5), "size": 2.2},
			{"id": "shimmer", "name": "Shimmering vent orifice", "pos": Vector2(20.0, -16.0), "size": 1.2},
			{"id": "crust_outcrop", "name": "Cobalt-rich crust outcrop", "pos": Vector2(-27.0, -21.0), "size": 2.6},
		],
		"deposits": [
			{"kind": "sulfide", "pos": Vector2(19.0, -14.4), "r": 1.4, "marker": "V1"},
			{"kind": "sulfide", "pos": Vector2(22.6, -17.6), "r": 1.4, "marker": "V2"},
			{"kind": "quartz", "pos": Vector2(16.6, -20.2), "r": 1.4, "marker": "V3"},
			{"kind": "cobalt_crust", "pos": Vector2(-26.4, -20.0), "r": 1.6, "marker": "V4"},
			{"kind": "chimney_spire", "pos": Vector2(26.0, -11.5), "r": 1.2, "rare": true},
		],
		"gas": [{"kind": "gas_vent", "pos": Vector2(20.0, -16.0), "top": true}],
		"stations": [{"id": "M1", "pos": Vector2(12.0, -24.0)}, {"id": "M2", "pos": Vector2(-9.0, 17.0)}],
	},
	Scenario.ABYSSAL: {
		"features": [
			{"id": "trench_seep", "name": "Trench-edge seep", "pos": Vector2(30.0, 24.0), "size": 2.4},
			{"id": "terrace", "name": "Trench-edge terrace outcrop", "pos": Vector2(46.0, 8.0), "size": 3.5},
			{"id": "nodule_plot", "name": "Nodule survey plot N1", "pos": Vector2(-8.0, 18.0), "size": 2.0},
		],
		"deposits": [
			{"kind": "microbial_mat", "pos": Vector2(29.0, 25.4), "r": 1.4, "marker": "T1"},
			{"kind": "cobalt_crust", "pos": Vector2(45.0, 9.5), "r": 2.0, "marker": "T2"},
			{"kind": "nodule", "pos": Vector2(-8.0, 18.0), "r": 2.0, "marker": "N1"},
			{"kind": "shark_tooth", "pos": Vector2(-21.0, 33.0), "r": 1.0, "rare": true},
		],
		"gas": [{"kind": "gas_seep", "pos": Vector2(30.6, 23.4)}],
		"stations": [{"id": "M1", "pos": Vector2(14.0, -16.0)}, {"id": "M2", "pos": Vector2(31.0, 12.0)}],
	},
}
const CHIMNEYS := [Vector3(20.0, 3.6, -16.0), Vector3(18.4, 2.2, -14.6), Vector3(22.2, 2.6, -17.2), Vector3(21.4, 1.5, -13.8), Vector3(18.6, 1.2, -17.8)]

var scenario := Scenario.DEEP
var seabed: Seabed
var taken := {}          ## rare finds already recovered (persisted): kind -> true
var _rare_nodes := {}    ## kind -> Node3D (hidden once taken)


func build(p_scenario: int, p_seabed: Seabed) -> void:
	scenario = p_scenario
	seabed = p_seabed
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + scenario
	match scenario:
		Scenario.SHELF:
			_seep(k, rng, Vector2(-16.0, -20.0), 1.0, true)
			_carbonate(k, rng, Vector2(-11.0, -24.0))
			_clams(k, rng, Vector2(-18.4, -21.8))
			_crystals(k, rng, Vector2(-14.6, -21.6), Color(0.86, 0.84, 0.78))
			_bubbles(Vector2(-15.2, -19.4), 1.0)
		Scenario.DEEP:
			_vent_field(k, rng)
			_crystals(k, rng, Vector2(16.6, -20.2), Color(0.82, 0.82, 0.8))
			_crust(k, rng, Vector2(-27.0, -21.0), 2.6)
		Scenario.ABYSSAL:
			_seep(k, rng, Vector2(30.0, 24.0), 0.6, false)
			_bubbles(Vector2(30.6, 23.4), 0.35)
			_crust(k, rng, Vector2(46.0, 8.0), 3.2)
	for d in SITES[scenario].deposits:
		if d.has("marker"):
			_stake(k, d.pos, String(d.marker))
	for s in SITES[scenario].stations:
		_station(k, s.pos, String(s.id))
	var mi := MeshInstance3D.new()
	mi.name = "GeologyMesh"
	mi.mesh = k.build()
	mi.layers = Station.LAYER_EXT
	add_child(mi)
	_rare()


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, seabed.height(p.x, p.y), p.y)


# --- lookups ------------------------------------------------------------------

func features() -> Array:
	var out := []
	for f in SITES[scenario].features:
		var p := _ground(f.pos)
		if f.id == "shimmer":
			p.y += CHIMNEYS[0].y
		out.append({"id": f.id, "name": f.name, "pos": p + Vector3(0, 0.3, 0), "size": f.size})
	return out


static func feature_name(site: int, id: String) -> String:
	for f in SITES.get(site, {}).get("features", []):
		if f.id == id:
			return f.name
	return id


## The deposit the claw (or a diver's hand) is at, "" if none. Rare finds
## can be taken once.
func sample_at(p: Vector3) -> String:
	if p.y - seabed.height(p.x, p.z) > 1.2:
		return ""
	var best := ""
	var best_d := INF
	for d in SITES[scenario].deposits:
		var dist := Vector2(p.x, p.z).distance_to(d.pos)
		if dist < float(d.r) and dist < best_d and not taken.has(d.kind):
			best = d.kind
			best_d = dist
	return best


## A gas source within reach of the sampler nozzle, "" if none.
func gas_at(p: Vector3) -> String:
	for g in SITES[scenario].gas:
		var q := _ground(g.pos)
		if g.get("top", false):
			q.y += CHIMNEYS[0].y
		if p.distance_to(q + Vector3(0, 0.4, 0)) < 2.6:
			return g.kind
	return ""


func stations() -> Array:
	var out := []
	for s in SITES[scenario].stations:
		out.append({"id": s.id, "pos": _ground(s.pos) + Vector3(0, 0.6, 0)})
	return out


## Marked sampling locations (the stakes), for the dive briefing / schematic.
func markers() -> Array:
	var out := []
	for d in SITES[scenario].deposits:
		if d.has("marker"):
			out.append({"marker": d.marker, "kind": d.kind, "pos": _ground(d.pos)})
	return out


func take_rare(kind: String) -> void:
	taken[kind] = true
	if _rare_nodes.has(kind):
		(_rare_nodes[kind] as Node3D).visible = false


func set_taken(d: Dictionary) -> void:
	taken = d.duplicate()
	for kind in _rare_nodes:
		(_rare_nodes[kind] as Node3D).visible = not taken.has(kind)


# --- scenery -------------------------------------------------------------------

## A seep: bacterial mat patches (white with orange margins) around a vent.
func _seep(k: MeshKit, rng: RandomNumberGenerator, c: Vector2, scale: float, rich: bool) -> void:
	for i in (14 if rich else 7):
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 3.2 * scale)
		var p := c + Vector2(cos(a), sin(a)) * r
		var g := _ground(p)
		var s := rng.randf_range(0.35, 0.9) * scale
		var col := Color(0.86, 0.84, 0.76).lerp(Color(0.85, 0.5, 0.2), rng.randf() * 0.5)
		k.ellipsoid(g + Vector3(0, 0.0, 0), Vector3(s * 1.3, 0.025, s), "fabric", col, Basis(Vector3.UP, rng.randf() * TAU), 10)
		k.ellipsoid(g + Vector3(0, -0.005, 0), Vector3(s * 1.5, 0.02, s * 1.2), "fabric", Color(0.7, 0.36, 0.14), Basis(Vector3.UP, rng.randf() * TAU), 10)


func _carbonate(k: MeshKit, rng: RandomNumberGenerator, c: Vector2) -> void:
	for i in 7:
		var p := c + Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.4, 1.4))
		var g := _ground(p)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
		k.box(g + Vector3(0, 0.06, 0), Vector3(rng.randf_range(0.5, 1.2), rng.randf_range(0.1, 0.22), rng.randf_range(0.4, 0.9)), "cast", Color(0.62, 0.6, 0.53), 0.04, b)


func _clams(k: MeshKit, rng: RandomNumberGenerator, c: Vector2) -> void:
	for i in 26:
		var p := c + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		var g := _ground(p)
		k.ellipsoid(g + Vector3(0, 0.02, 0), Vector3(0.09, 0.03, 0.05), "plastic", Color(0.9, 0.88, 0.8).lerp(Color(0.55, 0.45, 0.35), rng.randf() * 0.4), Basis(Vector3.UP, rng.randf() * TAU), 8)


## Pale bladed crystals (barite / quartz) in a small cluster.
func _crystals(k: MeshKit, rng: RandomNumberGenerator, c: Vector2, col: Color) -> void:
	var g := _ground(c)
	k.ellipsoid(g + Vector3(0, 0.05, 0), Vector3(0.5, 0.18, 0.4), "cast", Color(0.5, 0.47, 0.42), Basis.IDENTITY, 10)
	for i in 14:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5).normalized()
		var base := g + Vector3(cos(a) * rng.randf_range(0.0, 0.3), 0.12, sin(a) * rng.randf_range(0.0, 0.25))
		var b := Basis.looking_at(dir, Vector3.FORWARD if absf(dir.y) < 0.99 else Vector3.RIGHT)
		k.box(base + dir * 0.09, Vector3(0.04, 0.025, rng.randf_range(0.12, 0.26)), "chrome", col, 0.004, b)


## Black ferromanganese crust over rock: dark plates with a knobbly top.
func _crust(k: MeshKit, rng: RandomNumberGenerator, c: Vector2, spread: float) -> void:
	for i in 12:
		var p := c + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread * 0.7, spread * 0.7))
		var g := _ground(p)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
		k.box(g + Vector3(0, 0.08, 0), Vector3(rng.randf_range(0.5, 1.1), rng.randf_range(0.14, 0.3), rng.randf_range(0.4, 0.8)), "cast", Color(0.08, 0.07, 0.065), 0.05, b)
		for j in 3:
			k.sphere(g + b * Vector3(rng.randf_range(-0.3, 0.3), 0.17, rng.randf_range(-0.25, 0.25)), rng.randf_range(0.04, 0.08), "cast", Color(0.1, 0.085, 0.07), 6)


## The 1,500 m vent field: knobbly sulfide / barite chimneys on a mound of
## talus, the tallest with a shimmering orifice.
func _vent_field(k: MeshKit, rng: RandomNumberGenerator) -> void:
	var talus := Color(0.32, 0.22, 0.14)
	for i in 18:
		var p := Vector2(20.0, -16.0) + Vector2(rng.randf_range(-3.5, 3.5), rng.randf_range(-3.0, 3.0))
		k.ellipsoid(_ground(p) + Vector3(0, 0.05, 0), Vector3(rng.randf_range(0.3, 0.7), rng.randf_range(0.12, 0.3), rng.randf_range(0.3, 0.6)), "cast", talus.lerp(Color(0.12, 0.1, 0.09), rng.randf()), Basis(Vector3.UP, rng.randf() * TAU), 8)
	for ch in CHIMNEYS:
		var base := _ground(Vector2(ch.x, ch.z)) - Vector3(0, 0.15, 0)
		var h: float = ch.y + 0.15
		var prof := PackedVector2Array()
		var n := int(h / 0.18) + 2
		for j in n + 1:
			var t := float(j) / n
			var r := lerpf(0.42, 0.14, t) * (h / 3.6 * 0.5 + 0.5) + sin(t * 23.0 + ch.x) * 0.035 + rng.randf_range(-0.02, 0.03)
			prof.append(Vector2(maxf(r, 0.06), t * h))
		prof.append(Vector2(0.05, h))
		var col := Color(0.24, 0.17, 0.11).lerp(Color(0.6, 0.36, 0.14), rng.randf() * 0.5)
		k.lathe(Transform3D(Basis.IDENTITY, base), prof, "cast", col, 14)
		# white barite / anhydrite flanges on the bigger spires
		if h > 2.0:
			for j in 2:
				var y := h * rng.randf_range(0.35, 0.8)
				k.ellipsoid(base + Vector3(0, y, 0), Vector3(0.38, 0.05, 0.3), "cast", Color(0.78, 0.74, 0.66), Basis(Vector3.UP, rng.randf() * TAU), 10)
	_shimmer(_ground(Vector2(CHIMNEYS[0].x, CHIMNEYS[0].z)) + Vector3(0, CHIMNEYS[0].y, 0))


## A survey stake: yellow pole, reflective tape and an orange float with the
## location's name.
func _stake(k: MeshKit, p2: Vector2, label: String) -> void:
	var g := _ground(p2 + Vector2(0.9, 0.0))
	k.cyl(g - Vector3(0, 0.1, 0), g + Vector3(0, 0.7, 0), 0.018, "paint", RigProps.YELLOW, 8)
	k.cyl(g + Vector3(0, 0.5, 0), g + Vector3(0, 0.58, 0), 0.021, "plastic", RigProps.WHITE, 8)
	k.sphere(g + Vector3(0, 0.78, 0), 0.07, "plastic", RigProps.ORANGE, 10)
	var l := Label3D.new()
	l.text = label
	l.font = RigProps.label_font()
	l.font_size = 48
	l.pixel_size = 0.004
	l.modulate = Color(1.0, 0.85, 0.3)
	l.outline_size = 8
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = g + Vector3(0, 1.0, 0)
	l.layers = Station.LAYER_EXT
	add_child(l)


## A benthic monitoring station: a yellow tripod with a logger cylinder, a
## green status lamp and its name.
func _station(k: MeshKit, p2: Vector2, label: String) -> void:
	var g := _ground(p2)
	var top := g + Vector3(0, 0.9, 0)
	for i in 3:
		var a := TAU * i / 3.0
		var foot := g + Vector3(cos(a) * 0.55, 0.0, sin(a) * 0.55)
		foot.y = seabed.height(foot.x, foot.z) - 0.04
		k.cyl(foot, top, 0.025, "paint", RigProps.YELLOW, 8)
		k.cyl(foot, foot + Vector3(0, 0.04, 0), 0.08, "paint", RigProps.DARK, 10)
	k.cyl(top + Vector3(0, -0.55, 0), top + Vector3(0, 0.15, 0), 0.075, "paint", RigProps.LIGHT_GREY, 14)
	k.cyl(top + Vector3(0, 0.15, 0), top + Vector3(0, 0.2, 0), 0.05, "metal", RigProps.STEEL, 12)
	k.indicator(top + Vector3(0.0, 0.0, 0.078), Vector3.FORWARD * -1.0, 0.012, RigProps.LED_G)
	var l := Label3D.new()
	l.text = label
	l.font = RigProps.label_font()
	l.font_size = 48
	l.pixel_size = 0.004
	l.modulate = Color(0.6, 1.0, 0.7)
	l.outline_size = 8
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = top + Vector3(0, 0.4, 0)
	l.layers = Station.LAYER_EXT
	add_child(l)


## The one unmarked rare find per site (hidden once recovered).
func _rare() -> void:
	for d in SITES[scenario].deposits:
		if not d.get("rare", false):
			continue
		var k := MeshKit.new()
		var g := _ground(d.pos)
		match String(d.kind):
			"fossil_slab":
				k.box(g + Vector3(0, 0.07, 0), Vector3(0.7, 0.12, 0.5), "cast", Color(0.7, 0.66, 0.56), 0.03, Basis(Vector3.UP, 0.6))
				for j in 6:
					k.ellipsoid(g + Vector3(-0.25 + j * 0.1, 0.14, sin(j * 2.0) * 0.12), Vector3(0.06, 0.02, 0.035), "plastic", Color(0.92, 0.9, 0.84), Basis(Vector3.UP, j), 8)
			"chimney_spire":
				var prof := PackedVector2Array([Vector2(0.16, 0.0), Vector2(0.14, 0.4), Vector2(0.1, 0.8), Vector2(0.06, 1.1), Vector2(0.02, 1.12)])
				k.lathe(Transform3D(Basis(Vector3.FORWARD, 1.45), g + Vector3(0, 0.14, 0)), prof, "cast", Color(0.45, 0.28, 0.12), 12)
			"shark_tooth":
				k.ellipsoid(g + Vector3(0, 0.05, 0), Vector3(0.12, 0.07, 0.1), "cast", Color(0.1, 0.085, 0.07), Basis.IDENTITY, 10)
				k.box(g + Vector3(0.07, 0.1, 0.0), Vector3(0.07, 0.02, 0.06), "chrome", Color(0.36, 0.33, 0.3), 0.005, Basis(Vector3.FORWARD, 0.7))
		var mi := MeshInstance3D.new()
		mi.mesh = k.build()
		mi.layers = Station.LAYER_EXT
		mi.visible = not taken.has(d.kind)
		add_child(mi)
		_rare_nodes[d.kind] = mi


## Rising gas bubbles (seeps).
func _bubbles(p2: Vector2, amount: float) -> void:
	var p := CPUParticles3D.new()
	p.name = "SeepBubbles"
	p.position = _ground(p2) + Vector3(0, 0.05, 0)
	p.amount = int(60 * amount) + 8
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.direction = Vector3.UP
	p.spread = 6.0
	p.gravity = Vector3(0, 0.25, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.9
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var s := SphereMesh.new()
	s.radius = 0.02
	s.height = 0.04
	s.radial_segments = 6
	s.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.95, 1.0, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic_specular = 1.0
	m.roughness = 0.05
	m.emission_enabled = true
	m.emission = Color(0.12, 0.16, 0.18)
	s.material = m
	p.mesh = s
	p.layers = Station.LAYER_EXT
	add_child(p)


## Warm vent water: faint pale wisps rising from the orifice.
func _shimmer(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.name = "VentShimmer"
	p.position = at
	p.amount = 40
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.6
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.8
	var q := QuadMesh.new()
	q.size = Vector2(0.4, 0.4)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.6, 0.62, 0.6, 0.07)
	q.material = m
	p.mesh = q
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.add_point(0.25, Color(1, 1, 1, 1.0))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0.0))
	p.color_ramp = grad
	p.layers = Station.LAYER_EXT
	add_child(p)
