class_name Station
extends Node3D
## MRV-1 "Haldane" (VP003 "Every Cubic Metre"): the compact mobile deep-sea
## research rig rebuilt around ONE pressure hull, 3.0 m bore and 11 m long,
## with a hemispherical aft end cap and a thick spherical viewport at the
## bow. Every cubic metre of pressurised space is expensive, so there are no
## corridors: compartments follow each other along the hull, divided by
## reinforced web frames, and the equipment is built into the hull's curve.
## Bow to stern: observation sphere (one couch), control station, wet lab,
## living space, a watertight bulkhead, engineering. A short starboard trunk
## leads to the wet porch (moon pool, ROV, winch, diver hatch). Outside:
## foam, skid, landing legs, thrusters, floodlights, sonar, comms mast and
## standard module bays.
## Builds geometry, collisions, lights, displays, sounds and interaction
## points; behaviour lives in LightingDirector, Soundscape and Main.
##
## Metres, X starboard, Z forward (bow), deck at y = 0.

const LAYER_EXT := 1
const LAYER_INT := 2

const R := 1.5                ## pressure hull inner radius
const R_OUT := 1.62           ## outer skin
const AXIS := 0.85            ## hull axis height above the deck
const AFT_Z := -5.4           ## aft bulkhead (hemispherical end cap behind it)
const BOW_Z := 6.8            ## viewport seat (equator of the viewport sphere); O002: +1.2 m for the deck lock
const LOCK_A := 5.05          ## O002 observation deck: aft hatch bulkhead (control | lock)
const LOCK_B := 5.95          ## forward hatch bulkhead (lock | observation deck)
const LID_R := 1.92           ## exterior clamshell shutters around the viewport
const VP_IN := 1.35           ## viewport inner radius: 200 mm laminate
const VP_OUT := 1.55
const FRAMES := [3.0, 0.2]    ## open web frames: control | lab | living
const BULKHEAD_Z := -2.8      ## watertight bulkhead: living | engineering
const DOOR_Z := 1.6           ## starboard trunk to the wet porch
const BAY_C := Vector3(3.5, 0.0, 1.6)
const BAY_R := 1.7
const BAY_H := 2.5
const DOME_C := Vector3(0.0, AXIS, BOW_Z)   ## viewport centre
const SEABED_Y := -2.2
const PIT := Vector3(0.65, 0.0, -4.95)      ## open battery hatch (engineering deck)
const PIT_SCALE := 0.7
const WARM := Color(1.0, 0.76, 0.52)       ## 2700 K living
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
var work_lamp_mesh: GeometryInstance3D        ## the clamp-on bench lamp (glows with WorkLamp)
var rov_lamps: Array = []
var interactables: Array[Dictionary] = []   ## {pos, radius, prompt, action}
var seats: Array[Dictionary] = []           ## {eye, yaw, prompt}
var sounds: Array[Dictionary] = []          ## {name, pos, db, size, max, bus}
var volumes: Array[Dictionary] = []         ## interior volumes {a, b, r} (cylinders)
var airlock_door: Node3D
var rov: Node3D
var tether: MeshInstance3D
var tether_top := Vector3.ZERO              ## winch drum exit, in the porch's frame
var rov_tether := Vector3.ZERO              ## tether point on the ROV, in the ROV's frame
var radio_pos := Vector3.ZERO
var fans: Array[Dictionary] = []        ## {head, blades, yaw0, sweep} (AmbientMotion)
var pendulums: Array[Dictionary] = []   ## hanging things {node, len, react, yaw}
var swayers: Array[Dictionary] = []     ## foliage meshes {mi} (sway in the shader)
var tape_reels: Array[Node3D] = []
var tape_pos := Vector3.ZERO
var clock_hands: Array[Node3D] = []     ## hour, minute, second
var breaker_handle: Node3D              ## supplemental power breaker (rotation.z: 0 on, BREAKER_OFF off)
var breaker_lamp: GeometryInstance3D    ## green = connected, red = disconnected
const BREAKER_OFF := 2.0
var deck_hatches: Array[Node3D] = []   ## aft, forward (rotation.y: 0 shut, HATCH_OPEN open)
var shutter_lids: Array[Node3D] = []   ## upper, lower (rotation.x: 0 shut, -/+ PI/2 open)
const HATCH_OPEN := -1.66
var launch_status: Label3D             ## status window of the ROV launch / recovery panel
var logistics_status: Label3D          ## O002 D: status window of the logistics panel
var _crates: Array[Node3D] = []        ## O002 D: delivered crates in the wet porch

var _hull_in: ShaderMaterial
var _hull_out: ShaderMaterial
var _deck: ShaderMaterial
var _frame: StandardMaterial3D
var _frame_out: BaseMaterial3D
var _body: StaticBody3D


func build() -> void:
	_materials()
	_body = StaticBody3D.new()
	_body.name = "Collision"
	add_child(_body)
	_pressure_hull()
	_viewport()
	_control()
	_lab()
	_living()
	_engineering()
	_lived_in()
	_trunk()
	_wet_porch()
	_exterior()
	_fittings()
	_refinements()


# --- materials and helpers --------------------------------------------------------

func _shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func _materials() -> void:
	# the trunk to the wet porch cuts through both hull skins
	var box_min := Vector3(0.88, -0.15, DOOR_Z - 0.47)
	var box_max := Vector3(1.97, 1.97, DOOR_Z + 0.47)
	_hull_in = _shader_mat("res://src/world/shaders/hull.gdshader")
	_hull_in.set_shader_parameter("paint", Color(0.82, 0.82, 0.79))
	_hull_in.set_shader_parameter("paint_b", Color(0.78, 0.78, 0.75))
	_hull_in.set_shader_parameter("lower_paint", Color(0.44, 0.5, 0.52))
	_hull_in.set_shader_parameter("split_y", 0.75)
	_hull_in.set_shader_parameter("panel", Vector2(0.9, 1.1))
	_hull_in.set_shader_parameter("box_min", box_min)
	_hull_in.set_shader_parameter("box_max", box_max)
	_hull_out = _shader_mat("res://src/world/shaders/hull.gdshader")
	_hull_out.set_shader_parameter("paint", Color(0.8, 0.8, 0.78))
	_hull_out.set_shader_parameter("paint_b", Color(0.72, 0.72, 0.7))
	_hull_out.set_shader_parameter("exterior", 1.0)
	_hull_out.set_shader_parameter("panel", Vector2(1.2, 1.6))
	_hull_out.set_shader_parameter("roughness_base", 0.55)
	_hull_out.set_shader_parameter("box_min", box_min)
	_hull_out.set_shader_parameter("box_max", box_max)
	_deck = _shader_mat("res://src/world/shaders/deck.gdshader")
	# Poly Haven (CC0) surfaces: rubber floor tiles forward of the
	# watertight bulkhead, steel diamond plate in engineering and the porch
	for m in [["rubber", "rubber_tiles"], ["plate", "metal_plate"]]:
		_deck.set_shader_parameter(m[0] + "_albedo", PropLibrary.texture(m[1], "diff"))
		_deck.set_shader_parameter(m[0] + "_normal", PropLibrary.texture(m[1], "nor_gl"))
		_deck.set_shader_parameter(m[0] + "_arm", PropLibrary.texture(m[1], "arm"))
	_deck.set_shader_parameter("use_textures", 1.0)
	_deck.set_shader_parameter("rubber_z", BULKHEAD_Z)
	_deck.set_shader_parameter("rubber_tint", Color(1.55, 1.6, 1.68))
	_deck.set_shader_parameter("plate_tint", Color(0.95, 0.96, 0.95))
	# rust bleeding from the outer skin's seams samples a real rust scan
	_hull_out.set_shader_parameter("rust_albedo", PropLibrary.texture("rusty_metal_06", "diff"))
	_hull_out.set_shader_parameter("use_rust_texture", 1.0)
	_frame = StandardMaterial3D.new()
	_frame.albedo_color = Color(0.5, 0.52, 0.51)
	_frame.roughness = 0.5
	_frame.metallic = 0.3
	# outer ring stiffeners: painted steel with weathering (world triplanar)
	_frame_out = PropLibrary.material("rusty_metal_02", Vector3.ONE * 0.9, true, Color(0.5, 0.49, 0.46), 0.8, true)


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
func _wall_ring(c: Vector3, r: float, h: float, doors: Array, half_w: float) -> void:
	var n := 24
	for i in n:
		var a := TAU * (i + 0.5) / n
		var skip := false
		for d in doors:
			if absf(angle_difference(a, d)) < half_w / r + PI / n:
				skip = true
		if skip:
			continue
		var p := c + Vector3(cos(a), 0, sin(a)) * (r + 0.2)
		_collide_box(p + Vector3(0, h * 0.5, 0), Vector3(0.3, h, TAU * r / n + 0.1), Basis(Vector3.UP, -a))


## Spawn a RigProps item in `parent`'s frame (optionally scaled); optional
## collision box (size; built-in fittings have their back at z = 0 and
## extend along +z) and its screens registered.
func _prop(parent: Node3D, kind: String, pos: Vector3, yaw_deg: float = 0.0, collide := Vector3.ZERO, layer: int = LAYER_INT, pitch_deg: float = 0.0, scale := 1.0) -> Node3D:
	var x := RigProps.xf(pos, yaw_deg, pitch_deg)
	if scale != 1.0:
		x.basis = x.basis.scaled(Vector3.ONE * scale)
	var n := RigProps.spawn(parent, kind, x, layer)
	if collide != Vector3.ZERO:
		var g := n.global_transform
		_collide_box(g * Vector3(0, collide.y * 0.5, collide.z * 0.5 / scale), collide, g.basis.orthonormalized())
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


## Luminaire on the hull crown with its light.
func _ceiling_lamp(z: float, color: Color, energy: float, shadow := false) -> void:
	var n := _prop(self, "ceiling_light", Vector3(0, AXIS + R - 0.07, z), 90.0, Vector3.ZERO, LAYER_INT, 0.0, 0.8)
	interior_lamps.append(RigProps.mesh_of(n))
	_light(self, Vector3(0, AXIS + R - 0.32, z), color, energy, 4.5, shadow)


## Emergency light on the hull side at polar angle phi (deg; 90 = crown).
func _emergency(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var n := _prop(parent, "emergency_light", pos, yaw, Vector3.ZERO, LAYER_INT, 0.0, 0.8)
	var mi := RigProps.mesh_of(n)
	mi.set_instance_shader_parameter("alarm_glow", 0.0)
	emergency_lamps.append(mi)
	var l := _light(parent, pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, -0.1, 0.25), Color(1.0, 0.12, 0.06), 0.0, 5.0, false, "emergency")
	l.visible = false


func _interact(pos: Vector3, prompt: String, action: String, radius: float = 0.35) -> void:
	interactables.append({"pos": pos, "radius": radius, "prompt": prompt, "action": action})


func _sound(name: String, pos: Vector3, db: float = 0.0, size: float = 3.0, max_d: float = 18.0, bus := "Interior") -> void:
	sounds.append({"name": name, "pos": pos, "db": db, "size": size, "max": max_d, "bus": bus})


func _sign(parent: Node3D, text: String, pos: Vector3, yaw_deg: float, px: int = 50, color := Color(0.1, 0.1, 0.1), layer := LAYER_INT, pixel := 0.0006) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = RigProps.label_font()
	l.font_size = px
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = deg_to_rad(yaw_deg)
	l.layers = layer
	l.shaded = true
	l.double_sided = false
	parent.add_child(l)
	return l


## Point on the hull's inner wall at polar angle phi (0 = starboard,
## PI/2 = crown), inset towards the axis.
static func _hull_pt(phi: float, z: float, inset: float = 0.0) -> Vector3:
	return Vector3(cos(phi) * (R - inset), AXIS + sin(phi) * (R - inset), z)


# --- the pressure hull --------------------------------------------------------------

