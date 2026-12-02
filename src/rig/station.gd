class_name Station
extends Node3D
## MRV-1 "Haldane": the compact mobile deep-sea research rig (VP002).
## One engineered vehicle: a central node with a forward pressure hull
## (laboratory, control room) ending in the observation dome, an aft hull
## (quarters, engineering), a starboard ROV hangar with a moon pool and a
## port diver lock; outside, a skid frame on four landing legs, syntactic
## foam buoyancy, thrusters, pan-tilt floodlights, sonar and comms, and
## standardised module bays for future replacement / upgrade modules.
## Builds geometry, collisions, lights, displays, sounds and interaction
## points; behaviour lives in LightingDirector, Soundscape and Main.
##
## Metres, X starboard, Z forward (bow), deck at y = 0.

const LAYER_EXT := 1
const LAYER_INT := 2

const HUB_R := 3.0
const TUBE_R := 2.4
const TUBE_AXIS := 1.0
const FORE_LEN := 8.4        ## lab 0..3.6, control 3.6..8.4 (opens into the dome)
const AFT_LEN := 9.2         ## quarters 0..4.3, engineering 4.3..9.2
const LAB_LEN := 3.6
const QUARTERS_LEN := 4.3
const BAY_C := Vector3(6.62, 0.0, 0.0)
const BAY_R := 3.4
const DOME_C := Vector3(0.0, 0.0, 13.3)
const DOME_R := 3.6
const SEABED_Y := -2.8
const WARM := Color(1.0, 0.76, 0.52)       ## 2700 K quarters
const NEUTRAL := Color(1.0, 0.92, 0.82)    ## 3500 K working spaces
const COOL := Color(0.92, 0.96, 1.0)       ## 5000 K lab

var interior_lights: Array[Light3D] = []
var interior_lamps: Array[GeometryInstance3D] = []   ## lamp_glow / glow instance uniforms
var emergency_lights: Array[Light3D] = []
var emergency_lamps: Array[GeometryInstance3D] = []
var flood_lights: Array[Light3D] = []
var flood_lamps: Array[GeometryInstance3D] = []
var screens: Array[GeometryInstance3D] = []       ## every display face (power follows mains)
var display_faces: Array[MeshInstance3D] = []     ## faces with a DisplayPanel mode
var feed_screens: Array[MeshInstance3D] = []
var desk_lamp: Light3D
var desk_lamp_mesh: GeometryInstance3D
var rov_lamps: Array = []
var interactables: Array[Dictionary] = []   ## {pos, radius, prompt, action}
var seats: Array[Dictionary] = []           ## {eye, yaw, prompt}
var sounds: Array[Dictionary] = []          ## {name, pos, db, size, max, bus}
var volumes: Array[Dictionary] = []         ## interior volumes {a, b, r} (cylinders)
var airlock_door: Node3D
var rov: Node3D
var tether: MeshInstance3D
var radio_pos := Vector3.ZERO

var _hull_in: ShaderMaterial
var _hull_out: ShaderMaterial
var _deck: ShaderMaterial
var _glass: ShaderMaterial
var _frame: StandardMaterial3D
var _frame_out: StandardMaterial3D
var _body: StaticBody3D
var _fore: Node3D
var _aft: Node3D


func build() -> void:
	_materials()
	_body = StaticBody3D.new()
	_body.name = "Collision"
	add_child(_body)
	_hub()
	_fore = _tube("ForeHull", Vector3(0, 0, 2.1), 0.0, FORE_LEN, TUBE_R, TUBE_AXIS)
	_aft = _tube("AftHull", Vector3(0, 0, -2.1), PI, AFT_LEN, TUBE_R, TUBE_AXIS)
	_lab()
	_control_room()
	_dome()
	_quarters()
	_engineering()
	_hangar()
	_airlock()
	_exterior()


# --- materials and helpers --------------------------------------------------------

func _shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func _materials() -> void:
	_hull_in = _shader_mat("res://src/world/shaders/hull.gdshader")
	_hull_in.set_shader_parameter("paint", Color(0.82, 0.82, 0.79))
	_hull_in.set_shader_parameter("paint_b", Color(0.78, 0.78, 0.75))
	_hull_in.set_shader_parameter("lower_paint", Color(0.44, 0.5, 0.52))
	_hull_in.set_shader_parameter("split_y", 0.9)
	_hull_in.set_shader_parameter("panel", Vector2(1.1, 1.5))
	_hull_in.set_shader_parameter("clip_r", HUB_R - 0.03)
	_hull_in.set_shader_parameter("clip_y", 2.97)
	_hull_out = _shader_mat("res://src/world/shaders/hull.gdshader")
	_hull_out.set_shader_parameter("paint", Color(0.8, 0.8, 0.78))
	_hull_out.set_shader_parameter("paint_b", Color(0.72, 0.72, 0.7))
	_hull_out.set_shader_parameter("exterior", 1.0)
	_hull_out.set_shader_parameter("panel", Vector2(1.6, 2.0))
	_hull_out.set_shader_parameter("roughness_base", 0.55)
	_deck = _shader_mat("res://src/world/shaders/deck.gdshader")
	_glass = _shader_mat("res://src/world/shaders/glass.gdshader")
	_frame = StandardMaterial3D.new()
	_frame.albedo_color = Color(0.5, 0.52, 0.51)
	_frame.roughness = 0.5
	_frame.metallic = 0.3
	_frame_out = StandardMaterial3D.new()
	_frame_out.albedo_color = Color(0.45, 0.44, 0.41)
	_frame_out.roughness = 0.7
	_frame_out.metallic = 0.4


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, layer: int, rot := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(rot, pos)
	mi.layers = layer
	parent.add_child(mi)
	return mi


