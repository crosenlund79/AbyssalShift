class_name Station
extends Node3D
## Haldane Station: the habitat's modules, interiors, exterior structure,
## lights, screens, collisions and interaction points. Built procedurally at
## start (Shapes for hull shells, Props for voxel equipment). Owns no
## behaviour beyond construction: LightingDirector, Soundscape and the player
## read the lists below.
##
## Layout (metres, X east, Z south, deck at y = 0):
##   hub (vertical module, r 3) at the origin
##   control room tube north, living tube west -> airlock, engineering tube
##   east -> ROV moon pool bay, access tube south -> observation dome.

const LAYER_EXT := 1
const LAYER_INT := 2

const HUB_R := 3.0
const TUBE_R := 2.4
const TUBE_AXIS := 1.0
const BAY_C := Vector3(15.0, 0.0, 0.0)
const BAY_R := 4.0
const DOME_C := Vector3(0.0, 0.0, 10.5)
const DOME_R := 4.3
const DOME_WALL := 0.0
const WINDOW_Y := 2.1
const SEABED_Y := -1.9

var interior_lights: Array[Light3D] = []
var interior_lamps: Array[GeometryInstance3D] = []   ## lamp_glow / glow instance uniforms
var emergency_lights: Array[Light3D] = []
var emergency_lamps: Array[GeometryInstance3D] = []
var flood_lights: Array[Light3D] = []
var flood_lamps: Array[GeometryInstance3D] = []
var screens: Array[GeometryInstance3D] = []
var feed_screens: Array[MeshInstance3D] = []
var desk_lamp: Light3D
var desk_lamp_mesh: GeometryInstance3D
var interactables: Array[Dictionary] = []   ## {pos, radius, prompt, action}
var seats: Array[Dictionary] = []           ## {eye, yaw, prompt}
var sounds: Array[Dictionary] = []          ## {name, pos, db, size, max, bus}
var volumes: Array[Dictionary] = []         ## interior volumes {a, b, r} (cylinders)
var spawn := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -4.0))
var airlock_door: Node3D
var rov: Node3D
var tether: MeshInstance3D
var radio_pos := Vector3.ZERO

var _hull_in: ShaderMaterial
var _hull_out: ShaderMaterial
var _deck: ShaderMaterial
var _grating: ShaderMaterial
var _glass: ShaderMaterial
var _frame: StandardMaterial3D
var _frame_out: StandardMaterial3D
var _pipe_mats := {}
var _body: StaticBody3D


func build() -> void:
	_materials()
	_body = StaticBody3D.new()
	_body.name = "Collision"
	add_child(_body)
	_hub()
	_control_room()
	_living()
	_engineering()
	_moon_pool()
	_airlock()
	_dome()
	_exterior()


# --- materials ---------------------------------------------------------------

func _shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func _materials() -> void:
	_hull_in = _shader_mat("res://src/world/shaders/hull.gdshader")
	_hull_in.set_shader_parameter("paint", Color(0.80, 0.79, 0.74))
	_hull_in.set_shader_parameter("paint_b", Color(0.76, 0.75, 0.70))
	_hull_in.set_shader_parameter("lower_paint", Color(0.40, 0.47, 0.44))
	_hull_in.set_shader_parameter("split_y", 0.95)
	_hull_in.set_shader_parameter("panel", Vector2(1.1, 1.5))
	_hull_out = _shader_mat("res://src/world/shaders/hull.gdshader")
	_hull_out.set_shader_parameter("paint", Color(0.74, 0.73, 0.69))
	_hull_out.set_shader_parameter("paint_b", Color(0.66, 0.65, 0.61))
	_hull_out.set_shader_parameter("exterior", 1.0)
	_hull_out.set_shader_parameter("panel", Vector2(1.6, 2.0))
	_hull_out.set_shader_parameter("roughness_base", 0.6)
	_deck = _shader_mat("res://src/world/shaders/deck.gdshader")
	_grating = _shader_mat("res://src/world/shaders/deck.gdshader")
	_grating.set_shader_parameter("grating", 1.0)
	_grating.set_shader_parameter("plate", Color(0.5, 0.5, 0.46))
	_glass = _shader_mat("res://src/world/shaders/glass.gdshader")
	_frame = StandardMaterial3D.new()
	_frame.albedo_color = Color(0.42, 0.44, 0.43)
	_frame.roughness = 0.5
	_frame.metallic = 0.4
	_frame_out = StandardMaterial3D.new()
	_frame_out.albedo_color = Color(0.42, 0.4, 0.36)
	_frame_out.roughness = 0.75
	_frame_out.metallic = 0.3


func _pipe_mat(c: Color, metal: float = 0.3, rough: float = 0.45) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [c, metal, rough]
	if not _pipe_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = metal
		m.roughness = rough
		_pipe_mats[key] = m
	return _pipe_mats[key]


# --- helpers -----------------------------------------------------------------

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


func _prop(parent: Node3D, kind: String, pos: Vector3, yaw_deg: float = 0.0, layer: int = LAYER_INT, collide := Vector3.ZERO) -> MeshInstance3D:
	var mi := Props.place(parent, kind, Props.xf(pos, yaw_deg), layer)
	if collide != Vector3.ZERO:
		var g := mi.global_transform if mi.is_inside_tree() else parent.transform * mi.transform
		_collide_box(g * Vector3(0, collide.y * 0.5, 0), collide, g.basis.orthonormalized())
	return mi


func _light(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float, shadow := false, group := "interior") -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	l.shadow_bias = 0.05
	l.light_volumetric_fog_energy = 0.0
	l.light_specular = 0.6
	l.light_cull_mask = LAYER_INT
	parent.add_child(l)
	match group:
		"interior": interior_lights.append(l)
		"emergency": emergency_lights.append(l)
	return l


func _ceiling_lamp(parent: Node3D, pos: Vector3, yaw: float, energy: float = 1.15, shadow := false) -> void:
	var mi := _prop(parent, "ceiling_light", pos, yaw)
	interior_lamps.append(mi)
	_light(parent, pos + Vector3(0, -0.35, 0), Color(1.0, 0.9, 0.78), energy * 1.35, 7.0, shadow)


func _emergency(parent: Node3D, pos: Vector3) -> void:
	var mi := _prop(parent, "alarm_lamp", pos, 0.0)
	mi.set_instance_shader_parameter("alarm_glow", 0.0)
	emergency_lamps.append(mi)
	var l := _light(parent, pos + Vector3(0, -0.25, 0), Color(1.0, 0.12, 0.06), 0.0, 7.0, false, "emergency")
	l.visible = false


## Monitor housing + CRT face. mode: screen.gdshader mode.
func _monitor(parent: Node3D, pos: Vector3, yaw: float, mode: int, phosphor := Color(0.35, 1.0, 0.55)) -> MeshInstance3D:
	var mon := _prop(parent, "monitor", pos, yaw)
	var q := QuadMesh.new()
	q.size = Vector2(0.37, 0.27)
	var sm := _shader_mat("res://src/world/shaders/screen.gdshader")
	sm.set_shader_parameter("mode", mode)
	sm.set_shader_parameter("phosphor", phosphor)
	sm.set_shader_parameter("seed", randf())
	q.material = sm
	var face := MeshInstance3D.new()
	face.mesh = q
	face.position = Vector3(0, 0.23, 0.165)
	face.layers = LAYER_INT
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mon.add_child(face)
	screens.append(face)
	if mode == 3:
		feed_screens.append(face)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 0.23, 0.5)
	glow.light_color = phosphor.lerp(Color.WHITE, 0.3)
	glow.light_energy = 0.18
	glow.omni_range = 1.6
	glow.light_volumetric_fog_energy = 0.0
	glow.light_cull_mask = LAYER_INT
	mon.add_child(glow)
	return mon


func _interact(pos: Vector3, prompt: String, action: String, radius: float = 0.35) -> void:
	interactables.append({"pos": pos, "radius": radius, "prompt": prompt, "action": action})


func _sound(name: String, pos: Vector3, db: float = 0.0, size: float = 3.0, max_d: float = 18.0, bus := "Interior") -> void:
	sounds.append({"name": name, "pos": pos, "db": db, "size": size, "max": max_d, "bus": bus})