func _pressure_hull() -> void:
	var L := BOW_Z - AFT_Z
	var hull := Node3D.new()
	hull.name = "PressureHull"
	hull.position = Vector3(0, 0, AFT_Z)
	add_child(hull)
	var hw := sqrt(R * R - AXIS * AXIS)
	_mesh(hull, Shapes.tube(R, L, true, -AXIS, _hull_in, 72), Vector3(0, AXIS, 0), LAYER_INT)
	_mesh(hull, Shapes.tube(R_OUT, L, false, 0.0, _hull_out, 72), Vector3(0, AXIS, 0), LAYER_EXT)
	# deck plates, in pieces around the open battery hatch in engineering
	var ph := 0.4 * PIT_SCALE
	var pl := 0.5 * PIT_SCALE
	var x0 := PIT.x - ph
	var x1 := PIT.x + ph
	var z0 := PIT.z - pl
	var z1 := PIT.z + pl
	for seg in [[AFT_Z, z0, -hw, hw], [z1, BOW_Z, -hw, hw], [z0, z1, -hw, x0], [z0, z1, x1, hw]]:
		var bm := BoxMesh.new()
		bm.size = Vector3(seg[3] - seg[2], 0.06, seg[1] - seg[0])
		bm.material = _deck
		_mesh(self, bm, Vector3((seg[2] + seg[3]) * 0.5, -0.03, (seg[0] + seg[1]) * 0.5), LAYER_INT)
	_prop(self, "floor_pit", PIT, 0.0, Vector3.ZERO, LAYER_INT, 0.0, PIT_SCALE)
	# closely spaced ring frames inside, stiffeners outside
	var lim := asin(-AXIS / R)
	var z := AFT_Z + 0.5
	while z < BOW_Z - 0.4:
		var near_web := false
		for fz in FRAMES + [BULKHEAD_Z, LOCK_A, LOCK_B]:
			if absf(z - fz) < 0.2:
				near_web = true
		var at_trunk := absf(z - DOOR_Z) < 0.6   # the trunk cuts through both skins here
		if not near_web and not at_trunk:
			var arc := PackedVector3Array()
			for i in 25:
				var a := lerpf(lim, PI - lim, i / 24.0)
				arc.append(Vector3(cos(a) * (R - 0.04), AXIS + sin(a) * (R - 0.04), z))
			_mesh(self, Shapes.sweep(arc, 0.05, _frame, 4), Vector3.ZERO, LAYER_INT)
		if not at_trunk:
			var ring := PackedVector3Array()
			for i in 32:
				var a := TAU * i / 32.0
				ring.append(Vector3(cos(a) * (R_OUT + 0.05), AXIS + sin(a) * (R_OUT + 0.05), z))
			_mesh(self, Shapes.sweep(ring, 0.05, _frame_out, 6, true), Vector3.ZERO, LAYER_EXT)
		z += 0.9
	# overhead services follow the curve: ventilation duct (starboard),
	# cable tray (port) and curved stowage lockers in the lab
	var k := MeshKit.new()
	var dz0 := AFT_Z + 0.2
	var dz1 := BOW_Z - 0.32
	_vent_duct(dz0, dz1)
	var tphi := deg_to_rad(107.0)
	var tray := _hull_pt(tphi, 0.0, 0.1)
	var tb := Basis(Vector3.BACK, tphi - PI * 0.5)
	k.box(Vector3(tray.x, tray.y, (dz0 + dz1) * 0.5), Vector3(0.28, 0.012, dz1 - dz0), "metal", RigProps.GREY, 0.002, tb)
	for s in [-1.0, 1.0]:
		k.box(Vector3(tray.x, tray.y, (dz0 + dz1) * 0.5) + tb * Vector3(s * 0.14, -0.035, 0), Vector3(0.012, 0.07, dz1 - dz0), "metal", RigProps.GREY, 0.002, tb)
	var cols := [RigProps.BLACK, Color(0.15, 0.2, 0.35), RigProps.ORANGE, RigProps.BLACK, Color(0.6, 0.55, 0.1)]
	for i in cols.size():
		var o: Vector3 = Vector3(tray.x, tray.y, 0) + tb * Vector3(-0.1 + i * 0.05, -0.02, 0)
		k.tube(PackedVector3Array([Vector3(o.x, o.y, dz0), Vector3(o.x, o.y, dz1)]), 0.011 + 0.003 * (i % 2), "rubber", cols[i], 6)
	for loc in [[deg_to_rad(130.0), [0.6, 1.1, 1.6, 2.1, 2.6]], [deg_to_rad(50.0), [0.6, 2.6]]]:
		var phi: float = loc[0]
		var c0 := _hull_pt(phi, 0.0, 0.17)
		var lb := Basis(Vector3.BACK, phi - PI * 0.5)
		for cz in loc[1]:
			var c := Vector3(c0.x, c0.y, cz)
			k.box(c, Vector3(0.46, 0.3, 0.47), "paint", Color(0.84, 0.83, 0.79), 0.01, lb)
			k.box(c + lb * Vector3(0, -0.152, 0), Vector3(0.42, 0.012, 0.43), "paint", Color(0.8, 0.79, 0.75), 0.004, lb)
			k.box(c + lb * Vector3(0.0, -0.165, 0.15), Vector3(0.14, 0.014, 0.02), "metal", RigProps.STEEL, 0.005, lb)
	_mesh(self, k.build(), Vector3.ZERO, LAYER_INT)
	# web frames, the watertight bulkhead and the closed aft bulkhead
	for fz in FRAMES:
		_web_frame(fz, "open")
	_web_frame(BULKHEAD_Z, "door")
	_web_frame(LOCK_A, "door")
	_web_frame(LOCK_B, "door")
	_web_frame(AFT_Z, "closed")
	# collisions: deck, hull sides (with the trunk opening), aft bulkhead
	_collide_box(Vector3(0, -0.1, (AFT_Z + BOW_Z) * 0.5), Vector3(hw * 2.0 + 0.4, 0.2, L))
	_collide_box(Vector3(-(hw + 0.12), 1.2, (AFT_Z + BOW_Z) * 0.5), Vector3(0.3, 2.4, L))
	var dz_a := DOOR_Z - 0.47
	var dz_b := DOOR_Z + 0.47
	_collide_box(Vector3(hw + 0.12, 1.2, (AFT_Z + dz_a) * 0.5), Vector3(0.3, 2.4, dz_a - AFT_Z))
	_collide_box(Vector3(hw + 0.12, 1.2, (dz_b + BOW_Z) * 0.5), Vector3(0.3, 2.4, BOW_Z - dz_b))
	_collide_box(Vector3(0, 1.2, AFT_Z - 0.1), Vector3(3.2, 2.4, 0.2))
	volumes.append({"a": Vector3(0, AXIS, AFT_Z), "b": Vector3(0, AXIS, BOW_Z), "r": R + 0.06})


## A web frame across the hull (sharp voxels with edge-aware bevels,
## VoxelRacing tech): "open" = a deep ring with a wide rounded doorway,
## "door" = watertight bulkhead with a door and coaming, "closed" = aft.
func _web_frame(z: float, kind: String) -> void:
	var vs := 0.04
	var m := VoxModel.new(Vector3(R * 2.0 + 0.1, R * 2.0 + 0.1, 0.24), vs)
	var cy := R + 0.05
	var fy := cy - AXIS
	m.disc_z(0.0, cy, R + 0.02, -0.07, 0.07, Color(0.78, 0.78, 0.75))
	for y in m.g.size().y:
		var py := (y + 0.5) * vs
		if py < fy + 0.75:
			for x in m.g.size().x:
				for zz in m.g.size().z:
					if m.g.get_m(x, y, zz) != 0:
						m.g.set_v(x, y, zz, Vox.SOLID, Color(0.44, 0.5, 0.52) if py > fy else Color(0.25, 0.26, 0.26))
	match kind:
		"open":
			m.carve(Vector3(-0.95, fy, -0.2), Vector3(0.95, fy + 1.7, 0.2))
			m.carve(Vector3(-0.65, fy + 1.7, -0.2), Vector3(0.65, fy + 2.0, 0.2))
			for s in [-1.0, 1.0]:
				m.disc_z(s * 0.65, fy + 1.7, 0.3, -0.2, 0.2, Color.BLACK, Vox.AIR)
		"door":
			m.carve(Vector3(-0.5, fy, -0.2), Vector3(0.5, fy + 1.95, 0.2))
	if kind != "closed":
		for s in [-1.0, 1.0]:
			m.box(Vector3(s * 1.1 - 0.035, fy - 0.6, 0.07), Vector3(s * 1.1 + 0.035, fy + 1.5, 0.11), Color(0.5, 0.52, 0.51))
	var mi := MeshInstance3D.new()
	mi.mesh = m.build()
	mi.position = Vector3(0, AXIS - cy, z)
	mi.layers = LAYER_INT | LAYER_EXT
	add_child(mi)
	match kind:
		"open":
			for s in [-1.0, 1.0]:
				_collide_box(Vector3(s * 1.18, 1.2, z), Vector3(0.3, 2.4, 0.16))
		"door":
			_prop(self, "door_frame", Vector3(0, 0, z), 0.0)
			for s in [-1.0, 1.0]:
				_collide_box(Vector3(s * 0.95, 1.2, z), Vector3(0.9, 2.4, 0.2))
			_collide_box(Vector3(0, 2.2, z), Vector3(1.2, 0.5, 0.2))


# --- the bow viewport (observation sphere) -------------------------------------------

func _viewport() -> void:
	var c := DOME_C
	var ax := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c)   # lathe +Y -> world +Z
	# the laminate: outer face (equator to pole, normals out), inner face
	# (pole to equator, normals in), and the exposed seat edge
	var k := MeshKit.new()
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 33:
		var e := PI * 0.5 * i / 32.0
		outer.append(Vector2(cos(e), sin(e)) * VP_OUT)
		var e2 := PI * 0.5 * (1.0 - i / 32.0)
		inner.append(Vector2(cos(e2), sin(e2)) * VP_IN)
	k.lathe(ax, outer, "viewport", Color.WHITE, 72)
	k.lathe(ax, inner, "viewport", Color.WHITE, 72)
	k.lathe(ax, PackedVector2Array([Vector2(VP_IN, 0.002), Vector2(VP_OUT, 0.002)]), "viewport_edge", Color.WHITE, 72)
	var glass := _mesh(self, k.build(), Vector3.ZERO, LAYER_INT | LAYER_EXT)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# hull end flange (the seat), outer retaining ring clamping the laminate
	# with 36 studs, seals, gussets and painted witness marks
	var f := MeshKit.new()
	var steel := Color(0.42, 0.43, 0.42)
	f.ring(c + Vector3(0, 0, -0.3), c, R_OUT + 0.2, R_OUT + 0.2 - 1.4, "paint", steel, 72)
	f.ring(c + Vector3(0, 0, 0.0), c + Vector3(0, 0, 0.22), R_OUT + 0.22, 0.3, "paint", steel, 72)
	f.torus(c + Vector3(0, 0, 0.005), Vector3.BACK, VP_OUT - 0.03, 0.022, "rubber", RigProps.BLACK, 72, 6)
	f.torus(c + Vector3(0, 0, -0.302), Vector3.BACK, R + 0.01, 0.015, "rubber", RigProps.BLACK, 72, 6)
	var studs_out := []
	var studs_in := []
	for i in 36:
		var a := TAU * i / 36.0
		studs_out.append(c + Vector3(cos(a), sin(a), 0) * (R_OUT + 0.07) + Vector3(0, 0, 0.22))
		studs_in.append(c + Vector3(cos(a), sin(a), 0) * (1.45) + Vector3(0, 0, -0.3))
	f.screws(studs_out, Vector3.BACK, 0.028, "metal", RigProps.STEEL, true)
	f.screws(studs_in, Vector3.FORWARD, 0.022, "metal", RigProps.STEEL, true)
	for i in 12:
		var a := TAU * i / 12.0 + PI / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		f.box(c + d * (R_OUT + 0.06) + Vector3(0, 0, -0.55), Vector3(0.12, 0.05, 0.5), "paint", steel, 0.01, Basis(Vector3.BACK, a))
	for i in 12:
		var a := TAU * i / 12.0 + deg_to_rad(5.0)
		f.box(c + Vector3(cos(a), sin(a), 0) * 1.45 + Vector3(0, 0, -0.302), Vector3(0.01, 0.07, 0.003), "label", Color(0.85, 0.1, 0.06), 0.0, Basis(Vector3.BACK, a - PI * 0.5))
		f.box(c + Vector3(cos(a), sin(a), 0) * 1.72 + Vector3(0, 0, 0.222), Vector3(0.012, 0.12, 0.003), "label", Color(0.92, 0.9, 0.85), 0.0, Basis(Vector3.BACK, a - PI * 0.5))
	_mesh(self, f.build(), Vector3.ZERO, LAYER_INT | LAYER_EXT)
	# inspection placard on the hull wall beside the seat, facing the axis
	var pphi := deg_to_rad(32.0)
	var pn := Vector3(-cos(pphi), -sin(pphi), 0.0)
	var plate := _prop(self, "viewport_plate", _hull_pt(pphi, BOW_Z - 0.55, 0.012), 0.0)
	plate.basis = Basis.looking_at(-pn, Vector3(-sin(pphi), cos(pphi), 0.0))
	_sign(self, "VP-1  ·  NO TOOLS ON ACRYLIC  ·  DO NOT STEP", c + Vector3(0, R_OUT + 0.1, 0.223), 0.0, 90, Color(0.92, 0.9, 0.85), LAYER_EXT)
	# observation platform: a raised plate, knee rail clear of the acrylic,
	# warm LED cove; one couch on its pedestal facing the sea
	var pk := MeshKit.new()
	var pc := Vector3(0, 0, BOW_Z)
	pk.cyl(pc + Vector3(0, -0.03, 0), pc + Vector3(0, 0.008, 0), BOW_Z - LOCK_B - 0.08, "metal", Color(0.36, 0.37, 0.36), 48, 0.004)
	var rail := PackedVector3Array()
	for i in 25:
		var a := lerpf(0.3, PI - 0.3, i / 24.0)
		rail.append(pc + Vector3(cos(a) * 0.95, 0.42, sin(a) * 0.95))
	pk.tube(rail, 0.018, "chrome", RigProps.STEEL, 8)
	for i in 5:
		var a := lerpf(0.3, PI - 0.3, i / 4.0)
		pk.cyl(pc + Vector3(cos(a) * 0.95, 0.0, sin(a) * 0.95), pc + Vector3(cos(a) * 0.95, 0.42, sin(a) * 0.95), 0.016, "chrome", RigProps.STEEL, 8)
	var pm := _mesh(self, pk.build(), Vector3.ZERO, LAYER_INT)
	var ck := MeshKit.new()
	var cove := PackedVector3Array()
	for i in 25:
		var a := lerpf(0.3, PI - 0.3, i / 24.0)
		cove.append(pc + Vector3(cos(a) * 0.93, 0.02, sin(a) * 0.93))
	ck.tube(cove, 0.008, "lamp", Color(0.45, 0.3, 0.18), 6)
	interior_lamps.append(_mesh(self, ck.build(), Vector3.ZERO, LAYER_INT))
	pm.name = "ObsPlatform"
	_prop(self, "obs_couch", Vector3(0, 0.008, BOW_Z - 0.25), 0.0)
	# gooseneck reading light clamped to the rail beside the couch
	var lk := MeshKit.new()
	var lp := pc + Vector3(cos(PI - 0.3) * 0.95, 0.42, sin(PI - 0.3) * 0.95)
	lk.box(lp + Vector3(0, 0.0, 0.0), Vector3(0.05, 0.06, 0.05), "metal", RigProps.DARK, 0.006)
	lk.tube(MeshKit.bend([lp, lp + Vector3(0.0, 0.45, 0.0), lp + Vector3(0.22, 0.62, 0.05)], 0.12), 0.006, "metal", RigProps.DARK, 6)
	var head := lp + Vector3(0.22, 0.62, 0.05)
	lk.lathe(MeshKit._frame(head, head + Vector3(0.04, -0.05, 0.0)), PackedVector2Array([Vector2(0.01, 0), Vector2(0.03, 0.05), Vector2(0.035, 0.06)]), "metal", RigProps.DARK, 14)
	lk.cyl(head + Vector3(0.035, -0.045, 0), head + Vector3(0.037, -0.05, 0), 0.024, "glow", RigProps.LED_W, 12)
	desk_lamp_mesh = _mesh(self, lk.build(), Vector3.ZERO, LAYER_INT)
	desk_lamp = _light(self, head + Vector3(0.05, -0.12, 0.0), WARM, 0.35, 2.4, true)
	seats.append({"eye": Vector3(0, 1.14, BOW_Z - 0.33), "yaw": 0.0, "prompt": "Sit"})
	_interact(Vector3(0.62, 0.78, BOW_Z - 0.1), "Biosignature overlay (seated)", "overlay", 0.12)
	var ovs := MeshKit.new()
	ovs.box(Vector3(0.62, 0.745, BOW_Z - 0.1), Vector3(0.13, 0.05, 0.1), "paint", RigProps.PANEL, 0.008)
	ovs.toggle(Vector3(0.635, 0.77, BOW_Z - 0.1), Vector3.UP, false)
	ovs.indicator(Vector3(0.585, 0.77, BOW_Z - 0.12), Vector3.UP, 0.007, Color(0.3, 0.9, 1.0))
	_mesh(self, ovs.build(), Vector3.ZERO, LAYER_INT)
	_sign(self, "BIO OVERLAY", Vector3(0.62, 0.745, BOW_Z - 0.152), 180.0, 14, Color(0.7, 0.95, 1.0))
	_interact(Vector3(0, 0.75, BOW_Z - 0.2), "Sit and watch the ocean", "sit:0", 0.45)
	_interact(head, "Reading light", "desk_lamp", 0.15)
	_light(self, pc + Vector3(0, 0.25, 0.6), WARM, 0.2, 2.2)
	var halo := _light(self, Vector3(0, 1.4, BOW_Z + 0.9), WARM, 0.12, 3.5)
	halo.light_cull_mask = LAYER_EXT
	halo.light_volumetric_fog_energy = 0.1
	# platform deck, and keep the occupant off the acrylic
	_collide_box(Vector3(0, -0.1, BOW_Z + 0.55), Vector3(2.2, 0.2, 1.3))
	_collide_box(Vector3(0, 1.2, BOW_Z + 1.1), Vector3(2.4, 2.4, 0.2))
	for s in [-1.0, 1.0]:
		_collide_box(Vector3(s * 1.02, 1.2, BOW_Z + 0.5), Vector3(0.2, 2.4, 1.0))
	volumes.append({"a": Vector3(0, AXIS, BOW_Z - 0.1), "b": Vector3(0, AXIS, BOW_Z + VP_OUT + 0.05), "r": VP_OUT + 0.05})
	_sound("exterior/dome_loop", Vector3(0, 1.3, BOW_Z + 0.8), -8.0, 2.5, 9.0, "Interior")
	_deck_lock()
	_shutters()