func _collide_box(center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.transform = Transform3D(basis, center)
	_body.add_child(cs)


## Collision ring of boxes around a vertical module (skipping door angles).
func _wall_ring(c: Vector3, r: float, h: float, doors: Array) -> void:
	var n := 28
	for i in n:
		var a := TAU * (i + 0.5) / n
		var skip := false
		for d in doors:
			if absf(angle_difference(a, d)) < 0.62 / r + PI / n:
				skip = true
		if skip:
			continue
		var p := c + Vector3(cos(a), 0, sin(a)) * (r + 0.1)
		_collide_box(p + Vector3(0, h * 0.5, 0), Vector3(0.3, h, TAU * r / n + 0.1), Basis(Vector3.UP, -a))


## Spawn a RigProps item in `parent`'s frame; optional collision box
## (size, centred above the origin) and its screens registered.
func _prop(parent: Node3D, kind: String, pos: Vector3, yaw_deg: float = 0.0, collide := Vector3.ZERO, layer: int = LAYER_INT, pitch_deg: float = 0.0) -> Node3D:
	var n := RigProps.spawn(parent, kind, RigProps.xf(pos, yaw_deg, pitch_deg), layer)
	if collide != Vector3.ZERO:
		var g := n.global_transform
		_collide_box(g * Vector3(0, collide.y * 0.5, 0), collide, g.basis.orthonormalized())
	for s in n.get_meta("screens"):
		screens.append(s)
		display_faces.append(s)
	return n


func _light(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float, shadow := false, group := "interior") -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.3
	l.shadow_enabled = shadow
	l.shadow_bias = 0.04
	l.light_volumetric_fog_energy = 0.0
	l.light_specular = 0.7
	l.light_cull_mask = LAYER_INT
	parent.add_child(l)
	match group:
		"interior": interior_lights.append(l)
		"emergency": emergency_lights.append(l)
	return l


func _ceiling_lamp(parent: Node3D, pos: Vector3, yaw: float, color: Color, energy: float, shadow := false) -> void:
	var n := _prop(parent, "ceiling_light", pos, yaw)
	interior_lamps.append(RigProps.mesh_of(n))
	_light(parent, pos + Vector3(0, -0.3, 0), color, energy, 6.5, shadow)


func _emergency(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var n := _prop(parent, "emergency_light", pos, yaw)
	var mi := RigProps.mesh_of(n)
	mi.set_instance_shader_parameter("alarm_glow", 0.0)
	emergency_lamps.append(mi)
	var l := _light(parent, pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, -0.1, 0.25), Color(1.0, 0.12, 0.06), 0.0, 6.5, false, "emergency")
	l.visible = false


func _interact(pos: Vector3, prompt: String, action: String, radius: float = 0.35) -> void:
	interactables.append({"pos": pos, "radius": radius, "prompt": prompt, "action": action})


func _sound(name: String, pos: Vector3, db: float = 0.0, size: float = 3.0, max_d: float = 18.0, bus := "Interior") -> void:
	sounds.append({"name": name, "pos": pos, "db": db, "size": size, "max": max_d, "bus": bus})


func _sign(parent: Node3D, text: String, pos: Vector3, yaw_deg: float, px: int = 60, color := Color(0.1, 0.1, 0.1)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = RigProps.label_font()
	l.font_size = px
	l.pixel_size = 0.0006
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = deg_to_rad(yaw_deg)
	l.layers = LAYER_INT
	l.shaded = true
	l.double_sided = false
	parent.add_child(l)


## World transform helper for a node built in a parent's local frame.
func _w(parent: Node3D, p: Vector3) -> Vector3:
	return parent.transform * p


# --- hull ---------------------------------------------------------------------------------

## Horizontal pressure hull: inner and outer skins, deck, ring frames,
## overhead ventilation duct and cable tray, collisions.
func _tube(tname: String, origin: Vector3, yaw: float, length: float, r: float, axis_h: float, deck := true, fittings := true) -> Node3D:
	var n := Node3D.new()
	n.name = tname
	n.position = origin
	n.rotation.y = yaw
	add_child(n)
	var hw := sqrt(r * r - axis_h * axis_h)
	_mesh(n, Shapes.tube(r, length, true, -axis_h, _hull_in), Vector3(0, axis_h, 0), LAYER_INT)
	_mesh(n, Shapes.tube(r + 0.12, length, false, 0.0, _hull_out), Vector3(0, axis_h, 0), LAYER_EXT)
	if deck:
		var b := BoxMesh.new()
		b.size = Vector3(hw * 2.0, 0.06, length)
		b.material = _deck
		_mesh(n, b, Vector3(0, -0.03, length * 0.5), LAYER_INT)
	var k := MeshKit.new()
	var lim := asin(-axis_h / r)
	var z0 := 1.05 if absf(origin.x) < 3.0 and absf(origin.z) < 3.0 and r > 2.0 else 0.6   # tubes start inside the node wall
	var z := z0
	while z < length - 0.3:
		var arc := PackedVector3Array()
		for i in 25:
			var a := lerpf(lim, PI - lim, i / 24.0)
			arc.append(Vector3(cos(a) * (r - 0.05), axis_h + sin(a) * (r - 0.05), z))
		_mesh(n, Shapes.sweep(arc, 0.07, _frame, 4), Vector3.ZERO, LAYER_INT)
		var ring := PackedVector3Array()
		for i in 32:
			var a := TAU * i / 32.0
			ring.append(Vector3(cos(a) * (r + 0.13), axis_h + sin(a) * (r + 0.13), z))
		_mesh(n, Shapes.sweep(ring, 0.06, _frame_out, 6, true), Vector3.ZERO, LAYER_EXT)
		z += 1.5
	if fittings and r > 2.0:
		# ventilation duct (starboard side of the overhead) with ceiling diffusers
		var fz0 := z0 - 0.1
		var fl := length - 0.15 - fz0
		var fc := fz0 + fl * 0.5
		k.box(Vector3(0.95, 3.0, fc), Vector3(0.34, 0.2, fl), "paint", Color(0.8, 0.8, 0.78), 0.012)
		var dz := fz0 + 0.5
		while dz < length - 0.5:
			k.grille(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.95, 2.895, dz)), 0.26, 0.26, 6, Color(0.72, 0.72, 0.7))
			k.box(Vector3(0.95, 3.0, dz + 0.55), Vector3(0.36, 0.22, 0.03), "metal", RigProps.STEEL, 0.004)
			dz += 1.8
		# cable tray (port side) with cable bundles
		k.box(Vector3(-1.0, 2.86, fc), Vector3(0.36, 0.012, fl), "metal", RigProps.GREY, 0.002)
		for s in [-1.0, 1.0]:
			k.box(Vector3(-1.0 + s * 0.18, 2.9, fc), Vector3(0.012, 0.08, fl), "metal", RigProps.GREY, 0.002)
		var cols := [RigProps.BLACK, RigProps.BLACK, Color(0.15, 0.2, 0.35), RigProps.ORANGE, RigProps.BLACK, Color(0.6, 0.55, 0.1)]
		for i in cols.size():
			var cx := -1.13 + i * 0.05
			k.tube(PackedVector3Array([Vector3(cx, 2.88, fz0), Vector3(cx, 2.88, length - 0.15)]), 0.011 + 0.004 * (i % 2), "rubber", cols[i], 6)
		dz = fz0 + 0.3
		while dz < length:
			k.box(Vector3(-1.0, 3.1, dz), Vector3(0.03, 0.4, 0.04), "metal", RigProps.GREY, 0.004)
			dz += 1.5
		_mesh(n, k.build(), Vector3.ZERO, LAYER_INT)
	var xf := n.transform
	_collide_box(xf * Vector3(0, -0.1, length * 0.5), Vector3(hw * 2.0 + 0.4, 0.2, length), xf.basis)
	for s in [-1.0, 1.0]:
		_collide_box(xf * Vector3(s * (hw + 0.1), 1.4, length * 0.5), Vector3(0.3, 2.8, length), xf.basis)
	volumes.append({"a": xf * Vector3(0, axis_h, 0), "b": xf * Vector3(0, axis_h, length), "r": r + 0.05})
	return n


## Voxel bulkhead (sharp voxels, edge-aware bevels) across a tube at local
## z: optional door opening (with a coaming) and stiffeners.
func _bulkhead(parent: Node3D, z: float, r: float, axis_h: float, door: bool, collide := true) -> void:
	var m := VoxModel.new(Vector3(r * 2.0 + 0.1, r * 2.0 + 0.1, 0.24), 0.05)
	var cy := r + 0.05
	var fy := cy - axis_h
	m.disc_z(0.0, cy, r + 0.02, -0.06, 0.06, Color(0.8, 0.8, 0.77))
	for y in m.g.size().y:
		var py := (y + 0.5) * 0.05
		if py < fy + 0.9:
			for x in m.g.size().x:
				for zz in m.g.size().z:
					if m.g.get_m(x, y, zz) != 0:
						m.g.set_v(x, y, zz, Vox.SOLID, Color(0.44, 0.5, 0.52) if py > fy else Color(0.25, 0.26, 0.26))
	if door:
		m.carve(Vector3(-0.5, fy, -0.2), Vector3(0.5, fy + 1.95, 0.2))
	for s in [-1.0, 1.0]:
		m.box(Vector3(s * 1.1 - 0.05, fy - 1.0, 0.06), Vector3(s * 1.1 + 0.05, fy + 2.5, 0.1), Color(0.5, 0.52, 0.51))
	var mi := MeshInstance3D.new()
	mi.mesh = m.build()
	mi.position = Vector3(0, axis_h - cy, z)
	mi.layers = LAYER_INT | LAYER_EXT
	parent.add_child(mi)
	if door:
		_prop(parent, "door_frame", Vector3(0, 0, z), 0.0)
	if not collide:
		return
	var xf := parent.transform
	if door:
		for s in [-1.0, 1.0]:
			_collide_box(xf * Vector3(s * 1.4, 1.4, z), Vector3(1.8, 2.8, 0.2), xf.basis)
		_collide_box(xf * Vector3(0, 2.5, z), Vector3(1.2, 1.0, 0.2), xf.basis)
	else:
		_collide_box(xf * Vector3(0, 1.4, z), Vector3(4.6, 2.8, 0.2), xf.basis)


