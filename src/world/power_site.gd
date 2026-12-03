class_name PowerSite
extends Node3D
## Operation 001: the visible supplemental power supply at the current site.
##   shelf (100 m)   - an umbilical rising from the rig towards the floating
##                     solar platform at the surface, lost in the haze above
##   1,500 / 6,000 m - a seabed heat exchanger straddling a narrow fracture,
##                     fed to the rig by a thermal feed tether. The fracture
##                     glows faintly (unshaded strip: it lights nothing).
## A status lamp shows the supply state (green / amber / red / dark).

const EXCHANGER := {Scenario.DEEP: Vector3(-13.0, 0.0, -8.0), Scenario.ABYSSAL: Vector3(-14.0, 0.0, -5.0)}

var solar := false
var lamp_mat: StandardMaterial3D
var exchanger_pos := Vector3.ZERO


func build(scenario: int, seabed: Seabed) -> void:
	solar = scenario == Scenario.SHELF
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.emission_enabled = true
	lamp_mat.albedo_color = Color(0.05, 0.05, 0.05)
	var k := MeshKit.new()
	if solar:
		_umbilical(k)
	else:
		_exchanger(k, seabed, EXCHANGER[scenario])
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.layers = Station.LAYER_EXT
	add_child(mi)
	set_state(0)


func _umbilical(k: MeshKit) -> void:
	var top := Vector3(0.0, 3.05, -3.4)
	k.box(top + Vector3(0, -0.06, 0), Vector3(0.5, 0.14, 0.4), "paint", RigProps.YELLOW, 0.01)
	var pts := PackedVector3Array()
	for i in 40:
		var t := i / 39.0
		var y := top.y + 0.1 + t * t * 110.0 + t * 6.0
		pts.append(Vector3(sin(t * 2.2) * 2.5 + t * 9.0, y, top.z + t * 14.0 + sin(t * 3.1) * 1.5))
	k.tube(pts, 0.04, "rubber", RigProps.ORANGE, 8)
	k.sphere(pts[6] + Vector3(0, 0.05, 0), 0.22, "paint", RigProps.ORANGE, 14)
	_lamp(top + Vector3(0.2, 0.04, 0.12))


func _exchanger(k: MeshKit, seabed: Seabed, at: Vector3) -> void:
	var p := Vector3(at.x, seabed.height(at.x, at.z), at.z)
	exchanger_pos = p
	# the fracture: a jagged line through the exchanger site
	var rng := RandomNumberGenerator.new()
	rng.seed = 6000
	var dir := Vector3(0.82, 0, 0.57)
	var line: Array[Vector3] = []
	for i in 15:
		var t := (i / 14.0 - 0.5) * 9.0
		var q := p + dir * t + Vector3(-dir.z, 0, dir.x) * rng.randf_range(-0.35, 0.35)
		q.y = seabed.height(q.x, q.z) + 0.02
		line.append(q)
	_fracture(line, rng)
	# the exchanger: a squat finned housing on four legs over the crack
	var c := p + Vector3(0, 0.75, 0)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var foot := p + Vector3(s.x * 0.65, 0.0, s.y * 0.65)
		foot.y = seabed.height(foot.x, foot.z) - 0.05
		k.cyl(foot, c + Vector3(s.x * 0.4, -0.2, s.y * 0.4), 0.05, "paint", RigProps.YELLOW, 8)
		k.cyl(foot, foot + Vector3(0, 0.05, 0), 0.14, "paint", RigProps.GREY, 12)
	k.cyl(c + Vector3(0, -0.25, 0), c + Vector3(0, 0.35, 0), 0.5, "paint", Color(0.55, 0.57, 0.55), 28, 0.02)
	for i in 12:
		var a := TAU * i / 12.0
		var fin := Vector3(cos(a), 0, sin(a))
		k.box(c + fin * 0.56 + Vector3(0, 0.05, 0), Vector3(0.14, 0.5, 0.02), "metal", RigProps.STEEL, 0.003, Basis(Vector3.UP, -a))
	k.cyl(c + Vector3(0, 0.35, 0), c + Vector3(0, 0.45, 0), 0.32, "paint", RigProps.ORANGE, 24, 0.01)
	k.cyl(c + Vector3(0, -0.25, 0), p + Vector3(0, -0.3, 0), 0.12, "metal", RigProps.STEEL, 12)
	_lamp(c + Vector3(0, 0.5, 0))
	# the thermal feed tether, along the seabed to the rig's port quarter
	var start := Vector3(-1.6, -0.35, -3.2)
	var inlet := c + Vector3(0.35, 0.3, 0.0)
	var pts := PackedVector3Array([start, Vector3(-2.4, seabed.height(-2.4, -3.6) + 0.12, -3.6)])
	var a2 := Vector3(-2.4, 0, -3.6)
	for i in range(1, 13):
		var t := i / 13.0
		var q := a2.lerp(Vector3(inlet.x, 0, inlet.z), t) + Vector3(sin(t * 5.0) * 0.4, 0, cos(t * 4.0) * 0.3)
		q.y = seabed.height(q.x, q.z) + 0.1
		pts.append(q)
	pts.append(inlet + Vector3(0.4, -0.55, 0))
	pts.append(inlet)
	k.tube(MeshKit.bend(Array(pts), 0.4), 0.05, "rubber", Color(0.1, 0.1, 0.1), 8)
	k.tube(MeshKit.bend(Array(pts), 0.4).slice(0, 4), 0.056, "rubber", RigProps.ORANGE, 8)


func _fracture(line: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := line.size()
	for i in n - 1:
		var a := line[i]
		var b := line[i + 1]
		var side := (b - a).cross(Vector3.UP).normalized()
		var wa := 0.05 + 0.1 * sin(PI * i / (n - 1.0)) + rng.randf_range(0.0, 0.03)
		var wb := 0.05 + 0.1 * sin(PI * (i + 1) / (n - 1.0)) + rng.randf_range(0.0, 0.03)
		var va := [a - side * wa, a + side * wa]
		var vb := [b - side * wb, b + side * wb]
		var ua := float(i) / (n - 1)
		var ub := float(i + 1) / (n - 1)
		for tri in [[va[0], Vector2(0, ua), va[1], Vector2(1, ua), vb[1], Vector2(1, ub)], [va[0], Vector2(0, ua), vb[1], Vector2(1, ub), vb[0], Vector2(0, ub)]]:
			for j in 3:
				st.set_uv(tri[j * 2 + 1])
				st.set_normal(Vector3.UP)
				st.add_vertex(tri[j * 2])
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/fracture.gdshader")
	m.set_shader_parameter("glow", 0.75)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.layers = Station.LAYER_EXT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Fracture"
	add_child(mi)


func _lamp(at: Vector3) -> void:
	var s := SphereMesh.new()
	s.radius = 0.035
	s.height = 0.07
	s.material = lamp_mat
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.position = at
	mi.layers = Station.LAYER_EXT
	add_child(mi)


## 0 supplying, 1 warning (high wear), 2 failed, -1 disconnected (dark).
func set_state(state: int) -> void:
	var c: Color = {0: Color(0.2, 1.0, 0.35), 1: Color(1.0, 0.65, 0.1), 2: Color(1.0, 0.12, 0.05)}.get(state, Color.BLACK)
	lamp_mat.emission = c
	lamp_mat.emission_energy_multiplier = 0.0 if state < 0 else 2.5