## O002 A3: the isolation lock between the control room and the observation
## deck, with two interlocked hatches (ObservationDeck runs them).
func _deck_lock() -> void:
	var leaf := Color(0.56, 0.58, 0.56)
	for i in 2:
		var z: float = LOCK_A - 0.1 if i == 0 else LOCK_B + 0.1
		var side := 1.0 if i == 0 else -1.0   # hinge: starboard (aft hatch), port (forward hatch)
		var h := Node3D.new()
		h.name = "DeckHatch%d" % i
		h.position = Vector3(side * 0.49, 0.0, z)
		add_child(h)
		var k := MeshKit.new()
		var cx := -side * 0.49
		k.box(Vector3(cx, 0.98, 0), Vector3(0.96, 1.9, 0.06), "paint", leaf, 0.03)
		for f in [-1.0, 1.0]:
			k.box(Vector3(cx, 0.98, f * 0.035), Vector3(0.84, 1.76, 0.012), "paint", leaf * Color(0.93, 0.93, 0.93), 0.01)
			k.cyl(Vector3(cx, 1.05, f * 0.04), Vector3(cx, 1.05, f * 0.08), 0.012, "metal", RigProps.STEEL, 10)
			k.torus(Vector3(cx, 1.05, f * 0.085), Vector3(0, 0, f), 0.11, 0.012, "metal", RigProps.RED, 20, 6)
			k.box(Vector3(cx, 1.62, f * 0.045), Vector3(0.3, 0.2, 0.01), "plastic", Color(0.08, 0.1, 0.11), 0.004)   # small port
		for y in [0.35, 1.6]:
			k.hinge(Vector3(0, y + 0.12, 0), Vector3(0, y - 0.12, 0), 0.02)
		_mesh(h, k.build(), Vector3.ZERO, LAYER_INT)
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.96, 1.9, 0.08)
		cs.shape = bx
		cs.position = Vector3(cx, 0.98, 0)
		b.add_child(cs)
		h.add_child(b)
		deck_hatches.append(h)
		_interact(Vector3(0, 1.05, z + (-0.06 if i == 0 else 0.06)), ["Observation deck lock: aft hatch", "Observation deck lock: forward hatch"][i], "hatch:%d" % i, 0.42)
	_sign(self, "OBSERVATION DECK  観測室  ·  INTERLOCKED HATCHES", Vector3(0, 2.12, LOCK_A - 0.13), 180.0, 30)
	_sign(self, "ONE HATCH AT A TIME  ·  片側ずつ開放", Vector3(0, 2.12, LOCK_B - 0.13), 180.0, 26)
	_sign(self, "CONTROL  制御室", Vector3(0, 2.12, LOCK_B + 0.17), 0.0, 30)
	_light(self, Vector3(0, 2.0, (LOCK_A + LOCK_B) * 0.5), NEUTRAL, 0.25, 1.6)


## O002 A3: exterior clamshell shutters (upper and lower lid) on a sphere
## around the viewport, hinged on the horizontal axis through its centre:
## open, the lids fold back over and under the hull. Pressure compensation
## acts on the viewport structure and its ring; the deck stays at one
## atmosphere (fiction only: nothing is simulated).
func _shutters() -> void:
	for i in 2:
		var lid := Node3D.new()
		lid.name = ["ShutterUpper", "ShutterLower"][i]
		lid.position = DOME_C
		add_child(lid)
		var sgn := 1.0 if i == 0 else -1.0
		lid.add_child(_lid_mesh(sgn))
		shutter_lids.append(lid)


func _lid_mesh(sgn: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var na := 36
	var ne := 12
	for face in 2:   # 0 outside (paint), 1 inside (dark)
		var r := LID_R + (0.04 if face == 0 else 0.0)
		for ia in na:
			for ie in ne:
				var q := []
				for d in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var a := lerpf(-PI * 0.5, PI * 0.5, float(ia + d[0]) / na)
					var e := sgn * lerpf(0.0, PI * 0.5 - 0.02, float(ie + d[1]) / ne)
					q.append(Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)))
				var tri := [q[0], q[1], q[2], q[0], q[2], q[3]]
				if (face == 0) == (sgn < 0.0):
					tri = [q[0], q[2], q[1], q[0], q[3], q[2]]
				for v in tri:
					st.set_normal(v if face == 0 else -v)
					st.set_color(Color(0.74, 0.7, 0.58) if face == 0 else Color(0.16, 0.17, 0.17))
					st.add_vertex(v * r)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED   # two sheets 4 cm apart: each side sees its own
	m.roughness = 0.7
	m.metallic = 0.3
	mi.material_override = m
	mi.layers = LAYER_INT | LAYER_EXT
	var rim := MeshKit.new()   # edge stiffener along the meeting edge and the hinge bosses
	var edge := PackedVector3Array()
	for ia in 37:
		var a := lerpf(-PI * 0.5, PI * 0.5, float(ia) / 36.0)
		edge.append(Vector3(sin(a), 0.0, cos(a)) * (LID_R + 0.02))
	rim.tube(edge, 0.035, "paint", RigProps.YELLOW, 6)
	for s in [-1.0, 1.0]:
		rim.cyl(Vector3(s * (LID_R - 0.05), 0, 0), Vector3(s * (LID_R + 0.12), 0, 0), 0.09, "metal", RigProps.STEEL, 16)
	var rm := MeshInstance3D.new()
	rm.mesh = rim.build()
	rm.layers = LAYER_EXT
	mi.add_child(rm)
	return mi


# --- compartments -------------------------------------------------------------------------

func _control() -> void:
	_prop(self, "console_rov_c", Vector3(-1.27, 0, 4.2), 90.0, Vector3(1.5, 1.0, 0.55))
	_prop(self, "console_sys_c", Vector3(1.27, 0, 4.15), -90.0, Vector3(1.6, 1.0, 0.55))
	_prop(self, "chair", Vector3(-0.62, 0, 4.25), -96.0, Vector3.ZERO, LAYER_INT, 0.0, 0.92)
	_ceiling_lamp(4.15, NEUTRAL, 0.5, true)
	for p in [Vector3(-0.75, 1.3, 4.2), Vector3(0.75, 1.3, 4.15)]:
		var gl := _light(self, p, Color(0.6, 0.85, 1.0), 0.16, 1.8)
		gl.light_specular = 0.2
	_emergency(self, _hull_pt(deg_to_rad(80.0), 3.25, 0.05), 0.0)
	radio_pos = Vector3(1.0, 0.95, 4.6)
	_interact(Vector3(-0.87, 0.86, 4.68), "ROV pilot station: launch / take control", "rov_pilot", 0.22)
	_interact(Vector3(-0.92, 0.9, 3.75), "ROV lights", "rov_lights", 0.22)
	_interact(Vector3(-0.98, 1.35, 4.2), "Exterior inspection camera", "camera", 0.3)
	_interact(Vector3(0.92, 0.95, 4.55), "Comms console 通信: assignments, store, cargo, ledger, topside radio", "radio", 0.22)
	_interact(Vector3(0.95, 0.8, 3.53), "Main breaker (blackout test)", "blackout", 0.14)
	_interact(Vector3(0.92, 0.95, 3.7), "Exterior floodlights", "toggle_floods", 0.2)
	_interact(Vector3(0.95, 1.2, 4.15), "Interior lights", "toggle_interior", 0.1)
	_interact(Vector3(0.95, 0.8, 4.0), "Silent running", "silent", 0.14)
	var srs := MeshKit.new()
	srs.box(Vector3(1.0, 0.8, 4.0), Vector3(0.04, 0.1, 0.12), "paint", RigProps.PANEL, 0.006)
	srs.toggle(Vector3(0.98, 0.8, 4.0), Vector3.LEFT, false, RigProps.RED)
	_mesh(self, srs.build(), Vector3.ZERO, LAYER_INT)
	_sign(self, "SILENT RUNNING", Vector3(0.975, 0.875, 4.0), -90.0, 14, Color(0.9, 0.9, 0.86))
	# OBS-006: the power card on the rig-systems display (clear of the silent
	# running switch); the breaker itself is in engineering
	_interact(Vector3(1.04, 1.37, 4.15), "Rig systems display: supplemental power card", "panel:power", 0.13)
	_manual_binder(Vector3(-1.09, 0.728, 3.98))
	_sign(self, "CONTROL  制御室", Vector3(0, 2.12, FRAMES[0] + 0.12), 0.0, 44)
	_sound("interior/instruments_loop", Vector3(0, 1.2, 4.2), -8.0, 2.0, 8.0)
	_sound("interior/vent_loop", Vector3(0.4, 2.1, 4.5), -15.0, 1.6, 8.0)


func _lab() -> void:
	_prop(self, "lab_c", Vector3(-1.27, 0, 1.6), 90.0, Vector3(1.7, 1.0, 0.55))
	_ceiling_lamp(1.6, COOL, 0.65, true)
	_light(self, Vector3(-0.75, 1.4, 1.6), COOL, 0.28, 2.0)
	_ph(self, "korean_fire_extinguisher_01", RigProps.xf(Vector3(1.0, 0.0, 0.55), -90.0))
	_prop(self, "emergency_case", Vector3(1.2, 0.95, 2.65), -90.0, Vector3.ZERO, LAYER_INT, 0.0, 0.8)
	_emergency(self, _hull_pt(deg_to_rad(100.0), 0.45, 0.05), 180.0)
	_sign(self, "WET LAB  実験室", Vector3(0, 2.12, FRAMES[0] - 0.12), 180.0, 44)
	_sign(self, "WET LAB  実験室", Vector3(0, 2.12, FRAMES[1] + 0.12), 0.0, 44)
	_interact(Vector3(-0.97, 1.15, 2.05), "Microscope (specimen B-0417)", "microscope", 0.2)
	_interact(Vector3(-0.8, 0.55, 1.8), "-80 °C sample store", "freezer", 0.3)
	_sound("lab/centrifuge_loop", Vector3(-1.0, 1.0, 1.9), -17.0, 1.0, 5.0)
	_sound("interior/hum_loop", Vector3(-1.0, 0.4, 1.4), -18.0, 1.0, 4.0)


func _living() -> void:
	_prop(self, "bunk_recess", Vector3(-1.29, 0, -1.4), 90.0, Vector3(1.95, 0.75, 0.78))
	_prop(self, "galley_c", Vector3(1.28, 0, -0.55), -90.0, Vector3(1.0, 0.9, 0.52))
	_prop(self, "fold_table", Vector3(1.28, 0, -1.85), -90.0, Vector3(0.7, 0.78, 0.6))
	_prop(self, "personal", Vector3(1.3, 0.05, -1.85), -90.0, Vector3.ZERO, LAYER_INT, 0.0, 0.75)
	_ceiling_lamp(-1.3, WARM, 0.5, true)
	_light(self, Vector3(0.85, 1.35, -0.55), WARM, 0.25, 1.8)        # under-cupboard glow
	_light(self, Vector3(0.75, 1.5, -1.85), WARM, 0.3, 2.2)           # over the table
	_emergency(self, _hull_pt(deg_to_rad(80.0), 0.05, 0.05), 180.0)
	_sign(self, "LIVING  居住区", Vector3(0, 2.12, FRAMES[1] - 0.12), 180.0, 44)
	_sign(self, "ENGINEERING 機関室  ·  WATERTIGHT DOOR — KEEP CLEAR", Vector3(0, 2.22, BULKHEAD_Z + 0.16), 0.0, 34)
	_interact(Vector3(0.95, 1.08, -0.39), "Espresso machine", "coffee", 0.2)
	_sound("interior/vent_loop", Vector3(0.4, 2.1, -1.3), -18.0, 1.6, 7.0)
	_sound("interior/hum_loop", Vector3(1.0, 0.5, -0.6), -22.0, 1.0, 3.0)


