class_name Props
extends RefCounted
## The station's prop kit: every piece of equipment and furniture is a
## VoxModel (sharp voxels for industrial geometry, selectively smoothed shapes
## for curved machinery, cushions and vessels). Meshes are built once per
## kind and shared (Props.mesh(kind)). Local frame: front +Z, floor y = 0.

const CREAM := Color(0.80, 0.77, 0.68)
const BEIGE := Color(0.68, 0.64, 0.55)
const GREY := Color(0.46, 0.48, 0.47)
const DARK := Color(0.16, 0.17, 0.18)
const BLACK := Color(0.06, 0.06, 0.065)
const GREEN := Color(0.37, 0.44, 0.39)
const BLUE := Color(0.22, 0.30, 0.40)
const YELLOW := Color(0.88, 0.66, 0.12)
const ORANGE := Color(0.90, 0.42, 0.10)
const RED := Color(0.70, 0.10, 0.07)
const STEEL := Color(0.62, 0.63, 0.64)
const DSTEEL := Color(0.30, 0.31, 0.32)
const WOOD := Color(0.50, 0.34, 0.20)
const FABRIC := Color(0.24, 0.30, 0.40)
const BROWN := Color(0.40, 0.27, 0.18)
const PAPER := Color(0.86, 0.84, 0.78)
const LED_G := Color(0.2, 1.0, 0.35)
const LED_R := Color(1.0, 0.18, 0.1)
const LED_A := Color(1.0, 0.65, 0.1)
const LED_B := Color(0.3, 0.6, 1.0)

static var _cache := {}


static func mesh(kind: String) -> ArrayMesh:
	if _cache.has(kind):
		return _cache[kind]
	var m: ArrayMesh = (Props as Script).call("_" + kind)
	_cache[kind] = m
	return m


## A MeshInstance3D of a prop under parent at xform.
static func place(parent: Node3D, kind: String, xform: Transform3D, layer: int = 2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(kind)
	mi.transform = xform
	mi.layers = layer
	mi.name = kind.capitalize().replace(" ", "")
	parent.add_child(mi)
	return mi


static func xf(pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * s), pos)


# --- control room -----------------------------------------------------------

static func _console() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.8, 1.5, 0.9))
	m.box(Vector3(-0.9, 0, -0.45), Vector3(0.9, 0.08, 0.35), BLACK)               # plinth
	m.box(Vector3(-0.9, 0.08, -0.45), Vector3(0.9, 0.74, 0.3), BEIGE)              # cabinet
	m.box(Vector3(-0.9, 0.74, -0.45), Vector3(0.9, 0.8, 0.45), GREY)               # desk top
	m.box(Vector3(-0.88, 0.1, 0.3), Vector3(0.88, 0.7, 0.31), DARK)                # kick recess shadow
	for x in [-0.6, 0.0, 0.6]:
		m.box(Vector3(x - 0.27, 0.14, 0.31), Vector3(x + 0.27, 0.68, 0.33), BEIGE)  # access doors
		m.cbox(Vector3(x + 0.2, 0.42, 0.34), Vector3(0.04, 0.12, 0.03), STEEL, Vox.METAL)
	m.box(Vector3(-0.9, 0.8, -0.45), Vector3(0.9, 1.42, -0.25), GREY)              # riser
	m.box(Vector3(-0.9, 1.42, -0.45), Vector3(0.9, 1.48, -0.1), DARK)              # hood
	m.box(Vector3(-0.86, 0.84, -0.25), Vector3(0.86, 1.38, -0.23), DARK)           # riser face
	# switch rows and indicator lamps along the riser
	m.leds(-0.8, -0.12, 1.32, -0.22, [LED_G, LED_G, LED_A, LED_G, LED_R], 0.06, 0.03)
	m.leds(0.12, 0.8, 1.32, -0.22, [LED_B, LED_G, LED_G, LED_A], 0.06, 0.03)
	for i in 10:
		m.cbox(Vector3(-0.78 + i * 0.07, 0.9, -0.21), Vector3(0.025, 0.05, 0.04), STEEL, Vox.METAL)
		m.cbox(Vector3(0.15 + i * 0.07, 0.9, -0.21), Vector3(0.025, 0.05, 0.04), BLACK)
	# round dial gauges (smooth bezels)
	for x in [-0.55, -0.3, 0.3, 0.55]:
		m.cylinder(Vector3(x, 1.07, -0.24), Vector3(x, 1.07, -0.19), 0.075, BLACK, Vox.K_METAL, 0.012)
		m.cylinder(Vector3(x, 1.07, -0.2), Vector3(x, 1.07, -0.185), 0.06, PAPER, Vox.K_GLOW)
	# keyboard, trackball, logbook on the desk
	m.box(Vector3(-0.3, 0.8, 0.05), Vector3(0.3, 0.83, 0.25), DARK)
	for r in 4:
		for k in 14:
			m.cbox(Vector3(-0.27 + k * 0.04, 0.84, 0.08 + r * 0.045), Vector3(0.03, 0.02, 0.03), BEIGE if (k + r) % 5 else Color(0.6, 0.5, 0.35))
	m.sphere(Vector3(0.45, 0.83, 0.15), 0.035, Color(0.1, 0.1, 0.12), Vox.K_METAL)
	m.box(Vector3(-0.75, 0.8, 0.05), Vector3(-0.45, 0.82, 0.3), Color(0.15, 0.25, 0.18))
	m.box(Vector3(-0.73, 0.82, 0.07), Vector3(-0.47, 0.83, 0.28), PAPER)
	m.capsule(Vector3(-0.42, 0.83, 0.12), Vector3(-0.36, 0.83, 0.26), 0.008, RED)
	return m.build()


## Monitor housing (CRT-era, deep). The screen quad is added by the caller
## at local (0, 0.22, 0.17), 0.36 x 0.27.
static func _monitor() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.48, 0.44, 0.46))
	m.box(Vector3(-0.24, 0.04, -0.2), Vector3(0.24, 0.42, 0.16), Color(0.72, 0.69, 0.6))
	m.box(Vector3(-0.2, 0.08, 0.16), Vector3(0.2, 0.38, 0.18), Color(0.72, 0.69, 0.6))
	m.carve(Vector3(-0.19, 0.09, 0.17), Vector3(0.19, 0.37, 0.18))
	m.box(Vector3(-0.19, 0.09, 0.14), Vector3(0.19, 0.37, 0.16), BLACK, Vox.GLASS)
	m.box(Vector3(-0.15, 0.0, -0.12), Vector3(0.15, 0.04, 0.1), DARK)
	m.box(Vector3(-0.2, 0.08, -0.23), Vector3(0.2, 0.36, -0.2), Color(0.6, 0.58, 0.5))
	m.leds(0.14, 0.14, 0.06, 0.17, [LED_G], 0.05, 0.02)
	for i in 6:
		m.cbox(Vector3(-0.15 + i * 0.06, 0.4, -0.05), Vector3(0.035, 0.02, 0.2), DARK)
	return m.build()