## Vertical module (hub, hangar): walls, deck (optional moon pool), ceiling.
func _vmodule(c: Vector3, r: float, h: float, doors: Array, deck_hole: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = c
	add_child(n)
	_mesh(n, Shapes.vwall(r, h, doors, true, _hull_in), Vector3.ZERO, LAYER_INT)
	_mesh(n, Shapes.vwall(r + 0.15, h + 0.15, doors, false, _hull_out, 96, -2.0), Vector3.ZERO, LAYER_EXT)
	_mesh(n, Shapes.disc(r, 0.0, true, _deck, deck_hole), Vector3.ZERO, LAYER_INT)
	_mesh(n, Shapes.disc(r, h, false, _hull_in), Vector3.ZERO, LAYER_INT)
	_mesh(n, Shapes.disc(r + 0.15, h + 0.15, true, _hull_out), Vector3.ZERO, LAYER_EXT)
	var ring := PackedVector3Array()
	for i in 48:
		var a := TAU * i / 48.0
		ring.append(Vector3(cos(a) * (r - 0.1), h - 0.1, sin(a) * (r - 0.1)))
	_mesh(n, Shapes.sweep(ring, 0.08, _frame, 4, true), Vector3.ZERO, LAYER_INT)
	for i in 8:
		var a := TAU * i / 8.0 + PI / 8.0
		var p := PackedVector3Array([Vector3(cos(a) * 0.5, h - 0.08, sin(a) * 0.5), Vector3(cos(a) * (r - 0.1), h - 0.08, sin(a) * (r - 0.1))])
		_mesh(n, Shapes.sweep(p, 0.06, _frame, 4), Vector3.ZERO, LAYER_INT)
	var dangles := []
	for d in doors:
		dangles.append(d[0])
	_wall_ring(c, r, 3.0, dangles)
	if deck_hole <= 0.0:
		_collide_box(c + Vector3(0, -0.1, 0), Vector3(r * 2.0, 0.2, r * 2.0))
	volumes.append({"a": c, "b": c + Vector3(0, h, 0), "r": r + 0.1})
	return n


func _door_frame_v(c: Vector3, r: float, angle: float) -> void:
	var p := c + Vector3(cos(angle), 0, sin(angle)) * (r + 0.07)
	_prop(self, "door_frame", p, rad_to_deg(PI * 0.5 - angle), Vector3.ZERO, LAYER_INT | LAYER_EXT)


# --- node ------------------------------------------------------------------------------------

func _hub() -> void:
	var doors := [[PI * 0.5, 0.5, 1.95], [PI * 1.5, 0.5, 1.95], [0.0, 0.5, 1.95], [PI, 0.5, 1.95]]
	var hub := _vmodule(Vector3.ZERO, HUB_R, 3.0, doors)
	hub.name = "Node"
	for d in doors:
		_door_frame_v(Vector3.ZERO, HUB_R, d[0])
	_ceiling_lamp(hub, Vector3(0, 2.93, 0), 0.0, NEUTRAL, 0.9, false)
	_emergency(hub, Vector3(-2.0, 2.4, 2.05), 135.0)
	# escape trunk: a ladder up to the top hatch between the bow and port doors
	_prop(hub, "ladder", Vector3(-1.95, 0, 1.95), 135.0)
	_prop(hub, "extinguisher", Vector3(2.35, 0.2, 1.55), -125.0)
	_prop(hub, "emergency_case", Vector3(2.45, 1.0, -1.45), -55.0)
	_prop(hub, "dive_suit", Vector3(-2.1, 0, -1.75), 50.0, Vector3(0.5, 1.8, 0.4))
	_prop(hub, "penetrators", Vector3(1.9, 2.25, -2.15), -40.0)
	_sign(hub, "FWD  ·  LAB  ·  CONTROL  ·  DOME", Vector3(0, 2.25, 2.88), 180.0, 52)
	_sign(hub, "AFT  ·  QUARTERS  ·  ENGINEERING", Vector3(0, 2.25, -2.88), 0.0, 52)
	_sign(hub, "STBD  ·  ROV HANGAR", Vector3(2.88, 2.25, 0), -90.0, 52)
	_sign(hub, "PORT  ·  DIVER LOCK", Vector3(-2.88, 2.25, 0), 90.0, 52)
	_sign(hub, "MRV-1 HALDANE", Vector3(2.0, 2.65, 2.1), -135.0, 70, Color(0.45, 0.12, 0.06))
	_sound("interior/vent_loop", Vector3(0, 2.8, 0), -11.0, 2.5, 14.0)


# --- forward hull: laboratory and control room ----------------------------------------------

func _lab() -> void:
	var t := _fore
	_bulkhead(t, LAB_LEN, TUBE_R, TUBE_AXIS, true)
	_prop(t, "lab_bench", Vector3(-1.75, 0, 1.85), 90.0, Vector3(2.2, 0.9, 0.75))
	_prop(t, "microscope", Vector3(-1.6, 0.855, 1.15), 95.0)
	_prop(t, "bench_instruments", Vector3(-1.62, 0.855, 2.55), 90.0)
	_prop(t, "freezer", Vector3(1.78, 0, 0.75), -90.0, Vector3(0.75, 1.9, 0.8))
	_prop(t, "specimens", Vector3(1.95, 0, 2.15), -90.0, Vector3(1.0, 1.9, 0.38))
	_prop(t, "chair", Vector3(-0.85, 0, 1.3), -70.0)
	_ceiling_lamp(t, Vector3(0, 3.33, 1.0), 90.0, COOL, 0.9, true)
	_ceiling_lamp(t, Vector3(0, 3.33, 2.7), 90.0, COOL, 0.8)
	var task := _light(t, Vector3(-1.5, 1.6, 1.8), COOL, 0.35, 2.2)
	_emergency(t, Vector3(-0.0, 3.1, 0.25), 0.0)
	_sign(t, "RESEARCH LABORATORY", Vector3(0, 2.35, LAB_LEN - 0.14), 180.0, 56)
	_sign(t, "RESEARCH LABORATORY", Vector3(0, 2.35, LAB_LEN + 0.14), 0.0, 56)
	_interact(_w(t, Vector3(-1.6, 1.25, 1.15)), "Microscope (specimen B-0417)", "microscope", 0.25)
	_interact(_w(t, Vector3(1.4, 1.5, 0.75)), "-80 °C sample freezer", "freezer", 0.35)
	_sound("lab/centrifuge_loop", _w(t, Vector3(-1.6, 1.0, 2.55)), -16.0, 1.2, 6.0)
	_sound("interior/hum_loop", _w(t, Vector3(1.6, 1.2, 0.75)), -15.0, 1.5, 7.0)
	task.name = "LabTask"


func _control_room() -> void:
	var t := _fore
	_prop(t, "console_rov", Vector3(-1.5, 0, 6.05), 90.0, Vector3(1.65, 1.2, 0.85))
	_prop(t, "chair", Vector3(-0.62, 0, 6.05), -90.0)
	_prop(t, "console_comms", Vector3(1.5, 0, 5.2), -90.0, Vector3(1.45, 1.2, 0.85))
	_prop(t, "console_nav", Vector3(1.5, 0, 7.15), -90.0, Vector3(1.25, 1.2, 0.85))
	_prop(t, "chair", Vector3(0.7, 0, 5.4), 105.0)
	_prop(t, "rack", Vector3(-1.75, 0, 4.25), 90.0, Vector3(0.6, 2.0, 0.7))
	_ceiling_lamp(t, Vector3(0, 3.33, 4.6), 90.0, NEUTRAL, 0.6, true)
	_ceiling_lamp(t, Vector3(0, 3.33, 6.9), 90.0, NEUTRAL, 0.5)
	for p in [Vector3(-1.0, 1.5, 6.05), Vector3(1.0, 1.5, 5.2), Vector3(1.0, 1.5, 7.15)]:
		var gl := _light(t, p, Color(0.6, 0.85, 1.0), 0.25, 2.2)
		gl.light_specular = 0.2
	_emergency(t, Vector3(-1.6, 2.6, 7.6), 90.0)
	_emergency(t, Vector3(1.6, 2.6, 4.2), -90.0)
	_sign(t, "CONTROL", Vector3(0, 2.35, LAB_LEN + 0.14), 0.0, 56)
	var g := t.transform
	radio_pos = g * Vector3(1.35, 1.0, 5.6)
	# console panel points (consoles face the aisle: rov faces +x, the others -x)
	_interact(g * Vector3(-1.2, 0.98, 5.55), "ROV lights and camera", "rov_lights", 0.25)
	_interact(g * Vector3(-1.05, 1.5, 6.05), "Exterior inspection camera", "camera", 0.35)
	_interact(g * Vector3(1.2, 0.98, 5.65), "Topside radio / acoustic modem", "radio", 0.3)
	_interact(g * Vector3(1.2, 0.98, 4.75), "Main breaker (blackout test)", "blackout", 0.25)
	_interact(g * Vector3(1.2, 0.98, 7.45), "Exterior floodlights", "toggle_floods", 0.25)
	_interact(g * Vector3(1.2, 0.98, 6.85), "Interior lights", "toggle_interior", 0.22)
	_interact(g * Vector3(1.12, 1.15, 7.15), "Depth scenario selector", "depth", 0.25)
	_sound("interior/instruments_loop", g * Vector3(0, 1.2, 6.0), -7.0, 2.0, 9.0)
	_sound("interior/hum_loop", g * Vector3(-1.7, 1.0, 4.25), -11.0, 1.8, 8.0)
	_sound("interior/vent_loop", g * Vector3(0.95, 2.9, 5.5), -14.0, 2.0, 10.0)


func _dome() -> void:
	var n := Node3D.new()
	n.name = "Dome"
	n.position = DOME_C
	add_child(n)
	var door := [[PI * 1.5, 1.3, 0.01]]
	_mesh(n, Shapes.vwall(DOME_R + 0.15, 0.0, door, false, _hull_out, 96, -2.0), Vector3.ZERO, LAYER_EXT)
	_mesh(n, Shapes.disc(DOME_R, 0.0, true, _deck), Vector3.ZERO, LAYER_INT)
	var glass := Shapes.dome(DOME_R, false, _glass)
	var gmat := _glass.duplicate() as ShaderMaterial
	gmat.set_shader_parameter("cut_a", Vector3(0, TUBE_AXIS, 6.0))
	gmat.set_shader_parameter("cut_b", Vector3(0, TUBE_AXIS, DOME_C.z - 2.0))
	gmat.set_shader_parameter("cut_r", TUBE_R + 0.2)
	gmat.set_shader_parameter("base_alpha", 0.045)
	gmat.set_shader_parameter("fresnel_alpha", 0.42)
	glass.surface_set_material(0, gmat)
	var gi := _mesh(n, glass, Vector3.ZERO, LAYER_INT | LAYER_EXT)
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# reinforced framing: base flange with bolt circle, box-section meridian
	# frames, a latitude ring and the crown boss (MeshKit)
	var k := MeshKit.new()
	var base := PackedVector3Array()
	for i in 96:
		var a := TAU * i / 96.0
		base.append(Vector3(cos(a) * (DOME_R + 0.08), 0.02, sin(a) * (DOME_R + 0.08)))
	k.tube(base, 0.12, "paint", Color(0.42, 0.43, 0.42), 6, true)
	var bolts := []
	for i in 72:
		var a := TAU * i / 72.0
		if absf(angle_difference(a, PI * 1.5)) < 0.75:
			continue
		bolts.append(Vector3(cos(a) * (DOME_R - 0.06), 0.11, sin(a) * (DOME_R - 0.06)))
	k.screws(bolts, Vector3.UP, 0.018, "metal", RigProps.STEEL, true)
	for i in 10:
		var a := TAU * i / 10.0 + PI / 10.0
		if absf(angle_difference(a, PI * 1.5)) < 0.55:
			continue
		var pts := PackedVector3Array()
		for j in 21:
			var e := (PI * 0.5 - 0.16) * j / 20.0
			pts.append(Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * (DOME_R + 0.04))
		k.tube(pts, 0.075, "paint", Color(0.42, 0.43, 0.42), 4)
	var lat := PackedVector3Array()
	for i in 72:
		var a := TAU * i / 72.0
		lat.append(Vector3(cos(a) * DOME_R * 0.72, DOME_R * 0.69, sin(a) * DOME_R * 0.72))
	k.tube(lat, 0.06, "paint", Color(0.42, 0.43, 0.42), 6, true)
	k.cyl(Vector3(0, DOME_R - 0.15, 0), Vector3(0, DOME_R + 0.12, 0), 0.6, "paint", Color(0.42, 0.43, 0.42), 36, 0.05)
	k.torus(Vector3(0, DOME_R - 0.15, 0), Vector3.UP, 0.6, 0.03, "rubber", RigProps.BLACK, 36, 6)
	# rubber gasket where the acrylic seats on the flange
	k.torus(Vector3(0, 0.12, 0), Vector3.UP, DOME_R, 0.02, "rubber", RigProps.BLACK, 96, 6)
	# warm LED cove around the base (lamp finish)
	var cove := PackedVector3Array()
	for i in 72:
		var a := TAU * i / 72.0
		if absf(angle_difference(a, PI * 1.5)) < 0.8:
			continue
		cove.append(Vector3(cos(a) * (DOME_R - 0.25), 0.05, sin(a) * (DOME_R - 0.25)))
	k.tube(cove, 0.01, "lamp", Color(0.45, 0.3, 0.18), 6)
	var dk := _mesh(n, k.build(), Vector3.ZERO, LAYER_INT | LAYER_EXT)
	interior_lamps.append(dk)
	# a soft rug, two lounge chairs and a side table, facing forward
	var rk := MeshKit.new()
	rk.cyl(Vector3(0, 0, 1.0), Vector3(0, 0.012, 1.0), 1.6, "fabric", Color(0.3, 0.27, 0.25), 48, 0.006)
	_mesh(n, rk.build(), Vector3.ZERO, LAYER_INT)
	_prop(n, "lounge", Vector3(-0.85, 0.012, 1.15), 8.0)
	_prop(n, "lounge", Vector3(0.85, 0.012, 1.15), -8.0)
	var tbl := _prop(n, "dome_table", Vector3(0.0, 0.012, 0.8), 0.0)
	desk_lamp_mesh = RigProps.mesh_of(tbl)
	desk_lamp = _light(n, Vector3(0.1, 0.95, 0.68), WARM, 0.45, 3.2, true)
	seats.append({"eye": n.transform * Vector3(-0.85, 1.12, 0.98), "yaw": deg_to_rad(8.0), "prompt": "Sit"})
	seats.append({"eye": n.transform * Vector3(0.85, 1.12, 0.98), "yaw": deg_to_rad(-8.0), "prompt": "Sit"})
	_interact(n.transform * Vector3(-0.85, 0.75, 1.2), "Sit and watch the ocean", "sit:0", 0.5)
	_interact(n.transform * Vector3(0.85, 0.75, 1.2), "Sit and watch the ocean", "sit:1", 0.5)
	_interact(n.transform * Vector3(0.1, 0.9, 0.68), "Reading lamp", "desk_lamp", 0.2)
	for a in [0.6, 2.55]:
		_light(n, Vector3(cos(a) * (DOME_R - 0.4), 0.25, sin(a) * (DOME_R - 0.4)), WARM, 0.35, 3.0)
	var halo := _light(n, Vector3(0, 2.5, 0), WARM, 0.25, 7.0)
	halo.light_cull_mask = LAYER_EXT
	halo.light_volumetric_fog_energy = 0.4
	_emergency(n, Vector3(-1.2, 0.25, -2.6), 160.0)
	_wall_ring(DOME_C, DOME_R - 0.12, 3.0, [PI * 1.5])
	_collide_box(DOME_C + Vector3(0, -0.1, 0), Vector3(DOME_R * 2.0, 0.2, DOME_R * 2.0))
	volumes.append({"a": DOME_C, "b": DOME_C + Vector3(0, DOME_R, 0), "r": DOME_R + 0.1})
	_sound("exterior/dome_loop", DOME_C + Vector3(0, 1.8, 1.5), -7.0, 3.0, 12.0, "Interior")


# --- aft hull: quarters and engineering ------------------------------------------------------

func _quarters() -> void:
	var t := _aft   # local +x = world port (west), +z = world aft
	_prop(t, "bunk", Vector3(-1.72, 0, 1.75), 90.0, Vector3(2.0, 0.75, 0.85))
	_prop(t, "personal", Vector3(-2.05, 0.0, 2.2), 90.0)
	_prop(t, "galley", Vector3(1.78, 0, 1.25), -90.0, Vector3(1.8, 0.9, 0.62))
	_prop(t, "dinette", Vector3(1.5, 0, 3.25), -90.0, Vector3(0.62, 0.75, 1.9))
	_prop(t, "locker", Vector3(-1.85, 0, 3.6), 90.0, Vector3(0.5, 1.9, 0.5))
	_ceiling_lamp(t, Vector3(0, 3.33, 2.1), 90.0, WARM, 0.75, true)
	var wl := _prop(t, "bulkhead_light", Vector3(2.1, 1.7, 3.25), -90.0)
	interior_lamps.append(RigProps.mesh_of(wl))
	_light(t, Vector3(1.7, 1.7, 3.25), WARM, 0.6, 3.5)
	_light(t, Vector3(1.55, 1.2, 1.25), WARM, 0.3, 2.0)        # under-cabinet glow
	_light(t, Vector3(-1.4, 1.1, 1.0), WARM, 0.35, 2.4, true)  # bunk reading lamp
	_emergency(t, Vector3(0, 3.1, 0.3), 0.0)
	_sign(t, "QUARTERS", Vector3(0, 2.35, QUARTERS_LEN - 0.14), 180.0, 56)
	_sign(t, "ENGINEERING", Vector3(0, 2.35, QUARTERS_LEN + 0.14), 0.0, 56)
	_bulkhead(t, QUARTERS_LEN, TUBE_R, TUBE_AXIS, true)
	var g := t.transform
	_interact(g * Vector3(1.6, 1.15, 1.45), "Espresso machine", "coffee", 0.25)
	_interact(g * Vector3(-1.3, 1.25, 1.05), "Bunk reading lamp", "work_lamp_bunk", 0.2)
	_sound("interior/vent_loop", g * Vector3(0.95, 2.9, 2.0), -17.0, 2.0, 9.0)
	_sound("interior/hum_loop", g * Vector3(1.7, 0.6, 0.6), -21.0, 1.0, 4.0)


func _engineering() -> void:
	var t := _aft
	var z0 := QUARTERS_LEN
	_prop(t, "switchboard", Vector3(1.85, 0, z0 + 1.2), -90.0, Vector3(1.8, 2.0, 0.55))
	_prop(t, "workbench", Vector3(-1.72, 0, z0 + 1.2), 90.0, Vector3(2.0, 0.95, 0.78))
	_prop(t, "toolwall", Vector3(-2.12, 0.0, z0 + 1.25), 90.0)
	_prop(t, "chair", Vector3(-0.95, 0, z0 + 1.6), -80.0)
	_prop(t, "pump_skid", Vector3(-1.55, 0, z0 + 3.4), 90.0, Vector3(1.3, 1.0, 0.65))
	_prop(t, "scrubber", Vector3(1.75, 0, z0 + 2.9), -90.0, Vector3(0.9, 1.5, 0.55))
	_prop(t, "battery_rack", Vector3(1.8, 0, z0 + 4.15), -90.0, Vector3(1.2, 1.9, 0.5))
	_bulkhead(t, AFT_LEN, TUBE_R, TUBE_AXIS, false)
	_prop(t, "penetrators", Vector3(0.0, 2.1, AFT_LEN - 0.12), 180.0)
	# pipe runs along the port wall
	var k := MeshKit.new()
	for i in 3:
		var y := 2.25 + i * 0.13
		var c: Color = [RigProps.GREEN, Color(0.25, 0.4, 0.6), RigProps.RED][i]
		k.tube(PackedVector3Array([Vector3(-1.9 + i * 0.05, y, z0 + 0.2), Vector3(-1.9 + i * 0.05, y, AFT_LEN - 0.2)]), 0.035, "paint", c, 12)
		var pz := z0 + 0.6
		while pz < AFT_LEN - 0.3:
			k.ring(Vector3(-1.9 + i * 0.05, y, pz - 0.02), Vector3(-1.9 + i * 0.05, y, pz + 0.02), 0.05, 0.015, "metal", RigProps.STEEL, 14)
			pz += 1.4
	_mesh(t, k.build(), Vector3.ZERO, LAYER_INT)
	_ceiling_lamp(t, Vector3(0, 3.33, z0 + 1.3), 90.0, NEUTRAL, 1.0, true)
	_ceiling_lamp(t, Vector3(0, 3.33, z0 + 3.6), 90.0, NEUTRAL, 0.9)
	var spot := SpotLight3D.new()
	spot.position = Vector3(-1.45, 2.05, z0 + 1.3)
	spot.rotation = Vector3(-PI * 0.5 + 0.25, 0, 0)
	spot.light_color = Color(1.0, 0.95, 0.88)
	spot.light_energy = 1.6
	spot.spot_range = 3.0
	spot.spot_angle = 45.0
	spot.shadow_enabled = true
	spot.light_cull_mask = LAYER_INT
	spot.light_volumetric_fog_energy = 0.0
	spot.name = "WorkLamp"
	t.add_child(spot)
	interior_lights.append(spot)
	_emergency(t, Vector3(0, 3.1, z0 + 0.3), 180.0)
	_emergency(t, Vector3(0, 3.1, AFT_LEN - 0.3), 0.0)
	var g := t.transform
	_interact(g * Vector3(1.55, 1.1, z0 + 1.2), "Inspect switchboard DB-1..3", "inspect_switchboard", 0.45)
	_interact(g * Vector3(-1.4, 1.05, z0 + 1.2), "Work lamp", "work_lamp", 0.3)
	_interact(g * Vector3(-1.35, 0.7, z0 + 3.4), "Inspect SW cooling pump P-2", "inspect_pump", 0.4)
	_interact(g * Vector3(1.5, 0.8, z0 + 2.9), "Inspect CO2 scrubber", "inspect_scrubber", 0.4)
	_sound("interior/machinery_loop", g * Vector3(-1.5, 0.6, z0 + 3.4), -3.0, 3.0, 14.0)
	_sound("interior/pump_loop", g * Vector3(1.6, 0.8, z0 + 2.9), -8.0, 2.5, 10.0)
	_sound("interior/vent_loop", g * Vector3(0.95, 2.9, z0 + 2.5), -13.0, 2.0, 10.0)


# --- starboard: ROV hangar -----------------------------------------------------------------

func _hangar() -> void:
	var link := _tube("HangarLink", Vector3(2.1, 0, 0), PI * 0.5, BAY_C.x - 2.62 - 2.1, TUBE_R, TUBE_AXIS, true, false)
	link.name = "HangarLink"
	var doors := [[PI, 0.5, 1.95]]
	var bay := _vmodule(BAY_C, BAY_R, 4.2, doors, 1.35)
	bay.name = "Hangar"
	_door_frame_v(BAY_C, BAY_R, PI)
	for s in [-1.0, 1.0]:
		_collide_box(BAY_C + Vector3(s * 2.4, -0.1, 0), Vector3(2.2, 0.2, 7.0))
		_collide_box(BAY_C + Vector3(0, -0.1, s * 2.4), Vector3(7.0, 0.2, 2.2))
	var k := MeshKit.new()
	# moon pool: coaming, hazard edge, railings with a gate gap
	k.ring(Vector3(0, -1.6, 0), Vector3(0, 0.05, 0), 1.42, 0.07, "paint", Color(0.5, 0.52, 0.51), 48)
	k.torus(Vector3(0, 0.06, 0), Vector3.UP, 1.42, 0.06, "paint", RigProps.YELLOW, 48, 8)
	for h in [0.55, 1.05]:
		var rail := PackedVector3Array()
		for i in 41:
			var a := lerpf(0.35, TAU - 0.35, i / 40.0)
			rail.append(Vector3(cos(a), 0, sin(a)) * 1.75 + Vector3(0, h, 0))
		k.tube(rail, 0.025, "paint", RigProps.YELLOW, 8)
	for i in 10:
		var a := lerpf(0.35, TAU - 0.35, i / 9.0)
		k.cyl(Vector3(cos(a) * 1.75, 0.0, sin(a) * 1.75), Vector3(cos(a) * 1.75, 1.08, sin(a) * 1.75), 0.025, "paint", RigProps.YELLOW, 8)
	# chain across the gate
	k.cable(Vector3(cos(0.35) * 1.75, 0.95, sin(0.35) * 1.75), Vector3(cos(-0.35) * 1.75, 0.95, sin(-0.35) * 1.75), 0.15, 0.008, "metal", RigProps.STEEL)
	# overhead LARS gantry beams
	for s in [-1.0, 1.0]:
		k.box(Vector3(0, 3.95, s * 0.55), Vector3(6.6, 0.22, 0.14), "paint", RigProps.YELLOW, 0.012)
	k.box(Vector3(0, 3.75, 0), Vector3(1.4, 0.06, 1.25), "paint", RigProps.YELLOW, 0.01)
	_mesh(bay, k.build(), Vector3.ZERO, LAYER_INT)
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		if absf(angle_difference(a, 0.0)) < 0.4:
			continue
		_collide_box(BAY_C + Vector3(cos(a), 0, sin(a)) * 1.8 + Vector3(0, 0.6, 0), Vector3(0.2, 1.2, 0.75), Basis(Vector3.UP, -a))
	_collide_box(BAY_C + Vector3(1.8, 0.6, 0), Vector3(0.2, 1.2, 1.3))
	var water := Shapes.disc(1.35, -0.55, true, _shader_mat("res://src/world/shaders/water.gdshader"), 0.0, 48)
	_mesh(bay, water, Vector3.ZERO, LAYER_INT | LAYER_EXT)
	var under := _light(bay, Vector3(0, -1.1, 0), Color(0.3, 0.8, 0.9), 0.6, 3.0)
	under.name = "PoolGlow"
	_prop(bay, "winch", Vector3(0, 2.92, 0), 0.0)
	rov = Node3D.new()
	rov.name = "ROV"
	rov.position = Vector3(0, 0.12, 0)
	bay.add_child(rov)
	var rn := RigProps.spawn(rov, "rov", RigProps.xf(Vector3.ZERO, 0.0), LAYER_INT)
	rov_lamps.append(RigProps.mesh_of(rn))
	for z in [-0.42, 0.42]:
		var rl := SpotLight3D.new()
		rl.position = Vector3(0.95, 0.52, z)
		rl.rotation = Vector3(0, -PI * 0.5, 0)
		rl.light_color = Color(0.9, 0.95, 1.0)
		rl.light_energy = 1.4
		rl.spot_range = 5.0
		rl.spot_angle = 32.0
		rl.light_cull_mask = LAYER_INT
		rl.light_volumetric_fog_energy = 0.0
		rl.visible = false
		rov.add_child(rl)
		rov_lamps.append(rl)
	tether = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.022
	cm.bottom_radius = 0.022
	cm.height = 1.0
	cm.radial_segments = 8
	cm.material = Mats.get_mat("rubber")
	tether.mesh = cm
	tether.layers = LAYER_INT
	tether.set_instance_shader_parameter("tint", RigProps.ORANGE)
	bay.add_child(tether)
	# maintenance side: HPU, spare thruster on a stand, tool wall, crates
	_prop(bay, "hpu", Vector3(cos(0.9) * 2.6, 0, sin(0.9) * 2.6), rad_to_deg(-0.9 - PI * 0.5), Vector3(1.0, 1.0, 0.6))
	_prop(bay, "thruster", Vector3(cos(-0.9) * 2.5, 0.55, sin(-0.9) * 2.5), rad_to_deg(0.9), Vector3(0.85, 0.9, 0.7))
	var stand := MeshKit.new()
	stand.box(Vector3(cos(-0.9) * 2.5, 0.06, sin(-0.9) * 2.5), Vector3(0.8, 0.12, 0.8), "paint", RigProps.YELLOW, 0.01)
	for s in [-1.0, 1.0]:
		stand.box(Vector3(cos(-0.9) * 2.5, 0.12, sin(-0.9) * 2.5) + Vector3(s * 0.3, 0.12, 0), Vector3(0.06, 0.24, 0.5), "paint", RigProps.YELLOW, 0.008)
	_mesh(bay, stand.build(), Vector3.ZERO, LAYER_INT)
	_prop(bay, "toolwall", Vector3(cos(2.2) * 3.32, 0.0, sin(2.2) * 3.32), rad_to_deg(-2.2 - PI * 0.5))
	_prop(bay, "extinguisher", Vector3(cos(-2.3) * 3.3, 0.2, sin(-2.3) * 3.3), rad_to_deg(2.3 - PI * 0.5))
	for a in [0.4, 1.9, 3.6, 5.2]:
		var p := Vector3(cos(a), 0, sin(a)) * (BAY_R - 0.06) + Vector3(0, 2.7, 0)
		var lm := _prop(bay, "bulkhead_light", p, rad_to_deg(-a - PI * 0.5))
		interior_lamps.append(RigProps.mesh_of(lm))
		_light(bay, p * 0.88 + Vector3(0, -0.15, 0), NEUTRAL, 0.75, 5.0, a == 1.9)
	var top := SpotLight3D.new()
	bay.add_child(top)
	top.look_at_from_position(Vector3(1.4, 3.7, 1.2), Vector3(0, 0.6, 0))
	top.light_color = Color(1.0, 0.96, 0.9)
	top.light_energy = 2.2
	top.spot_range = 6.0
	top.spot_angle = 28.0
	top.shadow_enabled = true
	top.light_cull_mask = LAYER_INT
	top.light_volumetric_fog_energy = 0.0
	interior_lights.append(top)
	_emergency(bay, Vector3(cos(2.9) * 3.3, 3.2, sin(2.9) * 3.3), rad_to_deg(-2.9 - PI * 0.5))
	_sign(bay, "ROV HANGAR  ·  MOON POOL", Vector3(-3.32, 2.35, 0.95), 90.0, 56)
	_interact(BAY_C + Vector3(cos(0.9) * 2.3, 1.0, sin(0.9) * 2.3), "ROV winch: launch / recover", "winch", 0.45)
	_interact(BAY_C + Vector3(0.9, 0.9, 0.0), "Inspect ROV TETHYS", "inspect_rov", 0.6)
	_interact(BAY_C + Vector3(cos(-0.9) * 2.3, 0.9, sin(-0.9) * 2.3), "Inspect spare thruster", "inspect_thruster", 0.4)
	_sound("interior/pump_loop", BAY_C + Vector3(cos(0.9) * 2.6, 0.7, sin(0.9) * 2.6), -12.0, 2.0, 9.0)
	_sound("exterior/rov_loop", BAY_C + Vector3(0, 0.6, 0), -18.0, 1.5, 7.0)
	_sound("interior/vent_loop", BAY_C + Vector3(0, 3.6, 0), -15.0, 2.5, 11.0)


# --- port: diver lock ----------------------------------------------------------------------

func _airlock() -> void:
	var r := 1.45
	var ah := 1.1
	var len := 2.9
	var t := _tube("DiverLock", Vector3(-2.87, 0, 0), -PI * 0.5, len, r, ah, true, false)
	_bulkhead(t, len, r, ah, false)
	airlock_door = Node3D.new()
	airlock_door.name = "LockInnerDoor"
	airlock_door.position = Vector3(-0.55, 1.0, 0.15)
	t.add_child(airlock_door)
	RigProps.spawn(airlock_door, "pressure_hatch", RigProps.xf(Vector3(0.55, 0.0, 0.0), 0.0), LAYER_INT)
	airlock_door.rotation.y = deg_to_rad(-100.0)
	var db := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.1, 1.9, 0.12)
	dcs.shape = dbox
	dcs.position = Vector3(0.55, -0.05, 0.0)
	db.add_child(dcs)
	airlock_door.add_child(db)
	_prop(t, "pressure_hatch", Vector3(0, 1.0, len - 0.16), 180.0)
	_prop(t, "helmet", Vector3(0.75, 1.3, 1.2), -90.0)
	var shelf := MeshKit.new()
	shelf.box(Vector3(0.82, 1.27, 1.2), Vector3(0.22, 0.03, 0.5), "metal", RigProps.STEEL, 0.004)
	shelf.box(Vector3(-0.9, 1.0, 2.2), Vector3(0.04, 0.5, 0.24), "paint", RigProps.DARK, 0.006)
	for i in 3:
		shelf.gauge(Vector3(-0.875, 1.1 - i * 0.15, 2.2), Vector3.RIGHT, 0.04, 0.2 + i * 0.25)
	shelf.indicator(Vector3(-0.875, 1.25, 2.12), Vector3.RIGHT, 0.008, RigProps.LED_G)
	shelf.indicator(Vector3(-0.875, 1.25, 2.28), Vector3.RIGHT, 0.008, RigProps.LED_R, "plastic")
	shelf.box(Vector3(0, 2.38, 1.5), Vector3(0.04, 0.04, 2.4), "metal", RigProps.STEEL, 0.008)
	_mesh(t, shelf.build(), Vector3.ZERO, LAYER_INT)
	var lm := _prop(t, "bulkhead_light", Vector3(0, 2.42, 1.5), 0.0, Vector3.ZERO, LAYER_INT, -90.0)
	interior_lamps.append(RigProps.mesh_of(lm))
	_light(t, Vector3(0, 2.1, 1.5), NEUTRAL, 0.6, 4.0, true)
	_emergency(t, Vector3(0.75, 2.1, 2.5), -90.0)
	_sign(t, "DIVER LOCK 1  ·  OUTER HATCH SEALED AT DEPTH", Vector3(0, 2.0, len - 0.24), 180.0, 40, Color(0.55, 0.1, 0.05))
	var g := t.transform
	_interact(g * Vector3(0.0, 1.2, 0.15), "Diver lock inner hatch", "airlock_door", 0.55)
	_interact(g * Vector3(-0.85, 1.1, 2.2), "Pressure test cycle", "airlock_cycle", 0.3)