func _engineering() -> void:
	_prop(self, "switch_c", Vector3(1.29, 0, -3.85), -90.0, Vector3(1.2, 1.6, 0.4))
	_prop(self, "work_c", Vector3(-1.29, 0, -3.7), 90.0, Vector3(1.4, 0.9, 0.6))
	_prop(self, "scrubber", Vector3(-0.92, 0, -4.88), 90.0, Vector3.ZERO, LAYER_INT, 0.0, 0.9)
	_collide_box(Vector3(-0.95, 0.7, -4.88), Vector3(0.5, 1.4, 0.8))
	_prop(self, "escape_ladder", Vector3(0.0, 0, -4.95), 0.0)
	_prop(self, "penetrators", Vector3(-0.35, 1.55, AFT_Z + 0.13), 0.0, Vector3.ZERO, LAYER_INT, 0.0, 0.75)
	_ceiling_lamp(-3.7, NEUTRAL, 0.75, true)
	var spot := SpotLight3D.new()
	spot.position = Vector3(-0.75, 1.95, -3.7)
	spot.rotation = Vector3(-PI * 0.5 + 0.25, 0, 0)
	spot.light_color = Color(1.0, 0.95, 0.88)
	spot.light_energy = 1.3
	spot.spot_range = 2.6
	spot.spot_angle = 45.0
	spot.shadow_enabled = true
	spot.light_cull_mask = LAYER_INT
	spot.light_volumetric_fog_energy = 0.0
	spot.name = "WorkLamp"
	add_child(spot)
	interior_lights.append(spot)
	_light(self, PIT + Vector3(0, 0.25, 0), Color(0.6, 0.9, 0.7), 0.22, 1.5)
	_light(self, Vector3(0.0, 1.7, -4.8), NEUTRAL, 0.3, 2.5)
	_emergency(self, _hull_pt(deg_to_rad(80.0), -3.0, 0.05), 0.0)
	_interact(Vector3(0.95, 1.1, -3.85), "Inspect switchboard DB-1 / DB-2", "inspect_switchboard", 0.35)
	_interact(Vector3(-0.85, 1.05, -3.7), "Work lamp", "work_lamp", 0.25)
	_interact(PIT + Vector3(0, 0.3, 0), "Inspect battery bank (deck hatch open)", "inspect_pump", 0.35)
	_interact(Vector3(-0.72, 0.9, -4.88), "CO2 scrubber: inspect", "panel:scrubber", 0.3)
	_power_breaker(Vector3(1.3, 1.12, -3.12))
	_sound("interior/machinery_loop", PIT + Vector3(0, -0.2, 0), -4.0, 2.5, 12.0)
	_sound("interior/pump_loop", Vector3(-0.8, 0.8, -4.88), -9.0, 2.0, 9.0)
	_sound("interior/vent_loop", Vector3(0.4, 2.1, -4.0), -14.0, 1.6, 8.0)


## OBS-009: the ROV launch and recovery panel on the porch wall beside the
## winch (replaces the winch hotspot): status window, LAUNCH and RECOVER.
func _launch_panel(bay: Node3D) -> void:
	var a := PI - 0.85
	var out := Vector3(cos(a), 0, sin(a))
	var yaw := rad_to_deg(atan2(-out.x, -out.z))
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var c := out * (BAY_R - 0.07) + Vector3(0, 1.28, 0)
	var k := MeshKit.new()
	k.box(Vector3.ZERO, Vector3(0.44, 0.56, 0.08), "paint", RigProps.LIGHT_GREY, 0.012)
	k.box(Vector3(0, 0.235, 0.041), Vector3(0.42, 0.07, 0.004), "paint", RigProps.YELLOW, 0.002)
	k.box(Vector3(0, 0.075, 0.041), Vector3(0.36, 0.17, 0.004), "plastic", RigProps.BLACK, 0.002)
	k.button(Vector3(-0.1, -0.12, 0.04), Vector3.BACK, 0.06, RigProps.LED_G, true)
	k.button(Vector3(0.1, -0.12, 0.04), Vector3.BACK, 0.06, RigProps.LED_A, true)
	k.cyl(Vector3(0, -0.24, 0.04), Vector3(0, -0.24, 0.06), 0.022, "plastic", RigProps.RED, 16)
	k.cable(Vector3(0.15, 0.28, 0.0), Vector3(0.15, 1.0, -0.02), 0.03, 0.012, "rubber", RigProps.BLACK)
	_mesh(bay, k.build(), c, LAYER_INT, b)
	_sign(bay, "ROV LAUNCH / RECOVERY  ·  進水 / 揚収", c + b * Vector3(0, 0.235, 0.045), yaw, 24, Color(0.08, 0.08, 0.08))
	_sign(bay, "LAUNCH", c + b * Vector3(-0.1, -0.185, 0.042), yaw, 20, Color(0.1, 0.1, 0.1))
	_sign(bay, "RECOVER", c + b * Vector3(0.1, -0.185, 0.042), yaw, 20, Color(0.1, 0.1, 0.1))
	launch_status = _sign(bay, "ON CRADLE", c + b * Vector3(0, 0.075, 0.045), yaw, 26, Color(0.4, 1.0, 0.55))
	launch_status.shaded = false
	_interact(BAY_C + c + b * Vector3(0, -0.05, 0.05), "ROV launch / recovery panel: launch or recover the ROV", "launch_panel", 0.25)


## O002 D: the logistics panel on the aft wall of the wet porch (transport
## status, outbound cargo, early dispatch) and the crates a transport leaves.
func _logistics_panel(bay: Node3D) -> void:
	var a := -1.75
	var out := Vector3(cos(a), 0, sin(a))
	var yaw := rad_to_deg(atan2(-out.x, -out.z))
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var c := out * (BAY_R - 0.07) + Vector3(0, 1.3, 0)
	var k := MeshKit.new()
	k.box(Vector3.ZERO, Vector3(0.5, 0.5, 0.08), "paint", RigProps.LIGHT_GREY, 0.012)
	k.box(Vector3(0, 0.21, 0.041), Vector3(0.48, 0.07, 0.004), "paint", RigProps.BLUE, 0.002)
	k.box(Vector3(0, 0.02, 0.041), Vector3(0.42, 0.26, 0.004), "plastic", RigProps.BLACK, 0.002)
	for i in 3:
		k.button(Vector3(-0.12 + i * 0.12, -0.17, 0.04), Vector3.BACK, 0.05, [RigProps.LED_G, RigProps.LED_A, RigProps.WHITE][i], i < 2)
	_mesh(bay, k.build(), c, LAYER_INT, b)
	_sign(bay, "LOGISTICS · BAY 4 TRANSPORT  物流", c + b * Vector3(0, 0.21, 0.045), yaw, 22, Color(0.92, 0.92, 0.9))
	logistics_status = _sign(bay, "NO TRANSPORT", c + b * Vector3(0, 0.02, 0.045), yaw, 22, Color(0.4, 1.0, 0.55))
	logistics_status.shaded = false
	logistics_status.width = 360.0
	logistics_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_interact(BAY_C + c + b * Vector3(0, -0.02, 0.05), "Logistics panel 物流: transport, outbound cargo, dispatch", "logistics", 0.25)
	var ck := MeshKit.new()
	ck.box(Vector3(0, 0.21, 0), Vector3(0.52, 0.42, 0.4), "paint", RigProps.LIGHT_GREY, 0.02)
	ck.box(Vector3(0, 0.21, 0.202), Vector3(0.3, 0.1, 0.004), "paint", RigProps.YELLOW, 0.001)
	for sx in [-1.0, 1.0]:
		ck.box(Vector3(sx * 0.262, 0.32, 0), Vector3(0.012, 0.04, 0.16), "metal", RigProps.STEEL, 0.003)
	var mesh := ck.build()
	for i in 4:
		var ang: float = [1.2, 1.55, 1.9, 1.55][i]
		var p := Vector3(cos(ang), 0, sin(ang)) * 1.3 + Vector3(0, 0.42 if i == 3 else 0.0, 0)
		var n := _mesh(bay, mesh, p, LAYER_INT, Basis(Vector3.UP, -ang + PI * 0.5 + (0.15 if i == 3 else 0.0)))
		n.visible = false
		_crates.append(n)


func set_logistics_status(text: String, col := Color(0.4, 1.0, 0.55)) -> void:
	if logistics_status:
		logistics_status.text = text
		logistics_status.modulate = col


## Show `n` delivered crates in the wet porch (up to four).
func set_crates(n: int) -> void:
	for i in _crates.size():
		_crates[i].visible = i < n


func set_launch_status(text: String, col := Color(0.4, 1.0, 0.55)) -> void:
	if launch_status:
		launch_status.text = text
		launch_status.modulate = col


## OBS-006: the supplemental power breaker on the starboard hull beside
## switchboard DB-1 / DB-2: a yellow enclosure, a knife-switch handle (up =
## connected, pulled down = disconnected), a state lamp and bilingual labels.
func _power_breaker(c: Vector3) -> void:
	var k := MeshKit.new()
	k.box(c, Vector3(0.1, 0.5, 0.32), "paint", Color(0.86, 0.66, 0.08), 0.012)
	k.box(c + Vector3(-0.052, -0.04, 0), Vector3(0.012, 0.26, 0.12), "metal", RigProps.STEEL, 0.003)
	for s in [-1.0, 1.0]:   # hazard stripes on the enclosure lip
		k.box(c + Vector3(-0.051, s * 0.23, 0), Vector3(0.006, 0.03, 0.3), "paint", Color(0.05, 0.05, 0.05), 0.002)
	k.cyl(c + Vector3(-0.06, -0.1, -0.05), c + Vector3(-0.06, -0.1, 0.05), 0.018, "metal", RigProps.STEEL, 12)
	k.cyl(c + Vector3(0.05, -0.25, 0), c + Vector3(0.05, -0.9, 0), 0.02, "rubber", Color(0.08, 0.08, 0.08), 10)   # cable to the deck
	_mesh(self, k.build(), Vector3.ZERO, LAYER_INT)
	breaker_handle = Node3D.new()
	breaker_handle.position = c + Vector3(-0.07, -0.1, 0)
	add_child(breaker_handle)
	var h := MeshKit.new()
	h.box(Vector3(-0.01, 0.09, 0), Vector3(0.022, 0.18, 0.03), "metal", RigProps.STEEL, 0.004)
	h.cyl(Vector3(-0.012, 0.19, -0.06), Vector3(-0.012, 0.19, 0.06), 0.02, "plastic", Color(0.75, 0.08, 0.05), 14)
	_mesh(breaker_handle, h.build(), Vector3.ZERO, LAYER_INT)
	var lk := MeshKit.new()
	lk.indicator(c + Vector3(-0.05, 0.17, 0), Vector3.LEFT, 0.022, Color(1, 1, 1))
	breaker_lamp = _mesh(self, lk.build(), Vector3.ZERO, LAYER_INT)
	_sign(self, "補助電源", c + Vector3(-0.031, 0.36, 0), -90.0, 64, Color(0.1, 0.1, 0.1))
	_sign(self, "SUPPLEMENTAL POWER", c + Vector3(-0.031, 0.3, 0), -90.0, 24, Color(0.1, 0.1, 0.1))
	_sign(self, "ON ↑   OFF ↓", c + Vector3(-0.058, -0.21, 0), -90.0, 22, Color(0.1, 0.1, 0.1))
	# the yellow label plate behind the text
	var pl := MeshKit.new()
	pl.box(c + Vector3(-0.02, 0.33, 0), Vector3(0.012, 0.13, 0.34), "paint", Color(0.95, 0.85, 0.3), 0.003)
	_mesh(self, pl.build(), Vector3.ZERO, LAYER_INT)
	_interact(c + Vector3(-0.08, 0.0, 0), "Supplemental power breaker 補助電源: disconnect / restore", "power_breaker", 0.2)
	set_breaker(true)


func set_breaker(on: bool) -> void:
	if breaker_handle:
		breaker_handle.rotation.z = 0.0 if on else BREAKER_OFF
	if breaker_lamp:
		breaker_lamp.set_instance_shader_parameter("tint", Color(0.25, 1.0, 0.35) if on else Color(1.0, 0.18, 0.1))


# --- lived in (VP004) -------------------------------------------------------------------
# One person has lived and worked here for months: their things, a little
# untidy, and the small motion of air and objects (AmbientMotion).

## Operation 001: the operating manual, a fat binder on the ROV desk.
func _manual_binder(at: Vector3) -> void:
	var k := MeshKit.new()
	k.box(at + Vector3(0, 0.035, 0), Vector3(0.24, 0.07, 0.31), "plastic", Color(0.1, 0.22, 0.4), 0.006, Basis(Vector3.UP, 0.25))
	k.box(at + Vector3(0.006, 0.035, 0.0), Vector3(0.235, 0.055, 0.3), "paper", Color(0.93, 0.92, 0.86), 0.002, Basis(Vector3.UP, 0.25))
	_mesh(self, k.build(), Vector3.ZERO, LAYER_INT)
	var lb := _sign(self, "OPERATING\nMANUAL", at + Vector3(0, 0.072, 0), 0.0, 26, Color(0.95, 0.95, 0.9))
	if lb:
		lb.rotation = Vector3(-PI * 0.5, 0.25, 0)
	_interact(at + Vector3(0, 0.05, 0), "Operating manual", "manual", 0.2)


func _pendulum(parent: Node3D, kind: String, pivot: Vector3, len_m: float, yaw: float, react := 1.0) -> Node3D:
	var n := _prop(parent, kind, pivot, rad_to_deg(yaw))
	pendulums.append({"node": n, "len": len_m, "react": react, "yaw": yaw})
	return n


static func _yaw_to(dir: Vector3) -> float:
	return rad_to_deg(atan2(dir.x, dir.z))