static func _rack() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.64, 2.0, 0.64))
	m.box(Vector3(-0.32, 0, -0.32), Vector3(0.32, 1.95, 0.28), DARK)
	m.box(Vector3(-0.3, 0.02, 0.28), Vector3(0.3, 1.93, 0.3), Color(0.24, 0.25, 0.26))
	var y := 0.1
	var units := [0.25, 0.12, 0.35, 0.12, 0.2, 0.3, 0.12, 0.2]
	var idx := 0
	for h in units:
		var face := BEIGE if idx % 3 == 0 else (GREY if idx % 3 == 1 else Color(0.3, 0.32, 0.33))
		m.box(Vector3(-0.29, y, 0.29), Vector3(0.29, y + h - 0.015, 0.31), face)
		m.leds(-0.24, -0.02, y + h - 0.05, 0.315, [LED_G, LED_A, LED_G, LED_R, LED_G], 0.04, 0.02)
		if h >= 0.3:
			# tape transport: two reels (smooth discs) behind a window
			m.cylinder(Vector3(-0.12, y + h * 0.5, 0.3), Vector3(-0.12, y + h * 0.5, 0.33), 0.1, Color(0.2, 0.2, 0.22), Vox.K_METAL)
			m.cylinder(Vector3(0.14, y + h * 0.5, 0.3), Vector3(0.14, y + h * 0.5, 0.33), 0.1, Color(0.2, 0.2, 0.22), Vox.K_METAL)
			m.cylinder(Vector3(-0.12, y + h * 0.5, 0.32), Vector3(-0.12, y + h * 0.5, 0.34), 0.03, STEEL, Vox.K_METAL)
			m.cylinder(Vector3(0.14, y + h * 0.5, 0.32), Vector3(0.14, y + h * 0.5, 0.34), 0.03, STEEL, Vox.K_METAL)
		else:
			for k in 5:
				m.cbox(Vector3(0.06 + k * 0.045, y + h * 0.5, 0.315), Vector3(0.025, h * 0.4, 0.02), BLACK)
		y += h
		idx += 1
	return m.build()


static func _chair() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.7, 1.1, 0.7), 0.035)
	for a in 5:
		var d := Vector3(sin(a * TAU / 5.0), 0, cos(a * TAU / 5.0))
		m.capsule(Vector3(0, 0.08, 0), d * 0.3 + Vector3(0, 0.05, 0), 0.025, DARK, Vox.K_METAL)
		m.sphere(d * 0.3 + Vector3(0, 0.035, 0), 0.035, BLACK, Vox.K_RUBBER)
	m.cylinder(Vector3(0, 0.08, 0), Vector3(0, 0.42, 0), 0.03, STEEL, Vox.K_METAL)
	m.rbox(Vector3(0, 0.47, 0.02), Vector3(0.24, 0.05, 0.23), 0.045, FABRIC, Vox.K_RUBBER)
	m.rbox(Vector3(0, 0.78, -0.2), Vector3(0.22, 0.22, 0.045), 0.045, FABRIC, Vox.K_RUBBER, Basis(Vector3.RIGHT, -0.15))
	m.capsule(Vector3(0, 0.45, -0.15), Vector3(0, 0.6, -0.22), 0.02, DARK, Vox.K_METAL)
	for s in [-1.0, 1.0]:
		m.capsule(Vector3(s * 0.25, 0.5, -0.1), Vector3(s * 0.25, 0.62, -0.05), 0.018, DARK, Vox.K_METAL)
		m.capsule(Vector3(s * 0.25, 0.62, -0.12), Vector3(s * 0.25, 0.62, 0.15), 0.025, BLACK, Vox.K_RUBBER)
	return m.build()


static func _radio() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.6, 0.5, 0.45))
	m.box(Vector3(-0.28, 0, -0.2), Vector3(0.28, 0.24, 0.18), Color(0.28, 0.3, 0.27))
	m.box(Vector3(-0.27, 0.02, 0.18), Vector3(0.27, 0.22, 0.19), Color(0.2, 0.21, 0.2))
	m.box(Vector3(-0.24, 0.12, 0.19), Vector3(-0.02, 0.19, 0.2), Color(0.9, 0.55, 0.15), Vox.LED)  # frequency window
	for i in 4:
		m.cylinder(Vector3(0.04 + i * 0.06, 0.08, 0.19), Vector3(0.04 + i * 0.06, 0.08, 0.22), 0.022, BLACK, Vox.K_METAL)
	m.leds(-0.22, -0.06, 0.06, 0.195, [LED_G, LED_R, LED_A], 0.05, 0.02)
	m.capsule(Vector3(0.2, 0.24, -0.1), Vector3(0.2, 0.46, -0.12), 0.008, DSTEEL, Vox.K_METAL)  # antenna lead
	# handset on its hook (smooth)
	m.capsule(Vector3(-0.32, 0.12, 0.05), Vector3(-0.32, 0.3, 0.05), 0.025, BLACK, Vox.K_RUBBER)
	m.sphere(Vector3(-0.32, 0.12, 0.07), 0.035, BLACK, Vox.K_RUBBER)
	m.sphere(Vector3(-0.32, 0.31, 0.07), 0.035, BLACK, Vox.K_RUBBER)
	return m.build()


# --- living quarters --------------------------------------------------------

static func _bunk() -> ArrayMesh:
	var m := VoxModel.new(Vector3(2.0, 0.9, 0.95))
	m.box(Vector3(-1.0, 0.0, -0.45), Vector3(1.0, 0.36, 0.45), Color(0.4, 0.42, 0.4))
	m.box(Vector3(-0.95, 0.05, 0.45), Vector3(-0.05, 0.31, 0.46), Color(0.34, 0.36, 0.34))  # drawers
	m.box(Vector3(0.05, 0.05, 0.45), Vector3(0.95, 0.31, 0.46), Color(0.34, 0.36, 0.34))
	m.cbox(Vector3(-0.5, 0.2, 0.47), Vector3(0.2, 0.03, 0.02), STEEL, Vox.METAL)
	m.cbox(Vector3(0.5, 0.2, 0.47), Vector3(0.2, 0.03, 0.02), STEEL, Vox.METAL)
	m.box(Vector3(-1.0, 0.36, -0.45), Vector3(-0.96, 0.85, 0.45), Color(0.4, 0.42, 0.4))
	# mattress, pillow and a rumpled blanket: selectively smoothed
	m.rbox(Vector3(0.0, 0.45, 0.0), Vector3(0.94, 0.09, 0.42), 0.06, Color(0.78, 0.76, 0.7), Vox.K_RUBBER)
	m.ellipsoid(Vector3(-0.72, 0.58, 0.0), Vector3(0.16, 0.07, 0.3), Color(0.85, 0.84, 0.8), Vox.K_RUBBER)
	m.rbox(Vector3(0.3, 0.54, 0.02), Vector3(0.62, 0.035, 0.44), 0.03, Color(0.32, 0.38, 0.3), Vox.K_RUBBER)
	m.ellipsoid(Vector3(-0.1, 0.57, 0.1), Vector3(0.28, 0.06, 0.26), Color(0.32, 0.38, 0.3), Vox.K_RUBBER)
	return m.build()