func _sign(parent: Node3D, text: String, pos: Vector3, yaw_deg: float, size: int = 48, color := Color(0.12, 0.12, 0.12)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0025
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = deg_to_rad(yaw_deg)
	l.layers = LAYER_INT
	l.shaded = true
	l.double_sided = false
	parent.add_child(l)


## Horizontal pressure tube: hull skins, deck, ring frames, collisions.
## Returns the tube node; its local frame: +Z along the tube, x lateral.
func _tube(tname: String, origin: Vector3, yaw: float, length: float, r: float, axis_h: float, deck := true) -> Node3D:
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
	# ring frames inside (box-section) and stiffeners outside
	var lim := asin(-axis_h / r)
	var z := 0.6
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
	# collisions (world space)
	var xf := n.transform
	_collide_box(xf * Vector3(0, -0.1, length * 0.5), Vector3(hw * 2.0 + 0.4, 0.2, length), xf.basis)
	for s in [-1.0, 1.0]:
		_collide_box(xf * Vector3(s * (hw + 0.1), 1.4, length * 0.5), Vector3(0.3, 2.8, length), xf.basis)
	var a0 := xf * Vector3(0, axis_h, 0)
	var a1 := xf * Vector3(0, axis_h, length)
	volumes.append({"a": a0, "b": a1, "r": r + 0.05})
	return n


## Voxel bulkhead closing a tube end (local z), with door and/or window.
func _bulkhead(parent: Node3D, z: float, r: float, axis_h: float, door: bool, window: bool, facing: float) -> void:
	var m := VoxModel.new(Vector3(r * 2.0 + 0.1, r * 2.0 + 0.1, 0.24), 0.05)
	var cy := r + 0.05
	var fy := cy - axis_h   # model y of the deck
	m.disc_z(0.0, cy, r + 0.02, -0.06, 0.06, Color(0.78, 0.75, 0.66))
	# lower band in the deck-level green, upper cream
	for y in m.g.size().y:
		var py := (y + 0.5) * 0.05
		if py < fy + 0.95:
			for x in m.g.size().x:
				for zz in m.g.size().z:
					if m.g.get_m(x, y, zz) != 0:
						m.g.set_v(x, y, zz, Vox.SOLID, Color(0.34, 0.41, 0.37) if py > fy else Color(0.25, 0.26, 0.26))
	if door:
		m.carve(Vector3(-0.5, fy, -0.2), Vector3(0.5, fy + 1.95, 0.2))
	if window:
		m.disc_z(0.0, fy + WINDOW_Y, 0.42, -0.2, 0.2, Color.BLACK, Vox.AIR)
	# stiffeners
	m.box(Vector3(-r, fy + 2.3, 0.06), Vector3(r, fy + 2.4, 0.1), Color(0.42, 0.44, 0.43))
	for s in [-1.0, 1.0]:
		m.box(Vector3(s * 0.9 - 0.05, fy - 1.0, 0.06), Vector3(s * 0.9 + 0.05, fy + 2.3, 0.1), Color(0.42, 0.44, 0.43))
	var mi := MeshInstance3D.new()
	mi.mesh = m.build()
	mi.position = Vector3(0, axis_h - cy, z)
	mi.rotation.y = facing
	mi.layers = LAYER_INT | LAYER_EXT
	parent.add_child(mi)
	if window:
		var g := CylinderMesh.new()
		g.top_radius = 0.43
		g.bottom_radius = 0.43
		g.height = 0.08
		g.material = _glass
		var gi := _mesh(parent, g, Vector3(0, WINDOW_Y, z), LAYER_INT | LAYER_EXT, Basis(Vector3.RIGHT, PI * 0.5))
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ring := VoxModel.new(Vector3(1.2, 1.2, 0.3), 0.025)
		ring.torus(Vector3(0, 0.6, 0.0), Vector3(0, 0, 1), 0.47, 0.06, Color(0.35, 0.37, 0.37), Vox.K_METAL)
		for i in 12:
			var a := i * TAU / 12.0
			ring.sphere(Vector3(cos(a) * 0.47, 0.6 + sin(a) * 0.47, 0.06), 0.025, Color(0.25, 0.26, 0.27), Vox.K_METAL)
		var ri := MeshInstance3D.new()
		ri.mesh = ring.build()
		ri.position = Vector3(0, WINDOW_Y - 0.6, z - 0.08)
		# warm light spilling out of the window into the water
		var spill := _light(parent, Vector3(0, WINDOW_Y, z + 0.6), Color(1.0, 0.78, 0.5), 0.5, 4.0)
		spill.light_cull_mask = LAYER_EXT
		spill.light_volumetric_fog_energy = 0.8
		ri.layers = LAYER_INT
		parent.add_child(ri)
	# collision across the tube end (with the door gap)
	var xf := (parent as Node3D).transform
	if door:
		for s in [-1.0, 1.0]:
			_collide_box(xf * Vector3(s * 1.4, 1.4, z), Vector3(1.8, 2.8, 0.2), xf.basis)
		_collide_box(xf * Vector3(0, 2.5, z), Vector3(1.2, 1.0, 0.2), xf.basis)
	else:
		_collide_box(xf * Vector3(0, 1.4, z), Vector3(4.6, 2.8, 0.2), xf.basis)


## Vertical module shell (hub, moon pool bay): inner and outer walls,
## ceiling, roof; doors = [[angle, half_width, height], ...].
func _vmodule(c: Vector3, r: float, h: float, doors: Array, deck_hole: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = c
	add_child(n)
	_mesh(n, Shapes.vwall(r, h, doors, true, _hull_in), Vector3.ZERO, LAYER_INT)
	_mesh(n, Shapes.vwall(r + 0.15, h + 0.15, doors, false, _hull_out, 96, -2.0), Vector3.ZERO, LAYER_EXT)
	_mesh(n, Shapes.disc(r, 0.0, true, _deck, deck_hole), Vector3.ZERO, LAYER_INT)
	_mesh(n, Shapes.disc(r, h, false, _hull_in), Vector3.ZERO, LAYER_INT)
	_mesh(n, Shapes.disc(r + 0.15, h + 0.15, true, _hull_out), Vector3.ZERO, LAYER_EXT)
	# ceiling ring beam and radial ribs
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


## Door coaming (voxel frame) at a vertical module's wall, facing outwards.
func _door_frame(parent: Node3D, c: Vector3, r: float, angle: float) -> void:
	var p := c + Vector3(cos(angle), 0, sin(angle)) * (r + 0.07)
	var yaw := -angle + PI * 0.5
	Props.place(parent, "hatch_frame", Transform3D(Basis(Vector3.UP, yaw), p), LAYER_INT | LAYER_EXT)


# --- rooms -------------------------------------------------------------------

func _hub() -> void:
	var doors := [[PI * 1.5, 0.5, 1.95], [0.0, 0.5, 1.95], [PI * 0.5, 0.5, 1.95], [PI, 0.5, 1.95]]
	var hub := _vmodule(Vector3.ZERO, HUB_R, 3.0, doors)
	hub.name = "Hub"
	for d in doors:
		_door_frame(self, Vector3.ZERO, HUB_R, d[0])
	_ceiling_lamp(hub, Vector3(0, 2.84, 0), 0.0, 1.0, true)
	_emergency(hub, Vector3(1.6, 2.8, 1.6))
	# lockers, helmets, extinguisher, a status panel between the doors
	_prop(hub, "locker", Vector3(-2.0, 0, -2.0), 45.0, LAYER_INT, Vector3(0.55, 1.9, 0.55))
	_prop(hub, "locker", Vector3(-2.38, 0, -1.45), 60.0, LAYER_INT, Vector3(0.55, 1.9, 0.55))
	_prop(hub, "crate", Vector3(2.1, 0, 1.9), -45.0, LAYER_INT, Vector3(0.7, 0.6, 0.6))
	_prop(hub, "crate", Vector3(2.15, 0.6, 1.85), -40.0, LAYER_INT)
	var ext := VoxModel.new(Vector3(0.3, 0.8, 0.3), 0.02)
	ext.capsule(Vector3(0, 0.12, 0), Vector3(0, 0.6, 0), 0.08, Color(0.75, 0.1, 0.06))
	ext.capsule(Vector3(0, 0.66, 0), Vector3(0.06, 0.72, 0.04), 0.015, Color(0.1, 0.1, 0.1), Vox.K_RUBBER)
	ext.cylinder(Vector3(0, 0.6, 0), Vector3(0, 0.7, 0), 0.025, Props.STEEL, Vox.K_METAL)
	var ei := _mesh(hub, ext.build(), Vector3(2.55, 0.4, -1.4), LAYER_INT)
	ei.rotation.y = 0.3
	_monitor(hub, Vector3(-2.45, 1.25, 1.6), 125.0, 4, Color(1.0, 0.75, 0.3))
	var shelf := VoxModel.new(Vector3(0.6, 0.1, 0.35), 0.03)
	shelf.box(Vector3(-0.3, 0, -0.17), Vector3(0.3, 0.06, 0.17), Props.DSTEEL)
	_mesh(hub, shelf.build(), Vector3(-2.45, 1.18, 1.6), LAYER_INT).rotation.y = deg_to_rad(125.0)
	_prop(hub, "helmet", Vector3(-2.2, 0.0, 2.15), 140.0)
	_sign(hub, "CONTROL", Vector3(0, 2.15, -2.9), 0.0)
	_sign(hub, "ENGINEERING  ·  MOON POOL", Vector3(2.9, 2.15, 0), -90.0)
	_sign(hub, "QUARTERS  ·  AIRLOCK 1", Vector3(-2.9, 2.15, 0), 90.0)
	_sign(hub, "OBSERVATION", Vector3(0, 2.15, 2.9), 180.0)
	_sign(hub, "HALDANE STATION  —  612 M", Vector3(2.0, 2.55, -2.2), -45.0, 40, Color(0.5, 0.15, 0.08))
	_sound("interior/vent_loop", Vector3(0, 2.8, 0), -10.0, 2.5, 14.0)
	_sound("interior/hum_loop", Vector3(-2.4, 1.3, 1.6), -14.0, 1.5, 8.0)
	# overhead piping across the hub ceiling
	var p := Shapes.rounded_path([Vector3(-2.9, 2.6, -0.9), Vector3(-1.0, 2.6, -0.9), Vector3(-0.6, 2.75, -1.6), Vector3(0.6, 2.75, -2.6)], 0.3)
	_mesh(hub, Shapes.sweep(p, 0.06, _pipe_mat(Color(0.3, 0.45, 0.6))), Vector3.ZERO, LAYER_INT)
	var p2 := Shapes.rounded_path([Vector3(2.9, 2.5, 0.9), Vector3(1.2, 2.5, 0.9), Vector3(0.9, 2.7, 2.6)], 0.3)
	_mesh(hub, Shapes.sweep(p2, 0.05, _pipe_mat(Color(0.75, 0.6, 0.15))), Vector3.ZERO, LAYER_INT)


func _tube_pipes(t: Node3D, length: float, specs: Array) -> void:
	# conduits along the upper walls: [angle, radius, colour]
	for sp in specs:
		var a: float = sp[0]
		var rr := TUBE_R - 0.2
		var path := PackedVector3Array([Vector3(cos(a) * rr, TUBE_AXIS + sin(a) * rr, 0.0), Vector3(cos(a) * rr, TUBE_AXIS + sin(a) * rr, length)])
		_mesh(t, Shapes.sweep(path, sp[1], _pipe_mat(sp[2]), 10), Vector3.ZERO, LAYER_INT)


func _control_room() -> void:
	var len := 8.9
	var t := _tube("Control", Vector3(0, 0, -2.1), PI, len, TUBE_R, TUBE_AXIS)
	_bulkhead(t, len, TUBE_R, TUBE_AXIS, false, true, PI)
	_tube_pipes(t, len, [[deg_to_rad(52.0), 0.05, Color(0.3, 0.45, 0.6)], [deg_to_rad(57.0), 0.04, Color(0.2, 0.2, 0.2)], [deg_to_rad(128.0), 0.07, Color(0.75, 0.6, 0.15)]])
	# local frame: +Z runs north, x lateral (local +x = world west)
	_prop(t, "console", Vector3(0, 0, len - 0.75), 180.0, LAYER_INT, Vector3(1.8, 1.4, 0.9))
	_monitor(t, Vector3(-0.5, 1.48, len - 0.42), 180.0, 0)
	_monitor(t, Vector3(0.0, 1.48, len - 0.42), 180.0, 3, Color(0.85, 0.95, 1.0))
	_monitor(t, Vector3(0.5, 1.48, len - 0.42), 180.0, 1)
	_prop(t, "chair", Vector3(-0.1, 0, len - 1.75), 10.0)
	for z in [3.0, 5.0]:
		_prop(t, "console", Vector3(-1.45, 0, z + 1.0), 90.0, LAYER_INT, Vector3(1.8, 1.4, 0.9))
	_monitor(t, Vector3(-1.75, 1.48, 3.6), 90.0, 2, Color(1.0, 0.7, 0.25))
	_monitor(t, Vector3(-1.75, 1.48, 4.2), 90.0, 4)
	_monitor(t, Vector3(-1.75, 1.48, 5.6), 90.0, 1, Color(0.4, 0.85, 1.0))
	_monitor(t, Vector3(-1.75, 1.48, 6.3), 90.0, 0)
	_prop(t, "chair", Vector3(-0.6, 0, 4.4), 90.0 + 20.0)
	_prop(t, "console", Vector3(1.45, 0, 5.2), -90.0, LAYER_INT, Vector3(1.8, 1.4, 0.9))
	_monitor(t, Vector3(1.75, 1.48, 4.9), -90.0, 2)
	_monitor(t, Vector3(1.75, 1.48, 5.5), -90.0, 3, Color(0.85, 0.95, 1.0))
	_prop(t, "radio", Vector3(1.55, 0.8, 3.45), -90.0)
	var rdesk := VoxModel.new(Vector3(0.8, 0.8, 1.2), 0.04)
	rdesk.box(Vector3(-0.4, 0.74, -0.6), Vector3(0.4, 0.8, 0.6), Props.GREY)
	rdesk.box(Vector3(-0.38, 0, -0.58), Vector3(-0.3, 0.74, 0.58), Props.BEIGE)
	rdesk.box(Vector3(-0.38, 0.0, -0.58), Vector3(0.35, 0.74, -0.5), Props.BEIGE)
	_mesh(t, rdesk.build(), Vector3(1.6, 0, 3.3), LAYER_INT).rotation.y = -PI * 0.5
	_collide_box(t.transform * Vector3(1.6, 0.4, 3.3), Vector3(0.8, 0.8, 1.2), t.transform.basis)
	_prop(t, "rack", Vector3(1.75, 0, 1.1), -90.0, LAYER_INT, Vector3(0.64, 2.0, 0.64))
	_prop(t, "rack", Vector3(1.75, 0, 1.8), -90.0, LAYER_INT, Vector3(0.64, 2.0, 0.64))
	_prop(t, "rack", Vector3(-1.75, 0, 1.4), 90.0, LAYER_INT, Vector3(0.64, 2.0, 0.64))
	for z in [1.6, 4.4, 7.2]:
		_ceiling_lamp(t, Vector3(0, 3.1, z), 90.0, 1.0, z == 4.4)
	_emergency(t, Vector3(-1.2, 2.95, 6.0))
	_emergency(t, Vector3(1.2, 2.95, 2.4))
	var g := t.transform
	radio_pos = g * Vector3(1.55, 1.0, 3.45)
	_interact(g * Vector3(0.45, 0.95, len - 0.55), "Exterior floodlights", "toggle_floods", 0.3)
	_interact(g * Vector3(-0.45, 0.95, len - 0.55), "Blackout test (breaker)", "blackout", 0.3)
	_interact(g * Vector3(0.0, 1.7, len - 0.3), "Exterior inspection camera", "camera", 0.3)
	_interact(g * Vector3(-1.7, 1.7, 5.95), "Exterior inspection camera", "camera", 0.35)
	_interact(radio_pos, "Topside radio", "radio", 0.35)
	_interact(g * Vector3(-1.3, 0.86, 4.0), "Interior lights", "toggle_interior", 0.3)
	_sign(t, "DIVE CONTROL", Vector3(0, 2.75, len - 0.12), 180.0, 44)
	_sign(t, "BALLAST / LIFE SUPPORT", Vector3(-2.05, 2.1, 4.0), 90.0, 36)
	_sign(t, "COMMS", Vector3(2.05, 2.1, 3.4), -90.0, 36)
	_sound("interior/instruments_loop", g * Vector3(0, 1.2, len - 1.0), -6.0, 2.0, 10.0)
	_sound("interior/instruments_loop", g * Vector3(-1.5, 1.2, 4.5), -9.0, 2.0, 10.0)
	_sound("interior/hum_loop", g * Vector3(1.7, 1.0, 1.5), -9.0, 2.0, 9.0)
	_sound("interior/vent_loop", g * Vector3(0, 3.0, 5.5), -12.0, 2.5, 12.0)


func _living() -> void:
	var len := 8.9
	var t := _tube("Living", Vector3(-2.1, 0, 0), -PI * 0.5, len, TUBE_R, TUBE_AXIS)
	_bulkhead(t, len, TUBE_R, TUBE_AXIS, true, false, PI)
	Props.place(t, "hatch_frame", Props.xf(Vector3(0, 0, len - 0.1), 0.0), LAYER_INT)
	_tube_pipes(t, len, [[deg_to_rad(50.0), 0.05, Color(0.3, 0.45, 0.6)], [deg_to_rad(130.0), 0.05, Color(0.2, 0.2, 0.2)]])
	# local: +Z runs west; local +x = world north... (yaw -90: +x -> -z? +x maps to (0,0,1)?)
	_prop(t, "galley", Vector3(1.55, 0, 1.6), -90.0, LAYER_INT, Vector3(1.8, 0.9, 0.65))
	_prop(t, "locker", Vector3(-1.85, 0, 0.9), 90.0, LAYER_INT, Vector3(0.55, 1.9, 0.55))
	_prop(t, "locker", Vector3(-1.85, 0, 1.5), 90.0, LAYER_INT, Vector3(0.55, 1.9, 0.55))
	# a small table and two chairs
	var table := VoxModel.new(Vector3(1.0, 0.8, 0.8), 0.04)
	table.box(Vector3(-0.5, 0.7, -0.4), Vector3(0.5, 0.75, 0.4), Props.WOOD)
	table.cylinder(Vector3(0, 0, 0), Vector3(0, 0.7, 0), 0.05, Props.STEEL, Vox.K_METAL)
	table.cylinder(Vector3(0, 0, 0), Vector3(0, 0.03, 0), 0.3, Props.DARK, Vox.K_METAL)
	table.cylinder(Vector3(0.2, 0.75, 0.1), Vector3(0.2, 0.85, 0.1), 0.04, Color(0.85, 0.85, 0.8), Vox.K_PAINT, 0.008)
	table.box(Vector3(-0.35, 0.75, -0.25), Vector3(-0.05, 0.76, 0.0), Props.PAPER)
	_mesh(t, table.build(), Vector3(-0.3, 0, 3.4), LAYER_INT)
	_collide_box(t.transform * Vector3(-0.3, 0.4, 3.4), Vector3(1.0, 0.8, 0.8), t.transform.basis)
	_prop(t, "chair", Vector3(-0.3, 0, 2.7), 0.0)
	_prop(t, "chair", Vector3(0.45, 0, 3.6), -100.0)
	_prop(t, "shelf", Vector3(1.85, 0, 4.3), -90.0, LAYER_INT, Vector3(1.0, 1.9, 0.4))
	desk_lamp_mesh = _prop(t, "desk", Vector3(1.75, 0, 5.6), -90.0, LAYER_INT, Vector3(1.3, 0.8, 0.65))
	desk_lamp_mesh.set_instance_shader_parameter("glow", 1.0)
	_prop(t, "chair", Vector3(1.05, 0, 5.7), -80.0)
	_prop(t, "bunk", Vector3(-1.62, 0, 6.6), 90.0, LAYER_INT, Vector3(2.0, 0.6, 0.95))
	_prop(t, "plant", Vector3(1.85, 0.0, 7.8), 0.0)
	_prop(t, "locker", Vector3(-1.85, 0, 8.2), 90.0, LAYER_INT, Vector3(0.55, 1.9, 0.55))
	# posters / charts on the wall
	var poster := VoxModel.new(Vector3(0.9, 0.7, 0.05), 0.02)
	poster.box(Vector3(-0.42, 0.0, -0.01), Vector3(0.42, 0.6, 0.01), Color(0.2, 0.32, 0.45))
	poster.box(Vector3(-0.38, 0.05, 0.01), Vector3(0.38, 0.55, 0.012), Color(0.78, 0.8, 0.74))
	for i in 7:
		poster.box(Vector3(-0.35 + i * 0.1, 0.1, 0.012), Vector3(-0.3 + i * 0.1, 0.1 + 0.05 * (1 + (i * 37) % 7), 0.015), Color(0.2, 0.32, 0.45))
	_mesh(t, poster.build(), Vector3(-2.1, 1.35, 4.6), LAYER_INT).rotation.y = PI * 0.5
	var g := t.transform
	# desk lamp: a real light
	desk_lamp = _light(t, Vector3(1.55, 1.0, 5.85), Color(1.0, 0.72, 0.42), 0.9, 3.2, true)
	_interact(g * Vector3(1.6, 1.05, 5.7), "Desk lamp", "desk_lamp", 0.25)
	for z in [1.8, 5.0]:
		_ceiling_lamp(t, Vector3(0, 3.1, z), 90.0, 0.85, z == 5.0)
	_light(t, Vector3(1.4, 1.3, 1.6), Color(1.0, 0.85, 0.65), 0.35, 2.5)  # under-cabinet glow
	_light(t, Vector3(-1.2, 1.0, 7.0), Color(1.0, 0.7, 0.45), 0.25, 2.5)  # bunk reading light
	_emergency(t, Vector3(0.0, 3.1, 3.4))
	_sign(t, "AIRLOCK 1", Vector3(0, 2.25, len - 0.2), 180.0, 40)
	_sound("interior/vent_loop", g * Vector3(0, 3.0, 3.0), -15.0, 2.0, 10.0)
	_sound("interior/hum_loop", g * Vector3(1.5, 1.0, 1.6), -18.0, 1.0, 5.0)


func _engineering() -> void:
	var len := BAY_C.x - 3.36 - 2.1
	var t := _tube("Engineering", Vector3(2.1, 0, 0), PI * 0.5, len, TUBE_R, TUBE_AXIS)
	_tube_pipes(t, len, [[deg_to_rad(45.0), 0.08, Color(0.3, 0.45, 0.6)], [deg_to_rad(51.0), 0.05, Color(0.75, 0.6, 0.15)], [deg_to_rad(135.0), 0.08, Color(0.25, 0.5, 0.3)], [deg_to_rad(129.0), 0.04, Color(0.7, 0.2, 0.12)]])
	# local +x = world south? (yaw +90: local +x -> world -z)  - sides are symmetric anyway
	_prop(t, "generator", Vector3(-1.2, 0, 2.0), 90.0, LAYER_INT, Vector3(2.0, 1.4, 1.1))
	_prop(t, "tank", Vector3(1.5, 0, 2.6), 90.0, LAYER_INT, Vector3(2.6, 1.3, 1.1))
	_prop(t, "workbench", Vector3(-1.7, 0, 5.2), 90.0, LAYER_INT, Vector3(2.1, 0.95, 0.85))
	_prop(t, "pegboard", Vector3(-2.1, 1.05, 5.2), 90.0)
	_prop(t, "parts_rack", Vector3(1.75, 0, 5.4), -90.0, LAYER_INT, Vector3(1.7, 2.0, 0.6))
	_prop(t, "gas_bottles", Vector3(1.85, 0, 7.4), -90.0, LAYER_INT, Vector3(1.0, 1.5, 0.45))
	_prop(t, "crate", Vector3(-1.6, 0, 7.6), 80.0, LAYER_INT, Vector3(0.7, 0.6, 0.6))
	_prop(t, "chair", Vector3(-1.0, 0, 5.0), 75.0)
	# vertical riser pipes with handwheel valves
	for z in [3.8, 8.6]:
		var p := PackedVector3Array([Vector3(1.95, 0.0, z), Vector3(1.95, 2.9, z)])
		_mesh(t, Shapes.sweep(p, 0.07, _pipe_mat(Color(0.25, 0.5, 0.3)), 12), Vector3.ZERO, LAYER_INT)
		_prop(t, "valve_wheel", Vector3(1.75, 1.05, z), -90.0)
	var p2 := Shapes.rounded_path([Vector3(-2.0, 2.4, 0.3), Vector3(-1.2, 2.4, 0.3), Vector3(-1.2, 1.25, 1.2)], 0.25)
	_mesh(t, Shapes.sweep(p2, 0.09, _pipe_mat(Color(0.3, 0.45, 0.6)), 12), Vector3.ZERO, LAYER_INT)
	var g := t.transform
	_interact(g * Vector3(1.75, 1.3, 3.8), "Ballast valve", "valve", 0.3)
	_interact(g * Vector3(-1.6, 1.1, 5.2), "Work lamp", "work_lamp", 0.35)
	for z in [1.5, 4.5, 7.5]:
		_ceiling_lamp(t, Vector3(0, 3.1, z), 90.0, 1.1, z == 4.5)
	var spot := SpotLight3D.new()
	spot.position = Vector3(-1.4, 2.2, 5.2)
	spot.rotation = Vector3(-PI * 0.5 + 0.3, 0, 0)
	spot.light_color = Color(1.0, 0.92, 0.8)
	spot.light_energy = 2.0
	spot.spot_range = 3.0
	spot.spot_angle = 40.0
	spot.shadow_enabled = true
	spot.light_cull_mask = LAYER_INT
	spot.light_volumetric_fog_energy = 0.0
	spot.name = "WorkLamp"
	t.add_child(spot)
	interior_lights.append(spot)
	var lamp := VoxModel.new(Vector3(0.3, 0.3, 0.3), 0.02)
	lamp.cylinder(Vector3(0, 0.3, 0), Vector3(0, 0.12, 0), 0.1, Props.YELLOW, Vox.K_PAINT, 0.01)
	lamp.cylinder(Vector3(0, 0.13, 0), Vector3(0, 0.12, 0), 0.08, Color(1, 0.95, 0.85), Vox.K_GLOW)
	var li := _mesh(t, lamp.build(), Vector3(-1.4, 2.05, 5.2), LAYER_INT)
	li.set_instance_shader_parameter("glow", 1.0)
	interior_lamps.append(li)
	_emergency(t, Vector3(0.0, 3.1, 3.0))
	_emergency(t, Vector3(0.0, 3.1, 7.0))
	_sign(t, "DANGER  —  ROTATING MACHINERY", Vector3(-0.6, 1.6, 1.45), 90.0, 32, Color(0.6, 0.1, 0.05))
	_sound("interior/machinery_loop", g * Vector3(-1.2, 0.8, 2.0), -2.0, 3.0, 16.0)
	_sound("interior/pump_loop", g * Vector3(1.5, 0.8, 2.6), -6.0, 2.5, 12.0)
	_sound("interior/vent_loop", g * Vector3(0, 3.0, 6.0), -12.0, 2.0, 10.0)


func _moon_pool() -> void:
	var doors := [[PI, 0.5, 1.95]]
	var bay := _vmodule(BAY_C, BAY_R, 4.0, doors, 1.35)
	bay.name = "MoonPool"
	_door_frame(self, BAY_C, BAY_R, PI)
	# collision floor around the pool (four boxes) and the railing ring
	for s in [-1.0, 1.0]:
		_collide_box(BAY_C + Vector3(s * 2.7, -0.1, 0), Vector3(2.6, 0.2, 8.0))
		_collide_box(BAY_C + Vector3(0, -0.1, s * 2.7), Vector3(8.0, 0.2, 2.6))
	var rail := Node3D.new()
	bay.add_child(rail)
	for h in [0.55, 1.05]:
		var ring := PackedVector3Array()
		for i in 40:
			var a := TAU * i / 40.0
			ring.append(Vector3(cos(a) * 1.75, h, sin(a) * 1.75))
		_mesh(rail, Shapes.sweep(ring, 0.025, _pipe_mat(Color(0.88, 0.66, 0.12), 0.2), 8, true), Vector3.ZERO, LAYER_INT)
	for i in 10:
		var a := TAU * i / 10.0
		var p := PackedVector3Array([Vector3(cos(a) * 1.75, 0.0, sin(a) * 1.75), Vector3(cos(a) * 1.75, 1.05, sin(a) * 1.75)])
		_mesh(rail, Shapes.sweep(p, 0.025, _pipe_mat(Color(0.88, 0.66, 0.12), 0.2), 8), Vector3.ZERO, LAYER_INT)
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		_collide_box(BAY_C + Vector3(cos(a), 0, sin(a)) * 1.8 + Vector3(0, 0.6, 0), Vector3(0.2, 1.2, 0.75), Basis(Vector3.UP, -a))
	# pool shaft, coaming and water
	_mesh(bay, Shapes.vwall(1.35, 0.0, [], true, _hull_in, 48, -1.6), Vector3.ZERO, LAYER_INT)
	var coam := PackedVector3Array()
	for i in 48:
		var a := TAU * i / 48.0
		coam.append(Vector3(cos(a) * 1.4, 0.02, sin(a) * 1.4))
	_mesh(bay, Shapes.sweep(coam, 0.06, _pipe_mat(Color(0.88, 0.66, 0.12), 0.1, 0.6), 8, true), Vector3.ZERO, LAYER_INT)
	var water := Shapes.disc(1.35, -0.55, true, _shader_mat("res://src/world/shaders/water.gdshader"), 0.0, 48)
	_mesh(bay, water, Vector3.ZERO, LAYER_INT | LAYER_EXT)
	var under := OmniLight3D.new()
	under.position = Vector3(0, -1.1, 0)
	under.light_color = Color(0.3, 0.8, 0.9)
	under.light_energy = 0.6
	under.omni_range = 3.0
	under.light_cull_mask = LAYER_INT
	under.light_volumetric_fog_energy = 0.0
	bay.add_child(under)
	interior_lights.append(under)
	# winch on a gantry under the ceiling, tether down to the ROV
	_prop(bay, "winch", Vector3(0, 2.95, 0), 0.0)
	for s in [-1.0, 1.0]:
		var beam := PackedVector3Array([Vector3(-3.9, 3.85, s * 0.5), Vector3(3.9, 3.85, s * 0.5)])
		_mesh(bay, Shapes.sweep(beam, 0.1, _pipe_mat(Color(0.88, 0.66, 0.12), 0.1, 0.6), 4), Vector3.ZERO, LAYER_INT)
	rov = Node3D.new()
	rov.name = "ROV"
	rov.position = Vector3(0, 0.15, 0)
	bay.add_child(rov)
	Props.place(rov, "rov", Props.xf(Vector3(0, 0, 0), 30.0), LAYER_INT)
	for z in [-0.38, 0.38]:
		var rl := SpotLight3D.new()
		rl.position = Vector3(0.86, 0.62, z).rotated(Vector3.UP, deg_to_rad(30.0))
		rl.rotation = Vector3(-0.5, deg_to_rad(30.0) + PI * 0.5, 0)
		rl.light_color = Color(0.85, 0.92, 1.0)
		rl.light_energy = 1.2
		rl.spot_range = 4.0
		rl.spot_angle = 30.0
		rl.light_cull_mask = LAYER_INT
		rl.light_volumetric_fog_energy = 0.0
		rov.add_child(rl)
		interior_lights.append(rl)
	tether = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.025
	cm.height = 1.0
	cm.radial_segments = 8
	cm.material = _pipe_mat(Color(0.9, 0.42, 0.1), 0.0, 0.7)
	tether.mesh = cm
	tether.layers = LAYER_INT
	bay.add_child(tether)
	# lamps around the walls, a spot on the ROV
	for a in [0.6, 2.2, 3.8, 5.2]:
		var p := Vector3(cos(a), 0, sin(a)) * (BAY_R - 0.12) + Vector3(0, 2.6, 0)
		var lm := Props.place(bay, "bulkhead_lamp", Transform3D(Basis(Vector3.UP, -a - PI * 0.5), p), LAYER_INT)
		lm.set_instance_shader_parameter("glow", 1.0)
		interior_lamps.append(lm)
		_light(bay, p * 0.9 + Vector3(0, -0.1, 0), Color(1.0, 0.85, 0.65), 0.7, 5.0, a == 2.2)
	var top := SpotLight3D.new()
	top.position = Vector3(1.2, 3.7, 1.2)
	top.look_at_from_position(top.position, Vector3(0, 0.6, 0))
	top.light_color = Color(1.0, 0.95, 0.85)
	top.light_energy = 2.5
	top.spot_range = 6.0
	top.spot_angle = 26.0
	top.shadow_enabled = true
	top.light_cull_mask = LAYER_INT
	top.light_volumetric_fog_energy = 0.0
	bay.add_child(top)
	interior_lights.append(top)
	_emergency(bay, Vector3(-2.4, 3.6, 2.4))
	_emergency(bay, Vector3(2.4, 3.6, -2.4))
	_prop(bay, "crate", Vector3(2.6, 0, 2.2), 30.0, LAYER_INT, Vector3(0.7, 0.6, 0.6))
	_prop(bay, "crate", Vector3(3.0, 0, 1.4), 70.0, LAYER_INT, Vector3(0.7, 0.6, 0.6))
	_prop(bay, "junction_box", Vector3(-1.2, 0, -3.3), 0.0, LAYER_INT, Vector3(0.8, 1.2, 0.5))
	_prop(bay, "gas_bottles", Vector3(2.4, 0, -3.0), -30.0, LAYER_INT, Vector3(1.0, 1.5, 0.45))
	_sign(bay, "MOON POOL  —  KEEP CLEAR OF TETHER", Vector3(-3.9, 2.0, 0.0), 90.0, 36, Color(0.55, 0.1, 0.05))
	_interact(BAY_C + Vector3(-1.2, 1.0, -3.0), "ROV winch", "winch", 0.4)
	_sound("interior/pump_loop", BAY_C + Vector3(-1.2, 0.8, -3.3), -12.0, 2.0, 10.0)
	_sound("exterior/rov_loop", BAY_C + Vector3(0, 0.8, 0), -16.0, 1.5, 8.0)
	_sound("interior/vent_loop", BAY_C + Vector3(0, 3.6, 0), -14.0, 2.5, 12.0)


func _airlock() -> void:
	var r := 1.45
	var ah := 1.1
	var len := 2.9
	var t := _tube("Airlock", Vector3(-11.0, 0, 0), -PI * 0.5, len, r, ah)
	_bulkhead(t, len, r, ah, false, false, PI)
	# inner door (hinged, interactive) sits in the living-room bulkhead
	airlock_door = Node3D.new()
	airlock_door.name = "AirlockDoor"
	airlock_door.position = Vector3(-0.52, 0, 0.12)
	t.add_child(airlock_door)
	Props.place(airlock_door, "hatch_door", Props.xf(Vector3(0.52, 0.0, 0.0), 0.0), LAYER_INT)
	airlock_door.rotation.y = deg_to_rad(-100.0)  # open into the lock
	var db := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.04, 1.9, 0.12)
	dcs.shape = dbox
	dcs.position = Vector3(0.52, 0.95, 0.0)
	db.add_child(dcs)
	airlock_door.add_child(db)
	# outer hatch: sealed, with a porthole onto the sea floor
	Props.place(t, "hatch_door", Props.xf(Vector3(0, 0.05, len - 0.12), 180.0), LAYER_INT)
	_prop(t, "dive_suit", Vector3(-0.85, 0.0, 1.4), 90.0)
	_prop(t, "helmet", Vector3(0.75, 1.3, 0.9), -90.0)
	var shelf := VoxModel.new(Vector3(0.4, 0.1, 0.6), 0.03)
	shelf.box(Vector3(-0.2, 0, -0.3), Vector3(0.2, 0.06, 0.3), Props.DSTEEL)
	_mesh(t, shelf.build(), Vector3(0.8, 1.24, 0.9), LAYER_INT)
	var lm := _prop(t, "bulkhead_lamp", Vector3(0, 2.3, 1.5), 0.0)
	lm.rotation.x = -PI * 0.5
	lm.set_instance_shader_parameter("glow", 1.0)
	interior_lamps.append(lm)
	_light(t, Vector3(0, 2.1, 1.5), Color(1.0, 0.85, 0.65), 0.7, 4.0, true)
	_emergency(t, Vector3(0.6, 2.25, 2.3))
	var status := VoxModel.new(Vector3(0.3, 0.5, 0.1), 0.02)
	status.box(Vector3(-0.12, 0, -0.03), Vector3(0.12, 0.42, 0.03), Props.DARK)
	status.cbox(Vector3(0, 0.32, 0.04), Vector3(0.12, 0.08, 0.02), Props.LED_G, Vox.LED)
	status.cbox(Vector3(0, 0.14, 0.04), Vector3(0.12, 0.08, 0.02), Props.LED_R, Vox.LED)
	var si := _mesh(t, status.build(), Vector3(-0.95, 1.2, 2.3), LAYER_INT)
	si.rotation.y = PI * 0.5
	var g := t.transform
	_interact(g * Vector3(0.0, 1.2, 0.1), "Airlock inner hatch", "airlock_door", 0.55)
	_interact(g * Vector3(-0.9, 1.3, 2.3), "Cycle airlock", "airlock_cycle", 0.3)
	_sign(t, "AIRLOCK 1  —  OUTER HATCH SEALED", Vector3(0, 2.05, len - 0.2), 180.0, 30, Color(0.6, 0.1, 0.05))


func _dome() -> void:
	# access tube from the hub to the observation dome
	var cl := DOME_C.z - 4.18 - 2.82
	var c := _tube("DomeAccess", Vector3(0, 0, 2.82), 0.0, cl, 1.5, 1.1)
	_ceiling_lamp(c, Vector3(0, 2.4, cl * 0.5), 0.0, 0.6)
	var n := Node3D.new()
	n.name = "Dome"
	n.position = DOME_C
	add_child(n)
	var door := [[PI * 1.5, 0.75, 0.01]]
	_mesh(n, Shapes.vwall(DOME_R + 0.15, 0.0, door, false, _hull_out, 96, -2.2), Vector3.ZERO, LAYER_EXT)
	_mesh(n, Shapes.disc(DOME_R, 0.0, true, _deck), Vector3.ZERO, LAYER_INT)
	var lip := PackedVector3Array()
	for i in 64:
		var a := TAU * i / 64.0
		lip.append(Vector3(cos(a) * (DOME_R + 0.05), DOME_WALL, sin(a) * (DOME_R + 0.05)))
	_mesh(n, Shapes.sweep(lip, 0.08, _frame_out, 8, true), Vector3.ZERO, LAYER_INT | LAYER_EXT)
	var glass := Shapes.dome(DOME_R, false, _glass)
	var gmat := _glass.duplicate() as ShaderMaterial
	gmat.set_shader_parameter("cut_a", Vector3(0, 1.1, 2.0))
	gmat.set_shader_parameter("cut_b", Vector3(0, 1.1, DOME_C.z - 3.0))
	gmat.set_shader_parameter("cut_r", 1.62)
	glass.surface_set_material(0, gmat)
	var gi := _mesh(n, glass, Vector3(0, DOME_WALL, 0), LAYER_INT | LAYER_EXT)
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# meridian ribs and a latitude ring (steel, smooth sweeps)
	for i in 8:
		var a := TAU * i / 8.0 + PI / 8.0
		var rib := Shapes.arc(Vector3(0, DOME_WALL, 0), Vector3(-sin(a), 0, cos(a)), Vector3(cos(a), 0, sin(a)), DOME_R + 0.03, 0.0, PI * 0.5 - 0.12, 20)
		_mesh(n, Shapes.sweep(rib, 0.07, _frame_out, 8), Vector3.ZERO, LAYER_INT | LAYER_EXT)
	var lat := PackedVector3Array()
	for i in 64:
		var a := TAU * i / 64.0
		lat.append(Vector3(cos(a) * DOME_R * 0.7071, DOME_WALL + DOME_R * 0.7071, sin(a) * DOME_R * 0.7071))
	_mesh(n, Shapes.sweep(lat, 0.06, _frame_out, 8, true), Vector3.ZERO, LAYER_INT | LAYER_EXT)
	var cap := VoxModel.new(Vector3(1.2, 0.4, 1.2), 0.03)
	cap.cylinder(Vector3(0, 0.0, 0), Vector3(0, 0.18, 0), 0.5, Color(0.4, 0.4, 0.38), Vox.K_METAL, 0.05)
	cap.torus(Vector3(0, 0.1, 0), Vector3.UP, 0.5, 0.04, Color(0.3, 0.3, 0.3), Vox.K_METAL)
	_mesh(n, cap.build(), Vector3(0, DOME_WALL + DOME_R - 0.1, 0), LAYER_INT | LAYER_EXT)
	# collar where the access tube meets the dome
	var col := PackedVector3Array()
	for i in 40:
		var a := TAU * i / 40.0
		col.append(Vector3(cos(a) * 1.62, 1.1 + sin(a) * 1.62, -4.12))
	_mesh(n, Shapes.sweep(col, 0.1, _frame_out, 8, true), Vector3.ZERO, LAYER_INT | LAYER_EXT)
	# the seats: two lounge chairs facing the dark, a side table
	_prop(n, "lounge_chair", Vector3(-1.0, 0, 1.9), 10.0)
	_prop(n, "lounge_chair", Vector3(1.15, 0, 1.7), -15.0)
	_prop(n, "side_table", Vector3(0.1, 0, 1.3), 0.0)
	seats.append({"eye": n.transform * Vector3(-1.0, 1.12, 1.75), "yaw": deg_to_rad(10.0), "prompt": "Sit"})
	seats.append({"eye": n.transform * Vector3(1.15, 1.12, 1.55), "yaw": deg_to_rad(-15.0), "prompt": "Sit"})
	_interact(n.transform * Vector3(-1.0, 0.7, 1.9), "Sit", "sit:0", 0.5)
	_interact(n.transform * Vector3(1.15, 0.7, 1.7), "Sit", "sit:1", 0.5)
	# dim warm uplights near the floor: the dome stays dark to see out
	for a in [2.2, 3.9, 5.5]:
		var p := Vector3(cos(a), 0, sin(a)) * (DOME_R - 0.3) + Vector3(0, 0.35, 0)
		var lm := Props.place(n, "bulkhead_lamp", Transform3D(Basis(Vector3.UP, -a - PI * 0.5), p), LAYER_INT)
		lm.set_instance_shader_parameter("glow", 0.6)
		interior_lamps.append(lm)
		_light(n, p * 0.92 + Vector3(0, 0.1, 0), Color(1.0, 0.74, 0.48), 0.6, 3.8)
	_light(n, Vector3(0.1, 0.9, 1.3), Color(1.0, 0.7, 0.42), 0.3, 2.5)
	var halo := _light(n, Vector3(0, 2.5, 0), Color(1.0, 0.75, 0.5), 0.35, 7.5)
	halo.light_cull_mask = LAYER_EXT
	halo.light_volumetric_fog_energy = 0.6
	_emergency(n, Vector3(0, 0.15, -3.0))
	var dangles := [PI * 1.5]
	_wall_ring(DOME_C, DOME_R - 0.1, 3.0, dangles)
	_collide_box(DOME_C + Vector3(0, -0.1, 0), Vector3(DOME_R * 2.0, 0.2, DOME_R * 2.0))
	volumes.append({"a": DOME_C, "b": DOME_C + Vector3(0, 5.2, 0), "r": DOME_R + 0.1})
	_sound("exterior/dome_loop", DOME_C + Vector3(0, 2.0, 2.0), -6.0, 3.0, 14.0, "Interior")
	_sound("interior/vent_loop", DOME_C + Vector3(0, 0.4, -3.2), -20.0, 1.5, 6.0)


# --- exterior structure -------------------------------------------------------

func _exterior() -> void:
	var ext := Node3D.new()
	ext.name = "ExteriorStructure"
	add_child(ext)
	var leg_mat := _pipe_mat(Color(0.55, 0.52, 0.45), 0.4, 0.7)
	var pad := CylinderMesh.new()
	pad.top_radius = 0.45
	pad.bottom_radius = 0.6
	pad.height = 0.25
	pad.material = leg_mat
	var legs := [Vector3(1.6, 0, -4.0), Vector3(-1.6, 0, -4.0), Vector3(1.6, 0, -9.5), Vector3(-1.6, 0, -9.5),
		Vector3(4.5, 0, 1.6), Vector3(4.5, 0, -1.6), Vector3(9.5, 0, 1.6), Vector3(9.5, 0, -1.6),
		Vector3(-4.5, 0, 1.6), Vector3(-4.5, 0, -1.6), Vector3(-9.5, 0, 1.6), Vector3(-9.5, 0, -1.6),
		Vector3(2.0, 0, 2.0), Vector3(-2.0, 0, 2.0), Vector3(2.0, 0, -2.0), Vector3(-2.0, 0, -2.0),
		Vector3(15.0, 0, 3.0), Vector3(15.0, 0, -3.0), Vector3(12.5, 0, 0.0), Vector3(17.6, 0, 0.0),
		Vector3(0, 0, 7.4), Vector3(3.0, 0, 9.0), Vector3(-3.0, 0, 9.0), Vector3(2.6, 0, 12.8), Vector3(-2.6, 0, 12.8),
		Vector3(-12.5, 0, 0.0)]
	for p in legs:
		var path := PackedVector3Array([p + Vector3(0, -0.2, 0), p + Vector3(0, SEABED_Y - 0.6, 0)])
		_mesh(ext, Shapes.sweep(path, 0.16, leg_mat, 10), Vector3.ZERO, LAYER_EXT)
		_mesh(ext, pad, p + Vector3(0, SEABED_Y + 0.05, 0), LAYER_EXT)
	# ballast spheres and the hub's roof hatch trunk
	for p in [Vector3(-6.0, SEABED_Y + 0.1, 3.4), Vector3(6.5, SEABED_Y + 0.1, -3.4), Vector3(-6.8, SEABED_Y + 0.1, -3.3)]:
		Props.place(ext, "ballast_sphere", Props.xf(p, randf() * 360.0), LAYER_EXT)
	var trunk := VoxModel.new(Vector3(1.6, 1.0, 1.6), 0.05)
	trunk.cylinder(Vector3(0, 0, 0), Vector3(0, 0.6, 0), 0.55, Color(0.72, 0.71, 0.67), Vox.K_PAINT, 0.04)
	trunk.cylinder(Vector3(0, 0.6, 0), Vector3(0, 0.75, 0), 0.7, Color(0.85, 0.45, 0.12), Vox.K_PAINT, 0.05)
	trunk.torus(Vector3(0, 0.82, 0), Vector3(1, 0, 0), 0.25, 0.04, Props.DSTEEL, Vox.K_METAL)
	_mesh(ext, trunk.build(), Vector3(0, 3.15, 0), LAYER_EXT)
	# a hydrophone / antenna mast on the control room
	var mast := PackedVector3Array([Vector3(0.8, 3.3, -8.0), Vector3(0.8, 6.5, -8.0)])
	_mesh(ext, Shapes.sweep(mast, 0.05, _pipe_mat(Color(0.85, 0.45, 0.12), 0.2, 0.6), 8), Vector3.ZERO, LAYER_EXT)
	Props.place(ext, "beacon", Props.xf(Vector3(-0.8, 3.3, -8.6)), LAYER_EXT)
	# umbilical cables leaving into the dark (smooth sweeps along the seabed)
	var umb := [Vector3(-0.6, 0.2, -11.3), Vector3(-0.8, SEABED_Y + 0.2, -12.5), Vector3(-2.0, SEABED_Y + 0.15, -20.0),
		Vector3(1.0, SEABED_Y + 0.15, -32.0), Vector3(-3.0, SEABED_Y + 0.1, -48.0), Vector3(0.0, SEABED_Y - 0.2, -80.0)]
	_mesh(ext, Shapes.sweep(Shapes.rounded_path(umb, 3.0, 8), 0.09, _pipe_mat(Color(0.12, 0.12, 0.12), 0.0, 0.6), 10), Vector3.ZERO, LAYER_EXT)
	var umb2 := [Vector3(17.5, 0.3, 2.5), Vector3(19.0, SEABED_Y + 0.2, 4.0), Vector3(26.0, SEABED_Y + 0.15, 9.0), Vector3(35.0, SEABED_Y + 0.1, 8.0), Vector3(60.0, SEABED_Y - 0.5, 14.0)]
	_mesh(ext, Shapes.sweep(Shapes.rounded_path(umb2, 3.0, 8), 0.07, _pipe_mat(Color(0.85, 0.42, 0.1), 0.0, 0.7), 10), Vector3.ZERO, LAYER_EXT)
	# exterior pipe run to a junction box and a sample basket
	var pipe := [Vector3(-11.0, 0.2, 2.0), Vector3(-11.5, SEABED_Y + 0.35, 4.0), Vector3(-14.0, SEABED_Y + 0.35, 8.0), Vector3(-15.0, SEABED_Y + 0.35, 11.5)]
	_mesh(ext, Shapes.sweep(Shapes.rounded_path(pipe, 1.2, 8), 0.12, _pipe_mat(Color(0.75, 0.62, 0.2), 0.3, 0.6), 12), Vector3.ZERO, LAYER_EXT)
	Props.place(ext, "junction_box", Props.xf(Vector3(-15.2, SEABED_Y, 12.2), 20.0), LAYER_EXT)
	Props.place(ext, "basket", Props.xf(Vector3(-9.5, SEABED_Y, 9.0), 35.0), LAYER_EXT)
	Props.place(ext, "basket", Props.xf(Vector3(10.0, SEABED_Y, 7.5), -20.0), LAYER_EXT)
	Props.place(ext, "beacon", Props.xf(Vector3(12.0, SEABED_Y, 12.0)), LAYER_EXT)
	Props.place(ext, "beacon", Props.xf(Vector3(-13.0, SEABED_Y, -10.0)), LAYER_EXT)
	_sign(ext, "HALDANE", Vector3(-6.8, 2.2, 2.55), 0.0, 220, Color(0.15, 0.15, 0.15))
	for lbl in ext.get_children():
		if lbl is Label3D:
			lbl.layers = LAYER_EXT
	# floodlights: masts around the station and lamps on the dome rim
	var masts := [
		[Vector3(-6.5, SEABED_Y, 9.0), Vector3(-14.0, SEABED_Y, 22.0), true],
		[Vector3(6.5, SEABED_Y, 9.5), Vector3(13.0, SEABED_Y - 2.0, 24.0), true],
		[Vector3(4.5, SEABED_Y, 18.0), Vector3(-2.0, SEABED_Y - 8.0, 34.0), true],
		[Vector3(-7.0, SEABED_Y, -7.0), Vector3(-14.0, SEABED_Y, -16.0), false],
		[Vector3(8.0, SEABED_Y, -6.0), Vector3(15.0, SEABED_Y, -14.0), true],
		[Vector3(20.5, SEABED_Y, 4.5), Vector3(28.0, SEABED_Y, 10.0), false],
		[Vector3(-16.0, SEABED_Y, 3.0), Vector3(-24.0, SEABED_Y, 8.0), false],
	]
	for mdef in masts:
		var base: Vector3 = mdef[0]
		var target: Vector3 = mdef[1]
		var h := 4.2
		var mp := PackedVector3Array([base, base + Vector3(0, h, 0)])
		_mesh(ext, Shapes.sweep(mp, 0.1, _pipe_mat(Color(0.85, 0.45, 0.12), 0.2, 0.6), 10), Vector3.ZERO, LAYER_EXT)
		_mesh(ext, pad, base + Vector3(0, 0.1, 0), LAYER_EXT)
		_flood(ext, base + Vector3(0, h, 0), target, mdef[2], 38.0)
	# dome rim lights looking out over the drop-off
	for a in [deg_to_rad(40.0), deg_to_rad(90.0), deg_to_rad(140.0)]:
		var p := DOME_C + Vector3(cos(a), 0, sin(a)) * (DOME_R + 0.45) + Vector3(0, 0.3, 0)
		_flood(ext, p, p + Vector3(cos(a), -0.45, sin(a)) * 20.0, a == deg_to_rad(90.0), 30.0)
	# hull wash lights: show the station's form from outside
	for w in [[Vector3(-6.5, 2.0, 8.6), Vector3(-1.5, 1.0, 2.0)], [Vector3(8.0, 2.0, -6.4), Vector3(4.0, 1.2, -0.5)], [Vector3(20.2, 2.0, 4.2), Vector3(15.0, 1.5, 0.0)], [Vector3(-7.0, 2.0, -6.6), Vector3(-1.0, 1.5, -7.0)]]:
		var sl := SpotLight3D.new()
		ext.add_child(sl)
		sl.look_at_from_position(w[0], w[1], Vector3.UP)
		sl.light_color = Color(0.8, 0.9, 1.0)
		sl.light_energy = 5.0
		sl.spot_range = 16.0
		sl.spot_angle = 38.0
		sl.light_volumetric_fog_energy = 1.0
		sl.light_cull_mask = LAYER_EXT
		flood_lights.append(sl)
	# battery beacons: small amber glows that never go out
	for bp in [Vector3(-0.8, 5.6, -8.6), Vector3(12.0, SEABED_Y + 2.25, 12.0), Vector3(-13.0, SEABED_Y + 2.25, -10.0)]:
		var bl := OmniLight3D.new()
		bl.position = bp
		bl.light_color = Color(1.0, 0.5, 0.2)
		bl.light_energy = 0.8
		bl.omni_range = 2.5
		bl.light_volumetric_fog_energy = 2.0
		bl.light_cull_mask = LAYER_EXT
		ext.add_child(bl)
	_sound("exterior/floodlight_loop", Vector3(-6.5, 2.3, 9.0), -10.0, 2.0, 14.0, "Exterior")
	_sound("exterior/floodlight_loop", Vector3(6.5, 2.3, 9.5), -10.0, 2.0, 14.0, "Exterior")
	_sound("exterior/bubbles", Vector3(-15.0, SEABED_Y + 0.5, 12.0), -14.0, 2.0, 16.0, "Exterior")


func _flood(parent: Node3D, pos: Vector3, target: Vector3, shadow: bool, rng: float) -> void:
	var dir := (target - pos).normalized()
	var mi := Props.place(parent, "floodlight", Transform3D.IDENTITY, LAYER_EXT)
	mi.global_position = pos
	var flat := Vector3(dir.x, dir.y * 0.5, dir.z).normalized()
	mi.look_at_from_position(pos + Vector3(0, -0.25, 0), pos + Vector3(0, -0.25, 0) - flat, Vector3.UP)
	flood_lamps.append(mi)
	var l := SpotLight3D.new()
	parent.add_child(l)
	l.look_at_from_position(pos + dir * 0.35, target, Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD)
	l.light_color = Color(0.82, 0.92, 1.0)
	l.light_energy = 16.0
	l.spot_range = rng
	l.spot_angle = 24.0
	l.spot_angle_attenuation = 0.9
	l.spot_attenuation = 1.2
	l.shadow_enabled = shadow
	l.shadow_bias = 0.08
	l.light_volumetric_fog_energy = 5.0
	l.light_specular = 0.4
	l.light_cull_mask = LAYER_EXT
	flood_lights.append(l)