func _lived_in() -> void:
	# --- observation dome: a throw, a cushion and a book on the couch, a mug
	# in a clamp-on holder, the thermos, a sighting log, charms at the window
	var pc := Vector3(0, 0, BOW_Z)
	_prop(self, "couch_things", Vector3(0, 0.008, BOW_Z - 0.25), 0.0)
	var ca := 0.5
	var rp := pc + Vector3(cos(ca) * 0.95, 0.42, sin(ca) * 0.95)
	_prop(self, "rail_cup", rp, _yaw_to(-Vector3(cos(ca), 0, sin(ca))))
	_prop(self, "thermos", Vector3(0.43, 0.008, BOW_Z - 0.5), 20.0)
	var la := PI - 0.8
	_prop(self, "sightings", pc + Vector3(cos(la) * 0.95, 0.42, sin(la) * 0.95), _yaw_to(-Vector3(cos(la), 0, sin(la))))
	var lp := pc + Vector3(cos(PI - 0.3) * 0.95, 0.42, sin(PI - 0.3) * 0.95)
	_pendulum(self, "charm_whale", lp + Vector3(0.22, 0.62, 0.05) + Vector3(-0.035, -0.006, 0.0), 0.16, 0.6, 1.0)
	var ga := Vector3(-0.72, 1.97, BOW_Z - 0.2)
	var gb := Vector3(0.72, 1.97, BOW_Z - 0.2)
	var sag := 0.1
	var gk := MeshKit.new()
	gk.cable(ga, gb, sag, 0.0016, "fabric", Color(0.7, 0.6, 0.45), 20)
	for e in [ga, gb]:
		var out := Vector3(e.x, e.y - AXIS, 0).normalized()
		gk.box(e + out * 0.035, Vector3(0.025, 0.025, 0.03), "metal", RigProps.DARK, 0.004, Basis(Vector3.BACK, atan2(out.y, out.x) - PI * 0.5))
		gk.torus(e, Vector3.BACK, 0.006, 0.0018, "metal", RigProps.STEEL, 10, 4)
	_mesh(self, gk.build(), Vector3.ZERO, LAYER_INT)
	var kinds := ["charm_bell", "charm_shell", "charm_float", "charm_whale", "charm_key"]
	var lens := [0.12, 0.14, 0.26, 0.17, 0.24]
	for i in kinds.size():
		var t: float = [0.14, 0.31, 0.5, 0.68, 0.86][i]
		var pv: Vector3 = ga.lerp(gb, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0)
		_pendulum(self, kinds[i], pv, lens[i], 0.4 * i - 0.6, 1.2)
	# --- quarters: the bunny, slippers, a book face down, fairy lights,
	# the crates of letters and books, a hoodie on the frame, a water bottle
	_prop(self, "bunny", Vector3(-0.97, 0.705, -0.93), 72.0, Vector3.ZERO, LAYER_INT, -10.0)
	_prop(self, "slippers", Vector3(-0.3, 0.0, -1.25), 84.0)
	_prop(self, "open_book", Vector3(-0.78, 0.712, -1.65), 28.0)
	_prop(self, "crates", Vector3(-1.05, 0.0, -0.2), 90.0, Vector3(0.4, 0.62, 0.3))
	_prop(self, "hoodie", Vector3(-1.12, 1.56, FRAMES[1] - 0.1), 180.0)
	_prop(self, "bottle", Vector3(-0.46, 0.0, -0.62), 0.0)
	var fk := MeshKit.new()
	var hooks := [Vector3(-1.06, 1.82, -0.5), Vector3(-1.07, 1.84, -1.1), Vector3(-1.07, 1.84, -1.7), Vector3(-1.06, 1.82, -2.3)]
	for i in hooks.size() - 1:
		var a: Vector3 = hooks[i]
		var b: Vector3 = hooks[i + 1]
		fk.cable(a, b, 0.07, 0.0014, "rubber", Color(0.1, 0.1, 0.1), 16)
		for j in 6:
			var t := (j + 0.5) / 6.0
			var p := a.lerp(b, t) + Vector3(0, -0.07 * 4.0 * t * (1.0 - t) - 0.002, 0)
			fk.cyl(p, p + Vector3(0, -0.011, 0), 0.0042, "plastic", Color(0.12, 0.12, 0.12), 8)
			fk.sphere(p + Vector3(0, -0.019, 0), 0.0085, "glow", Color(1.0, 0.66, 0.3), 10)
	for h in hooks:
		fk.cyl(h, h + Vector3(-0.05, 0.03, 0), 0.003, "metal", RigProps.STEEL, 6)
	var fairy := _mesh(self, fk.build(), Vector3.ZERO, LAYER_INT)
	fairy.name = "FairyLights"
	fairy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	interior_lamps.append(fairy)
	var fl := _light(self, Vector3(-0.8, 1.6, -1.4), Color(1.0, 0.6, 0.3), 0.3, 2.2)
	fl.light_specular = 0.3
	# --- living: clip fan on the bulkhead, the hanging pothos it stirs, the
	# wall clock, the cassette deck and its tapes, a towel at the galley
	var fb := _prop(self, "fan_bracket", Vector3(0.86, 1.72, BULKHEAD_Z + 0.072), 0.0)
	var head := RigProps.spawn(fb, "fan_head", Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.11)), LAYER_INT)
	head.rotation = Vector3(0.22, -0.45, 0.0)
	var blades := RigProps.spawn(head, "fan_blades", Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0.035)), LAYER_INT)
	fans.append({"head": head, "blades": blades, "yaw0": -0.45, "sweep": 0.55})
	_sound("interior/vent_loop", Vector3(0.86, 1.72, BULKHEAD_Z + 0.25), -21.0, 0.6, 4.0)
	var pot := Vector3(0.78, 1.66, -1.55)
	_prop(self, "plant_hanger", pot, 20.0)
	var plant := _prop(self, "pothos", pot, 20.0)
	var pm := RigProps.mesh_of(plant)
	pm.set_instance_shader_parameter("sway", 0.6)
	swayers.append({"mi": pm})
	var clock := _prop(self, "clock", Vector3(-0.86, 1.62, BULKHEAD_Z + 0.07), 0.0)
	for i in 3:
		clock_hands.append(RigProps.spawn(clock, ["clock_hour", "clock_minute", "clock_second"][i], Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.034 + i * 0.002)), LAYER_INT))
	var bx := _prop(self, "boombox", Vector3(1.06, 0.775, -1.96), -90.0)
	for x in [-0.024, 0.024]:
		tape_reels.append(RigProps.spawn(bx, "tape_hub", Transform3D(Basis.IDENTITY, Vector3(x, 0.091, 0.0625)), LAYER_INT))
	tape_pos = bx.position + Vector3(0, 0.12, 0)
	_prop(self, "cassettes", Vector3(0.88, 0.775, -2.06), -76.0)
	_prop(self, "galley_towel", Vector3(1.28, 0, -0.55), -90.0)
	_interact(tape_pos, "Cassette deck: play / stop the tape", "tape", 0.22)
	# --- control and workshop: mugs, notes, a screwdriver, the pressure log;
	# a toolbox left open, gloves, a multimeter on leads, a rag, a note
	_prop(self, "desk_rov", Vector3(-1.27, 0, 4.2), 90.0)
	_prop(self, "desk_sys", Vector3(1.27, 0, 4.15), -90.0)
	_prop(self, "bench_clutter", Vector3(-1.29, 0, -3.7), 90.0)
	_ph(self, "metal_toolbox", RigProps.xf(Vector3(-0.5, 0.0, -3.17), 75.0))


# --- Poly Haven fittings ------------------------------------------------------------------
# CC0 models from the asset library (PropLibrary, assets/polyhaven/): the
# overhead ventilation duct, electrical fittings, coolant piping, safety
# equipment, light fittings and a few belongings. Each replaces a cruder
# procedural item or fills a believable gap; nothing here is decoration
# without a purpose.

## Place a library model (or one kit component) in `parent`'s frame.
func _ph(parent: Node3D, id: String, xf: Transform3D, part := "", layer := LAYER_INT) -> Node3D:
	var n: Node3D = PropLibrary.part(id, part, layer) if part != "" else PropLibrary.instance(id, layer)
	n.transform = xf * n.transform
	parent.add_child(n)
	return n


## Galvanised rectangular duct along the hull crown (starboard), built from
## the duct kit at 42 % scale (28 x 22 cm), with a supply register every
## 1.8 m on the inboard face.
func _vent_duct(z0: float, z1: float) -> void:
	const ID := "modular_airduct_rectangular_01"
	const S := 0.42
	const DUCT_TONE := Color(1.35, 1.35, 1.32)
	var phi := deg_to_rad(73.0)
	var c := _hull_pt(phi, 0.0, 0.15)
	var b := Basis(Vector3.BACK, phi - PI * 0.5).scaled(Vector3.ONE * S)
	var z := z0
	while z < z1 - 0.1:
		var piece := ID + "_tripple_01"
		var l := 1.8 * S
		if z + l > z1:
			piece = ID + "_single_01"
			l = 0.6 * S
		PropLibrary.retone(_ph(self, ID, Transform3D(b, Vector3(c.x, c.y, z)), piece), DUCT_TONE, 0.45)
		z += l
	# grilles closing both ends of the run (return air aft, supply at the bow)
	var gs := Basis.from_scale(Vector3(1.2, 1.22, 1.0))
	_ph(self, ID, Transform3D(b * Basis(Vector3.UP, PI) * gs, Vector3(c.x, c.y, z0)), ID + "_vent_02")
	_ph(self, ID, Transform3D(b * gs, Vector3(c.x, c.y, z)), ID + "_vent_02")
	var vz := z0 + 0.7
	while vz < z1 - 0.3:
		_ph(self, ID, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x, c.y, vz) + b * Vector3(0, -0.262, 0)), ID + "_vent_01")
		vz += 1.8


func _fittings() -> void:
	const PIPES := "modular_pipes"
	const CABLES := "modular_electric_cables"
	# --- control and living: light switches on the web frames, conduit up
	# into the cable runs
	for at in [[Vector3(1.27, 1.2, FRAMES[0] + 0.075), 0.0], [Vector3(1.27, 1.2, FRAMES[1] - 0.075), 180.0]]:
		_ph(self, CABLES, RigProps.xf(at[0], at[1]), "cable_lightswitch")
		_ph(self, CABLES, RigProps.xf(at[0] + Vector3(0, 0.136, 0), at[1]), "cable_straight_medium")
		_ph(self, CABLES, RigProps.xf(at[0] + Vector3(0, 0.343, 0), at[1]), "cable_straight_short")
	# --- manual fire alarm call points at the exits
	_ph(self, "fire_alarm", RigProps.xf(Vector3(-1.27, 1.32, FRAMES[0] + 0.075), 0.0))
	_ph(self, "fire_alarm", RigProps.xf(Vector3(-0.8, 1.35, BULKHEAD_Z - 0.075), 180.0))
	# --- wet lab: the compound microscope on the bench
	_ph(self, "industrial_microscope", RigProps.xf(Vector3(-0.93, 0.836, 2.05), 90.0))
	# --- living: a succulent on the galley counter, the operator's own
	# leather notebook on the fold table, the brass reading sconce in the bunk
	_ph(self, "potted_plant_04", RigProps.xf(Vector3(1.16, 0.859, -0.96), -30.0))
	_ph(self, "binder_notebook", RigProps.xf(Vector3(0.9, 0.775, -1.59), 6.0), "binder_notebook_closed")
	var sconce := _ph(self, "industrial_wall_sconce", RigProps.xf(Vector3(-1.275, 1.03, -0.8), 90.0))
	_lamp_light(sconce, "bulb", WARM, 0.3, 2.0, true)
	# --- engineering: isolator on the bulkhead, coolant lines with valves on
	# the aft bulkhead, an extinguisher by the door and the clamp-on work
	# lamp over the bench
	_ph(self, CABLES, RigProps.xf(Vector3(0.95, 1.45, BULKHEAD_Z - 0.075), 180.0), "cable_switch")
	_ph(self, CABLES, RigProps.xf(Vector3(0.95, 1.45, BULKHEAD_Z - 0.075), 180.0), "cable_straight_long")
	var wall := AFT_Z + 0.07
	var runs := [[1.1, ["pipe_40cm_metal", "pipe_valve_small_1_metal", "pipe_100cm_metal", "pipe_10cm_metal"]],
		[0.96, ["pipe_100cm_metal", "pipe_valve_small_2_metal", "pipe_60cm_metal"]]]
	for r in runs:
		var y := -0.02
		for piece in r[1]:
			_ph(self, PIPES, Transform3D(Basis.IDENTITY, Vector3(r[0], y, wall + 0.1)), piece)
			y += PropLibrary.part_aabb(PIPES, piece).size.y
		for sy in [0.25, 1.55]:
			_ph(self, PIPES, Transform3D(Basis.IDENTITY, Vector3(r[0], sy, wall)), "pipe_support_metal")
	_sign(self, "SW COOLING  ·  SUPPLY  |  RETURN", Vector3(1.03, 1.7, wall + 0.005), 0.0, 22, Color(0.15, 0.3, 0.55))
	_ph(self, "korean_fire_extinguisher_01", RigProps.xf(Vector3(1.0, 0.0, BULKHEAD_Z - 0.23), -90.0))
	var arm := _ph(self, "desk_lamp_arm_01", RigProps.xf(Vector3(-0.88, 0.885, -4.12), 180.0))
	work_lamp_mesh = PropLibrary.meshes(arm)[0]
	var bulb := PropLibrary.surface_named(work_lamp_mesh, "light")
	if bulb >= 0:
		PropLibrary.lamp(work_lamp_mesh, bulb, Color(1.0, 0.93, 0.82), 4.0)
		var head := work_lamp_mesh.global_transform * PropLibrary.surface_bounds(work_lamp_mesh, bulb).get_center()
		var spot := get_node("WorkLamp") as SpotLight3D
		spot.position = head + Vector3(0, -0.05, 0)
		spot.look_at(head + Vector3(-0.1, -1.0, 0.45), Vector3.FORWARD)
	# --- wet porch: the winch power board (beside the O002 logistics panel,
	# not behind it), a call point by the door
	var pa := -1.3
	var pd := Vector3(cos(pa), 0, sin(pa))
	var bay := get_node("WetPorch") as Node3D
	var pbox := _ph(bay, "power_box_01", RigProps.xf(pd * (BAY_R - 0.05) + Vector3(0, 1.25, 0), _yaw_to(-pd)))
	var door := pbox.find_child("power_box_01_door", true, false) as Node3D
	if door:
		door.basis = Basis.IDENTITY      # ships open; the door pivots on its hinge
	_ph(bay, CABLES, RigProps.xf(pd * (BAY_R - 0.012) + Vector3(0, 1.5, 0), _yaw_to(-pd)), "cable_double_alt_long")
	_sign(bay, "WINCH / ROV  DB-3  ·  440 V", pd * (BAY_R - 0.11) + Vector3(0, 1.56, 0), _yaw_to(-pd), 24, RigProps.BLACK)
	var aa := PI - 0.5
	var ad := Vector3(cos(aa), 0, sin(aa))
	_ph(bay, "fire_alarm", RigProps.xf(ad * (BAY_R - 0.005) + Vector3(0, 1.35, 0), _yaw_to(-ad)))