static func _desk() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.3, 1.2, 0.65))
	m.box(Vector3(-0.64, 0.72, -0.3), Vector3(0.64, 0.76, 0.3), WOOD)
	m.box(Vector3(0.2, 0.0, -0.28), Vector3(0.62, 0.72, 0.28), BEIGE)
	for i in 3:
		m.box(Vector3(0.22, 0.04 + i * 0.23, 0.28), Vector3(0.6, 0.24 + i * 0.23, 0.29), CREAM)
		m.cbox(Vector3(0.41, 0.17 + i * 0.23, 0.3), Vector3(0.12, 0.02, 0.02), STEEL, Vox.METAL)
	m.box(Vector3(-0.62, 0.0, -0.28), Vector3(-0.58, 0.72, 0.28), BEIGE)
	# papers, notebook, pencil, photo frame, books
	m.box(Vector3(-0.3, 0.76, -0.05), Vector3(0.0, 0.765, 0.2), PAPER)
	m.box(Vector3(-0.25, 0.765, 0.0), Vector3(0.02, 0.77, 0.22), Color(0.9, 0.88, 0.82))
	m.capsule(Vector3(0.05, 0.77, 0.12), Vector3(0.18, 0.77, 0.06), 0.006, YELLOW)
	m.box(Vector3(0.35, 0.76, -0.22), Vector3(0.5, 0.92, -0.2), DARK)
	m.box(Vector3(0.37, 0.78, -0.199), Vector3(0.48, 0.9, -0.195), Color(0.45, 0.55, 0.62))
	var bx := -0.6
	for i in 7:
		var w := 0.03 + 0.02 * Vox.hash3(i, 3, 1)
		var h := 0.18 + 0.08 * Vox.hash3(i, 7, 2)
		var c: Color = [Color(0.5, 0.12, 0.1), Color(0.15, 0.25, 0.4), Color(0.2, 0.35, 0.2), Color(0.55, 0.45, 0.25)][i % 4]
		m.box(Vector3(bx, 0.76, -0.28), Vector3(bx + w, 0.76 + h, -0.1), c)
		bx += w + 0.005
	# mug (smooth) and desk lamp with a warm bulb
	m.cylinder(Vector3(0.12, 0.76, -0.15), Vector3(0.12, 0.86, -0.15), 0.04, Color(0.75, 0.2, 0.12), Vox.K_PAINT, 0.008)
	m.torus(Vector3(0.165, 0.81, -0.15), Vector3(0, 0, 1), 0.025, 0.008, Color(0.75, 0.2, 0.12))
	m.cylinder(Vector3(0.5, 0.76, 0.12), Vector3(0.5, 0.79, 0.12), 0.08, DARK, Vox.K_METAL, 0.01)
	m.capsule(Vector3(0.5, 0.79, 0.12), Vector3(0.45, 1.05, 0.05), 0.012, DARK, Vox.K_METAL)
	m.capsule(Vector3(0.45, 1.05, 0.05), Vector3(0.3, 1.1, 0.12), 0.012, DARK, Vox.K_METAL)
	m.cylinder(Vector3(0.3, 1.12, 0.12), Vector3(0.28, 1.0, 0.14), 0.07, Color(0.2, 0.35, 0.28), Vox.K_PAINT, 0.01)
	m.sphere(Vector3(0.285, 1.02, 0.135), 0.035, Color(1, 0.9, 0.7), Vox.K_GLOW)
	return m.build()


static func _shelf() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.0, 1.9, 0.4))
	m.box(Vector3(-0.5, 0, -0.2), Vector3(-0.47, 1.85, 0.18), BEIGE)
	m.box(Vector3(0.47, 0, -0.2), Vector3(0.5, 1.85, 0.18), BEIGE)
	m.box(Vector3(-0.5, 0, -0.2), Vector3(0.5, 1.85, -0.18), CREAM)
	for s in 5:
		var y := 0.05 + s * 0.44
		m.box(Vector3(-0.5, y, -0.2), Vector3(0.5, y + 0.03, 0.18), BEIGE)
		m.box(Vector3(-0.47, y + 0.08, 0.16), Vector3(0.47, y + 0.1, 0.17), STEEL, Vox.METAL)  # sea rail
		if s == 4:
			break
		var x := -0.45
		var i := 0
		while x < 0.4:
			var r := Vox.hash3(i, s, 5)
			var w := 0.03 + 0.05 * r
			var h := 0.2 + 0.15 * Vox.hash3(i, s, 9)
			if r > 0.85:
				# a stowed box
				m.box(Vector3(x, y + 0.03, -0.15), Vector3(x + 0.22, y + 0.2, 0.14), Color(0.55, 0.45, 0.3))
				x += 0.25
			else:
				var cc: Color = [Color(0.5, 0.12, 0.1), Color(0.15, 0.25, 0.4), Color(0.2, 0.35, 0.2), Color(0.85, 0.8, 0.7), Color(0.12, 0.12, 0.14), Color(0.6, 0.5, 0.2)][int(r * 60) % 6]
				m.box(Vector3(x, y + 0.03, -0.14), Vector3(x + w, y + 0.03 + h, 0.1), cc)
				x += w + 0.004
			i += 1
	return m.build()


static func _galley() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.8, 2.0, 0.65))
	m.box(Vector3(-0.9, 0, -0.3), Vector3(0.9, 0.86, 0.26), CREAM)
	m.box(Vector3(-0.9, 0.86, -0.3), Vector3(0.9, 0.9, 0.3), STEEL, Vox.METAL)
	for i in 4:
		var x := -0.88 + i * 0.44
		m.box(Vector3(x + 0.01, 0.06, 0.26), Vector3(x + 0.42, 0.8, 0.27), BEIGE)
		m.cbox(Vector3(x + 0.35, 0.7, 0.28), Vector3(0.02, 0.1, 0.02), STEEL, Vox.METAL)
	m.carve(Vector3(-0.7, 0.8, -0.2), Vector3(-0.25, 0.9, 0.15))                    # sink
	m.box(Vector3(-0.7, 0.8, -0.2), Vector3(-0.25, 0.81, 0.15), STEEL, Vox.METAL)
	m.capsule(Vector3(-0.48, 0.9, -0.24), Vector3(-0.48, 1.08, -0.24), 0.012, STEEL, Vox.K_METAL)
	m.capsule(Vector3(-0.48, 1.08, -0.24), Vector3(-0.48, 1.06, -0.1), 0.012, STEEL, Vox.K_METAL)
	m.box(Vector3(0.2, 0.9, -0.25), Vector3(0.7, 0.92, 0.2), BLACK)                    # hot plate
	m.cylinder(Vector3(0.33, 0.92, -0.05), Vector3(0.33, 0.925, -0.05), 0.09, DSTEEL, Vox.K_METAL)
	m.cylinder(Vector3(0.57, 0.92, -0.05), Vector3(0.57, 0.925, -0.05), 0.09, DSTEEL, Vox.K_METAL)
	# kettle and coffee pot: smooth
	m.ellipsoid(Vector3(0.33, 1.02, -0.05), Vector3(0.09, 0.1, 0.09), STEEL, Vox.K_METAL)
	m.capsule(Vector3(0.4, 1.0, -0.05), Vector3(0.48, 1.08, -0.05), 0.015, STEEL, Vox.K_METAL)
	m.torus(Vector3(0.33, 1.13, -0.05), Vector3(1, 0, 0), 0.05, 0.01, BLACK, Vox.K_RUBBER)
	m.box(Vector3(-0.15, 0.9, -0.28), Vector3(0.08, 1.25, -0.05), BLACK)
	m.cylinder(Vector3(-0.035, 0.92, 0.02), Vector3(-0.035, 1.08, 0.02), 0.06, Color(0.3, 0.2, 0.12, 1), Vox.K_GLOW)
	# wall cabinets
	m.box(Vector3(-0.9, 1.4, -0.3), Vector3(0.9, 1.95, 0.02), CREAM)
	for i in 3:
		var x := -0.88 + i * 0.6
		m.box(Vector3(x + 0.01, 1.42, 0.02), Vector3(x + 0.58, 1.93, 0.03), BEIGE)
		m.cbox(Vector3(x + 0.5, 1.5, 0.04), Vector3(0.02, 0.08, 0.02), STEEL, Vox.METAL)
	m.box(Vector3(-0.9, 1.36, -0.05), Vector3(0.9, 1.4, 0.02), DARK)
	m.box(Vector3(-0.85, 1.355, -0.02), Vector3(0.85, 1.36, 0.0), Color(1, 0.95, 0.8), Vox.LAMP)  # under-cabinet strip
	return m.build()