# --- exterior: the vehicle -------------------------------------------------------------------

func _exterior() -> void:
	var ext := Node3D.new()
	ext.name = "Exterior"
	add_child(ext)
	var k := MeshKit.new()
	var foam := Color(0.93, 0.5, 0.12)
	# syntactic foam buoyancy over both hulls, with padeyes
	for seg in [[2.4, 10.1], [-10.9, -2.4]]:
		var zc: float = (seg[0] + seg[1]) * 0.5
		var L: float = seg[1] - seg[0]
		k.box(Vector3(0, 3.98, zc), Vector3(3.3, 0.95, L), "paint", foam, 0.2)
		k.box(Vector3(0, 3.52, zc), Vector3(3.0, 0.08, L - 0.2), "metal", Color(0.35, 0.35, 0.36), 0.01)
		for z in [seg[0] + 0.8, seg[1] - 0.8]:
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 1.2, 4.5, z), Vector3(0.06, 0.12, 0.2), "metal", RigProps.STEEL, 0.01)
				k.torus(Vector3(s * 1.2, 4.6, z), Vector3.RIGHT, 0.06, 0.018, "metal", RigProps.STEEL, 14, 6)
		var bz: float = seg[0] + 0.6
		while bz < seg[1] - 0.4:
			k.box(Vector3(0, 3.98, bz), Vector3(3.32, 0.97, 0.04), "metal", Color(0.3, 0.3, 0.31), 0.01)
			bz += 1.9
	# skid frame: longitudinals, cross members, saddles
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 2.3, -1.62, 0.0), Vector3(0.22, 0.26, 23.0), "paint", Color(0.3, 0.31, 0.32), 0.02)
	var cz := -11.0
	while cz <= 11.2:
		k.box(Vector3(0, -1.62, cz), Vector3(4.6, 0.2, 0.18), "paint", Color(0.3, 0.31, 0.32), 0.02)
		if absf(cz) > 2.5:
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 1.2, -1.45, cz), Vector3(0.16, 0.25, 0.16), "paint", Color(0.3, 0.31, 0.32), 0.02, Basis(Vector3.BACK, s * 0.5))
		cz += 2.2
	# outriggers to the legs and thruster pods
	for z in [-8.6, 8.6]:
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 3.0, -1.35, z), Vector3(1.6, 0.22, 0.24), "paint", Color(0.3, 0.31, 0.32), 0.02)
			k.box(Vector3(s * 3.6, -0.5, z), Vector3(0.2, 1.5, 0.2), "paint", Color(0.3, 0.31, 0.32), 0.02)
	_mesh(ext, k.build(), Vector3.ZERO, LAYER_EXT)
	var name_l := Label3D.new()
	for s in [-1.0, 1.0]:
		var nl := Label3D.new()
		nl.text = "MRV-1  HALDANE"
		nl.font = RigProps.label_font()
		nl.font_size = 220
		nl.pixel_size = 0.0022
		nl.modulate = Color(0.08, 0.08, 0.08)
		nl.outline_size = 0
		nl.shaded = true
		nl.double_sided = false
		nl.position = Vector3(s * 1.66, 4.0, 6.2)
		nl.rotation.y = s * PI * 0.5
		nl.layers = LAYER_EXT
		ext.add_child(nl)
	name_l.queue_free()
	# landing legs (hip at y -1.25, pads on the sea floor)
	for z in [-8.6, 8.6]:
		for s in [-1.0, 1.0]:
			_prop(ext, "landing_leg", Vector3(s * 3.6, -1.25, z), 0.0 if s > 0 else 180.0, Vector3.ZERO, LAYER_EXT)
	# vertical thrusters on the outriggers, two aft propulsion thrusters
	for z in [-8.6, 8.6]:
		for s in [-1.0, 1.0]:
			_prop(ext, "thruster", Vector3(s * 3.95, 0.55, z + (0.9 if z > 0 else -0.9)), 0.0, Vector3.ZERO, LAYER_EXT, -90.0)
	for s in [-1.0, 1.0]:
		_prop(ext, "thruster", Vector3(s * 1.5, 0.6, -11.9), 180.0, Vector3.ZERO, LAYER_EXT)
	# sonar under the bow, comms mast on the aft buoyancy
	_prop(ext, "sonar_head", Vector3(0, -1.45, 11.2), 0.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "comms_mast", Vector3(0.9, 4.45, -8.6), 0.0, Vector3.ZERO, LAYER_EXT)
	# module bays: two fitted, two free
	_prop(ext, "bay_plate", Vector3(-3.35, -1.62, 4.6), 90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "module_sampler", Vector3(-3.35, -1.57, 4.6), 90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "bay_plate", Vector3(3.35, -1.62, 6.0), -90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "bay_plate", Vector3(-3.35, -1.62, -5.2), 90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "module_battery", Vector3(-3.35, -1.57, -5.2), 90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "bay_plate", Vector3(3.35, -1.62, -6.0), -90.0, Vector3.ZERO, LAYER_EXT)
	for p in [Vector3(3.36, -1.25, 6.0), Vector3(3.36, -1.25, -6.0)]:
		_sign(ext, "MODULE BAY %d  ·  FREE" % (2 if p.z > 0 else 4), p + Vector3(0.02, 0.5, 0), 90.0, 90, Color(0.9, 0.9, 0.85))
	for l in ext.get_children():
		if l is Label3D:
			l.layers = LAYER_EXT
	_prop(ext, "dock_frame", BAY_C + Vector3(0, -2.05, 0), 0.0, Vector3.ZERO, LAYER_EXT)
	# escape trunk on the node roof
	var tk := MeshKit.new()
	tk.cyl(Vector3(0, 3.1, 0), Vector3(0, 3.75, 0), 0.62, "paint", Color(0.78, 0.78, 0.75), 32, 0.04)
	tk.cyl(Vector3(0, 3.75, 0), Vector3(0, 3.92, 0), 0.75, "paint", foam, 32, 0.05)
	tk.torus(Vector3(0, 3.98, 0), Vector3(1, 0, 0), 0.22, 0.03, "paint", RigProps.RED, 20, 8)
	tk.screws(RigProps._circle(Vector3.ZERO, 0.68, 16).map(func(p): return Vector3(p.x, 3.92, p.y)), Vector3.UP, 0.02, "metal", RigProps.STEEL, true)
	# external cable harnesses: hull penetrators to bays, lights and thrusters
	for p in [[Vector3(-1.7, -0.9, 4.0), Vector3(-3.3, -1.45, 4.8)], [Vector3(-1.7, -0.9, -4.5), Vector3(-3.3, -1.45, -5.0)], [Vector3(1.8, -0.8, 8.4), Vector3(3.8, 0.3, 9.4)], [Vector3(-1.8, -0.8, 8.4), Vector3(-3.8, 0.3, 9.4)], [Vector3(1.0, 3.0, -11.55), Vector3(1.5, 1.0, -11.9)], [Vector3(-1.0, 3.0, -11.55), Vector3(-1.5, 1.0, -11.9)]]:
		tk.cable(p[0], p[1], 0.5, 0.035, "rubber", RigProps.BLACK)
		tk.cable(p[0] + Vector3(0, 0.08, 0.05), p[1] + Vector3(0, 0.08, 0.05), 0.45, 0.025, "rubber", RigProps.ORANGE)
	# diver lock exterior: handrails, a grating step and a lamp
	tk.tube(MeshKit.bend([Vector3(-5.9, -0.3, -1.0), Vector3(-6.05, -0.3, -1.0), Vector3(-6.05, 2.0, -1.0), Vector3(-5.9, 2.0, -1.0)], 0.1), 0.025, "paint", RigProps.YELLOW, 8)
	tk.tube(MeshKit.bend([Vector3(-5.9, -0.3, 1.0), Vector3(-6.05, -0.3, 1.0), Vector3(-6.05, 2.0, 1.0), Vector3(-5.9, 2.0, 1.0)], 0.1), 0.025, "paint", RigProps.YELLOW, 8)
	tk.box(Vector3(-6.4, -0.55, 0), Vector3(1.0, 0.05, 1.6), "metal", RigProps.GREY, 0.01)
	_mesh(ext, tk.build(), Vector3.ZERO, LAYER_EXT)
	# pan-tilt floodlight assemblies: [position, aim, shadow, range]
	var floods := [
		[Vector3(-2.3, -0.9, 16.2), Vector3(-7.0, -2.8, 30.0), true, 34.0],
		[Vector3(2.3, -0.9, 16.2), Vector3(7.0, -2.8, 30.0), true, 34.0],
		[Vector3(0.0, 4.4, 11.0), Vector3(0.0, -3.0, 26.0), false, 34.0],
		[Vector3(-3.95, 1.5, 9.5), Vector3(-14.0, -3.0, 18.0), true, 30.0],
		[Vector3(3.95, 1.5, 9.5), Vector3(14.0, -3.0, 18.0), false, 30.0],
		[Vector3(-3.95, 1.5, -9.5), Vector3(-14.0, -3.0, -18.0), false, 30.0],
		[Vector3(3.95, 1.5, -9.5), Vector3(14.0, -3.0, -18.0), true, 30.0],
		[BAY_C + Vector3(2.2, 4.5, 0.0), BAY_C + Vector3(12.0, -3.0, 0.0), false, 28.0],
		[Vector3(0.0, 4.45, -10.6), Vector3(0.0, -3.0, -22.0), false, 28.0],
	]
	for f in floods:
		_flood(ext, f[0], f[1], f[2], f[3])
	# hull wash lights: show the vehicle's own form
	for w in [[Vector3(-5.5, 2.5, 6.0), Vector3(-1.0, 2.0, 4.0)], [Vector3(5.5, 2.5, -6.0), Vector3(1.0, 2.0, -3.5)], [Vector3(10.0, 3.0, 3.5), BAY_C + Vector3(0, 1.5, 0)]]:
		var sl := SpotLight3D.new()
		ext.add_child(sl)
		sl.look_at_from_position(w[0], w[1], Vector3.UP)
		sl.light_color = Color(0.8, 0.9, 1.0)
		sl.light_energy = 3.5
		sl.spot_range = 14.0
		sl.spot_angle = 40.0
		sl.light_volumetric_fog_energy = 0.6
		sl.light_cull_mask = LAYER_EXT
		flood_lights.append(sl)
	# strobe on the comms mast and a battery beacon on the stern (always on)
	for bp in [Vector3(0.9, 6.55, -8.6), Vector3(0.0, 4.6, -10.9)]:
		var bl := OmniLight3D.new()
		bl.position = bp
		bl.light_color = Color(1.0, 0.95, 0.9) if bp.y > 6.0 else Color(1.0, 0.5, 0.2)
		bl.light_energy = 0.7
		bl.omni_range = 2.5
		bl.light_volumetric_fog_energy = 2.0
		bl.light_cull_mask = LAYER_EXT
		ext.add_child(bl)
	_sound("exterior/floodlight_loop", Vector3(0.0, 0.0, 16.2), -12.0, 2.0, 12.0, "Exterior")


func _flood(parent: Node3D, pos: Vector3, target: Vector3, shadow: bool, rng: float) -> void:
	var dir := (target - pos).normalized()
	var n := RigProps.spawn(parent, "floodlight", Transform3D.IDENTITY, LAYER_EXT)
	n.look_at_from_position(pos, pos - dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD)
	var mi := RigProps.mesh_of(n)
	flood_lamps.append(mi)
	var l := SpotLight3D.new()
	parent.add_child(l)
	l.look_at_from_position(pos + dir * 0.25, target, Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD)
	l.light_color = Color(0.85, 0.93, 1.0)
	l.light_energy = 16.0
	l.spot_range = rng
	l.spot_angle = 26.0
	l.spot_angle_attenuation = 0.85
	l.spot_attenuation = 1.2
	l.shadow_enabled = shadow
	l.shadow_bias = 0.08
	l.light_volumetric_fog_energy = 5.0
	l.light_specular = 0.4
	l.light_cull_mask = LAYER_EXT
	flood_lights.append(l)