## Consolidated baseline: selective interior refinement from the completed
## library. Working kit where work happens, a few belongings where the
## operator lives; nothing blocks an interaction or a walkway.
##   engineering - the scanned bench vice, a tape measure, the oil can and
##                 the 6 V torch
##   wet lab     - the clipboard and the hand lens beside the samples
##   living      - the operator's spectacles and thermos on the fold table,
##                 long-life food on the galley counter, a pillow on the
##                 bunk, the alarm clock on the book crates
##   wet porch   - the life jacket on its hook and the rubber boots
func _refinements() -> void:
	# --- engineering: the scanned bench vice replaces the procedural one at
	# the bench's front edge; a tape measure on the bench, the oil can and
	# the 6 V torch on the deck below it
	var bench_y := 0.885
	_ph(self, "bench_vice_01", RigProps.xf(Vector3(-0.84, bench_y + 0.09, -3.15), 90.0))
	_ph(self, "measuring_tape_01", RigProps.xf(Vector3(-0.8, bench_y, -3.45), 40.0))
	_ph(self, "small_oil_can_01", RigProps.xf(Vector3(-0.8, 0.0, -3.98), -80.0))
	_ph(self, "pastic_torch_6v", RigProps.xf(Vector3(-0.62, 0.07, -3.62), 30.0))
	# --- wet lab: clipboard and hand lens at the bench's aft end
	_ph(self, "clipboard", RigProps.xf(Vector3(-1.02, 0.836, 1.0), 95.0))
	_ph(self, "magnifying_glass_01", RigProps.xf(Vector3(-0.86, 0.836, 1.22), 70.0, -90.0))
	# --- living
	_ph(self, "round_spectacles", RigProps.xf(Vector3(0.98, 0.775, -1.74), -60.0))
	_ph(self, "modified_thermos", RigProps.xf(Vector3(1.4, 0.775, -2.1), 15.0))
	_ph(self, "long_life_food", RigProps.xf(Vector3(1.22, 0.859, -0.8), -90.0), "long_life_food_beans")
	_ph(self, "long_life_food", RigProps.xf(Vector3(1.25, 0.859, -0.68), -80.0), "long_life_food_tomatoes")
	_ph(self, "throw_pillows_01", Transform3D(Basis(Vector3.UP, deg_to_rad(80.0)).scaled(Vector3.ONE * 0.75), Vector3(-1.12, 0.69, -2.05)), "throw_pillows_01_pillow02")
	_ph(self, "alarm_clock_01", RigProps.xf(Vector3(-0.98, 0.62, -0.3), 100.0))
	# --- wet porch: life jacket on a hook beside the diver hatch, boots below
	var bay := get_node("WetPorch") as Node3D
	var ja := 0.47
	var jd := Vector3(cos(ja), 0, sin(ja))
	var hook := jd * (BAY_R - 0.03) + Vector3(0, 1.62, 0)
	var hk := MeshKit.new()
	hk.cyl(hook, hook - jd * 0.08, 0.008, "metal", RigProps.STEEL, 8)
	_mesh(bay, hk.build(), Vector3.ZERO, LAYER_INT)
	_ph(bay, "life_jacket", RigProps.xf(jd * (BAY_R - 0.14) + Vector3(0, 1.12, 0), _yaw_to(-jd)))
	_ph(bay, "rubber_boots", RigProps.xf(jd * (BAY_R - 0.2) + Vector3(0, 0.0, 0) - jd.cross(Vector3.UP) * 0.06, _yaw_to(-jd) + 8.0), "rubber_boots_dirty_l")
	_ph(bay, "rubber_boots", RigProps.xf(jd * (BAY_R - 0.22) + jd.cross(Vector3.UP) * 0.08, _yaw_to(-jd) - 5.0), "rubber_boots_dirt_r")


## A library light fitting: its bulb glows with the interior lights and an
## OmniLight3D sits at the bulb.
func _lamp_light(n: Node3D, bulb_name: String, color: Color, energy: float, rng: float, shadow := false) -> void:
	for mi in PropLibrary.meshes(n):
		var s := PropLibrary.surface_named(mi, bulb_name)
		if s < 0:
			continue
		PropLibrary.lamp(mi, s, color)
		interior_lamps.append(mi)
		var p := mi.global_transform * PropLibrary.surface_bounds(mi, s).get_center()
		_light(self, p + Vector3(0, -0.06, 0), color, energy, rng, shadow)
		return


# --- starboard trunk and the wet porch ------------------------------------------------------

func _trunk() -> void:
	var x0 := 0.88
	var x1 := 1.9
	var zc := DOOR_Z
	var xc := (x0 + x1) * 0.5
	var c := Color(0.62, 0.64, 0.62)
	var k := MeshKit.new()
	# floor plate only between the hull deck and the porch deck, 2 mm lower:
	# it used to overlap both at exactly y = 0 (coplanar, flickering)
	var fx0 := sqrt(R * R - AXIS * AXIS) - 0.01
	var fx1 := BAY_C.x - BAY_R + 0.01
	k.box(Vector3((fx0 + fx1) * 0.5, -0.032, zc), Vector3(fx1 - fx0, 0.06, 0.94), "metal", Color(0.42, 0.44, 0.42), 0.004)
	k.box(Vector3(xc, -0.12, zc), Vector3(x1 - x0, 0.08, 1.14), "paint", c, 0.01)
	for s in [-1.0, 1.0]:
		k.box(Vector3(xc, 0.98, zc + s * 0.52), Vector3(x1 - x0, 2.08, 0.1), "paint", c, 0.02)
	k.box(Vector3(xc, 2.02, zc), Vector3(x1 - x0, 0.1, 1.14), "paint", c, 0.02)
	# coaming at the porch end: the door seat
	var cx := 1.8
	for s in [-1.0, 1.0]:
		k.box(Vector3(cx, 0.95, zc + s * 0.43), Vector3(0.12, 1.9, 0.08), "paint", Color(0.5, 0.52, 0.51), 0.02)
	k.box(Vector3(cx, 1.88, zc), Vector3(0.12, 0.12, 0.94), "paint", Color(0.5, 0.52, 0.51), 0.02)
	k.box(Vector3(cx, 0.06, zc), Vector3(0.12, 0.12, 0.94), "paint", Color(0.5, 0.52, 0.51), 0.02)
	k.box(Vector3(cx, 0.125, zc), Vector3(0.12, 0.01, 0.8), "label", RigProps.YELLOW, 0.0)
	k.box(Vector3(cx - 0.065, 1.4, zc - 0.43), Vector3(0.01, 0.2, 0.07), "label", RigProps.YELLOW, 0.0)
	_mesh(self, k.build(), Vector3.ZERO, LAYER_INT | LAYER_EXT)
	for s in [-1.0, 1.0]:
		_collide_box(Vector3(xc, 1.2, zc + s * 0.55), Vector3(x1 - x0 + 0.2, 2.4, 0.12))
	_collide_box(Vector3(xc, -0.1, zc), Vector3(x1 - x0 + 0.2, 0.2, 1.0))
	# the door: a thick steel leaf hinged at the porch end, dogs and handwheel
	airlock_door = Node3D.new()
	airlock_door.name = "PorchDoor"   # opens into the trunk (Main: _door_angle)
	airlock_door.position = Vector3(cx - 0.1, 0.0, zc + 0.39)
	add_child(airlock_door)
	var dk := MeshKit.new()
	var leaf := Color(0.56, 0.58, 0.56)
	dk.box(Vector3(0.0, 0.95, -0.39), Vector3(0.07, 1.72, 0.76), "paint", leaf, 0.03)
	dk.box(Vector3(-0.04, 0.95, -0.39), Vector3(0.02, 1.6, 0.66), "paint", leaf * Color(0.92, 0.92, 0.92), 0.01)
	for y in [0.3, 1.6]:
		dk.hinge(Vector3(0.0, y + 0.12, 0.0), Vector3(0.0, y - 0.12, 0.0), 0.02)
	for side in [-1.0, 1.0]:
		dk.torus(Vector3(side * 0.06, 1.05, -0.39), Vector3.RIGHT, 0.17, 0.014, "paint", RigProps.RED, 24, 8)
		dk.cyl(Vector3(side * 0.04, 1.05, -0.39), Vector3(side * 0.07, 1.05, -0.39), 0.03, "metal", RigProps.STEEL, 12)
		for i in 4:
			var a := i * PI * 0.5 + PI * 0.25
			dk.cyl(Vector3(side * 0.06, 1.05, -0.39), Vector3(side * 0.06, 1.05 + sin(a) * 0.17, -0.39 + cos(a) * 0.17), 0.007, "paint", RigProps.RED, 6)
	for p in [Vector3(-0.05, 0.25, -0.72), Vector3(-0.05, 1.65, -0.72), Vector3(-0.05, 0.95, -0.75), Vector3(-0.05, 1.65, -0.06), Vector3(-0.05, 0.25, -0.06)]:
		dk.box(p, Vector3(0.03, 0.08, 0.05), "metal", RigProps.STEEL, 0.006)
	dk.sphere(Vector3(-0.04, 1.45, -0.39), 0.04, "glass", Color.WHITE, 12)
	var door_d: Array = []
	RigProps.placard(dk, door_d, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.051, 0.62, -0.39)), Vector2(0.3, 0.06), "EQUALISE BEFORE OPENING", RigProps.YELLOW, RigProps.BLACK, 24)
	var dm := _mesh(airlock_door, dk.build(), Vector3.ZERO, LAYER_INT)
	dm.name = "Leaf"
	for dec in door_d:
		if dec[0] == "label":
			var l := Label3D.new()
			l.text = dec[1]
			l.transform = dec[2]
			l.font = RigProps.label_font()
			l.font_size = dec[3]
			l.pixel_size = 0.00045
			l.modulate = dec[4]
			l.outline_size = 0
			l.shaded = true
			l.double_sided = false
			l.layers = LAYER_INT
			airlock_door.add_child(l)
	var db := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(0.1, 1.8, 0.76)
	dcs.shape = dbox
	dcs.position = Vector3(0.0, 0.95, -0.39)
	db.add_child(dcs)
	airlock_door.add_child(db)
	_interact(Vector3(1.6, 1.1, zc), "Wet porch door", "airlock_door", 0.45)
	_sign(self, "WET PORCH  ·  ROV  ·  DIVER HATCH", Vector3(1.24, 2.1, zc), -90.0, 32)