static func _locker() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.55, 1.95, 0.55))
	m.box(Vector3(-0.27, 0, -0.26), Vector3(0.27, 1.9, 0.24), GREEN)
	m.box(Vector3(-0.25, 0.05, 0.24), Vector3(0.25, 1.86, 0.25), Color(0.4, 0.47, 0.42))
	for i in 6:
		m.box(Vector3(-0.15, 1.55 + i * 0.04, 0.25), Vector3(0.15, 1.565 + i * 0.04, 0.26), DARK)
	m.cbox(Vector3(0.18, 1.0, 0.27), Vector3(0.03, 0.18, 0.03), STEEL, Vox.METAL)
	m.box(Vector3(-0.12, 1.2, 0.25), Vector3(0.12, 1.3, 0.255), PAPER)
	return m.build()


static func _plant() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.6, 0.9, 0.6), 0.025)
	m.cylinder(Vector3(0, 0, 0), Vector3(0, 0.22, 0), 0.13, Color(0.6, 0.32, 0.2), Vox.K_PAINT, 0.02)
	m.cylinder(Vector3(0, 0.2, 0), Vector3(0, 0.21, 0), 0.11, Color(0.22, 0.16, 0.1), Vox.K_ROCK)
	for i in 9:
		var a := i * 2.4
		var tip := Vector3(cos(a) * (0.12 + 0.12 * Vox.hash3(i, 1, 1)), 0.45 + 0.3 * Vox.hash3(i, 2, 2), sin(a) * (0.12 + 0.12 * Vox.hash3(i, 1, 1)))
		m.capsule(Vector3(0, 0.2, 0), tip * 0.6 + Vector3(0, 0.1, 0), 0.008, Color(0.25, 0.45, 0.2), Vox.K_ORGANIC)
		m.ellipsoid(tip, Vector3(0.06, 0.02, 0.05), Color(0.22, 0.5, 0.22), Vox.K_ORGANIC)
	return m.build()


# --- engineering ------------------------------------------------------------

static func _workbench() -> ArrayMesh:
	var m := VoxModel.new(Vector3(2.1, 1.1, 0.85))
	m.box(Vector3(-1.02, 0.86, -0.4), Vector3(1.02, 0.92, 0.4), WOOD)
	for x in [-0.98, 0.94]:
		m.box(Vector3(x, 0, -0.38), Vector3(x + 0.05, 0.86, -0.33), DSTEEL)
		m.box(Vector3(x, 0, 0.33), Vector3(x + 0.05, 0.86, 0.38), DSTEEL)
	m.box(Vector3(-1.0, 0.15, -0.38), Vector3(1.0, 0.18, 0.38), DSTEEL)
	m.box(Vector3(0.1, 0.2, -0.36), Vector3(0.95, 0.84, 0.36), Color(0.62, 0.15, 0.1))   # tool chest
	for i in 5:
		m.box(Vector3(0.12, 0.24 + i * 0.12, 0.36), Vector3(0.93, 0.34 + i * 0.12, 0.37), Color(0.68, 0.18, 0.12))
		m.cbox(Vector3(0.52, 0.3 + i * 0.12, 0.38), Vector3(0.5, 0.02, 0.02), STEEL, Vox.METAL)
	# vise
	m.box(Vector3(-0.95, 0.92, 0.2), Vector3(-0.75, 1.0, 0.38), Color(0.2, 0.35, 0.5))
	m.box(Vector3(-0.92, 1.0, 0.25), Vector3(-0.78, 1.08, 0.3), Color(0.2, 0.35, 0.5))
	m.capsule(Vector3(-0.85, 0.96, 0.38), Vector3(-0.85, 0.96, 0.5), 0.012, STEEL, Vox.K_METAL)
	# loose tools and parts on the bench
	m.capsule(Vector3(-0.5, 0.94, 0.1), Vector3(-0.28, 0.94, 0.18), 0.014, STEEL, Vox.K_METAL)       # wrench
	m.torus(Vector3(-0.52, 0.94, 0.09), Vector3.UP, 0.03, 0.012, STEEL, Vox.K_METAL)
	m.capsule(Vector3(-0.2, 0.935, -0.1), Vector3(-0.05, 0.935, -0.05), 0.016, YELLOW, Vox.K_RUBBER)  # screwdriver
	m.capsule(Vector3(-0.05, 0.935, -0.05), Vector3(0.05, 0.935, -0.02), 0.005, STEEL, Vox.K_METAL)
	m.cylinder(Vector3(0.35, 0.92, -0.15), Vector3(0.35, 1.06, -0.15), 0.07, Color(0.2, 0.25, 0.3), Vox.K_METAL)   # motor being serviced
	m.cylinder(Vector3(0.35, 0.99, -0.15), Vector3(0.48, 0.99, -0.15), 0.02, STEEL, Vox.K_METAL)
	m.box(Vector3(0.55, 0.92, 0.05), Vector3(0.85, 0.97, 0.3), Color(0.15, 0.3, 0.15))               # circuit board
	m.leds(0.6, 0.8, 0.975, 0.18, [LED_R, LED_G], 0.05, 0.015)
	m.capsule(Vector3(-0.6, 0.93, -0.25), Vector3(-0.2, 0.93, -0.3), 0.01, BLACK, Vox.K_RUBBER)      # cable
	return m.build()


static func _pegboard() -> ArrayMesh:
	var m := VoxModel.new(Vector3(2.0, 1.2, 0.2), 0.025)
	m.box(Vector3(-1.0, 0, -0.1), Vector3(1.0, 1.15, -0.08), Color(0.55, 0.45, 0.3))
	for x in 20:
		for y in 11:
			m.cbox(Vector3(-0.95 + x * 0.1, 0.05 + y * 0.1, -0.08), Vector3(0.01, 0.01, 0.005), DARK)
	# tool silhouettes painted on, tools hung on them (smooth handles)
	var tools := [[-0.8, 0.6, 0.35], [-0.6, 0.65, 0.3], [-0.4, 0.55, 0.4], [-0.15, 0.7, 0.25], [0.1, 0.6, 0.35], [0.3, 0.65, 0.3]]
	for t in tools:
		m.capsule(Vector3(t[0], t[1] - t[2] * 0.5, -0.06), Vector3(t[0], t[1] + t[2] * 0.5, -0.06), 0.015, STEEL, Vox.K_METAL)
		m.capsule(Vector3(t[0], t[1] - t[2] * 0.5, -0.06), Vector3(t[0], t[1] - t[2] * 0.15, -0.06), 0.022, [RED, YELLOW, BLACK][int(t[0] * 10 + 10) % 3], Vox.K_RUBBER)
	m.torus(Vector3(0.6, 0.75, -0.05), Vector3(0, 0, 1), 0.12, 0.025, Color(0.2, 0.2, 0.2), Vox.K_RUBBER)   # coiled hose
	m.torus(Vector3(0.6, 0.75, -0.04), Vector3(0, 0, 1), 0.09, 0.025, Color(0.2, 0.2, 0.2), Vox.K_RUBBER)
	m.ellipsoid(Vector3(0.85, 0.4, -0.04), Vector3(0.08, 0.12, 0.04), ORANGE, Vox.K_PAINT)              # hard hat-ish shape
	return m.build()


static func _parts_rack() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.7, 2.0, 0.6))
	for x in [-0.84, 0.8]:
		for z in [-0.28, 0.24]:
			m.box(Vector3(x, 0, z), Vector3(x + 0.04, 1.95, z + 0.04), YELLOW)
	for s in 4:
		var y := 0.1 + s * 0.6
		m.box(Vector3(-0.84, y, -0.28), Vector3(0.84, y + 0.04, 0.28), DSTEEL)
	# crates and spares
	m.box(Vector3(-0.8, 0.14, -0.25), Vector3(-0.3, 0.5, 0.25), Color(0.32, 0.38, 0.3))
	m.box(Vector3(-0.78, 0.5, -0.23), Vector3(-0.32, 0.52, 0.23), Color(0.28, 0.33, 0.26))
	m.box(Vector3(-0.2, 0.14, -0.2), Vector3(0.25, 0.42, 0.22), Color(0.6, 0.48, 0.3))
	m.cylinder(Vector3(0.45, 0.14, 0.0), Vector3(0.45, 0.55, 0.0), 0.16, Color(0.2, 0.4, 0.55), Vox.K_PAINT, 0.03)   # spare pump motor
	m.cylinder(Vector3(0.45, 0.35, 0.16), Vector3(0.45, 0.35, 0.24), 0.05, STEEL, Vox.K_METAL)
	# valves with handwheels
	for i in 3:
		var x := -0.6 + i * 0.5
		m.cylinder(Vector3(x - 0.12, 0.82, 0), Vector3(x + 0.12, 0.82, 0), 0.06, Color(0.25, 0.28, 0.3), Vox.K_METAL)
		m.sphere(Vector3(x, 0.84, 0), 0.08, Color(0.25, 0.28, 0.3), Vox.K_METAL)
		m.capsule(Vector3(x, 0.84, 0), Vector3(x, 1.0, 0), 0.015, STEEL, Vox.K_METAL)
		m.torus(Vector3(x, 1.0, 0), Vector3.UP, 0.09, 0.014, RED)
	# cable spool and coiled hoses
	m.cylinder(Vector3(-0.6, 1.4, 0.0), Vector3(-0.6, 1.4, 0.22), 0.26, Color(0.5, 0.35, 0.2), Vox.K_PAINT, 0.01)
	m.cylinder(Vector3(-0.6, 1.4, -0.22), Vector3(-0.6, 1.4, 0.22), 0.16, ORANGE, Vox.K_RUBBER, 0.02)
	m.torus(Vector3(0.3, 1.3, 0.0), Vector3.UP, 0.2, 0.03, BLACK, Vox.K_RUBBER)
	m.torus(Vector3(0.3, 1.36, 0.0), Vector3.UP, 0.18, 0.03, BLACK, Vox.K_RUBBER)
	m.box(Vector3(-0.8, 1.94, -0.2), Vector3(-0.2, 2.0, 0.2), Color(0.6, 0.48, 0.3))
	m.box(Vector3(0.0, 1.94, -0.25), Vector3(0.7, 2.0, 0.25), Color(0.32, 0.38, 0.3))
	return m.build()


static func _gas_bottles() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.0, 1.8, 0.45), 0.03)
	m.box(Vector3(-0.5, 0, -0.2), Vector3(0.5, 0.05, 0.2), DSTEEL)
	m.box(Vector3(-0.5, 0, -0.22), Vector3(0.5, 1.5, -0.2), DSTEEL)
	var cols := [Color(0.2, 0.45, 0.25), Color(0.2, 0.45, 0.25), Color(0.85, 0.85, 0.82)]
	for i in 3:
		var x := -0.32 + i * 0.32
		m.cylinder(Vector3(x, 0.05, 0.0), Vector3(x, 1.35, 0.0), 0.12, cols[i], Vox.K_PAINT, 0.1)
		m.cylinder(Vector3(x, 1.33, 0.0), Vector3(x, 1.48, 0.0), 0.03, STEEL, Vox.K_METAL)
		m.torus(Vector3(x, 1.5, 0.0), Vector3.UP, 0.04, 0.01, BLACK, Vox.K_METAL)
	m.box(Vector3(-0.5, 0.95, -0.21), Vector3(0.5, 1.0, 0.14), YELLOW)
	m.capsule(Vector3(-0.5, 0.97, 0.14), Vector3(0.5, 0.97, 0.14), 0.012, STEEL, Vox.K_METAL)
	return m.build()


static func _tank() -> ArrayMesh:
	# horizontal pressure vessel on saddles
	var m := VoxModel.new(Vector3(2.6, 1.4, 1.1), 0.04)
	m.capsule(Vector3(-0.9, 0.72, 0), Vector3(0.9, 0.72, 0), 0.46, Color(0.82, 0.8, 0.74), Vox.K_PAINT)
	for x in [-0.6, 0.6]:
		m.box(Vector3(x - 0.08, 0, -0.42), Vector3(x + 0.08, 0.4, 0.42), DSTEEL)
		m.torus(Vector3(x, 0.72, 0), Vector3.RIGHT, 0.47, 0.025, DSTEEL, Vox.K_METAL)
	m.cylinder(Vector3(0.2, 1.1, 0), Vector3(0.2, 1.3, 0), 0.06, STEEL, Vox.K_METAL)
	m.cylinder(Vector3(0.2, 1.3, -0.02), Vector3(0.2, 1.3, 0.1), 0.09, BLACK, Vox.K_METAL)
	m.cylinder(Vector3(0.2, 1.3, 0.09), Vector3(0.2, 1.3, 0.11), 0.075, PAPER, Vox.K_GLOW)
	m.cylinder(Vector3(-1.4, 0.72, 0), Vector3(-1.2, 0.72, 0), 0.12, STEEL, Vox.K_METAL)
	return m.build()