func _wet_porch() -> void:
	var doors := [[PI, 0.47, 1.97]]
	var bay := Node3D.new()
	bay.name = "WetPorch"
	bay.position = BAY_C
	add_child(bay)
	_mesh(bay, Shapes.vwall(BAY_R, BAY_H, doors, true, _hull_in, 72), Vector3.ZERO, LAYER_INT)
	_mesh(bay, Shapes.vwall(BAY_R + 0.15, BAY_H + 0.1, doors, false, _hull_out, 72, -0.9), Vector3.ZERO, LAYER_EXT)
	_mesh(bay, Shapes.disc(BAY_R, 0.0, true, _deck, 0.78), Vector3.ZERO, LAYER_INT)
	_mesh(bay, Shapes.disc(BAY_R, BAY_H, false, _hull_in), Vector3.ZERO, LAYER_INT)
	_mesh(bay, Shapes.dome(BAY_R + 0.15, false, _hull_out, 48, 12), Vector3(0, BAY_H + 0.1, 0), LAYER_EXT, Basis.IDENTITY.scaled(Vector3(1.0, 0.35, 1.0)))
	_mesh(bay, Shapes.disc(BAY_R + 0.15, -0.9, false, _hull_out, 0.78), Vector3.ZERO, LAYER_EXT)
	var k := MeshKit.new()
	# moon pool: coaming, hazard edge, railing with a chained gate
	k.ring(Vector3(0, -0.9, 0), Vector3(0, 0.04, 0), 0.84, 0.06, "paint", Color(0.5, 0.52, 0.51), 40)
	k.torus(Vector3(0, 0.05, 0), Vector3.UP, 0.82, 0.045, "paint", RigProps.YELLOW, 40, 8)
	var ga := 0.5
	for h in [0.55, 1.0]:
		var rail := PackedVector3Array()
		for i in 25:
			var a := lerpf(PI + ga, PI + TAU - ga, i / 24.0)
			rail.append(Vector3(cos(a), 0, sin(a)) * 0.95 + Vector3(0, h, 0))
		k.tube(rail, 0.022, "paint", RigProps.YELLOW, 8)
	for i in 7:
		var a := lerpf(PI + ga, PI + TAU - ga, i / 6.0)
		k.cyl(Vector3(cos(a) * 0.95, 0.0, sin(a) * 0.95), Vector3(cos(a) * 0.95, 1.03, sin(a) * 0.95), 0.022, "paint", RigProps.YELLOW, 8)
	k.cable(Vector3(cos(PI + ga) * 0.95, 0.9, sin(PI + ga) * 0.95), Vector3(cos(PI - ga) * 0.95, 0.9, sin(PI - ga) * 0.95), 0.12, 0.007, "metal", RigProps.STEEL)
	# winch gantry under the ceiling
	for s in [-1.0, 1.0]:
		k.box(Vector3(0, BAY_H - 0.1, s * 0.35), Vector3(BAY_R * 2.0 - 0.1, 0.16, 0.1), "paint", RigProps.YELLOW, 0.012)
	# ring frame at the top of the wall
	var ring := PackedVector3Array()
	for i in 48:
		var a := TAU * i / 48.0
		ring.append(Vector3(cos(a) * (BAY_R - 0.06), BAY_H - 0.06, sin(a) * (BAY_R - 0.06)))
	k.tube(ring, 0.05, "paint", Color(0.5, 0.52, 0.51), 4, true)
	_mesh(bay, k.build(), Vector3.ZERO, LAYER_INT)
	var water := Shapes.disc(0.78, -0.5, true, _shader_mat("res://src/world/shaders/water.gdshader"), 0.0, 40)
	_mesh(bay, water, Vector3.ZERO, LAYER_INT | LAYER_EXT)
	_light(bay, Vector3(0, -0.9, 0), Color(0.3, 0.8, 0.9), 0.45, 2.2).name = "PoolGlow"
	# winch on the gantry; the light work-class ROV TETHYS on its tether
	var ws := 0.55
	_prop(bay, "winch", Vector3(0, BAY_H - 0.68, 0), 0.0, Vector3.ZERO, LAYER_INT, 0.0, ws)
	tether_top = Vector3(0.0, BAY_H - 0.68 + 0.22 * ws, 0.0)
	var rs := 0.62
	rov = Node3D.new()
	rov.name = "ROV"
	rov.position = Vector3(0, 0.12, 0)
	bay.add_child(rov)
	var rn := RigProps.spawn(rov, "rov", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rs), Vector3.ZERO), LAYER_INT)
	rov_lamps.append(RigProps.mesh_of(rn))
	rov_tether = Vector3(-0.3, 1.22, 0) * rs
	for z in [-0.42, 0.42]:
		var rl := SpotLight3D.new()
		rl.position = Vector3(0.95, 0.52, z) * rs
		rl.rotation = Vector3(0, -PI * 0.5, 0)
		rl.light_color = Color(0.9, 0.95, 1.0)
		rl.light_energy = 1.2
		rl.spot_range = 3.5
		rl.spot_angle = 32.0
		rl.light_cull_mask = LAYER_INT
		rl.light_volumetric_fog_energy = 0.0
		rl.visible = false
		rov.add_child(rl)
		rov_lamps.append(rl)
	tether = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.016
	cm.bottom_radius = 0.016
	cm.height = 1.0
	cm.radial_segments = 8
	cm.material = Mats.get_mat("rubber")
	tether.mesh = cm
	tether.layers = LAYER_INT
	tether.set_instance_shader_parameter("tint", RigProps.ORANGE)
	bay.add_child(tether)
	# diver gear, the outer diver hatch (east wall), lights
	var sa := -0.85
	_prop(bay, "dive_suit", Vector3(cos(sa), 0, sin(sa)) * 1.38, rad_to_deg(-sa - PI * 0.5), Vector3.ZERO, LAYER_INT, 0.0, 0.9)
	_collide_box(BAY_C + Vector3(cos(sa), 0, sin(sa)) * 1.4 + Vector3(0, 0.9, 0), Vector3(0.45, 1.8, 0.45))
	var ha := 0.85
	_prop(bay, "helmet", Vector3(cos(ha), 0, sin(ha)) * 1.48 + Vector3(0, 1.3, 0), rad_to_deg(-ha - PI * 0.5))
	var sh := MeshKit.new()
	sh.box(Vector3(cos(ha), 0, sin(ha)) * 1.5 + Vector3(0, 1.27, 0), Vector3(0.42, 0.03, 0.3), "metal", RigProps.STEEL, 0.004, Basis(Vector3.UP, -ha - PI * 0.5))
	_mesh(bay, sh.build(), Vector3.ZERO, LAYER_INT)
	var oh := _prop(bay, "pressure_hatch", Vector3(BAY_R - 0.07, 1.0, 0.0), -90.0, Vector3.ZERO, LAYER_INT, 0.0, 0.85)
	oh.name = "DiverHatch"
	_sign(bay, "DIVER HATCH  ·  SEALED BELOW 300 M", Vector3(BAY_R - 0.04, 1.75, 0.0), -90.0, 32, Color(0.55, 0.1, 0.05))
	_ph(bay, "korean_fire_extinguisher_01", RigProps.xf(Vector3(cos(2.35), 0, sin(2.35)) * 1.45, rad_to_deg(-2.35 - PI * 0.5)))
	for a in [0.75, -0.6, 2.5]:
		var p := Vector3(cos(a), 0, sin(a)) * (BAY_R - 0.06) + Vector3(0, 2.05, 0)
		var lm := _prop(bay, "bulkhead_light", p, rad_to_deg(-a - PI * 0.5), Vector3.ZERO, LAYER_INT, 0.0, 0.8)
		interior_lamps.append(RigProps.mesh_of(lm))
		_light(bay, p * 0.8 + Vector3(0, -0.15, 0), NEUTRAL, 0.55, 3.8, a == 0.75)
	_emergency(bay, Vector3(cos(-2.4), 0, sin(-2.4)) * (BAY_R - 0.06) + Vector3(0, 2.1, 0), rad_to_deg(2.4 - PI * 0.5))
	_sign(bay, "WET PORCH  ·  MOON POOL  ムーンプール", Vector3(cos(-2.6), 0, sin(-2.6)) * (BAY_R - 0.04) + Vector3(0, 1.75, 0), rad_to_deg(2.6 - PI * 0.5), 40)
	# collisions: floor around the pool, railing (gate chained), walls
	for s in [-1.0, 1.0]:
		_collide_box(BAY_C + Vector3(s * 1.3, -0.1, 0), Vector3(1.0, 0.2, 3.6))
		_collide_box(BAY_C + Vector3(0, -0.1, s * 1.3), Vector3(3.6, 0.2, 1.0))
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		_collide_box(BAY_C + Vector3(cos(a), 0, sin(a)) * 0.95 + Vector3(0, 0.6, 0), Vector3(0.08, 1.2, 0.44), Basis(Vector3.UP, -a))
	_wall_ring(BAY_C, BAY_R, BAY_H, [PI], 0.47)
	volumes.append({"a": BAY_C, "b": BAY_C + Vector3(0, BAY_H, 0), "r": BAY_R + 0.1})
	_launch_panel(bay)
	_logistics_panel(bay)
	_interact(BAY_C + Vector3(-0.3, 0.6, 0.0), "ROV and winch: inspect", "panel:rov", 0.5)
	_interact(BAY_C + Vector3(BAY_R - 0.2, 1.0, 0.0), "Diver hatch: suit up and dive (100 m site)", "airlock_cycle", 0.4)
	_sound("exterior/rov_loop", BAY_C + Vector3(0, 0.5, 0), -19.0, 1.2, 6.0)
	_sound("interior/pump_loop", BAY_C + Vector3(0, -0.5, 0), -16.0, 1.5, 6.0)
	_sound("interior/vent_loop", BAY_C + Vector3(0, 2.3, 0), -17.0, 1.5, 6.0)


# --- exterior: the vehicle ----------------------------------------------------------------

func _exterior() -> void:
	var ext := Node3D.new()
	ext.name = "Exterior"
	add_child(ext)
	# hemispherical aft end cap
	_mesh(ext, Shapes.dome(R_OUT, false, _hull_out, 48, 16), Vector3(0, AXIS, AFT_Z), LAYER_EXT, Basis(Vector3.RIGHT, -PI * 0.5))
	var k := MeshKit.new()
	var foam := Color(0.93, 0.5, 0.12)
	var frame := Color(0.3, 0.31, 0.32)
	# syntactic foam on saddles over the hull, banded, with padeyes
	var fz0 := -4.3
	var fz1 := 4.6
	k.box(Vector3(0, 2.8, (fz0 + fz1) * 0.5), Vector3(2.5, 0.68, fz1 - fz0), "paint", foam, 0.15)
	k.box(Vector3(0, 2.44, (fz0 + fz1) * 0.5), Vector3(2.1, 0.06, fz1 - fz0 - 0.2), "metal", Color(0.35, 0.35, 0.36), 0.01)
	var bz := fz0 + 0.5
	while bz < fz1 - 0.3:
		k.box(Vector3(0, 2.8, bz), Vector3(2.52, 0.7, 0.04), "metal", frame, 0.01)
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 0.85, 2.3, bz), Vector3(0.6, 0.26, 0.1), "paint", frame, 0.02, Basis(Vector3.BACK, s * 0.55))
		bz += 1.6
	for z in [fz0 + 0.3, fz1 - 0.3]:
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 0.9, 3.18, z), Vector3(0.06, 0.12, 0.18), "metal", RigProps.STEEL, 0.01)
			k.torus(Vector3(s * 0.9, 3.27, z), Vector3.RIGHT, 0.055, 0.016, "metal", RigProps.STEEL, 14, 6)
	# skid frame: longitudinals, cross members, saddles
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 1.45, -0.98, -0.2), Vector3(0.18, 0.22, 13.2), "paint", frame, 0.02)
	var cz := -6.6
	while cz <= 6.3:
		k.box(Vector3(0, -0.98, cz), Vector3(3.0, 0.16, 0.16), "paint", frame, 0.02)
		if cz > AFT_Z - 0.3 and cz < BOW_Z:
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.72, -0.72, cz), Vector3(0.14, 0.42, 0.14), "paint", frame, 0.02, Basis(Vector3.BACK, s * 0.5))
		cz += 1.45
	# outriggers to the landing legs
	for z in [-4.6, 4.6]:
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 2.1, -0.75, z), Vector3(1.3, 0.2, 0.22), "paint", frame, 0.02)
			k.box(Vector3(s * 2.75, 0.0, z), Vector3(0.18, 1.3, 0.18), "paint", frame, 0.02)
			k.box(Vector3(s * 2.1, -0.15, z), Vector3(1.4, 0.12, 0.12), "paint", frame, 0.02, Basis(Vector3.BACK, s * -0.55))
	# cable harnesses: penetrators to bays, floods and thrusters
	for p in [[Vector3(-1.3, -0.2, 2.6), Vector3(-2.35, -0.88, 3.0)], [Vector3(-1.3, -0.2, -2.6), Vector3(-2.35, -0.88, -2.9)], [Vector3(1.45, 0.2, 5.0), Vector3(1.85, -0.35, 5.85)], [Vector3(-1.45, 0.2, 5.0), Vector3(-1.85, -0.35, 5.85)], [Vector3(0.9, -0.1, -5.6), Vector3(1.45, -0.6, -6.6)], [Vector3(-0.9, -0.1, -5.6), Vector3(-1.45, -0.6, -6.6)]]:
		k.cable(p[0], p[1], 0.25, 0.03, "rubber", RigProps.BLACK)
		k.cable(p[0] + Vector3(0, 0.07, 0.04), p[1] + Vector3(0, 0.07, 0.04), 0.22, 0.022, "rubber", RigProps.ORANGE)
	# diver hatch exterior: handrails and a grating step
	var hx := BAY_C.x + BAY_R + 0.2
	for s in [-1.0, 1.0]:
		k.tube(MeshKit.bend([Vector3(hx - 0.1, -0.2, BAY_C.z + s * 0.7), Vector3(hx + 0.05, -0.2, BAY_C.z + s * 0.7), Vector3(hx + 0.05, 1.9, BAY_C.z + s * 0.7), Vector3(hx - 0.1, 1.9, BAY_C.z + s * 0.7)], 0.1), 0.025, "paint", RigProps.YELLOW, 8)
	k.box(Vector3(hx + 0.25, -0.45, BAY_C.z), Vector3(0.65, 0.05, 1.3), "metal", RigProps.GREY, 0.01)
	k.ring(Vector3(BAY_C.x + BAY_R + 0.12, 1.0, BAY_C.z), Vector3(BAY_C.x + BAY_R + 0.2, 1.0, BAY_C.z), 0.55, 0.1, "paint", Color(0.6, 0.62, 0.6), 32)
	k.cyl(Vector3(BAY_C.x + BAY_R + 0.12, 1.0, BAY_C.z), Vector3(BAY_C.x + BAY_R + 0.17, 1.0, BAY_C.z), 0.46, "paint", Color(0.6, 0.62, 0.6), 32, 0.01)
	# escape trunk through the foam over engineering
	var ez := -4.95
	k.cyl(Vector3(0, 2.3, ez), Vector3(0, 3.0, ez), 0.5, "paint", Color(0.78, 0.78, 0.75), 32, 0.04)
	k.cyl(Vector3(0, 3.0, ez), Vector3(0, 3.12, ez), 0.6, "paint", foam, 32, 0.04)
	k.torus(Vector3(0, 3.17, ez), Vector3(1, 0, 0), 0.2, 0.028, "paint", RigProps.RED, 20, 8)
	k.screws(RigProps._circle(Vector3.ZERO, 0.54, 16).map(func(p): return Vector3(p.x, 3.12, ez + p.y)), Vector3.UP, 0.018, "metal", RigProps.STEEL, true)
	_mesh(ext, k.build(), Vector3.ZERO, LAYER_EXT)
	for s in [-1.0, 1.0]:
		_sign(ext, "MRV-1  HALDANE", Vector3(s * 1.26, 2.8, 0.6), s * 90.0, 220, Color(0.08, 0.08, 0.08), LAYER_EXT, 0.0018)
	# landing legs (hip at y -0.65, pads on the sea floor), thrusters
	for z in [-4.6, 4.6]:
		for s in [-1.0, 1.0]:
			_prop(ext, "landing_leg", Vector3(s * 2.75, -0.65, z), 0.0 if s > 0 else 180.0, Vector3.ZERO, LAYER_EXT)
			_prop(ext, "thruster", Vector3(s * 3.1, 0.15, z + (0.62 if z > 0 else -0.62)), 0.0, Vector3.ZERO, LAYER_EXT, -90.0, 0.8)
	for s in [-1.0, 1.0]:
		_prop(ext, "thruster", Vector3(s * 1.45, -0.55, -6.9), 180.0, Vector3.ZERO, LAYER_EXT, 0.0, 0.85)
	_prop(ext, "sonar_head", Vector3(0, -1.0, BOW_Z + 1.05), 0.0, Vector3.ZERO, LAYER_EXT)   # clear of the lower shutter
	_prop(ext, "comms_mast", Vector3(0.7, 3.14, -3.6), 0.0, Vector3.ZERO, LAYER_EXT)
	# standard module bays on the skid: three port, one starboard
	_prop(ext, "bay_plate", Vector3(-2.35, -0.98, 2.8), 90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "module_sampler", Vector3(-2.35, -0.93, 2.8), 90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "bay_plate", Vector3(-2.35, -0.98, 0.0), 90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "bay_plate", Vector3(-2.35, -0.98, -2.8), 90.0, Vector3.ZERO, LAYER_EXT)
	_prop(ext, "module_battery", Vector3(-2.35, -0.93, -2.8), 90.0, Vector3.ZERO, LAYER_EXT, 0.0, 0.85)
	_prop(ext, "bay_plate", Vector3(2.35, -0.98, -2.9), -90.0, Vector3.ZERO, LAYER_EXT)
	_sign(ext, "MODULE BAY 2  ·  FREE", Vector3(-3.0, -0.55, 0.0), -90.0, 90, Color(0.9, 0.9, 0.85), LAYER_EXT, 0.0012)
	_sign(ext, "MODULE BAY 4  ·  TRANSPORT DOCK  輸送", Vector3(2.6, -0.2, -1.2), 90.0, 90, Color(0.9, 0.9, 0.85), LAYER_EXT, 0.0012)
	_prop(ext, "dock_frame", BAY_C + Vector3(0, -1.0, 0), 0.0, Vector3.ZERO, LAYER_EXT, 0.0, 0.6)
	# pan-tilt floodlights: [position, aim, shadow, range]
	var floods := [
		[Vector3(-1.85, -0.5, BOW_Z + 0.3), Vector3(-7.0, -2.2, 24.0), true, 32.0, 3.0],
		[Vector3(1.85, -0.5, BOW_Z + 0.3), Vector3(7.0, -2.2, 24.0), true, 32.0, 3.0],
		[Vector3(0.0, 3.3, 3.8), Vector3(0.0, -2.2, 26.0), false, 32.0, 1.5],
		[Vector3(-2.75, 0.8, 4.6), Vector3(-12.0, -2.2, 12.0), true, 28.0],
		[Vector3(2.75, 0.8, 4.6), Vector3(12.0, -2.2, 12.0), false, 28.0],
		[Vector3(-2.75, 0.8, -4.6), Vector3(-12.0, -2.2, -12.0), false, 28.0],
		[Vector3(2.75, 0.8, -4.6), Vector3(12.0, -2.2, -12.0), true, 28.0],
		[BAY_C + Vector3(0.7, BAY_H + 0.72, 0.0), BAY_C + Vector3(10.0, -2.2, 0.0), false, 26.0],
		[Vector3(-0.7, 3.3, -4.0), Vector3(0.0, -2.2, -16.0), false, 26.0],
	]
	for f in floods:
		_flood(ext, f[0], f[1], f[2], f[3], f[4] if f.size() > 4 else 5.0)
	# hull wash lights: show the vehicle's own form
	for w in [[Vector3(-5.0, 2.5, 4.0), Vector3(-0.5, 1.5, 2.0)], [Vector3(5.5, 2.5, -4.0), Vector3(0.5, 1.5, -2.0)], [Vector3(8.0, 2.5, 3.5), BAY_C + Vector3(0, 1.2, 0)]]:
		var sl := SpotLight3D.new()
		ext.add_child(sl)
		sl.look_at_from_position(w[0], w[1], Vector3.UP)
		sl.light_color = Color(0.8, 0.9, 1.0)
		sl.light_energy = 3.0
		sl.spot_range = 12.0
		sl.spot_angle = 40.0
		sl.light_volumetric_fog_energy = 0.6
		sl.light_cull_mask = LAYER_EXT
		flood_lights.append(sl)
	# strobe on the comms mast and a battery beacon aft (always on)
	for bp in [Vector3(0.7, 5.25, -3.6), Vector3(0.0, 3.25, -4.25)]:
		var bl := OmniLight3D.new()
		bl.position = bp
		bl.light_color = Color(1.0, 0.95, 0.9) if bp.y > 5.0 else Color(1.0, 0.5, 0.2)
		bl.light_energy = 0.7
		bl.omni_range = 2.5
		bl.light_volumetric_fog_energy = 2.0
		bl.light_cull_mask = LAYER_EXT
		ext.add_child(bl)
	_sound("exterior/floodlight_loop", Vector3(0.0, 0.2, BOW_Z + 0.4), -14.0, 2.0, 10.0, "Exterior")
	_exterior_detail(ext)