static func _generator() -> ArrayMesh:
	var m := VoxModel.new(Vector3(2.0, 1.5, 1.1))
	m.box(Vector3(-1.0, 0, -0.5), Vector3(1.0, 0.15, 0.5), BLACK)
	m.box(Vector3(-0.2, 0.15, -0.45), Vector3(0.95, 1.2, 0.45), GREEN)
	for i in 9:
		m.box(Vector3(0.0 + i * 0.1, 0.4, 0.45), Vector3(0.05 + i * 0.1, 1.05, 0.47), Color(0.3, 0.36, 0.32))
	m.box(Vector3(0.2, 1.2, -0.3), Vector3(0.7, 1.4, 0.3), DSTEEL)
	m.box(Vector3(0.25, 0.7, 0.47), Vector3(0.6, 1.0, 0.48), BLACK)
	m.leds(0.3, 0.55, 0.92, 0.485, [LED_G, LED_G, LED_A], 0.06, 0.03)
	m.box(Vector3(0.3, 0.74, 0.481), Vector3(0.55, 0.85, 0.483), Color(1.0, 0.55, 0.15), Vox.LED)  # amber readout
	# motor (smooth) with cooling fins and a coupling
	m.cylinder(Vector3(-0.95, 0.65, 0), Vector3(-0.2, 0.65, 0), 0.38, Color(0.25, 0.4, 0.5), Vox.K_PAINT, 0.05)
	for i in 6:
		m.torus(Vector3(-0.85 + i * 0.12, 0.65, 0), Vector3.RIGHT, 0.38, 0.02, Color(0.22, 0.35, 0.45))
	m.cylinder(Vector3(-0.2, 0.65, 0), Vector3(-0.1, 0.65, 0), 0.15, STEEL, Vox.K_METAL)
	m.box(Vector3(-0.8, 0.15, -0.3), Vector3(-0.35, 0.3, 0.3), DSTEEL)
	return m.build()


static func _valve_wheel() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.5, 0.5, 0.3), 0.02)
	m.torus(Vector3(0, 0.25, 0.08), Vector3(0, 0, 1), 0.18, 0.02, RED)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		m.capsule(Vector3(0, 0.25, 0.08), Vector3(cos(a) * 0.18, 0.25 + sin(a) * 0.18, 0.08), 0.012, RED)
	m.cylinder(Vector3(0, 0.25, -0.12), Vector3(0, 0.25, 0.1), 0.03, STEEL, Vox.K_METAL)
	m.sphere(Vector3(0, 0.25, 0.1), 0.035, RED)
	return m.build()


# --- lights -----------------------------------------------------------------

static func _ceiling_light() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.3, 0.16, 0.34), 0.025)
	m.box(Vector3(-0.62, 0.06, -0.15), Vector3(0.62, 0.14, 0.15), BEIGE)
	m.box(Vector3(-0.6, 0.02, -0.12), Vector3(0.6, 0.06, 0.12), Color(1, 0.95, 0.85), Vox.LAMP)
	for x in 7:
		m.box(Vector3(-0.6 + x * 0.2, 0.0, -0.13), Vector3(-0.59 + x * 0.2, 0.06, 0.13), DSTEEL)
	return m.build()


static func _bulkhead_lamp() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.3, 0.3, 0.24), 0.015)
	m.box(Vector3(-0.12, 0.03, -0.12), Vector3(0.12, 0.27, -0.09), DSTEEL)
	m.ellipsoid(Vector3(0, 0.15, -0.06), Vector3(0.08, 0.08, 0.08), Color(1, 0.9, 0.7), Vox.K_GLOW)
	for i in 3:
		m.torus(Vector3(0, 0.15, -0.06), Vector3(0, 0, 1).rotated(Vector3.UP, i * PI / 3.0), 0.095, 0.007, DSTEEL, Vox.K_METAL)
	return m.build()


static func _alarm_lamp() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.2, 0.22, 0.2), 0.015)
	m.box(Vector3(-0.08, 0.0, -0.08), Vector3(0.08, 0.04, 0.08), DARK)
	m.box(Vector3(-0.06, 0.04, -0.06), Vector3(0.06, 0.16, 0.06), RED, Vox.ALARM)
	m.box(Vector3(-0.07, 0.16, -0.07), Vector3(0.07, 0.19, 0.07), DARK)
	return m.build()


static func _floodlight() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.7, 0.6, 0.7), 0.03)
	m.box(Vector3(-0.25, 0.1, -0.22), Vector3(0.25, 0.5, 0.18), Color(0.25, 0.27, 0.28))
	for i in 6:
		m.box(Vector3(-0.25, 0.12 + i * 0.065, -0.3), Vector3(0.25, 0.14 + i * 0.065, -0.22), Color(0.2, 0.21, 0.22))
	m.box(Vector3(-0.22, 0.13, 0.18), Vector3(0.22, 0.47, 0.2), Color(0.92, 0.96, 1.0), Vox.LED)
	m.box(Vector3(-0.25, 0.1, 0.2), Vector3(0.25, 0.13, 0.23), DSTEEL)
	m.box(Vector3(-0.25, 0.47, 0.2), Vector3(0.25, 0.5, 0.23), DSTEEL)
	m.box(Vector3(-0.32, 0.0, -0.05), Vector3(-0.27, 0.35, 0.05), YELLOW)
	m.box(Vector3(0.27, 0.0, -0.05), Vector3(0.32, 0.35, 0.05), YELLOW)
	m.box(Vector3(-0.32, 0.0, -0.08), Vector3(0.32, 0.05, 0.08), YELLOW)
	return m.build()


# --- moon pool / airlock / dome -------------------------------------------

static func _winch() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.6, 1.0, 1.0))
	m.box(Vector3(-0.75, 0.85, -0.45), Vector3(0.75, 0.95, 0.45), YELLOW)
	for x in [-0.7, 0.62]:
		m.box(Vector3(x, 0.15, -0.35), Vector3(x + 0.08, 0.85, 0.35), YELLOW)
	m.cylinder(Vector3(-0.62, 0.45, 0), Vector3(0.62, 0.45, 0), 0.3, Color(0.25, 0.27, 0.28), Vox.K_METAL, 0.02)
	m.cylinder(Vector3(-0.5, 0.45, 0), Vector3(0.5, 0.45, 0), 0.33, ORANGE, Vox.K_RUBBER, 0.03)  # tether wound on the drum
	m.cylinder(Vector3(0.7, 0.45, 0), Vector3(1.0, 0.45, 0), 0.18, Color(0.2, 0.35, 0.5), Vox.K_PAINT, 0.03)
	return m.build()