## Consolidated baseline: engineering detail on the outer skin and the skid,
## all within the existing silhouette - circumferential and longitudinal
## weld seams, bolted access panels, hydraulic rams on the landing legs,
## the HP air and ballast lines in clamps, cables in protective conduit,
## thruster guards and mounts, sacrificial anodes and stencilled markings.
## Painted and maintained: no rust beyond what the hull shader already
## shows at the seams.
func _exterior_detail(ext: Node3D) -> void:
	var k := MeshKit.new()
	var weld := Color(0.62, 0.62, 0.6)
	var paint := Color(0.78, 0.78, 0.76)
	var frame := Color(0.3, 0.31, 0.32)
	var pipe := Color(0.55, 0.57, 0.56)
	# circumferential welds where the hull courses join (the lower arc; the
	# upper half is under the foam saddles)
	for z in [AFT_Z + 0.02, -4.1, BULKHEAD_Z, -1.3, FRAMES[1], FRAMES[0], 4.4, LOCK_A, LOCK_B]:
		k.tube(_hull_arc(z, -PI * 0.92, -PI * 0.08), 0.007, "metal", weld, 5)
	# longitudinal welds along each side
	for sx in [-1.0, 1.0]:
		var wy := AXIS - 0.35
		var wx := sqrt(R_OUT * R_OUT - 0.35 * 0.35) + 0.004
		k.cyl(Vector3(sx * wx, wy, AFT_Z + 0.05), Vector3(sx * wx, wy, LOCK_A - 0.1), 0.006, "metal", weld, 5, 0.0)
	# bolted access panels: [side, height, station, label]
	for ap in [[-1.0, 0.9, -1.8, "J-BOX 2"], [-1.0, 0.75, 1.0, "J-BOX 1"], [1.0, 0.95, -4.3, "SERVICE"], [1.0, 1.0, 3.9, "SENSORS"]]:
		var sx: float = ap[0]
		var dy: float = ap[1] - AXIS
		var n := Vector3(sx * sqrt(maxf(1.0 - dy * dy / (R_OUT * R_OUT), 0.0)), dy / R_OUT, 0).normalized()
		var c := Vector3(0, AXIS, ap[2]) + n * (R_OUT + 0.012)
		var pb := Basis.looking_at(-n, Vector3.UP)
		k.box(c, Vector3(0.46, 0.34, 0.02), "paint", paint, 0.006, pb)
		var pts := []
		for i in 6:
			var u := -0.2 + i * 0.08
			pts.append(c + pb * Vector3(u, 0.15, 0.012))
			pts.append(c + pb * Vector3(u, -0.15, 0.012))
		for v in [-0.07, 0.07]:
			pts.append(c + pb * Vector3(-0.21, v, 0.012))
			pts.append(c + pb * Vector3(0.21, v, 0.012))
		k.screws(pts, n, 0.009, "metal", RigProps.STEEL, true)
		_sign(ext, String(ap[3]), c + n * 0.016, sx * 90.0, 70, Color(0.12, 0.12, 0.12), LAYER_EXT, 0.0012)
	# HP air (yellow) and ballast (grey) lines along the port side, clamped
	for line in [[AXIS - 0.62, RigProps.YELLOW, 0.022], [AXIS - 0.74, pipe, 0.03]]:
		var y: float = line[0]
		var off := sqrt(maxf(R_OUT * R_OUT - (y - AXIS) * (y - AXIS), 0.0)) + 0.06
		k.cyl(Vector3(-off, y, -4.9), Vector3(-off, y, 4.9), line[2], "paint", line[1], 10, 0.0)
		var z := -4.6
		while z < 4.7:
			k.box(Vector3(-off + 0.02, y, z), Vector3(0.1, line[2] * 2.0 + 0.03, 0.05), "metal", RigProps.STEEL, 0.004)
			z += 0.9
	_sign(ext, "HP AIR 200 BAR", Vector3(-sqrt(R_OUT * R_OUT - 0.62 * 0.62) - 0.09, AXIS - 0.53, -0.6), -90.0, 60, Color(0.1, 0.1, 0.1), LAYER_EXT, 0.0012)
	# cable harness conduits on the skid longitudinals, clamped
	for sx in [-1.0, 1.0]:
		k.box(Vector3(sx * 1.45, -0.83, -0.2), Vector3(0.12, 0.08, 12.6), "plastic", Color(0.12, 0.12, 0.12), 0.02)
		var cz := -6.2
		while cz < 6.0:
			k.box(Vector3(sx * 1.45, -0.83, cz), Vector3(0.15, 0.1, 0.04), "metal", RigProps.STEEL, 0.004)
			cz += 0.75
	# landing legs: hydraulic levelling rams from the outrigger to the leg
	# with their hoses; thruster mounting brackets and guard grilles
	for z in [-4.6, 4.6]:
		for sx in [-1.0, 1.0]:
			var off_z: float = 0.2 * signf(z)
			var a := Vector3(sx * 1.75, -0.62, z + off_z)
			var b := Vector3(sx * 2.62, -0.25, z + off_z)
			var mid := a.lerp(b, 0.55)
			k.cyl(a, mid, 0.055, "paint", RigProps.YELLOW, 14, 0.008)
			k.cyl(mid, b, 0.028, "metal", Color(0.85, 0.86, 0.87), 12, 0.004)
			for e in [a, b]:
				k.sphere(e, 0.045, "metal", RigProps.STEEL, 10)
			k.cable(a + Vector3(0, 0.07, 0), Vector3(sx * 1.45, -0.72, z), 0.08, 0.012, "rubber", RigProps.BLACK)
			var tz: float = z + (0.62 if z > 0 else -0.62)
			k.box(Vector3(sx * 2.92, 0.15, (z + tz) * 0.5), Vector3(0.1, 0.1, absf(tz - z)), "paint", frame, 0.01)
			k.ring(Vector3(sx * 3.1, 0.42, tz), Vector3(sx * 3.1, 0.47, tz), 0.26, 0.015, "metal", RigProps.STEEL, 20)
			for i in 4:
				k.box(Vector3(sx * 3.1, 0.445, tz), Vector3(0.5, 0.012, 0.012), "metal", RigProps.STEEL, 0.0, Basis(Vector3.UP, i * PI * 0.25))
	# sacrificial zinc anodes under the skid cross members
	var az := -5.15
	while az <= 6.0:
		for sx in [-1.0, 1.0]:
			k.box(Vector3(sx * 1.0, -1.1, az), Vector3(0.22, 0.06, 0.09), "metal", Color(0.6, 0.62, 0.64), 0.012)
		az += 2.9
	_mesh(ext, k.build(), Vector3.ZERO, LAYER_EXT)
	# stencils: lifting points at the padeyes, no-step on the foam
	for z in [-4.0, 4.3]:
		for sx in [-1.0, 1.0]:
			_sign(ext, "LIFT", Vector3(sx * 1.265, 3.0, z), sx * 90.0, 80, Color(0.1, 0.1, 0.1), LAYER_EXT, 0.0012)
	for z in [-2.6, 2.2]:
		var ns := _sign(ext, "NO STEP  踏むな", Vector3(0, 3.145, z), 0.0, 90, Color(0.12, 0.12, 0.12), LAYER_EXT, 0.0012)
		ns.rotation_degrees = Vector3(-90, 0, 0)


## Points on the outer skin at station `z` between angles a0 and a1
## (0 = +X, measured about the hull axis).
func _hull_arc(z: float, a0: float, a1: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 25:
		var a := lerpf(a0, a1, i / 24.0)
		pts.append(Vector3(cos(a) * (R_OUT + 0.004), AXIS + sin(a) * (R_OUT + 0.004), z))
	return pts


## A pan-tilt floodlight; `fog` = volumetric scattering (lower for the
## floods beside the viewport, whose beams pass right in front of it).
func _flood(parent: Node3D, pos: Vector3, target: Vector3, shadow: bool, rng: float, fog: float = 5.0) -> void:
	var dir := (target - pos).normalized()
	var n := RigProps.spawn(parent, "floodlight", Transform3D.IDENTITY, LAYER_EXT)
	n.look_at_from_position(pos, pos - dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD)
	n.scale = Vector3.ONE * 0.85
	flood_lamps.append(RigProps.mesh_of(n))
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
	l.light_volumetric_fog_energy = fog
	l.light_specular = 0.4
	l.light_cull_mask = LAYER_EXT
	flood_lights.append(l)


# --- Operation 001: keeping the ROV and the diver outside the rig ---------------------

## Push a sphere (centre p, radius rad) out of the rig's exterior: pressure
## hull and viewport (capsule), wet porch (cylinder down to its floor), the
## frame under the hull and the landing legs. Coarse on purpose.
static func push_out(p: Vector3, rad: float) -> Vector3:
	for _i in 2:
		# hull capsule
		var a := Vector3(0, AXIS, AFT_Z)
		var b := Vector3(0, AXIS, BOW_Z)
		var t := clampf((p.z - a.z) / (b.z - a.z), 0.0, 1.0)
		var c := a.lerp(b, t)
		var r := R_OUT + 0.3 + rad
		if p.distance_to(c) < r:
			p = c + (p - c).normalized() * r
		# wet porch
		var h := Vector2(p.x - BAY_C.x, p.z - BAY_C.z)
		var br := BAY_R + 0.2 + rad
		var bottom := -0.95 - rad
		if h.length() < br and p.y > bottom and p.y < BAY_H + 0.6 + rad:
			var radial := br - h.length()
			var down := p.y - bottom
			if down < radial:
				p.y = bottom
			else:
				h = h.normalized() * br if h.length() > 0.001 else Vector2(br, 0)
				p.x = BAY_C.x + h.x
				p.z = BAY_C.z + h.y
		# frame and skid under the hull
		var lo := Vector3(-2.9 - rad, -1.05 - rad, AFT_Z - 0.9 - rad)
		var hi := Vector3(2.9 + rad, AXIS, BOW_Z + 0.6 + rad)
		if p.x > lo.x and p.x < hi.x and p.y > lo.y and p.y < hi.y and p.z > lo.z and p.z < hi.z:
			var pushes := [p.y - lo.y, hi.x - p.x, p.x - lo.x, hi.z - p.z, p.z - lo.z]
			var m: float = pushes.min()
			match pushes.find(m):
				0: p.y = lo.y
				1: p.x = hi.x
				2: p.x = lo.x
				3: p.z = hi.z
				4: p.z = lo.z
		# landing legs
		for z in [-4.6, 4.6]:
			for s in [-1.0, 1.0]:
				var lg := Vector2(p.x - s * 2.75, p.z - z)
				if lg.length() < 0.35 + rad and p.y < 0.0:
					lg = lg.normalized() * (0.35 + rad) if lg.length() > 0.001 else Vector2(0.35 + rad, 0)
					p.x = s * 2.75 + lg.x
					p.z = z + lg.y
	return p