static func _rov() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.7, 1.3, 1.3), 0.035)
	var al := Color(0.72, 0.73, 0.74)
	# aluminium frame (sharp)
	for x in [-0.75, 0.7]:
		for z in [-0.55, 0.5]:
			m.box(Vector3(x, 0.0, z), Vector3(x + 0.05, 0.85, z + 0.05), al, Vox.METAL)
	for y in [0.0, 0.42]:
		m.box(Vector3(-0.75, y, -0.55), Vector3(0.75, y + 0.05, -0.5), al, Vox.METAL)
		m.box(Vector3(-0.75, y, 0.5), Vector3(0.75, y + 0.05, 0.55), al, Vox.METAL)
		m.box(Vector3(-0.75, y, -0.55), Vector3(-0.7, y + 0.05, 0.55), al, Vox.METAL)
		m.box(Vector3(0.7, y, -0.55), Vector3(0.75, y + 0.05, 0.55), al, Vox.METAL)
	# syntactic foam float on top: sharp voxels smoothed selectively
	m.box(Vector3(-0.78, 0.85, -0.58), Vector3(0.78, 1.2, 0.58), YELLOW, Vox.RUBBER)
	m.smooth_cells(Vox.RUBBER, Vox.K_PAINT)
	m.box(Vector3(-0.3, 1.2, -0.06), Vector3(0.3, 1.25, 0.06), BLACK)        # tether termination
	# electronics bottle, thrusters, camera dome, lamps
	m.cylinder(Vector3(-0.5, 0.3, 0), Vector3(0.45, 0.3, 0), 0.17, Color(0.3, 0.32, 0.36), Vox.K_METAL, 0.04)
	for p in [Vector3(-0.6, 0.62, -0.45), Vector3(-0.6, 0.62, 0.45)]:
		m.cylinder(p + Vector3(-0.18, 0, 0), p + Vector3(0.18, 0, 0), 0.13, BLACK, Vox.K_RUBBER, 0.02)
		m.cut_cylinder(p + Vector3(-0.2, 0, 0), p + Vector3(0.2, 0, 0), 0.1)
		m.cylinder(p + Vector3(-0.04, 0, 0), p + Vector3(0.06, 0, 0), 0.04, Color(0.3, 0.3, 0.3), Vox.K_METAL)
	m.cylinder(Vector3(0.1, 0.48, 0), Vector3(0.1, 0.8, 0), 0.11, BLACK, Vox.K_RUBBER, 0.02)
	m.sphere(Vector3(0.82, 0.3, 0), 0.13, Color(0.25, 0.35, 0.4), Vox.K_METAL)
	m.cylinder(Vector3(0.76, 0.3, 0), Vector3(0.8, 0.3, 0), 0.15, al, Vox.K_METAL)
	for z in [-0.38, 0.38]:
		m.cylinder(Vector3(0.74, 0.62, z), Vector3(0.84, 0.62, z), 0.06, DSTEEL, Vox.K_METAL)
		m.cylinder(Vector3(0.83, 0.62, z), Vector3(0.85, 0.62, z), 0.05, Color(1, 0.95, 0.85), Vox.K_GLOW)
	# manipulator arm (smooth segments)
	m.capsule(Vector3(0.7, 0.1, 0.3), Vector3(0.95, 0.05, 0.35), 0.03, al, Vox.K_METAL)
	m.capsule(Vector3(0.95, 0.05, 0.35), Vector3(1.05, 0.14, 0.38), 0.025, al, Vox.K_METAL)
	m.sphere(Vector3(0.95, 0.05, 0.35), 0.04, DSTEEL, Vox.K_METAL)
	return m.build()


static func _dive_suit() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.8, 1.9, 0.5), 0.03)
	var y := YELLOW
	m.box(Vector3(-0.05, 1.78, -0.25), Vector3(0.05, 1.85, -0.15), DSTEEL)
	m.capsule(Vector3(0, 1.82, -0.18), Vector3(0, 1.6, -0.1), 0.01, DSTEEL, Vox.K_METAL)
	m.capsule(Vector3(0, 1.45, -0.05), Vector3(0, 1.0, -0.05), 0.17, y, Vox.K_RUBBER, 0.15)
	m.capsule(Vector3(-0.2, 1.5, -0.05), Vector3(-0.27, 1.05, 0.0), 0.06, y, Vox.K_RUBBER)
	m.capsule(Vector3(0.2, 1.5, -0.05), Vector3(0.27, 1.05, 0.0), 0.06, y, Vox.K_RUBBER)
	m.capsule(Vector3(-0.09, 0.95, -0.05), Vector3(-0.1, 0.12, -0.03), 0.075, BLACK, Vox.K_RUBBER, 0.06)
	m.capsule(Vector3(0.09, 0.95, -0.05), Vector3(0.1, 0.12, -0.03), 0.075, BLACK, Vox.K_RUBBER, 0.06)
	m.ellipsoid(Vector3(0, 1.38, -0.2), Vector3(0.14, 0.24, 0.08), DSTEEL, Vox.K_METAL)   # back pack
	m.torus(Vector3(0, 1.58, -0.05), Vector3.UP, 0.12, 0.03, DSTEEL, Vox.K_METAL)        # neck ring
	return m.build()


static func _helmet() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.4, 0.42, 0.4), 0.02)
	m.sphere(Vector3(0, 0.2, 0), 0.17, YELLOW, Vox.K_PAINT)
	m.cut_sphere(Vector3(0, 0.22, 0.2), 0.1)
	m.sphere(Vector3(0, 0.22, 0.06), 0.13, Color(0.15, 0.2, 0.22), Vox.K_METAL)
	m.torus(Vector3(0, 0.03, 0), Vector3.UP, 0.13, 0.025, DSTEEL, Vox.K_METAL)
	return m.build()


static func _lounge_chair() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.9, 1.2, 0.95), 0.035)
	m.cylinder(Vector3(0, 0, 0), Vector3(0, 0.05, 0), 0.32, DARK, Vox.K_METAL, 0.02)
	m.cylinder(Vector3(0, 0.05, 0), Vector3(0, 0.32, 0), 0.05, STEEL, Vox.K_METAL)
	m.rbox(Vector3(0, 0.4, 0.05), Vector3(0.36, 0.08, 0.34), 0.07, BROWN, Vox.K_RUBBER)
	m.rbox(Vector3(0, 0.82, -0.3), Vector3(0.34, 0.36, 0.07), 0.07, BROWN, Vox.K_RUBBER, Basis(Vector3.RIGHT, -0.32))
	m.ellipsoid(Vector3(0, 1.1, -0.38), Vector3(0.2, 0.08, 0.08), BROWN, Vox.K_RUBBER)
	for s in [-1.0, 1.0]:
		m.rbox(Vector3(s * 0.4, 0.56, 0.0), Vector3(0.05, 0.07, 0.3), 0.04, BROWN, Vox.K_RUBBER)
	return m.build()


static func _side_table() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.5, 0.65, 0.5), 0.025)
	m.cylinder(Vector3(0, 0, 0), Vector3(0, 0.03, 0), 0.18, DARK, Vox.K_METAL)
	m.cylinder(Vector3(0, 0.03, 0), Vector3(0, 0.55, 0), 0.03, STEEL, Vox.K_METAL)
	m.cylinder(Vector3(0, 0.55, 0), Vector3(0, 0.58, 0), 0.22, WOOD, Vox.K_PAINT, 0.01)
	m.cylinder(Vector3(0.06, 0.58, 0.05), Vector3(0.06, 0.68, 0.05), 0.04, CREAM, Vox.K_PAINT, 0.008)
	m.box(Vector3(-0.15, 0.58, -0.1), Vector3(0.0, 0.6, 0.08), Color(0.2, 0.3, 0.45))
	return m.build()


static func _crate() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.7, 0.6, 0.6))
	m.box(Vector3(-0.34, 0, -0.29), Vector3(0.34, 0.56, 0.29), Color(0.35, 0.4, 0.3))
	for x in [-0.34, 0.3]:
		m.box(Vector3(x, 0, -0.3), Vector3(x + 0.04, 0.57, 0.3), Color(0.28, 0.32, 0.24))
	m.box(Vector3(-0.15, 0.2, 0.29), Vector3(0.15, 0.35, 0.3), Color(0.85, 0.82, 0.7))
	return m.build()


static func _hatch_frame() -> ArrayMesh:
	# rounded-corner coaming around a 1.0 x 1.95 m door opening
	var m := VoxModel.new(Vector3(1.5, 2.4, 0.3), 0.03)
	m.box(Vector3(-0.68, 0.0, -0.12), Vector3(0.68, 2.25, 0.12), Color(0.55, 0.57, 0.56))
	m.carve(Vector3(-0.5, 0.15, -0.2), Vector3(0.5, 1.95, 0.2))
	for s in [-1.0, 1.0]:
		m.box(Vector3(s * 0.5 - 0.05 * s, 1.85, -0.12), Vector3(s * 0.5 - 0.0 * s, 1.95, 0.12), Color(0.55, 0.57, 0.56))
	m.box(Vector3(-0.68, 0.0, -0.12), Vector3(0.68, 0.15, 0.12), Color(0.85, 0.65, 0.1))
	for i in 8:
		var yy := 0.3 + i * 0.22
		m.cbox(Vector3(-0.6, yy, 0.13), Vector3(0.04, 0.04, 0.02), DSTEEL, Vox.METAL)
		m.cbox(Vector3(0.6, yy, 0.13), Vector3(0.04, 0.04, 0.02), DSTEEL, Vox.METAL)
	return m.build()


static func _hatch_door() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.1, 1.9, 0.2), 0.03)
	m.box(Vector3(-0.52, 0.0, -0.06), Vector3(0.52, 1.84, 0.06), Color(0.6, 0.62, 0.6))
	m.box(Vector3(-0.4, 0.15, 0.06), Vector3(0.4, 1.7, 0.08), Color(0.55, 0.57, 0.55))
	m.cylinder(Vector3(0, 1.35, 0.06), Vector3(0, 1.35, 0.1), 0.15, Color(0.2, 0.3, 0.35), Vox.K_METAL)
	m.cylinder(Vector3(0, 1.35, 0.095), Vector3(0, 1.35, 0.1), 0.12, Color(0.1, 0.15, 0.18), Vox.K_METAL)
	m.torus(Vector3(0, 0.9, 0.16), Vector3(0, 0, 1), 0.2, 0.02, RED)
	for i in 4:
		var a := i * PI * 0.5
		m.capsule(Vector3(0, 0.9, 0.16), Vector3(cos(a) * 0.2, 0.9 + sin(a) * 0.2, 0.16), 0.012, RED)
	m.cylinder(Vector3(0, 0.9, 0.06), Vector3(0, 0.9, 0.16), 0.03, STEEL, Vox.K_METAL)
	return m.build()


# --- exterior ----------------------------------------------------------------

static func _ballast_sphere() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.8, 1.9, 1.8), 0.06)
	m.sphere(Vector3(0, 0.95, 0), 0.85, Color(0.85, 0.45, 0.12), Vox.K_PAINT)
	m.torus(Vector3(0, 0.95, 0), Vector3.UP, 0.86, 0.04, DSTEEL, Vox.K_METAL)
	for a in 4:
		var d := Vector3(cos(a * PI * 0.5 + 0.7), 0, sin(a * PI * 0.5 + 0.7))
		m.capsule(d * 0.55 + Vector3(0, 0.3, 0), d * 0.75, 0.06, DSTEEL, Vox.K_METAL)
	return m.build()


static func _beacon() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.5, 2.4, 0.5), 0.03)
	m.cylinder(Vector3(0, 0, 0), Vector3(0, 0.1, 0), 0.22, DSTEEL, Vox.K_METAL)
	m.cylinder(Vector3(0, 0.1, 0), Vector3(0, 2.1, 0), 0.04, Color(0.85, 0.45, 0.12), Vox.K_PAINT)
	m.cylinder(Vector3(0, 2.1, 0), Vector3(0, 2.3, 0), 0.07, Color(1, 0.4, 0.2), Vox.K_GLOW)
	m.cylinder(Vector3(0, 2.3, 0), Vector3(0, 2.35, 0), 0.08, DSTEEL, Vox.K_METAL)
	return m.build()


static func _basket() -> ArrayMesh:
	var m := VoxModel.new(Vector3(1.6, 1.0, 1.2), 0.04)
	var c := Color(0.75, 0.55, 0.15)
	for x in 9:
		m.box(Vector3(-0.78 + x * 0.19, 0, -0.58), Vector3(-0.76 + x * 0.19, 0.8, -0.56), c, Vox.METAL)
		m.box(Vector3(-0.78 + x * 0.19, 0, 0.56), Vector3(-0.76 + x * 0.19, 0.8, 0.58), c, Vox.METAL)
	for z in 7:
		m.box(Vector3(-0.8, 0, -0.58 + z * 0.19), Vector3(-0.78, 0.8, -0.56 + z * 0.19), c, Vox.METAL)
		m.box(Vector3(0.78, 0, -0.58 + z * 0.19), Vector3(0.8, 0.8, -0.56 + z * 0.19), c, Vox.METAL)
	m.box(Vector3(-0.8, 0.78, -0.58), Vector3(0.8, 0.82, 0.58), c, Vox.METAL)
	m.box(Vector3(-0.8, 0.0, -0.58), Vector3(0.8, 0.04, 0.58), c, Vox.METAL)
	m.carve(Vector3(-0.76, 0.78, -0.54), Vector3(0.76, 0.84, 0.54))
	m.box(Vector3(-0.6, 0.04, -0.4), Vector3(-0.1, 0.4, 0.1), Color(0.3, 0.35, 0.3))
	m.cylinder(Vector3(0.3, 0.04, 0.1), Vector3(0.3, 0.6, 0.1), 0.14, Color(0.2, 0.4, 0.6), Vox.K_PAINT)
	return m.build()


static func _junction_box() -> ArrayMesh:
	var m := VoxModel.new(Vector3(0.9, 1.3, 0.6), 0.04)
	m.box(Vector3(-0.4, 0, -0.25), Vector3(0.4, 0.15, 0.25), DSTEEL)
	m.box(Vector3(-0.35, 0.15, -0.2), Vector3(0.35, 1.1, 0.2), Color(0.85, 0.45, 0.12))
	m.box(Vector3(-0.3, 0.2, 0.2), Vector3(0.3, 1.05, 0.22), Color(0.8, 0.42, 0.11))
	for i in 3:
		m.cylinder(Vector3(-0.2 + i * 0.2, 1.1, 0), Vector3(-0.2 + i * 0.2, 1.25, 0), 0.04, BLACK, Vox.K_RUBBER)
	m.leds(-0.2, 0.2, 0.9, 0.225, [LED_G], 0.4, 0.03)
	return m.build()
