class_name RigProps
extends RefCounted
## VP002 equipment and furniture library. Each kind is modelled once with
## MeshKit (bevelled, lathed and swept conventional geometry with fasteners,
## hinges, cables and legible labels) and cached; spawn() instances it with
## its decorations: Label3D markings, screen faces for live displays and
## lamp hooks for the LightingDirector. Local frame: front +Z, floor y = 0.
## Proportions follow real offshore / submarine / laboratory equipment
## (desk 0.76 m, rack 19 in, breakers 18 mm modules, chairs 0.46 m seats).

# RAL-like industrial palette (sRGB)
const LIGHT_GREY := Color(0.79, 0.79, 0.76)     # RAL 7035 cabinets
const PANEL := Color(0.18, 0.19, 0.2)           # anodised control panels
const BLUE_GREY := Color(0.34, 0.4, 0.45)
const GREY := Color(0.5, 0.51, 0.5)
const DARK := Color(0.1, 0.105, 0.11)
const BLACK := Color(0.035, 0.035, 0.038)
const WHITE := Color(0.9, 0.9, 0.87)
const YELLOW := Color(0.93, 0.7, 0.1)
const ORANGE := Color(0.92, 0.42, 0.08)
const RED := Color(0.72, 0.08, 0.06)
const GREEN := Color(0.32, 0.45, 0.38)
const BLUE := Color(0.16, 0.3, 0.5)
const STEEL := Color(0.62, 0.63, 0.64)
const ALU := Color(0.78, 0.79, 0.8)
const BRASS := Color(0.74, 0.58, 0.3)
const LAMINATE := Color(0.24, 0.24, 0.25)
const OAK := Color(0.52, 0.4, 0.29)
const LED_G := Color(0.25, 1.0, 0.4)
const LED_R := Color(1.0, 0.2, 0.1)
const LED_A := Color(1.0, 0.62, 0.1)
const LED_B := Color(0.35, 0.65, 1.0)
const LED_W := Color(1.0, 0.95, 0.85)

static var _cache := {}
static var _label_font: Font
static var _hand_font: Font


static func label_font() -> Font:
	if _label_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Bahnschrift", "DIN Alternate", "Arial Narrow", "Roboto Condensed", "DejaVu Sans Condensed", "Liberation Sans Narrow", "Arial", "sans-serif"])
		f.font_weight = 600
		_label_font = f
	return _label_font


## Handwriting for notes and labels the operator wrote (Windows ships Ink
## Free / Segoe Print; elsewhere a plain fallback).
static func hand_font() -> Font:
	if _hand_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Ink Free", "Segoe Print", "Bradley Hand", "Comic Neue", "Comic Sans MS", "DejaVu Sans", "sans-serif"])
		_hand_font = f
	return _hand_font


## Instance a prop. Returns the root; meta "screens" (Array of MeshInstance3D
## faces with their display mode), "lamp" = true when it has lamp finishes.
static func spawn(parent: Node3D, kind: String, xform: Transform3D, layer: int = 2) -> Node3D:
	if not _cache.has(kind):
		var k := MeshKit.new()
		var d: Array = []
		var lib: Script = RigProps if (RigProps as Script).has_method("_" + kind) else PersonalProps
		lib.call("_" + kind, k, d)
		_cache[kind] = [k.build(), d]
	var entry: Array = _cache[kind]
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	root.transform = xform
	parent.add_child(root)
	var mi := MeshInstance3D.new()
	mi.mesh = entry[0]
	mi.layers = layer
	root.add_child(mi)
	root.set_meta("mesh", mi)
	var screens: Array = []
	for dec in entry[1]:
		match dec[0]:
			"label":
				var l := Label3D.new()
				l.text = dec[1]
				l.transform = dec[2]
				l.font = hand_font() if dec.size() > 6 and dec[6] == "hand" else label_font()
				l.font_size = dec[3]
				l.pixel_size = 0.00045
				l.modulate = dec[4]
				l.outline_size = 0
				l.shaded = true
				l.double_sided = false
				l.width = dec[5]
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if dec[5] > 0.0 else TextServer.AUTOWRAP_OFF
				l.layers = layer
				l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				root.add_child(l)
			"screen":
				var q := QuadMesh.new()
				q.size = dec[2]
				var face := MeshInstance3D.new()
				face.mesh = q
				face.transform = dec[1]
				face.layers = layer
				face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				face.set_meta("mode", dec[3])
				face.set_meta("crt", dec.size() > 4 and dec[4])
				root.add_child(face)
				screens.append(face)
	root.set_meta("screens", screens)
	return root


static func mesh_of(n: Node3D) -> MeshInstance3D:
	return n.get_meta("mesh")


# --- decoration helpers ---------------------------------------------------------

## Printed placard: a thin plate in the mesh plus its text. `t` = plate centre
## frame (+Z out of the plate). Size in metres; text px at 0.45 mm / px.
static func placard(k: MeshKit, d: Array, t: Transform3D, size: Vector2, text: String, bg := YELLOW, fg := Color(0.05, 0.05, 0.05), px: int = 36, screws := false) -> void:
	k.push(t)
	k.box(Vector3.ZERO, Vector3(size.x, size.y, 0.002), "label", bg, 0.0008)
	if screws:
		k.corner_screws(Vector3(0, 0, 0.001), size * 0.5, Vector3.BACK, 0.008, 0.0028)
	k.pop()
	d.append(["label", text, t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0016)), px, fg, size.x / 0.00045 * 0.92])


## Bare text (stencil / engraved / screen-printed directly on a surface).
static func text(d: Array, t: Transform3D, s: String, px: int = 30, fg := Color(0.92, 0.92, 0.9)) -> void:
	d.append(["label", s, t, px, fg, 0.0])


static func screen(d: Array, t: Transform3D, size: Vector2, mode: String, crt := false) -> void:
	d.append(["screen", t, size, mode, crt])


static func xf(pos: Vector3, yaw_deg: float = 0.0, pitch_deg: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis(Vector3.RIGHT, deg_to_rad(pitch_deg)), pos)


## Build another kind as a sub-assembly at t: geometry through the kit's
## transform stack, decorations (labels, screens) moved by t as well.
static func _sub(k: MeshKit, d: Array, t: Transform3D, fn: String) -> void:
	var d2: Array = []
	k.push(t)
	(RigProps as Script).call(fn, k, d2)
	k.pop()
	for dec in d2:
		var e: Array = dec.duplicate()
		e[1 if e[0] == "screen" else 2] = t * (e[1] if e[0] == "screen" else e[2])
		d.append(e)


## Flat panel monitor on a VESA arm; screen centre at `c` facing +Z.
static func _monitor(k: MeshKit, d: Array, c: Vector3, w: float, h: float, mode: String, tilt := 0.0, arm := true) -> void:
	var b := Basis(Vector3.RIGHT, deg_to_rad(-tilt))
	k.push(Transform3D(b, c))
	k.box(Vector3(0, 0, -0.012), Vector3(w + 0.03, h + 0.03, 0.03), "plastic", Color(0.07, 0.07, 0.075), 0.006)
	k.box(Vector3(0, 0, -0.045), Vector3(w * 0.6, h * 0.6, 0.04), "plastic", Color(0.09, 0.09, 0.095), 0.01)
	k.box(Vector3(0, -h * 0.5 - 0.009, 0.004), Vector3(0.05, 0.006, 0.002), "label", Color(0.5, 0.5, 0.5), 0.0)
	k.indicator(Vector3(w * 0.5 - 0.02, -h * 0.5 - 0.008, 0.003), Vector3.BACK, 0.0025, LED_B)
	k.pop()
	screen(d, Transform3D(b, c + b * Vector3(0, 0, 0.0045)), Vector2(w, h), mode)
	if arm:
		var back := c + b * Vector3(0, 0, -0.07)
		k.box(back, Vector3(0.1, 0.1, 0.02), "metal", Color(0.3, 0.3, 0.32), 0.003, b)
		k.cyl(back, back + Vector3(0, 0, -0.12), 0.018, "metal", Color(0.35, 0.35, 0.37), 12)
		k.cyl(back + Vector3(0, 0, -0.12), back + Vector3(0, -0.25, -0.14), 0.02, "metal", Color(0.35, 0.35, 0.37), 12)
		k.cable(back + Vector3(0.03, -0.04, -0.02), back + Vector3(0.05, -0.32, -0.12), 0.06, 0.004)


## Pedestal-style cabinet with a door: hinges, handle, louvres, screws.
static func _cabinet(k: MeshKit, c: Vector3, size: Vector3, color: Color, doors: int = 1, louvre := true) -> void:
	k.box(c, size, "paint", color, 0.008)
	var front := c.z + size.z * 0.5
	var dw := (size.x - 0.03) / doors
	for i in doors:
		var x0 := c.x - size.x * 0.5 + 0.015 + i * dw
		var dc := Vector3(x0 + dw * 0.5, c.y, front + 0.006)
		k.box(dc, Vector3(dw - 0.008, size.y - 0.04, 0.014), "paint", color, 0.004)
		var left := i % 2 == 0
		var hx := dc.x - (dw * 0.5 - 0.012) * (1.0 if left else -1.0)
		k.hinge(Vector3(hx, dc.y + size.y * 0.4, front + 0.014), Vector3(hx, dc.y - size.y * 0.4, front + 0.014), 0.006)
		var gx := dc.x + (dw * 0.5 - 0.05) * (1.0 if left else -1.0)
		k.box(Vector3(gx, dc.y + 0.05, front + 0.02), Vector3(0.022, 0.12, 0.012), "plastic", BLACK, 0.004)
		k.cyl(Vector3(gx, dc.y - 0.05, front + 0.013), Vector3(gx, dc.y - 0.05, front + 0.024), 0.009, "metal", STEEL, 12)
		if louvre and size.y > 0.4:
			k.grille(Transform3D(Basis.IDENTITY, Vector3(dc.x, dc.y - size.y * 0.3, front + 0.017)), dw * 0.6, 0.08, 6, color * Color(0.85, 0.85, 0.85))


# --- control room ------------------------------------------------------------------

## Operator workstation (variant by kind name): plinth, cabinet base with
## doors, laminate desk with a padded wrist edge, a sloped switch panel and a
## monitor riser. Front at +Z; desk front edge at z = +0.4, width 1.6.
static func _console_base(k: MeshKit, d: Array, w: float) -> void:
	k.box(Vector3(0, 0.04, -0.06), Vector3(w - 0.04, 0.08, 0.62), "rubber", BLACK, 0.004)
	_cabinet(k, Vector3(0, 0.38, -0.05), Vector3(w, 0.6, 0.62), LIGHT_GREY, 2)
	# desk top: laminate, edge banding, padded front edge
	k.box(Vector3(0, 0.735, 0.03), Vector3(w + 0.04, 0.03, 0.78), "plastic", LAMINATE, 0.006)
	k.box(Vector3(0, 0.74, 0.4), Vector3(w + 0.02, 0.045, 0.06), "leather", Color(0.09, 0.09, 0.1), 0.02)
	# sloped instrument panel
	var sp := Basis(Vector3.RIGHT, deg_to_rad(-55.0))
	k.box(Vector3(0, 0.86, -0.2), Vector3(w, 0.26, 0.04), "paint", PANEL, 0.01, sp)
	# three removable sub-panels, screwed down
	for i in 3:
		var u := (i - 1) * (w / 3.0)
		var pc := Vector3(0, 0.86, -0.2) + sp * Vector3(u, 0.0, 0.021)
		k.box(pc, Vector3(w / 3.0 - 0.02, 0.23, 0.004), "paint", Color(0.24, 0.25, 0.27), 0.002, sp)
		k.corner_screws(pc + sp * Vector3(0, 0, 0.002), Vector2(w / 6.0 - 0.01, 0.115), sp * Vector3.BACK, 0.012, 0.0032)
	k.box(Vector3(0, 0.99, -0.31), Vector3(w + 0.02, 0.03, 0.12), "paint", LIGHT_GREY, 0.008)
	# riser with ventilation and cable entries
	k.box(Vector3(0, 1.14, -0.36), Vector3(w, 0.3, 0.06), "paint", LIGHT_GREY, 0.008)
	k.grille(Transform3D(Basis.IDENTITY, Vector3(-w * 0.32, 1.14, -0.326)), 0.22, 0.12, 7, LIGHT_GREY * Color(0.85, 0.85, 0.85))
	k.grille(Transform3D(Basis.IDENTITY, Vector3(w * 0.32, 1.14, -0.326)), 0.22, 0.12, 7, LIGHT_GREY * Color(0.85, 0.85, 0.85))
	k.corner_screws(Vector3(0, 1.14, -0.329), Vector2(w * 0.5, 0.15), Vector3.BACK, 0.02)
	# cable bundle up the back
	for i in 4:
		k.cable(Vector3(-0.3 + i * 0.05, 1.29, -0.4), Vector3(-0.1 + i * 0.04, 0.1, -0.42), 0.04, 0.007, "rubber", [BLACK, Color(0.15, 0.2, 0.35), BLACK, Color(0.5, 0.45, 0.1)][i])


## Panel coordinates helper: point on the sloped panel (u across, v up-slope).
static func _panel_pt(u: float, v: float) -> Vector3:
	var b := Basis(Vector3.RIGHT, deg_to_rad(-55.0))
	return Vector3(0, 0.86, -0.2) + b * Vector3(u, v, 0.025)


static func _panel_n() -> Vector3:
	return Basis(Vector3.RIGHT, deg_to_rad(-55.0)) * Vector3.BACK


static func _switch_row(k: MeshKit, d: Array, u0: float, u1: float, v: float, n: int, caption: String, lit := true) -> void:
	var nrm := _panel_n()
	for i in n:
		var u := lerpf(u0, u1, (i + 0.5) / n)
		k.toggle(_panel_pt(u, v), nrm, i % 3 != 1)
		if lit:
			k.indicator(_panel_pt(u, v + 0.045), nrm, 0.004, [LED_G, LED_G, LED_A, LED_G][i % 4])
	var pb := Basis(Vector3.RIGHT, deg_to_rad(-55.0))
	var lb := _panel_pt((u0 + u1) * 0.5, v - 0.04) + nrm * 0.0015
	k.box(lb - nrm * 0.0008, Vector3(u1 - u0, 0.016, 0.001), "label", Color(0.86, 0.86, 0.82), 0.0, pb)
	text(d, Transform3D(pb, lb + nrm * 0.0004), caption, 26, Color(0.05, 0.05, 0.05))


static func _console_rov(k: MeshKit, d: Array) -> void:
	var w := 1.6
	_console_base(k, d, w)
	var nrm := _panel_n()
	var pb := Basis(Vector3.RIGHT, deg_to_rad(-55.0))
	# two hand controllers (joysticks) and a 7-function master arm switch bank
	for s in [-1.0, 1.0]:
		var base := Vector3(s * 0.48, 0.75, 0.16)
		k.box(base + Vector3(0, 0.025, 0), Vector3(0.16, 0.05, 0.15), "paint", PANEL, 0.012)
		k.lathe(Transform3D(Basis.IDENTITY, base + Vector3(0, 0.05, 0)), PackedVector2Array([Vector2(0.035, 0), Vector2(0.03, 0.012), Vector2(0.012, 0.02)]), "rubber", BLACK, 16)
		k.lathe(Transform3D(Basis(Vector3.RIGHT, -0.12), base + Vector3(0, 0.07, 0)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.016, 0.03), Vector2(0.019, 0.09), Vector2(0.017, 0.12), Vector2(0.0, 0.13)]), "rubber", Color(0.06, 0.06, 0.065), 16)
		k.button(base + Vector3(0, 0.2, -0.02), Vector3(0, 0.6, 0.8).normalized(), 0.012, RED, false)
		k.toggle(base + Vector3(0.06, 0.052, 0.04), Vector3.UP, true)
	_switch_row(k, d, -0.75, -0.2, 0.06, 6, "THRUSTERS  1  2  3  4  5  6")
	_switch_row(k, d, 0.2, 0.75, 0.06, 6, "LIGHTS     CAM PWR    HPU")
	for i in 3:
		k.knob(_panel_pt(-0.1 + i * 0.1, 0.06), nrm, 0.014)
	text(d, Transform3D(pb, _panel_pt(0.0, 0.02) + nrm * 0.001), "PAN   TILT   ZOOM", 22)
	# emergency stop: red mushroom in a yellow collar
	var es := _panel_pt(0.0, -0.07)
	k.cyl(es, es + nrm * 0.01, 0.03, "plastic", YELLOW, 20)
	k.lathe(MeshKit._frame(es + nrm * 0.01, es + nrm * 0.05), PackedVector2Array([Vector2(0.012, 0), Vector2(0.012, 0.018), Vector2(0.024, 0.022), Vector2(0.022, 0.034), Vector2(0.0, 0.038)]), "plastic", RED, 18)
	text(d, Transform3D(pb, _panel_pt(0.0, -0.105) + nrm * 0.001), "EMERGENCY STOP", 22, Color(0.05, 0.05, 0.05))
	k.box(_panel_pt(0.0, -0.105) - nrm * 0.0, Vector3(0.11, 0.018, 0.002), "label", YELLOW, 0.0, pb)
	# displays: camera, telemetry, sonar
	_monitor(k, d, Vector3(-0.53, 1.47, -0.3), 0.46, 0.29, "rov_cam", 6.0)
	_monitor(k, d, Vector3(0.0, 1.47, -0.3), 0.46, 0.29, "rov", 6.0)
	_monitor(k, d, Vector3(0.53, 1.47, -0.3), 0.46, 0.29, "sonar", 6.0)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.31, -0.328)), Vector2(0.36, 0.032), "ROV-1 PILOT STATION", Color(0.85, 0.85, 0.82), Color(0.05, 0.05, 0.05), 30, true)


static func _console_comms(k: MeshKit, d: Array) -> void:
	var w := 1.4
	_console_base(k, d, w)
	var nrm := _panel_n()
	var pb := Basis(Vector3.RIGHT, deg_to_rad(-55.0))
	_switch_row(k, d, -0.65, -0.1, 0.06, 5, "BUS A   BUS B   UPS   AUX   SCRUB")
	for i in 4:
		k.knob(_panel_pt(0.12 + i * 0.13, 0.06), nrm, 0.016)
	text(d, Transform3D(pb, _panel_pt(0.31, 0.02) + nrm * 0.001), "VOL    SQL    CH    GAIN", 22)
	for i in 4:
		k.gauge(_panel_pt(-0.55 + i * 0.15, -0.06), nrm, 0.045, 0.25 + i * 0.15)
	k.button(_panel_pt(0.2, -0.06), nrm, 0.022, LED_G, true)
	k.button(_panel_pt(0.28, -0.06), nrm, 0.022, LED_A, true)
	k.button(_panel_pt(0.36, -0.06), nrm, 0.022, LED_R, false)
	text(d, Transform3D(pb, _panel_pt(0.28, -0.1) + nrm * 0.001), "TX   RX   ALARM ACK", 22)
	# desk microphone and a speaker grille
	k.box(Vector3(0.45, 0.765, 0.15), Vector3(0.12, 0.02, 0.1), "plastic", BLACK, 0.008)
	k.tube(MeshKit.bend([Vector3(0.45, 0.775, 0.13), Vector3(0.45, 0.86, 0.1), Vector3(0.42, 0.93, 0.18)], 0.04), 0.004, "rubber", BLACK, 6)
	k.lathe(MeshKit._frame(Vector3(0.42, 0.93, 0.18), Vector3(0.415, 0.94, 0.22)), PackedVector2Array([Vector2(0.008, 0), Vector2(0.014, 0.02), Vector2(0.014, 0.045), Vector2(0, 0.05)]), "metal", Color(0.25, 0.25, 0.27), 12)
	k.grille(Transform3D(Basis.IDENTITY, Vector3(-0.5, 0.45, 0.268)), 0.2, 0.14, 8, LIGHT_GREY * Color(0.8, 0.8, 0.8))
	_monitor(k, d, Vector3(-0.3, 1.47, -0.3), 0.5, 0.31, "comms", 6.0)
	_monitor(k, d, Vector3(0.3, 1.47, -0.3), 0.5, 0.31, "diag", 6.0)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.31, -0.328)), Vector2(0.4, 0.032), "COMMUNICATIONS / RIG SYSTEMS", Color(0.85, 0.85, 0.82), Color(0.05, 0.05, 0.05), 30, true)


static func _console_nav(k: MeshKit, d: Array) -> void:
	var w := 1.2
	_console_base(k, d, w)
	var nrm := _panel_n()
	_switch_row(k, d, -0.55, 0.0, 0.06, 4, "FLOODS  FWD  AFT  STBD")
	for i in 3:
		k.gauge(_panel_pt(0.12 + i * 0.15, 0.0), nrm, 0.05, 0.3 + i * 0.2)
	_monitor(k, d, Vector3(-0.27, 1.47, -0.3), 0.46, 0.29, "nav", 6.0)
	_monitor(k, d, Vector3(0.27, 1.47, -0.3), 0.46, 0.29, "hull", 6.0)
	# depth repeater: a small dedicated display in the riser
	k.box(Vector3(0, 1.14, -0.322), Vector3(0.26, 0.11, 0.012), "plastic", BLACK, 0.004)
	screen(d, Transform3D(Basis.IDENTITY, Vector3(0, 1.14, -0.3155)), Vector2(0.23, 0.09), "depth")
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.255, -0.328)), Vector2(0.3, 0.03), "NAVIGATION / DEPTH SELECT", Color(0.85, 0.85, 0.82), Color(0.05, 0.05, 0.05), 30, true)


## Operator chair: 5-star aluminium base with castors, gas lift, moulded
## shell with upholstered seat and backrest, adjustable armrests, headrest.
static func _chair(k: MeshKit, d: Array) -> void:
	for i in 5:
		var a := i * TAU / 5.0
		var dir := Vector3(sin(a), 0, cos(a))
		var tip := dir * 0.31 + Vector3(0, 0.085, 0)
		k.box((Vector3(0, 0.1, 0) + tip) * 0.5, Vector3(0.05, 0.035, 0.3), "metal", ALU, 0.012, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.06))
		k.cyl(tip, tip - Vector3(0, 0.03, 0), 0.008, "metal", STEEL, 8)
		var w0 := tip - Vector3(0, 0.055, 0)
		k.cyl(w0 - dir.cross(Vector3.UP) * 0.02, w0 + dir.cross(Vector3.UP) * 0.02, 0.025, "rubber", BLACK, 14, 0.006)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0)), PackedVector2Array([Vector2(0.045, 0), Vector2(0.04, 0.03), Vector2(0.03, 0.04), Vector2(0.03, 0.2), Vector2(0.03, 0.2), Vector2(0.022, 0.2), Vector2(0.022, 0.33), Vector2(0, 0.34)]), "chrome", STEEL, 18)
	k.box(Vector3(0, 0.44, 0.0), Vector3(0.2, 0.03, 0.22), "metal", DARK, 0.006)
	k.box(Vector3(0.13, 0.43, 0.04), Vector3(0.1, 0.012, 0.02), "plastic", BLACK, 0.004)
	# seat: shell + cushion
	k.box(Vector3(0, 0.47, 0.02), Vector3(0.5, 0.04, 0.47), "plastic", Color(0.07, 0.07, 0.075), 0.018)
	k.box(Vector3(0, 0.51, 0.025), Vector3(0.48, 0.06, 0.45), "fabric", Color(0.14, 0.16, 0.2), 0.03)
	# backrest
	var bb := Basis(Vector3.RIGHT, -0.12)
	k.box(Vector3(0, 0.86, -0.22), Vector3(0.46, 0.6, 0.04), "plastic", Color(0.07, 0.07, 0.075), 0.02, bb)
	k.box(Vector3(0, 0.86, -0.19), Vector3(0.44, 0.56, 0.06), "fabric", Color(0.14, 0.16, 0.2), 0.03, bb)
	k.box(Vector3(0, 1.24, -0.26), Vector3(0.28, 0.13, 0.07), "fabric", Color(0.14, 0.16, 0.2), 0.03, bb)
	k.cyl(Vector3(-0.08, 1.15, -0.26), Vector3(-0.08, 1.2, -0.27), 0.008, "chrome", STEEL, 8)
	k.cyl(Vector3(0.08, 1.15, -0.26), Vector3(0.08, 1.2, -0.27), 0.008, "chrome", STEEL, 8)
	k.box(Vector3(0, 0.6, -0.25), Vector3(0.06, 0.3, 0.025), "metal", DARK, 0.006)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.25, 0.58, -0.02), Vector3(0.025, 0.16, 0.05), "metal", DARK, 0.006)
		k.box(Vector3(s * 0.25, 0.67, 0.0), Vector3(0.07, 0.03, 0.25), "rubber", BLACK, 0.012)


## 19-inch equipment rack (0.6 x 0.8 x 2.0 m) with real-looking units.
static func _rack(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.03, 0), Vector3(0.6, 0.06, 0.7), "rubber", BLACK, 0.004)
	k.box(Vector3(-0.29, 1.03, 0), Vector3(0.02, 1.94, 0.7), "paint", DARK, 0.004)
	k.box(Vector3(0.29, 1.03, 0), Vector3(0.02, 1.94, 0.7), "paint", DARK, 0.004)
	k.box(Vector3(0, 2.0, 0), Vector3(0.6, 0.02, 0.7), "paint", DARK, 0.004)
	k.box(Vector3(0, 1.03, -0.34), Vector3(0.56, 1.94, 0.02), "paint", DARK, 0.004)
	k.grille(Transform3D(Basis.IDENTITY, Vector3(0, 1.96, 0.35)), 0.5, 0.05, 4, DARK)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.235, 1.03, 0.33), Vector3(0.03, 1.9, 0.01), "metal", Color(0.3, 0.3, 0.32), 0.001)
	var y := 0.1
	var units := [["ups", 0.18], ["blank", 0.045], ["proc", 0.135], ["switch", 0.045], ["patch", 0.045], ["blank", 0.09], ["pdu", 0.09], ["proc2", 0.135], ["blank", 0.045], ["drawer", 0.09], ["switch", 0.045]]
	for u in units:
		var h: float = u[1]
		var c := Vector3(0, y + h * 0.5, 0.335)
		match u[0]:
			"ups":
				k.box(c, Vector3(0.48, h - 0.004, 0.02), "plastic", Color(0.12, 0.12, 0.13), 0.004)
				k.box(c + Vector3(-0.12, 0.03, 0.011), Vector3(0.1, 0.04, 0.002), "screen", BLACK, 0.0)
				screen(d, Transform3D(Basis.IDENTITY, c + Vector3(-0.12, 0.03, 0.013)), Vector2(0.09, 0.035), "diag")
				for i in 3:
					k.button(c + Vector3(0.02 + i * 0.03, 0.03, 0.01), Vector3.BACK, 0.01, [LED_G, LED_A, LED_R][i], i == 0)
				k.grille(Transform3D(Basis.IDENTITY, c + Vector3(0.0, -0.04, 0.012)), 0.42, 0.05, 5, Color(0.12, 0.12, 0.13))
				placard(k, d, Transform3D(Basis.IDENTITY, c + Vector3(0.17, 0.03, 0.012)), Vector2(0.09, 0.02), "UPS 3 KVA", Color(0.85, 0.85, 0.82), BLACK, 26)
			"proc", "proc2":
				k.box(c, Vector3(0.48, h - 0.004, 0.02), "paint", Color(0.72, 0.73, 0.71), 0.004)
				for i in 8:
					k.indicator(c + Vector3(-0.2 + i * 0.022, h * 0.3, 0.01), Vector3.BACK, 0.0022, [LED_G, LED_G, LED_A, LED_G, LED_B, LED_G, LED_G, LED_R][int(i + h * 100.0) % 8])
				for i in 2:
					k.box(c + Vector3(0.05 + i * 0.1, -0.01, 0.011), Vector3(0.08, h * 0.55, 0.004), "plastic", Color(0.2, 0.2, 0.21), 0.002)
				k.corner_screws(c + Vector3(0, 0, 0.01), Vector2(0.24, h * 0.5), Vector3.BACK, 0.012, 0.003)
				placard(k, d, Transform3D(Basis.IDENTITY, c + Vector3(-0.12, -h * 0.2, 0.011)), Vector2(0.14, 0.018), "SONAR PROC" if u[0] == "proc" else "NAV / USBL", Color(0.9, 0.9, 0.88), BLACK, 24)
			"switch":
				k.box(c, Vector3(0.48, h - 0.004, 0.02), "plastic", BLACK, 0.003)
				for i in 12:
					k.box(c + Vector3(-0.18 + i * 0.026, 0.0, 0.011), Vector3(0.016, 0.013, 0.004), "rubber", Color(0.02, 0.02, 0.02), 0.0)
					k.indicator(c + Vector3(-0.18 + i * 0.026, 0.013, 0.01), Vector3.BACK, 0.0015, LED_G if i % 5 else LED_A)
				for i in 6:
					k.cable(c + Vector3(-0.18 + i * 0.05, 0.0, 0.015), c + Vector3(-0.25, -0.15 - i * 0.02, 0.04), 0.03, 0.003, "plastic", [LED_B * 0.6, YELLOW, LED_B * 0.6, WHITE, LED_B * 0.6, RED][i])
			"patch":
				k.box(c, Vector3(0.48, h - 0.004, 0.02), "metal", Color(0.3, 0.3, 0.32), 0.002)
				for i in 16:
					k.cyl(c + Vector3(-0.2 + i * 0.026, 0, 0.01), c + Vector3(-0.2 + i * 0.026, 0, 0.018), 0.005, "metal", BRASS, 8)
			"pdu":
				k.box(c, Vector3(0.48, h - 0.004, 0.02), "paint", DARK, 0.003)
				for i in 6:
					k.box(c + Vector3(-0.17 + i * 0.06, 0, 0.011), Vector3(0.03, 0.045, 0.006), "plastic", BLACK, 0.002)
					k.indicator(c + Vector3(-0.17 + i * 0.06, 0.03, 0.01), Vector3.BACK, 0.002, LED_G)
				k.gauge(c + Vector3(0.2, 0, 0.01), Vector3.BACK, 0.03, 0.55)
				placard(k, d, Transform3D(Basis.IDENTITY, c + Vector3(0.05, -0.032, 0.011)), Vector2(0.18, 0.016), "PDU-2  230 VAC", YELLOW, BLACK, 22)
			"drawer":
				k.box(c, Vector3(0.48, h - 0.004, 0.02), "paint", Color(0.72, 0.73, 0.71), 0.004)
				k.box(c + Vector3(0, 0, 0.015), Vector3(0.14, 0.016, 0.02), "metal", STEEL, 0.004)
			_:
				k.box(c, Vector3(0.48, h - 0.004, 0.01), "paint", DARK, 0.002)
				k.corner_screws(c + Vector3(0, 0, 0.005), Vector2(0.24, h * 0.5), Vector3.BACK, 0.012, 0.003)
		y += h


# --- laboratory ----------------------------------------------------------------------

## Lab bench: steel base with labelled drawers, epoxy worktop with a raised
## lip, back splash with a utility rail (sockets, gas tap), shelf above.
static func _lab_bench(k: MeshKit, d: Array) -> void:
	var w := 2.2
	k.box(Vector3(0, 0.04, -0.02), Vector3(w - 0.04, 0.08, 0.6), "rubber", BLACK, 0.004)
	for i in 4:
		var x := -w * 0.5 + 0.28 + i * 0.55
		k.box(Vector3(x, 0.45, -0.02), Vector3(0.54, 0.74, 0.62), "paint", WHITE, 0.006)
		for j in 3:
			var y := 0.24 + j * 0.24
			k.box(Vector3(x, y, 0.295), Vector3(0.5, 0.22, 0.018), "paint", WHITE * Color(0.97, 0.97, 0.98), 0.004)
			k.box(Vector3(x, y + 0.07, 0.312), Vector3(0.18, 0.014, 0.018), "metal", STEEL, 0.004)
			placard(k, d, Transform3D(Basis.IDENTITY, Vector3(x - 0.17, y + 0.07, 0.306)), Vector2(0.1, 0.03), ["PIPETTES", "VIALS 20ML", "GLOVES", "SWABS", "FILTERS", "FORMALIN", "SLIDES", "TUBES 50ML", "BAGS", "LABELS", "SPARES", "CORE CAPS"][(i * 3 + j) % 12], Color(0.95, 0.95, 0.93), BLACK, 22)
	k.box(Vector3(0, 0.84, 0.0), Vector3(w + 0.03, 0.03, 0.72), "plastic", Color(0.16, 0.17, 0.18), 0.008)
	k.box(Vector3(0, 0.865, 0.355), Vector3(w + 0.03, 0.02, 0.012), "plastic", Color(0.16, 0.17, 0.18), 0.004)
	k.box(Vector3(0, 1.03, -0.345), Vector3(w + 0.03, 0.36, 0.02), "paint", WHITE, 0.004)
	# utility rail: sockets and gas / vacuum taps
	k.box(Vector3(0, 0.95, -0.32), Vector3(w, 0.07, 0.05), "metal", ALU, 0.006)
	for i in 6:
		var x := -0.9 + i * 0.36
		k.box(Vector3(x, 0.95, -0.292), Vector3(0.07, 0.05, 0.008), "plastic", WHITE, 0.003)
		k.cyl(Vector3(x - 0.01, 0.95, -0.29), Vector3(x - 0.01, 0.95, -0.286), 0.009, "plastic", BLACK, 10)
	for x in [-0.72, 0.36]:
		k.cyl(Vector3(x, 0.95, -0.295), Vector3(x, 0.95, -0.25), 0.008, "chrome", STEEL, 10)
		k.box(Vector3(x, 0.975, -0.27), Vector3(0.02, 0.03, 0.01), "plastic", BLUE, 0.003)
	# shelf with sea rail
	k.box(Vector3(0, 1.42, -0.22), Vector3(w, 0.025, 0.28), "paint", WHITE, 0.004)
	k.cyl(Vector3(-w * 0.5, 1.5, -0.09), Vector3(w * 0.5, 1.5, -0.09), 0.008, "chrome", STEEL, 10)
	for x in [-w * 0.5 + 0.05, 0.0, w * 0.5 - 0.05]:
		k.box(Vector3(x, 1.36, -0.32), Vector3(0.02, 0.12, 0.05), "metal", STEEL, 0.004)
		k.cyl(Vector3(x, 1.43, -0.09), Vector3(x, 1.5, -0.09), 0.006, "chrome", STEEL, 8)
	# reagent bottles on the shelf
	var bx := -1.0
	for i in 9:
		var h := 0.12 + 0.06 * fmod(i * 0.37, 1.0)
		var r := 0.03 + 0.012 * fmod(i * 0.61, 1.0)
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(bx, 1.433, -0.22)), PackedVector2Array([Vector2(0, 0), Vector2(r, 0), Vector2(r, h * 0.8), Vector2(r * 0.45, h * 0.92), Vector2(r * 0.45, h)]), "glass", Color.WHITE, 14)
		k.cyl(Vector3(bx, 1.433, -0.22), Vector3(bx, 1.433 + h * 0.6, -0.22), r * 0.9, "plastic", [Color(0.55, 0.35, 0.12), Color(0.75, 0.8, 0.85), Color(0.3, 0.5, 0.25), Color(0.65, 0.65, 0.6)][i % 4], 12, 0.0)
		k.cyl(Vector3(bx, 1.433 + h, -0.22), Vector3(bx, 1.433 + h + 0.025, -0.22), r * 0.5, "plastic", [BLUE, RED, YELLOW, BLACK][i % 4], 10)
		bx += 0.24
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0.75, 1.12, -0.334)), Vector2(0.26, 0.09), "FIXATIVES IN FUME CABINET ONLY. WEAR GLOVES AND EYE PROTECTION.", YELLOW, BLACK, 24, true)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(-0.8, 1.12, -0.334)), Vector2(0.2, 0.06), "LAB 1  ·  WET BENCH", Color(0.25, 0.4, 0.6), WHITE, 30, true)


## Compound microscope with camera port (stand, arm, stage, turret,
## binocular head, focus knobs, illuminator).
static func _microscope(k: MeshKit, d: Array) -> void:
	var cw := Color(0.92, 0.92, 0.9)
	k.box(Vector3(0, 0.03, 0.02), Vector3(0.22, 0.06, 0.28), "paint", cw, 0.02)
	k.cyl(Vector3(0, 0.06, 0.08), Vector3(0, 0.075, 0.08), 0.035, "led", LED_W, 16)
	k.tube(MeshKit.bend([Vector3(0, 0.05, -0.09), Vector3(0, 0.3, -0.1), Vector3(0, 0.36, -0.02)], 0.08), 0.032, "paint", cw, 14)
	k.box(Vector3(0, 0.15, 0.06), Vector3(0.14, 0.012, 0.13), "metal", DARK, 0.004)
	k.box(Vector3(0, 0.162, 0.06), Vector3(0.075, 0.002, 0.025), "glass", Color.WHITE, 0.0)
	for s in [-1.0, 1.0]:
		k.cyl(Vector3(s * 0.04, 0.13, -0.07), Vector3(s * 0.085, 0.13, -0.07), 0.028, "rubber", BLACK, 18, 0.004)
		k.cyl(Vector3(s * 0.085, 0.13, -0.07), Vector3(s * 0.1, 0.13, -0.07), 0.014, "rubber", BLACK, 12, 0.003)
	k.cyl(Vector3(0, 0.31, 0.0), Vector3(0, 0.27, 0.04), 0.035, "metal", STEEL, 16)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		var o := Vector3(cos(a) * 0.022, 0, sin(a) * 0.022)
		k.lathe(MeshKit._frame(Vector3(0, 0.27, 0.04) + o, Vector3(0, 0.2, 0.06) + o * 1.4), PackedVector2Array([Vector2(0.01, 0), Vector2(0.011, 0.02), Vector2(0.007, 0.05), Vector2(0.004, 0.06)]), "chrome", STEEL, 12)
	k.box(Vector3(0, 0.36, -0.01), Vector3(0.09, 0.06, 0.1), "paint", cw, 0.015)
	for s in [-1.0, 1.0]:
		k.cyl(Vector3(s * 0.025, 0.38, 0.02), Vector3(s * 0.032, 0.44, 0.07), 0.013, "paint", BLACK, 12, 0.002)
		k.cyl(Vector3(s * 0.032, 0.44, 0.07), Vector3(s * 0.034, 0.45, 0.078), 0.016, "rubber", BLACK, 12, 0.002)
	k.cyl(Vector3(0, 0.39, -0.03), Vector3(0, 0.47, -0.04), 0.018, "paint", BLACK, 12)
	k.box(Vector3(0, 0.5, -0.04), Vector3(0.05, 0.05, 0.06), "plastic", BLACK, 0.006)
	k.cable(Vector3(0, 0.52, -0.07), Vector3(0.1, 0.0, -0.25), 0.1, 0.003)
	text(d, Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 0.03, 0.1605)), "AXIO LAB", 22, Color(0.2, 0.2, 0.2))


## Ultra-low temperature sample freezer (-80 C).
static func _freezer(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.98, 0), Vector3(0.72, 1.9, 0.78), "paint", WHITE, 0.012)
	k.box(Vector3(0, 0.98, 0.4), Vector3(0.68, 1.6, 0.03), "paint", WHITE * Color(0.97, 0.97, 0.99), 0.008)
	k.box(Vector3(0.28, 1.1, 0.43), Vector3(0.04, 0.5, 0.04), "metal", STEEL, 0.01)
	k.hinge(Vector3(-0.33, 1.7, 0.41), Vector3(-0.33, 0.3, 0.41))
	k.box(Vector3(0, 1.86, 0.395), Vector3(0.68, 0.18, 0.012), "plastic", Color(0.2, 0.3, 0.45), 0.004)
	k.box(Vector3(-0.15, 1.86, 0.402), Vector3(0.18, 0.08, 0.004), "screen", BLACK, 0.0)
	screen(d, Transform3D(Basis.IDENTITY, Vector3(-0.15, 1.86, 0.405)), Vector2(0.17, 0.07), "lab")
	k.indicator(Vector3(0.12, 1.86, 0.4), Vector3.BACK, 0.005, LED_G)
	k.indicator(Vector3(0.18, 1.86, 0.4), Vector3.BACK, 0.005, LED_A, "plastic")
	k.grille(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0.4)), 0.6, 0.1, 6, Color(0.7, 0.7, 0.7))
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0.417)), Vector2(0.3, 0.1), "-80 °C  SAMPLE STORE\nDO NOT LEAVE DOOR OPEN", Color(0.15, 0.35, 0.65), WHITE, 28, true)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(-0.15, 1.2, 0.417)), Vector2(0.14, 0.14), "CRYOGENIC\nHAZARD", YELLOW, BLACK, 26)


## Specimen shelving: labelled containers with preserved specimens and
## sediment core tubes in a rack.
static func _specimens(k: MeshKit, d: Array) -> void:
	for s in 3:
		var y := 0.6 + s * 0.42
		k.box(Vector3(0, y, 0), Vector3(1.0, 0.02, 0.36), "metal", ALU, 0.003)
		k.cyl(Vector3(-0.5, y + 0.08, 0.17), Vector3(0.5, y + 0.08, 0.17), 0.006, "metal", ALU, 8)
		for i in 5:
			var x := -0.4 + i * 0.2
			var r := 0.055
			var h := 0.16 + 0.04 * ((i + s) % 2)
			k.lathe(Transform3D(Basis.IDENTITY, Vector3(x, y + 0.01, 0)), PackedVector2Array([Vector2(0, 0), Vector2(r, 0), Vector2(r, h)]), "glass", Color.WHITE, 16)
			k.cyl(Vector3(x, y + 0.01, 0), Vector3(x, y + 0.01 + h * 0.85, 0), r * 0.93, "plastic", Color(0.85, 0.82, 0.6) if s != 1 else Color(0.75, 0.85, 0.85), 14, 0.0)
			k.cyl(Vector3(x, y + 0.01 + h, 0), Vector3(x, y + 0.03 + h, 0), r * 1.03, "plastic", [Color(0.9, 0.9, 0.9), BLUE, RED][s], 16)
			# the specimen: a pale curled form or a coral fragment
			k.sphere(Vector3(x, y + 0.01 + h * 0.4, 0), r * 0.55, "plastic", [Color(0.9, 0.75, 0.68), Color(0.85, 0.5, 0.4), Color(0.95, 0.92, 0.85)][(i + s) % 3], 10)
			placard(k, d, Transform3D(Basis.IDENTITY, Vector3(x, y + 0.01 + h * 0.5, r + 0.001)), Vector2(0.07, 0.045), "%s-%03d\n%s" % [["A", "B", "C"][s], 17 + i * 7 + s * 31, ["HOLOTHURIAN", "AMPHIPOD", "SPONGE", "POLYCHAETE", "CORAL"][(i + s * 2) % 5]], Color(0.97, 0.97, 0.94), BLACK, 18)
	for x in [-0.5, 0.5]:
		k.box(Vector3(x, 0.95, 0), Vector3(0.025, 1.9, 0.36), "metal", ALU, 0.004)
	# core tubes, lowest shelf
	for i in 6:
		k.cyl(Vector3(-0.42 + i * 0.16, 0.08, -0.05), Vector3(-0.42 + i * 0.16, 0.5, -0.05), 0.045, "plastic", Color(0.85, 0.85, 0.82), 16, 0.0)
		k.cyl(Vector3(-0.42 + i * 0.16, 0.08, -0.05), Vector3(-0.42 + i * 0.16, 0.36 - 0.04 * (i % 3), -0.05), 0.042, "rubber", Color(0.35, 0.31, 0.24), 14, 0.0)
		k.cyl(Vector3(-0.42 + i * 0.16, 0.5, -0.05), Vector3(-0.42 + i * 0.16, 0.52, -0.05), 0.047, "plastic", RED, 16)
	k.box(Vector3(0, 0.05, 0), Vector3(1.0, 0.04, 0.36), "metal", ALU, 0.003)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.85, 0.182)), Vector2(0.4, 0.05), "SPECIMENS  ·  SITE B2 / B3", Color(0.25, 0.4, 0.6), WHITE, 30)


## Benchtop centrifuge and a small spectrometer.
static func _bench_instruments(k: MeshKit, d: Array) -> void:
	k.box(Vector3(-0.25, 0.12, 0), Vector3(0.36, 0.24, 0.42), "plastic", WHITE, 0.03)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.24, -0.02)), PackedVector2Array([Vector2(0.14, 0), Vector2(0.14, 0.02), Vector2(0.1, 0.05), Vector2(0, 0.055)]), "plastic", Color(0.55, 0.62, 0.7), 24)
	k.box(Vector3(-0.25, 0.12, 0.212), Vector3(0.3, 0.1, 0.006), "plastic", Color(0.2, 0.2, 0.22), 0.004)
	k.box(Vector3(-0.3, 0.13, 0.216), Vector3(0.1, 0.04, 0.002), "led", Color(0.3, 0.8, 1.0), 0.0)
	k.button(Vector3(-0.17, 0.12, 0.214), Vector3.BACK, 0.014, LED_G, true)
	k.box(Vector3(0.25, 0.1, 0), Vector3(0.38, 0.2, 0.32), "paint", Color(0.3, 0.35, 0.42), 0.012)
	k.box(Vector3(0.25, 0.205, 0.0), Vector3(0.12, 0.012, 0.1), "plastic", BLACK, 0.004)
	k.box(Vector3(0.2, 0.12, 0.162), Vector3(0.16, 0.08, 0.004), "screen", BLACK, 0.0)
	screen(d, Transform3D(Basis.IDENTITY, Vector3(0.2, 0.12, 0.165)), Vector2(0.15, 0.075), "lab")
	k.cable(Vector3(0.44, 0.08, -0.1), Vector3(0.5, -0.05, -0.3), 0.05, 0.004)
	text(d, Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.2, 0.213)), "MICROFUGE 24", 22, Color(0.85, 0.85, 0.85))


# --- personal quarters -------------------------------------------------------------

## Compact bunk: steel frame with storage drawers, mattress, rumpled duvet,
## pillow, curtain on a rail, reading lamp, a shelf niche with belongings.
static func _bunk(k: MeshKit, d: Array) -> void:
	var L := 2.0
	var W := 0.82
	k.box(Vector3(0, 0.2, 0), Vector3(L, 0.4, W), "paint", Color(0.42, 0.44, 0.43), 0.008)
	for i in 3:
		var x := -L * 0.5 + 0.34 + i * 0.66
		k.box(Vector3(x, 0.2, W * 0.5 + 0.008), Vector3(0.62, 0.32, 0.016), "wood", OAK, 0.005)
		k.box(Vector3(x, 0.3, W * 0.5 + 0.022), Vector3(0.16, 0.022, 0.014), "metal", STEEL, 0.005)
	k.box(Vector3(0, 0.49, 0), Vector3(L - 0.04, 0.18, W - 0.06), "fabric", Color(0.86, 0.86, 0.83), 0.06)
	# duvet: two overlapping softened slabs, turned back at the head end
	k.box(Vector3(0.2, 0.6, 0.02), Vector3(L - 0.5, 0.07, W - 0.02), "fabric", Color(0.3, 0.38, 0.5), 0.035, Basis(Vector3.FORWARD, 0.015))
	k.box(Vector3(-0.38, 0.63, 0.03), Vector3(0.28, 0.06, W - 0.04), "fabric", Color(0.88, 0.88, 0.85), 0.03, Basis(Vector3.FORWARD, -0.12))
	k.box(Vector3(-0.78, 0.63, 0.0), Vector3(0.34, 0.1, 0.55), "fabric", Color(0.92, 0.92, 0.9), 0.05, Basis(Vector3.FORWARD, 0.2))
	# end boards and the lee rail
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * (L * 0.5 - 0.01), 0.55, 0), Vector3(0.02, 0.32, W), "wood", OAK, 0.006)
	k.box(Vector3(0, 0.72, W * 0.5 - 0.02), Vector3(L - 0.6, 0.06, 0.025), "wood", OAK, 0.01)
	# curtain rail and curtain gathered at the foot
	k.cyl(Vector3(-L * 0.5, 1.75, W * 0.5 + 0.05), Vector3(L * 0.5, 1.75, W * 0.5 + 0.05), 0.008, "chrome", STEEL, 10)
	for i in 9:
		var x := L * 0.5 - 0.05 - i * 0.042
		var ang := 0.55 if i % 2 == 0 else -0.55
		k.box(Vector3(x, 1.18, W * 0.5 + 0.05), Vector3(0.05, 1.12, 0.004), "fabric", Color(0.36, 0.25, 0.2), 0.0015, Basis(Vector3.UP, ang))
	# reading lamp on a gooseneck
	k.box(Vector3(-0.9, 1.25, -W * 0.5 + 0.03), Vector3(0.06, 0.08, 0.03), "metal", DARK, 0.006)
	k.tube(MeshKit.bend([Vector3(-0.9, 1.25, -W * 0.5 + 0.05), Vector3(-0.9, 1.3, -0.15), Vector3(-0.85, 1.22, -0.05)], 0.06), 0.006, "metal", DARK, 6)
	k.lathe(MeshKit._frame(Vector3(-0.85, 1.22, -0.05), Vector3(-0.84, 1.16, -0.02)), PackedVector2Array([Vector2(0.01, 0), Vector2(0.03, 0.05), Vector2(0.035, 0.06)]), "metal", DARK, 14)
	k.cyl(Vector3(-0.844, 1.175, -0.027), Vector3(-0.843, 1.168, -0.023), 0.022, "glow", LED_W, 12)


## Galley: stainless counter and sink, cabinets, wall cupboard with sea
## rails, espresso machine and grinder, kettle, mugs on hooks, microwave.
static func _galley(k: MeshKit, d: Array) -> void:
	var w := 1.8
	k.box(Vector3(0, 0.05, -0.02), Vector3(w - 0.04, 0.1, 0.56), "rubber", BLACK, 0.004)
	_cabinet(k, Vector3(0, 0.47, -0.02), Vector3(w, 0.74, 0.58), Color(0.86, 0.84, 0.78), 4, false)
	k.box(Vector3(0, 0.87, 0.0), Vector3(w + 0.02, 0.04, 0.64), "metal", STEEL, 0.006)
	k.box(Vector3(0, 0.9, 0.315), Vector3(w + 0.02, 0.025, 0.012), "metal", STEEL, 0.004)
	# sink with drainer grooves and a mixer tap
	k.box(Vector3(-0.5, 0.875, 0.02), Vector3(0.42, 0.005, 0.34), "chrome", Color(0.55, 0.56, 0.57), 0.02)
	k.cyl(Vector3(-0.5, 0.88, 0.0), Vector3(-0.5, 0.883, 0.0), 0.022, "metal", DARK, 12)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(-0.5, 0.89, -0.24)), PackedVector2Array([Vector2(0.025, 0), Vector2(0.022, 0.08), Vector2(0.015, 0.1)]), "chrome", STEEL, 14)
	k.tube(MeshKit.bend([Vector3(-0.5, 0.98, -0.24), Vector3(-0.5, 1.12, -0.22), Vector3(-0.5, 1.1, -0.08)], 0.06), 0.011, "chrome", STEEL, 10)
	k.box(Vector3(-0.5, 1.02, -0.27), Vector3(0.012, 0.012, 0.08), "chrome", STEEL, 0.004, Basis(Vector3.RIGHT, -0.5))
	# espresso machine
	var e := Vector3(0.15, 0.89, -0.08)
	k.box(e + Vector3(0, 0.19, 0), Vector3(0.3, 0.38, 0.34), "metal", Color(0.72, 0.73, 0.74), 0.02)
	k.box(e + Vector3(0, 0.31, 0.172), Vector3(0.26, 0.12, 0.004), "plastic", BLACK, 0.003)
	k.gauge(e + Vector3(-0.06, 0.31, 0.173), Vector3.BACK, 0.025, 0.55)
	k.button(e + Vector3(0.04, 0.31, 0.173), Vector3.BACK, 0.014, LED_A, true)
	k.button(e + Vector3(0.08, 0.31, 0.173), Vector3.BACK, 0.014, LED_W, false)
	k.box(e + Vector3(0, 0.03, 0.12), Vector3(0.26, 0.015, 0.1), "metal", DARK, 0.003)
	k.grille(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), e + Vector3(0, 0.04, 0.12)), 0.24, 0.08, 10, STEEL)
	k.cyl(e + Vector3(-0.02, 0.21, 0.17), e + Vector3(-0.02, 0.17, 0.2), 0.03, "chrome", STEEL, 14)
	k.cyl(e + Vector3(-0.02, 0.18, 0.2), e + Vector3(-0.02, 0.17, 0.32), 0.012, "plastic", BLACK, 10, 0.004)
	k.tube(MeshKit.bend([e + Vector3(0.1, 0.24, 0.17), e + Vector3(0.12, 0.24, 0.2), e + Vector3(0.12, 0.12, 0.21)], 0.02), 0.004, "chrome", STEEL, 6)
	# glass water tank at the back, half full
	k.box(e + Vector3(0, 0.22, -0.2), Vector3(0.22, 0.3, 0.06), "glass", Color.WHITE, 0.01)
	# grinder with bean hopper
	var g := Vector3(0.45, 0.89, -0.12)
	k.box(g + Vector3(0, 0.12, 0), Vector3(0.12, 0.24, 0.18), "plastic", BLACK, 0.02)
	k.lathe(Transform3D(Basis.IDENTITY, g + Vector3(0, 0.24, -0.01)), PackedVector2Array([Vector2(0.03, 0), Vector2(0.07, 0.12), Vector2(0.07, 0.13)]), "glass", Color.WHITE, 16)
	k.lathe(Transform3D(Basis.IDENTITY, g + Vector3(0, 0.24, -0.01)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.06, 0.08), Vector2(0.0, 0.085)]), "plastic", Color(0.22, 0.12, 0.06), 14)
	k.lathe(Transform3D(Basis.IDENTITY, g + Vector3(0, 0.37, -0.01)), PackedVector2Array([Vector2(0.072, 0), Vector2(0.072, 0.02), Vector2(0.0, 0.025)]), "plastic", BLACK, 16)
	# mugs: one by the machine, three on hooks under the cupboard
	_mug(k, e + Vector3(-0.02, 0.045, 0.12), Color(0.85, 0.85, 0.82))
	for i in 3:
		var hp := Vector3(-0.2 + i * 0.13, 1.33, 0.05)
		k.cyl(hp, hp + Vector3(0, -0.03, 0.02), 0.003, "chrome", STEEL, 6)
		k.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), hp + Vector3(0, -0.1, 0.06)))
		_mug(k, Vector3.ZERO, [Color(0.75, 0.2, 0.12), Color(0.2, 0.35, 0.55), Color(0.9, 0.85, 0.6)][i])
		k.pop()
	# kettle
	var kt := Vector3(0.68, 0.89, 0.05)
	k.lathe(Transform3D(Basis.IDENTITY, kt), PackedVector2Array([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.09, 0.02), Vector2(0.08, 0.16), Vector2(0.05, 0.19), Vector2(0, 0.2)]), "metal", Color(0.75, 0.76, 0.77), 20)
	k.tube(MeshKit.bend([kt + Vector3(-0.08, 0.06, 0), kt + Vector3(-0.12, 0.13, 0), kt + Vector3(-0.07, 0.2, 0), kt + Vector3(0.02, 0.21, 0)], 0.04), 0.012, "plastic", BLACK, 8)
	# wall cupboard and under-cabinet lamp
	k.box(Vector3(0, 1.62, -0.18), Vector3(w, 0.55, 0.32), "paint", Color(0.86, 0.84, 0.78), 0.008)
	for i in 3:
		var x := -w * 0.5 + w / 6.0 + i * w / 3.0
		k.box(Vector3(x, 1.62, -0.012), Vector3(w / 3.0 - 0.01, 0.53, 0.014), "paint", Color(0.86, 0.84, 0.78), 0.004)
		k.box(Vector3(x + w / 6.0 - 0.06, 1.45, 0.004), Vector3(0.06, 0.02, 0.016), "metal", STEEL, 0.006)
	k.box(Vector3(0, 1.34, -0.1), Vector3(w - 0.1, 0.012, 0.03), "lamp", Color(1.0, 0.82, 0.6), 0.004)
	k.cyl(Vector3(-w * 0.5, 1.95, 0.0), Vector3(w * 0.5, 1.95, 0.0), 0.007, "chrome", STEEL, 8)
	# microwave on a bracket
	var mw := Vector3(-0.55, 1.12, -0.12)
	k.box(mw, Vector3(0.44, 0.26, 0.32), "paint", Color(0.2, 0.2, 0.21), 0.012)
	k.box(mw + Vector3(-0.04, 0, 0.161), Vector3(0.3, 0.2, 0.006), "screen", BLACK, 0.004)
	k.box(mw + Vector3(0.17, 0.06, 0.161), Vector3(0.05, 0.03, 0.002), "led", Color(0.3, 1.0, 0.5), 0.0)
	for i in 4:
		k.button(mw + Vector3(0.17, 0.0 - i * 0.025, 0.16), Vector3.BACK, 0.009, Color(0.4, 0.4, 0.42), false)
	# coffee tin, sugar jar, a box of tea
	k.cyl(Vector3(0.62, 0.89, -0.22), Vector3(0.62, 1.03, -0.22), 0.05, "paint", Color(0.55, 0.12, 0.1), 16, 0.004)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0.75, 0.89, -0.22)), PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.1), Vector2(0.03, 0.11), Vector2(0.03, 0.12)]), "glass", Color.WHITE, 14)
	k.box(Vector3(0.36, 0.95, -0.25), Vector3(0.14, 0.12, 0.06), "paper", Color(0.15, 0.4, 0.3), 0.003)
	text(d, Transform3D(Basis.IDENTITY, Vector3(0.36, 0.97, -0.219)), "EARL GREY", 22, Color(0.9, 0.85, 0.6))
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(-0.15, 1.6, 0.003)), Vector2(0.12, 0.08), "SECURE ALL ITEMS BEFORE TRANSIT", YELLOW, BLACK, 20)


static func _mug(k: MeshKit, p: Vector3, c: Color) -> void:
	k.lathe(Transform3D(Basis.IDENTITY, p), PackedVector2Array([Vector2(0, 0.0), Vector2(0.036, 0), Vector2(0.04, 0.005), Vector2(0.04, 0.095), Vector2(0.04, 0.095), Vector2(0.034, 0.095), Vector2(0.034, 0.02), Vector2(0, 0.02)]), "plastic", c, 18)
	k.torus(p + Vector3(0.045, 0.05, 0), Vector3(0, 0, 1), 0.024, 0.006, "plastic", c, 12, 6)
	k.cyl(p + Vector3(0, 0.02, 0), p + Vector3(0, 0.07, 0), 0.033, "plastic", Color(0.12, 0.06, 0.03), 14, 0.0)


## Fold-down dinette table on a wall bracket with two bench seats.
static func _dinette(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.74, 0.0), Vector3(0.9, 0.03, 0.62), "wood", OAK, 0.008)
	k.box(Vector3(0, 0.72, -0.28), Vector3(0.8, 0.04, 0.04), "metal", DARK, 0.004)
	k.cyl(Vector3(0, 0.03, 0.12), Vector3(0, 0.72, 0.12), 0.03, "chrome", STEEL, 14)
	k.cyl(Vector3(0, 0.0, 0.12), Vector3(0, 0.015, 0.12), 0.12, "metal", DARK, 18, 0.004)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.75, 0.22, 0.0), Vector3(0.45, 0.44, 0.6), "wood", OAK, 0.01)
		k.box(Vector3(s * 0.75, 0.48, 0.0), Vector3(0.44, 0.08, 0.58), "leather", Color(0.42, 0.22, 0.14), 0.035)
	# a plate, a mug, an open book, a tablet
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(-0.18, 0.755, 0.08)), PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.11, 0.015), Vector2(0.115, 0.018)]), "plastic", WHITE, 20)
	_mug(k, Vector3(0.12, 0.755, 0.12), Color(0.2, 0.35, 0.55))
	k.box(Vector3(0.22, 0.762, -0.08), Vector3(0.14, 0.012, 0.2), "paper", Color(0.92, 0.9, 0.84), 0.002, Basis(Vector3.UP, 0.4) * Basis(Vector3.FORWARD, 0.04))
	k.box(Vector3(0.12, 0.762, -0.12), Vector3(0.14, 0.012, 0.2), "paper", Color(0.92, 0.9, 0.84), 0.002, Basis(Vector3.UP, 0.4) * Basis(Vector3.FORWARD, -0.04))
	k.box(Vector3(-0.2, 0.76, -0.14), Vector3(0.24, 0.01, 0.17), "plastic", BLACK, 0.008, Basis(Vector3.UP, -0.2))


## Personal locker with name tag, ventilation and a jacket on a hook.
static func _locker(k: MeshKit, d: Array) -> void:
	_cabinet(k, Vector3(0, 0.96, 0), Vector3(0.5, 1.86, 0.5), GREEN, 1)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.72, 0.268)), Vector2(0.16, 0.035), "OPERATOR", WHITE, BLACK, 26, true)
	k.cyl(Vector3(0.18, 1.6, 0.28), Vector3(0.18, 1.6, 0.33), 0.006, "chrome", STEEL, 8)


## Personal corner: a pin board with a calendar, photos and a child's
## drawing, a small shelf with books, headphones and a plant under a lamp.
static func _personal(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 1.3, 0), Vector3(0.7, 0.5, 0.02), "fabric", Color(0.55, 0.45, 0.3), 0.004)
	k.box(Vector3(0, 1.3, -0.004), Vector3(0.74, 0.54, 0.02), "wood", OAK, 0.004)
	# calendar with crossed-off days
	k.box(Vector3(-0.2, 1.33, 0.012), Vector3(0.2, 0.28, 0.003), "paper", WHITE, 0.0)
	k.box(Vector3(-0.2, 1.42, 0.0145), Vector3(0.19, 0.08, 0.001), "paper", Color(0.25, 0.45, 0.65), 0.0)
	for i in 23:
		var cx := -0.28 + (i % 7) * 0.026
		var cy := 1.36 - (i / 7) * 0.03
		k.box(Vector3(cx, cy, 0.0145), Vector3(0.016, 0.003, 0.001), "paper", RED, 0.0, Basis(Vector3.BACK, 0.7))
		k.box(Vector3(cx, cy, 0.0146), Vector3(0.016, 0.003, 0.001), "paper", RED, 0.0, Basis(Vector3.BACK, -0.7))
	text(d, Transform3D(Basis.IDENTITY, Vector3(-0.2, 1.445, 0.0156)), "NOVEMBER", 26, WHITE)
	# photos and a drawing
	for i in 3:
		var p := Vector3(0.05 + i * 0.1, 1.42 - i * 0.07, 0.012)
		k.box(p, Vector3(0.09, 0.065, 0.002), "paper", WHITE, 0.0, Basis(Vector3.BACK, 0.05 * (i - 1)))
		k.box(p + Vector3(0, 0.004, 0.0012), Vector3(0.078, 0.048, 0.001), "plastic", [Color(0.35, 0.55, 0.7), Color(0.55, 0.62, 0.4), Color(0.75, 0.55, 0.35)][i], 0.0, Basis(Vector3.BACK, 0.05 * (i - 1)))
		k.sphere(p + Vector3(-0.01 + i * 0.005, 0.0, 0.002), 0.008, "plastic", Color(0.85, 0.65, 0.5), 6)
		k.cyl(p + Vector3(0, 0.03, 0.001), p + Vector3(0, 0.03, 0.006), 0.004, "plastic", RED, 6)
	k.box(Vector3(0.22, 1.18, 0.012), Vector3(0.16, 0.12, 0.002), "paper", WHITE, 0.0, Basis(Vector3.BACK, -0.06))
	k.tube(PackedVector3Array([Vector3(0.16, 1.15, 0.0145), Vector3(0.2, 1.21, 0.0145), Vector3(0.25, 1.16, 0.0145), Vector3(0.28, 1.22, 0.0145)]), 0.002, "plastic", Color(0.2, 0.5, 0.9), 4)
	k.sphere(Vector3(0.26, 1.21, 0.0145), 0.015, "plastic", YELLOW, 8)
	text(d, Transform3D(Basis(Vector3.BACK, -0.06), Vector3(0.22, 1.135, 0.0145)), "come home soon", 20, Color(0.6, 0.2, 0.6))
	# shelf with books, headphones, a plant under a grow light
	k.box(Vector3(0, 0.95, 0.1), Vector3(0.7, 0.02, 0.22), "wood", OAK, 0.004)
	var x := -0.32
	for i in 8:
		var bw := 0.025 + 0.015 * fmod(i * 0.53, 1.0)
		var bh := 0.17 + 0.06 * fmod(i * 0.71, 1.0)
		k.box(Vector3(x + bw * 0.5, 0.96 + bh * 0.5, 0.1), Vector3(bw, bh, 0.15), "paper", [Color(0.5, 0.12, 0.1), Color(0.15, 0.25, 0.4), Color(0.2, 0.35, 0.2), Color(0.8, 0.75, 0.6), Color(0.1, 0.1, 0.12)][i % 5], 0.002)
		x += bw + 0.003
	k.torus(Vector3(0.08, 1.06, 0.1), Vector3(0, 0, 1), 0.07, 0.008, "plastic", BLACK, 18, 6)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.08 + s * 0.07, 1.0, 0.1), Vector3(0.03, 0.06, 0.06), "leather", BLACK, 0.012)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0.25, 0.96, 0.1)), PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.065, 0.11), Vector2(0.06, 0.11)]), "paint", Color(0.65, 0.35, 0.22), 16)
	for i in 7:
		var a := i * 0.9
		var tip := Vector3(0.25 + cos(a) * 0.08, 1.12 + 0.06 * fmod(i * 0.37, 1.0), 0.1 + sin(a) * 0.06)
		k.tube(MeshKit.bend([Vector3(0.25, 1.06, 0.1), (Vector3(0.25, 1.06, 0.1) + tip) * 0.5 + Vector3(0, 0.04, 0), tip], 0.03), 0.003, "plastic", Color(0.25, 0.45, 0.2), 4)
		k.box(tip, Vector3(0.05, 0.004, 0.025), "plastic", Color(0.22, 0.5, 0.22), 0.002, Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, 0.3))
	k.box(Vector3(0.25, 1.42, 0.12), Vector3(0.16, 0.012, 0.04), "glow", Color(1.0, 0.55, 0.9), 0.004)
	k.box(Vector3(0.25, 1.43, 0.12), Vector3(0.17, 0.012, 0.045), "metal", DARK, 0.004)


# --- engineering ---------------------------------------------------------------------

## Electrical distribution switchboard: three sections with breaker rows,
## meters, lamps, a lockout tag and warning labels; cable glands on top.
static func _switchboard(k: MeshKit, d: Array) -> void:
	var w := 1.8
	k.box(Vector3(0, 0.05, 0), Vector3(w, 0.1, 0.5), "paint", DARK, 0.004)
	for i in 3:
		var x := -w / 3.0 + i * w / 3.0
		k.box(Vector3(x, 1.0, 0), Vector3(w / 3.0 - 0.006, 1.8, 0.5), "paint", LIGHT_GREY, 0.008)
		var door := Vector3(x, 1.0, 0.258)
		k.box(door, Vector3(w / 3.0 - 0.03, 1.7, 0.018), "paint", LIGHT_GREY, 0.005)
		k.hinge(Vector3(x - w / 6.0 + 0.02, 1.7, 0.27), Vector3(x - w / 6.0 + 0.02, 0.3, 0.27))
		k.box(Vector3(x + w / 6.0 - 0.05, 1.0, 0.275), Vector3(0.03, 0.14, 0.02), "plastic", BLACK, 0.006)
		# meters and lamps along the top of each door
		k.gauge(Vector3(x - 0.12, 1.6, 0.267), Vector3.BACK, 0.05, 0.4 + i * 0.12)
		k.gauge(Vector3(x + 0.06, 1.6, 0.267), Vector3.BACK, 0.05, 0.55)
		for j in 3:
			k.indicator(Vector3(x - 0.15 + j * 0.05, 1.47, 0.267), Vector3.BACK, 0.006, [LED_G, LED_A, LED_R][j], "led" if j == 0 else "plastic")
		# breaker window: rows of 18 mm modules on DIN rail
		var win := Vector3(x, 1.06, 0.268)
		k.box(win, Vector3(0.44, 0.52, 0.004), "plastic", Color(0.12, 0.12, 0.13), 0.004)
		for r in 3:
			var ry := win.y + 0.17 - r * 0.17
			k.box(Vector3(x, ry, 0.272), Vector3(0.42, 0.035, 0.006), "metal", ALU, 0.001)
			for m in 11:
				var mx := x - 0.18 + m * 0.036
				k.box(Vector3(mx, ry, 0.28), Vector3(0.017, 0.085, 0.018), "plastic", WHITE, 0.002)
				k.box(Vector3(mx, ry + (0.012 if (m + r + i) % 7 != 0 else -0.012), 0.29), Vector3(0.008, 0.018, 0.008), "plastic", [BLUE, BLACK, RED][r], 0.002)
		placard(k, d, Transform3D(Basis.IDENTITY, Vector3(x, 1.38, 0.268)), Vector2(0.3, 0.035), ["DB-1  300 V DC MAIN", "DB-2  LIFE SUPPORT", "DB-3  230 V AC AUX"][i], WHITE, BLACK, 28, true)
		placard(k, d, Transform3D(Basis.IDENTITY, Vector3(x, 0.55, 0.268)), Vector2(0.18, 0.12), "DANGER\n300 V DC\nISOLATE BEFORE OPENING", YELLOW, BLACK, 24)
	# lockout: padlock and red tag on DB-3
	var lk := Vector3(w / 3.0 + w / 6.0 - 0.05, 0.88, 0.29)
	k.torus(lk + Vector3(0, 0.03, 0), Vector3(0, 0, 1), 0.012, 0.0025, "chrome", STEEL, 12, 6)
	k.box(lk, Vector3(0.03, 0.035, 0.014), "plastic", RED, 0.004)
	k.box(lk + Vector3(0.0, -0.07, 0.004), Vector3(0.05, 0.09, 0.002), "paper", RED, 0.0)
	text(d, Transform3D(Basis.IDENTITY, lk + Vector3(0, -0.07, 0.0055)), "DANGER\nDO NOT\nOPERATE", 18, WHITE)
	# cable glands and a tray above
	for i in 9:
		var gx := -0.8 + i * 0.2
		k.cyl(Vector3(gx, 1.9, 0.05), Vector3(gx, 1.94, 0.05), 0.02, "metal", BRASS, 12)
		k.cable(Vector3(gx, 1.94, 0.05), Vector3(gx + 0.05, 2.35, -0.1), 0.02, 0.012, "rubber", [BLACK, ORANGE, BLACK][i % 3])


## Maintenance workstation: steel bench with a vice, tool chest, a rugged
## laptop on the diagnostic port, a thruster motor under repair, parts tray.
static func _workbench(k: MeshKit, d: Array) -> void:
	var w := 2.0
	k.box(Vector3(0, 0.88, 0), Vector3(w, 0.05, 0.75), "wood", Color(0.5, 0.36, 0.22), 0.006)
	k.box(Vector3(0, 0.905, 0.37), Vector3(w, 0.06, 0.02), "metal", STEEL, 0.004)
	for x in [-w * 0.5 + 0.04, w * 0.5 - 0.04]:
		for z in [-0.33, 0.33]:
			k.box(Vector3(x, 0.43, z), Vector3(0.05, 0.86, 0.05), "paint", BLUE_GREY, 0.006)
	k.box(Vector3(0, 0.15, 0), Vector3(w - 0.06, 0.03, 0.7), "paint", BLUE_GREY, 0.004)
	# tool chest with labelled drawers
	k.box(Vector3(0.55, 0.47, 0.0), Vector3(0.7, 0.62, 0.62), "paint", RED, 0.01)
	for i in 5:
		var y := 0.24 + i * 0.115
		k.box(Vector3(0.55, y, 0.315), Vector3(0.66, 0.1, 0.012), "paint", RED * Color(1.05, 1.05, 1.05), 0.004)
		k.box(Vector3(0.55, y + 0.03, 0.326), Vector3(0.4, 0.012, 0.014), "metal", STEEL, 0.004)
		placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0.3, y + 0.02, 0.3225)), Vector2(0.09, 0.022), ["SPANNERS", "SOCKETS", "ELECTRICAL", "TORQUE", "SEALS / O-RINGS"][i], WHITE, BLACK, 20)
	# bench vice
	var v := Vector3(-0.8, 0.905, 0.28)
	k.box(v + Vector3(0, 0.04, 0), Vector3(0.14, 0.08, 0.16), "cast", BLUE, 0.01)
	k.box(v + Vector3(0, 0.1, 0.06), Vector3(0.16, 0.05, 0.03), "cast", BLUE, 0.006)
	k.box(v + Vector3(0, 0.1, -0.02), Vector3(0.16, 0.05, 0.03), "cast", BLUE, 0.006)
	k.cyl(v + Vector3(0, 0.06, 0.08), v + Vector3(0, 0.06, 0.2), 0.009, "chrome", STEEL, 10)
	k.cyl(v + Vector3(-0.08, 0.06, 0.2), v + Vector3(0.08, 0.06, 0.2), 0.006, "chrome", STEEL, 8)
	# rugged laptop, cable to the diagnostic port
	var lp := Vector3(-0.25, 0.905, 0.1)
	k.box(lp + Vector3(0, 0.012, 0), Vector3(0.36, 0.024, 0.26), "rubber", Color(0.12, 0.13, 0.12), 0.01)
	k.box(lp + Vector3(0, 0.026, 0.03), Vector3(0.3, 0.003, 0.12), "plastic", BLACK, 0.002)
	var lb := Basis(Vector3.RIGHT, -0.3)
	k.box(lp + Vector3(0, 0.15, -0.16), Vector3(0.36, 0.25, 0.02), "rubber", Color(0.12, 0.13, 0.12), 0.01, lb)
	screen(d, Transform3D(lb, lp + Vector3(0, 0.15, -0.16) + lb * Vector3(0, 0, 0.0105)), Vector2(0.3, 0.19), "diag")
	k.cable(lp + Vector3(0.18, 0.012, -0.05), Vector3(0.0, 1.05, -0.37), 0.15, 0.004, "rubber", YELLOW)
	# thruster motor on the bench, end cap removed, O-rings beside it
	var m := Vector3(0.1, 0.905, 0.12)
	k.cyl(m + Vector3(0, 0.09, -0.1), m + Vector3(0, 0.09, 0.12), 0.08, "metal", Color(0.3, 0.3, 0.32), 22, 0.01)
	k.ring(m + Vector3(0, 0.09, 0.12), m + Vector3(0, 0.09, 0.135), 0.08, 0.02, "metal", ALU, 22)
	for i in 6:
		var a := i * TAU / 6.0
		k.screws([m + Vector3(cos(a) * 0.068, 0.09 + sin(a) * 0.068, 0.135)], Vector3.BACK, 0.006, "metal", STEEL, true)
	k.box(m + Vector3(0, 0.005, 0), Vector3(0.14, 0.01, 0.2), "rubber", BLACK, 0.004)
	k.torus(m + Vector3(0.15, 0.004, 0.05), Vector3.UP, 0.05, 0.004, "rubber", BLACK, 18, 6)
	k.torus(m + Vector3(0.17, 0.004, -0.05), Vector3.UP, 0.035, 0.003, "rubber", BLACK, 18, 6)
	# loose tools
	k.box(Vector3(-0.55, 0.912, -0.05), Vector3(0.2, 0.008, 0.025), "chrome", STEEL, 0.003, Basis(Vector3.UP, 0.4))
	k.torus(Vector3(-0.64, 0.912, -0.01), Vector3.UP, 0.016, 0.005, "chrome", STEEL, 12, 6)
	k.cyl(Vector3(-0.45, 0.915, 0.1), Vector3(-0.3, 0.915, 0.06), 0.012, "rubber", YELLOW, 10)
	k.cyl(Vector3(-0.3, 0.915, 0.06), Vector3(-0.24, 0.915, 0.045), 0.003, "chrome", STEEL, 6)
	# magnifier task lamp on an arm
	k.cyl(Vector3(0.85, 0.905, -0.3), Vector3(0.85, 0.93, -0.3), 0.05, "metal", DARK, 16)
	k.tube(MeshKit.bend([Vector3(0.85, 0.93, -0.3), Vector3(0.85, 1.35, -0.25), Vector3(0.6, 1.3, -0.05)], 0.08), 0.009, "metal", DARK, 8)
	k.torus(Vector3(0.6, 1.27, -0.05), Vector3.UP, 0.08, 0.015, "plastic", DARK, 20, 8)
	k.cyl(Vector3(0.6, 1.265, -0.05), Vector3(0.6, 1.26, -0.05), 0.075, "glow", LED_W, 18)


## Tool / spares wall: pegboard with outlined tools and labelled bins.
static func _toolwall(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 1.3, -0.01), Vector3(1.6, 0.9, 0.02), "paint", Color(0.62, 0.6, 0.55), 0.004)
	for ix in 31:
		for iy in 17:
			if (ix + iy) % 2 == 0:
				k.box(Vector3(-0.75 + ix * 0.05, 0.9 + iy * 0.05, 0.0005), Vector3(0.008, 0.008, 0.001), "rubber", BLACK, 0.0)
	var tools := [[-0.6, 1.5, 0.3, "spanner"], [-0.45, 1.5, 0.26, "spanner"], [-0.3, 1.52, 0.22, "spanner"], [-0.12, 1.45, 0.25, "driver"], [-0.02, 1.45, 0.22, "driver"], [0.08, 1.45, 0.2, "driver"], [0.3, 1.45, 0.3, "hammer"], [0.55, 1.45, 0.28, "pliers"]]
	for t in tools:
		var p := Vector3(t[0], t[1], 0.02)
		var L: float = t[2]
		match t[3]:
			"spanner":
				k.box(p, Vector3(0.022, L, 0.006), "chrome", STEEL, 0.003)
				k.torus(p + Vector3(0, L * 0.5, 0), Vector3.BACK, 0.02, 0.006, "chrome", STEEL, 12, 6)
			"driver":
				k.cyl(p + Vector3(0, L * 0.5, 0), p + Vector3(0, L * 0.05, 0), 0.013, "plastic", [RED, YELLOW, BLUE][int(L * 100.0) % 3], 10, 0.003)
				k.cyl(p + Vector3(0, L * 0.05, 0), p - Vector3(0, L * 0.5, 0), 0.0035, "chrome", STEEL, 6)
			"hammer":
				k.cyl(p - Vector3(0, L * 0.5, 0), p + Vector3(0, L * 0.4, 0), 0.012, "wood", OAK, 10)
				k.box(p + Vector3(0, L * 0.45, 0), Vector3(0.11, 0.035, 0.03), "cast", DARK, 0.006)
			"pliers":
				k.box(p + Vector3(-0.012, 0, 0), Vector3(0.012, L, 0.008), "plastic", RED, 0.004, Basis(Vector3.BACK, 0.06))
				k.box(p + Vector3(0.012, 0, 0), Vector3(0.012, L, 0.008), "plastic", RED, 0.004, Basis(Vector3.BACK, -0.06))
				k.box(p + Vector3(0, L * 0.5, 0), Vector3(0.025, 0.06, 0.01), "chrome", STEEL, 0.004)
	# stacked parts bins
	for r in 2:
		for i in 6:
			var c := Vector3(-0.62 + i * 0.25, 0.98 + r * 0.17, 0.09)
			k.box(c, Vector3(0.22, 0.14, 0.17), "plastic", [BLUE, YELLOW, BLUE, RED, BLUE, Color(0.3, 0.3, 0.32)][i], 0.008)
			k.box(c + Vector3(0, 0.0, 0.086), Vector3(0.12, 0.035, 0.002), "label", WHITE, 0.0)
			text(d, Transform3D(Basis.IDENTITY, c + Vector3(0, 0, 0.0875)), ["M6 BOLTS", "M8 BOLTS", "O-RINGS", "FUSES", "CONNECTORS", "SHACKLES", "CABLE TIES", "HOSE CLAMPS", "ANODES", "BEARINGS", "FILTERS", "GLANDS"][r * 6 + i], 22, BLACK)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.72, 0.002)), Vector2(0.5, 0.05), "RETURN EVERY TOOL. FOD KILLS THRUSTERS.", YELLOW, BLACK, 28, true)


## Seawater / hydraulic pump skid: motor with cooling fins, coupling
## guard, volute, flanged pipework, gauge and isolation valve.
static func _pump_skid(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.06, 0), Vector3(1.3, 0.12, 0.6), "paint", GREEN, 0.006)
	k.box(Vector3(0, 0.125, 0), Vector3(1.25, 0.01, 0.55), "metal", STEEL, 0.002)
	var mc := Vector3(-0.3, 0.38, 0)
	k.cyl(mc + Vector3(-0.3, 0, 0), mc + Vector3(0.22, 0, 0), 0.2, "paint", BLUE, 28, 0.02)
	for i in 14:
		var a := i * TAU / 14.0
		k.box(mc + Vector3(-0.04, sin(a) * 0.205, cos(a) * 0.205), Vector3(0.5, 0.012, 0.02), "paint", BLUE, 0.003, Basis(Vector3.RIGHT, a))
	k.lathe(MeshKit._frame(mc + Vector3(-0.3, 0, 0), mc + Vector3(-0.42, 0, 0)), PackedVector2Array([Vector2(0.19, 0), Vector2(0.17, 0.08), Vector2(0.06, 0.12), Vector2(0, 0.12)]), "paint", BLUE, 24)
	k.grille(Transform3D(Basis(Vector3.UP, -PI * 0.5), mc + Vector3(-0.415, 0, 0)), 0.18, 0.18, 6, BLUE)
	k.box(mc + Vector3(-0.05, -0.2, 0), Vector3(0.4, 0.1, 0.34), "paint", GREEN, 0.006)
	k.box(mc + Vector3(0.0, 0.22, 0.0), Vector3(0.2, 0.08, 0.16), "paint", BLUE, 0.008)
	k.cable(mc + Vector3(0, 0.26, 0.05), mc + Vector3(-0.2, 1.4, -0.3), -0.2, 0.014, "rubber", ORANGE)
	# coupling guard: perforated yellow half-shell
	k.cyl(mc + Vector3(0.22, 0, 0), mc + Vector3(0.38, 0, 0), 0.12, "paint", YELLOW, 20, 0.006)
	text(d, Transform3D(Basis(Vector3.UP, PI * 0.5), mc + Vector3(0.3, 0.0, 0.121)), "", 10)
	# pump volute and pipework
	var pc := Vector3(0.48, 0.34, 0)
	k.lathe(MeshKit._frame(pc + Vector3(-0.1, 0, 0), pc + Vector3(0.12, 0, 0)), PackedVector2Array([Vector2(0.05, 0), Vector2(0.2, 0.02), Vector2(0.21, 0.08), Vector2(0.19, 0.16), Vector2(0.08, 0.2), Vector2(0.06, 0.22)]), "cast", Color(0.25, 0.3, 0.28), 24)
	for f in [[pc + Vector3(0.22, 0, 0), Vector3(1, 0, 0)], [pc + Vector3(0, 0.22, 0), Vector3(0, 1, 0)]]:
		var a: Vector3 = f[0]
		var dir: Vector3 = f[1]
		k.cyl(a, a + dir * 0.03, 0.1, "cast", Color(0.25, 0.3, 0.28), 20)
		for i in 6:
			var ang := i * TAU / 6.0
			var off := Basis(dir, ang) * (Vector3(0, 0, 0.075) if dir.x != 0.0 else Vector3(0.075, 0, 0))
			k.screws([a + dir * 0.03 + off], dir, 0.009, "metal", STEEL, true)
	k.cyl(pc + Vector3(0, 0.25, 0), pc + Vector3(0, 0.9, 0), 0.06, "paint", GREEN, 18)
	k.tube(MeshKit.bend([pc + Vector3(0.25, 0, 0), pc + Vector3(0.5, 0, 0), pc + Vector3(0.5, 0.0, -0.4)], 0.15), 0.06, "paint", GREEN, 16)
	k.gauge(pc + Vector3(0, 0.6, 0.065), Vector3.BACK, 0.05, 0.62)
	k.cyl(pc + Vector3(0, 0.75, 0), pc + Vector3(0, 0.75, 0.12), 0.012, "chrome", STEEL, 8)
	k.torus(pc + Vector3(0, 0.75, 0.12), Vector3.BACK, 0.09, 0.009, "paint", RED, 24, 8)
	for i in 4:
		var a := i * PI * 0.5 + 0.3
		k.cyl(pc + Vector3(0, 0.75, 0.12), pc + Vector3(cos(a) * 0.09, 0.75 + sin(a) * 0.09, 0.12), 0.005, "paint", RED, 6)
	placard(k, d, Transform3D(Basis.IDENTITY, mc + Vector3(-0.05, -0.2, 0.172)), Vector2(0.28, 0.06), "SW COOLING PUMP P-2\n7.5 KW  3400 RPM", WHITE, BLACK, 22, true)
	placard(k, d, Transform3D(Basis(Vector3.UP, PI * 0.5), mc + Vector3(0.39, 0.06, 0.0)), Vector2(0.12, 0.06), "ROTATING\nPARTS", YELLOW, BLACK, 22)


## CO2 scrubber: twin canisters with clamps, a blower and ducting.
static func _scrubber(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.05, 0), Vector3(0.9, 0.1, 0.5), "paint", DARK, 0.004)
	for s in [-1.0, 1.0]:
		var c := Vector3(s * 0.22, 0.1, 0)
		k.lathe(Transform3D(Basis.IDENTITY, c), PackedVector2Array([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.17, 0.02), Vector2(0.17, 0.9), Vector2(0.14, 0.97), Vector2(0.05, 1.0), Vector2(0.05, 1.05)]), "paint", WHITE, 24)
		for y in [0.25, 0.75]:
			k.torus(c + Vector3(0, y, 0), Vector3.UP, 0.172, 0.01, "metal", STEEL, 28, 6)
			k.box(c + Vector3(0, y, 0.18), Vector3(0.03, 0.03, 0.03), "metal", STEEL, 0.004)
		placard(k, d, Transform3D(Basis.IDENTITY, c + Vector3(0, 0.5, 0.171)), Vector2(0.14, 0.1), "LiOH\nCANISTER %s\nCHANGE 14 D" % ("A" if s < 0 else "B"), WHITE, BLACK, 22)
		k.tube(MeshKit.bend([c + Vector3(0, 1.05, 0), c + Vector3(0, 1.25, 0), Vector3(0, 1.25, 0)], 0.1), 0.045, "metal", ALU, 12)
	k.box(Vector3(0, 1.35, 0), Vector3(0.36, 0.26, 0.3), "paint", LIGHT_GREY, 0.012)
	k.grille(Transform3D(Basis.IDENTITY, Vector3(0, 1.35, 0.152)), 0.24, 0.16, 7, LIGHT_GREY)
	k.indicator(Vector3(0.14, 1.44, 0.152), Vector3.BACK, 0.005, LED_G)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.52, 0.1)), Vector2(0.3, 0.03), "CO2 REMOVAL  ·  BLOWER B-1", WHITE, BLACK, 24)


## Lithium battery bank with module handles and a BMS display.
static func _battery_rack(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.95, -0.02), Vector3(1.2, 1.9, 0.5), "paint", DARK, 0.006)
	for r in 6:
		for c in 3:
			var p := Vector3(-0.38 + c * 0.38, 0.2 + r * 0.25, 0.235)
			k.box(p, Vector3(0.36, 0.22, 0.02), "paint", Color(0.2, 0.22, 0.24), 0.005)
			k.box(p + Vector3(0, 0.07, 0.02), Vector3(0.14, 0.02, 0.025), "metal", STEEL, 0.006)
			k.indicator(p + Vector3(0.14, -0.07, 0.01), Vector3.BACK, 0.003, LED_G)
			text(d, Transform3D(Basis.IDENTITY, p + Vector3(-0.08, -0.06, 0.011)), "BM-%d%d  48 V" % [r + 1, c + 1], 20, Color(0.8, 0.8, 0.78))
	k.box(Vector3(0, 1.75, 0.235), Vector3(0.5, 0.15, 0.02), "plastic", BLACK, 0.004)
	screen(d, Transform3D(Basis.IDENTITY, Vector3(0, 1.75, 0.2465)), Vector2(0.46, 0.12), "diag")
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0.45, 1.75, 0.246)), Vector2(0.12, 0.12), "LITHIUM\nBATTERY\nNO WATER", ORANGE, BLACK, 22)


# --- ROV and hangar ----------------------------------------------------------------------

## Work-class research ROV "TETHYS" (1.6 x 1.0 x 1.1 m): aluminium frame,
## syntactic foam float, ducted thrusters, pan-tilt cameras, LED lights,
## 7-function manipulator, sample skid, HPU and junction bottles.
static func _rov(k: MeshKit, d: Array) -> void:
	var fc := Color(0.75, 0.76, 0.77)
	for x in [-0.78, 0.78]:
		for z in [-0.48, 0.48]:
			k.box(Vector3(x, 0.45, z), Vector3(0.05, 0.9, 0.05), "metal", fc, 0.006)
	for y in [0.03, 0.5]:
		for z in [-0.48, 0.48]:
			k.box(Vector3(0, y, z), Vector3(1.6, 0.05, 0.05), "metal", fc, 0.006)
		for x in [-0.78, 0.0, 0.78]:
			k.box(Vector3(x, y, 0), Vector3(0.05, 0.05, 1.0), "metal", fc, 0.006)
	# skids
	for z in [-0.45, 0.45]:
		k.box(Vector3(0, -0.02, z), Vector3(1.7, 0.04, 0.08), "plastic", Color(0.2, 0.2, 0.2), 0.012)
	# syntactic foam float with lifting point and markings
	k.box(Vector3(0, 0.75, 0), Vector3(1.66, 0.42, 1.08), "paint", YELLOW, 0.07)
	k.box(Vector3(0, 0.97, 0), Vector3(1.5, 0.03, 0.9), "paint", YELLOW * Color(0.95, 0.95, 0.95), 0.012)
	k.cyl(Vector3(0, 0.98, 0), Vector3(0, 1.04, 0), 0.07, "metal", STEEL, 16, 0.006)
	k.torus(Vector3(0, 1.1, 0), Vector3(1, 0, 0), 0.05, 0.012, "metal", STEEL, 16, 8)
	text(d, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.76, 0.5405)), "TETHYS", 160, Color(0.08, 0.08, 0.08))
	text(d, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.76, -0.5405)), "TETHYS", 160, Color(0.08, 0.08, 0.08))
	text(d, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.8305, 0.82, 0.0)), "ROV-1  ·  6500 M", 60, Color(0.08, 0.08, 0.08))
	# thrusters: 4 vectored horizontal (ducts at the corners) + 2 vertical
	for p in [Vector3(-0.62, 0.3, -0.36), Vector3(-0.62, 0.3, 0.36), Vector3(0.62, 0.3, -0.36), Vector3(0.62, 0.3, 0.36)]:
		var dir := Vector3(signf(p.x) * 0.7, 0, signf(p.z) * 0.7).normalized()
		k.ring(p - dir * 0.08, p + dir * 0.08, 0.1, 0.012, "plastic", BLACK, 22)
		k.cyl(p - dir * 0.06, p + dir * 0.03, 0.035, "metal", Color(0.3, 0.3, 0.32), 14, 0.008)
		for b in 3:
			var ax := dir.cross(Vector3.UP).normalized().rotated(dir, b * TAU / 3.0)
			k.box(p + ax * 0.05, Vector3(0.04, 0.004, 0.02), "plastic", Color(0.15, 0.15, 0.15), 0.002, Basis.looking_at(ax, dir).rotated(ax, 0.4))
	for x in [-0.3, 0.3]:
		var p := Vector3(x, 0.75, 0)
		k.ring(p - Vector3(0, 0.22, 0), p + Vector3(0, 0.22, 0), 0.11, 0.012, "plastic", BLACK, 22)
	# electronics bottle and HPU
	k.cyl(Vector3(-0.55, 0.25, 0), Vector3(0.35, 0.25, 0), 0.12, "metal", Color(0.3, 0.32, 0.36), 24, 0.02)
	for x in [-0.45, 0.25]:
		k.torus(Vector3(x, 0.25, 0), Vector3.RIGHT, 0.122, 0.01, "metal", STEEL, 24, 6)
	k.box(Vector3(0.05, 0.25, -0.3), Vector3(0.5, 0.25, 0.2), "paint", Color(0.85, 0.42, 0.1), 0.02)
	for i in 4:
		k.cable(Vector3(-0.2 + i * 0.12, 0.25, -0.2), Vector3(-0.5 + i * 0.1, 0.45, 0.2), 0.1, 0.008, "rubber", [BLACK, ORANGE, BLACK, YELLOW][i])
	# camera on pan-tilt with dome port, two fixed cameras
	var cam := Vector3(0.86, 0.42, 0.0)
	k.box(cam + Vector3(-0.05, 0, 0), Vector3(0.06, 0.12, 0.16), "metal", DARK, 0.01)
	k.cyl(cam, cam + Vector3(0.14, 0, 0), 0.055, "metal", ALU, 18, 0.008)
	k.sphere(cam + Vector3(0.14, 0, 0), 0.05, "glass", Color.WHITE, 16)
	k.sphere(cam + Vector3(0.13, 0, 0), 0.025, "screen", BLACK, 12)
	for z in [-0.3, 0.3]:
		var fcp := Vector3(0.82, 0.12, z)
		k.cyl(fcp, fcp + Vector3(0.12, 0, 0), 0.035, "metal", DARK, 14, 0.006)
		k.cyl(fcp + Vector3(0.12, 0, 0), fcp + Vector3(0.125, 0, 0), 0.028, "glass", Color.WHITE, 14)
	# LED light heads (lens = emissive, follows the ROV light state)
	for p in [Vector3(0.82, 0.52, -0.42), Vector3(0.82, 0.52, 0.42), Vector3(0.82, 0.03, -0.2), Vector3(0.82, 0.03, 0.2)]:
		k.cyl(p, p + Vector3(0.1, 0, 0), 0.05, "metal", DARK, 16, 0.008)
		for i in 6:
			var a := i * TAU / 6.0
			k.box(p + Vector3(0.03, cos(a) * 0.05, sin(a) * 0.05), Vector3(0.05, 0.006, 0.012), "metal", DARK, 0.002, Basis(Vector3.RIGHT, a))
		k.cyl(p + Vector3(0.1, 0, 0), p + Vector3(0.105, 0, 0), 0.042, "lamp", Color(0.95, 0.97, 1.0), 16)
	# 7-function manipulator arm, folded
	var sh := Vector3(0.7, 0.08, 0.3)
	k.cyl(sh + Vector3(0, -0.03, 0), sh + Vector3(0, 0.06, 0), 0.05, "metal", Color(0.4, 0.4, 0.42), 16)
	var el := sh + Vector3(0.2, 0.12, -0.02)
	var wr := el + Vector3(0.18, -0.1, 0.0)
	k.cyl(sh + Vector3(0, 0.04, 0), el, 0.035, "metal", Color(0.65, 0.66, 0.67), 14, 0.006)
	k.sphere(el, 0.04, "metal", Color(0.4, 0.4, 0.42), 12)
	k.cyl(el, wr, 0.03, "metal", Color(0.65, 0.66, 0.67), 14, 0.006)
	k.cyl(wr, wr + Vector3(0.08, 0.0, 0), 0.028, "metal", DARK, 14, 0.004)
	for s in [-1.0, 1.0]:
		k.box(wr + Vector3(0.13, s * 0.02, 0), Vector3(0.08, 0.012, 0.03), "metal", STEEL, 0.003, Basis(Vector3.BACK, s * 0.25))
	k.tube(MeshKit.bend([sh + Vector3(-0.02, 0.06, 0.04), el + Vector3(-0.05, 0.05, 0.04), wr + Vector3(0, 0.04, 0.04)], 0.06), 0.007, "rubber", Color(0.1, 0.1, 0.1), 6)
	# sample skid basket under the front
	for i in 5:
		k.box(Vector3(0.55, 0.06, -0.35 + i * 0.12), Vector3(0.3, 0.008, 0.008), "metal", STEEL, 0.0)
	k.cyl(Vector3(0.5, 0.07, -0.15), Vector3(0.5, 0.25, -0.15), 0.035, "plastic", Color(0.85, 0.85, 0.82), 12)
	k.cyl(Vector3(0.6, 0.07, -0.25), Vector3(0.6, 0.22, -0.25), 0.035, "plastic", Color(0.85, 0.85, 0.82), 12)
	# tether termination with bend restrictor
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(-0.3, 0.96, 0)), PackedVector2Array([Vector2(0.06, 0), Vector2(0.05, 0.05), Vector2(0.03, 0.2), Vector2(0.025, 0.28)]), "rubber", Color(0.12, 0.12, 0.12), 16)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0.45, 0.62, 0.541)), Vector2(0.2, 0.07), "DANGER\nTHRUSTERS MAY START", YELLOW, BLACK, 22)
	# consolidated baseline: guard grilles on the horizontal thruster ducts,
	# grab bars and bolts on the float, the hydraulic compensator, hoses from
	# the HPU to the arm, a recovery flasher and anodes (silhouette unchanged)
	for p in [Vector3(-0.62, 0.3, -0.36), Vector3(-0.62, 0.3, 0.36), Vector3(0.62, 0.3, -0.36), Vector3(0.62, 0.3, 0.36)]:
		var dir := Vector3(signf(p.x) * 0.7, 0, signf(p.z) * 0.7).normalized()
		var side := dir.cross(Vector3.UP).normalized()
		for i in 3:
			var o: Vector3 = p + dir * 0.085 + Vector3.UP * (i - 1) * 0.06
			k.cyl(o - side * 0.095, o + side * 0.095, 0.004, "metal", STEEL, 6, 0.0)
		k.cyl(p + dir * 0.085 - Vector3.UP * 0.095, p + dir * 0.085 + Vector3.UP * 0.095, 0.004, "metal", STEEL, 6, 0.0)
	for z in [-0.56, 0.56]:
		k.tube(MeshKit.bend([Vector3(-0.5, 0.8, z * 0.97), Vector3(-0.5, 0.8, z), Vector3(0.5, 0.8, z), Vector3(0.5, 0.8, z * 0.97)], 0.04), 0.012, "paint", ORANGE, 8)
		var bolts := []
		for i in 7:
			bolts.append(Vector3(-0.72 + i * 0.24, 0.6, z * 0.968))
		k.screws(bolts, Vector3(0, 0, signf(z)), 0.008, "metal", STEEL, true)
	k.cyl(Vector3(-0.68, 0.1, -0.2), Vector3(-0.68, 0.38, -0.2), 0.045, "metal", Color(0.55, 0.57, 0.6), 14, 0.008)
	k.cyl(Vector3(-0.68, 0.38, -0.2), Vector3(-0.68, 0.41, -0.2), 0.02, "metal", STEEL, 10, 0.003)
	k.tube(MeshKit.bend([Vector3(0.3, 0.25, -0.3), Vector3(0.55, 0.2, -0.1), Vector3(0.7, 0.12, 0.25)], 0.08), 0.009, "rubber", Color(0.1, 0.1, 0.1), 6)
	k.tube(MeshKit.bend([Vector3(0.3, 0.28, -0.28), Vector3(0.58, 0.24, -0.08), Vector3(0.72, 0.14, 0.27)], 0.08), 0.009, "rubber", Color(0.1, 0.1, 0.1), 6)
	k.cyl(Vector3(-0.55, 0.97, 0.35), Vector3(-0.55, 1.06, 0.35), 0.025, "plastic", Color(0.15, 0.15, 0.15), 10)
	k.sphere(Vector3(-0.55, 1.08, 0.35), 0.022, "glass", Color(1.0, 0.95, 0.8), 10)
	for x in [-0.4, 0.4]:
		k.box(Vector3(x, 0.03, 0.0), Vector3(0.12, 0.035, 0.06), "metal", Color(0.6, 0.62, 0.64), 0.008)
	text(d, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.8305, 0.82, 0.0)), "LIFT HERE ONLY  ·  吊り点", 44, Color(0.08, 0.08, 0.08))


## Tether winch on its gantry: drum with flanges, level wind, motor and
## gearbox, sheave block that leads the tether down to the ROV.
static func _winch(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.05, 0), Vector3(1.4, 0.1, 0.9), "paint", YELLOW, 0.008)
	for x in [-0.6, 0.6]:
		k.box(Vector3(x, 0.45, 0), Vector3(0.08, 0.7, 0.6), "paint", YELLOW, 0.01)
	k.cyl(Vector3(-0.56, 0.45, 0), Vector3(0.56, 0.45, 0), 0.22, "metal", Color(0.3, 0.3, 0.32), 30, 0.004)
	for x in [-0.52, 0.52]:
		k.cyl(Vector3(x - 0.02, 0.45, 0), Vector3(x + 0.02, 0.45, 0), 0.34, "paint", YELLOW, 30, 0.006)
	# tether wraps: tori across the drum
	for i in 24:
		var x := -0.48 + i * 0.04
		k.torus(Vector3(x, 0.45, 0), Vector3.RIGHT, 0.245, 0.018, "rubber", ORANGE, 24, 6)
	k.box(Vector3(0, 0.85, 0.32), Vector3(1.1, 0.05, 0.05), "metal", STEEL, 0.006)
	k.cyl(Vector3(-0.5, 0.78, 0.32), Vector3(0.5, 0.78, 0.32), 0.015, "chrome", STEEL, 10)
	k.box(Vector3(0.1, 0.8, 0.32), Vector3(0.1, 0.1, 0.1), "paint", DARK, 0.01)
	k.cyl(Vector3(0.64, 0.45, 0), Vector3(0.95, 0.45, 0), 0.16, "paint", BLUE, 24, 0.02)
	k.box(Vector3(0.75, 0.45, 0), Vector3(0.18, 0.36, 0.3), "paint", BLUE, 0.02)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(-0.3, 0.2, 0.452)), Vector2(0.3, 0.07), "TMS WINCH W-1  SWL 2.5 T\nKEEP CLEAR OF TETHER", YELLOW, BLACK, 22, true)


## Hydraulic power unit with reservoir, pump, accumulator and gauges.
static func _hpu(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.05, 0), Vector3(1.0, 0.1, 0.6), "paint", DARK, 0.004)
	k.box(Vector3(-0.2, 0.42, 0), Vector3(0.55, 0.64, 0.5), "paint", BLUE_GREY, 0.01)
	k.box(Vector3(-0.2, 0.45, 0.255), Vector3(0.06, 0.25, 0.012), "glass", Color.WHITE, 0.003)
	k.cyl(Vector3(0.32, 0.1, 0.0), Vector3(0.32, 0.95, 0.0), 0.12, "paint", RED, 22, 0.05)
	for i in 3:
		k.gauge(Vector3(-0.35 + i * 0.15, 0.85, 0.2), Vector3(0, 0.5, 1).normalized(), 0.04, 0.3 + i * 0.2)
	k.box(Vector3(-0.2, 0.8, 0.15), Vector3(0.5, 0.15, 0.1), "paint", BLUE_GREY, 0.008)
	for i in 3:
		k.tube(MeshKit.bend([Vector3(-0.4 + i * 0.12, 0.75, -0.2), Vector3(-0.4 + i * 0.12, 1.2, -0.25), Vector3(-0.2 + i * 0.12, 1.6, 0.2)], 0.15), 0.012, "rubber", BLACK, 6)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(-0.2, 0.25, 0.256)), Vector2(0.3, 0.06), "HPU-1  210 BAR\nHYDRAULIC OIL HLP 32", WHITE, BLACK, 22, true)


# --- observation dome ---------------------------------------------------------------

## Reclining lounge chair: swivel aluminium base, upholstered leather seat,
## back and headrest, oak armrests. Faces +Z.
static func _lounge(k: MeshKit, d: Array) -> void:
	k.lathe(Transform3D(Basis.IDENTITY, Vector3.ZERO), PackedVector2Array([Vector2(0, 0), Vector2(0.34, 0), Vector2(0.34, 0.012), Vector2(0.3, 0.03), Vector2(0.06, 0.05), Vector2(0.05, 0.3), Vector2(0, 0.31)]), "chrome", ALU, 32)
	k.box(Vector3(0, 0.33, 0.02), Vector3(0.62, 0.05, 0.6), "metal", DARK, 0.012)
	var lc := Color(0.36, 0.2, 0.12)
	k.box(Vector3(0, 0.42, 0.06), Vector3(0.6, 0.14, 0.62), "leather", lc, 0.06)
	k.box(Vector3(0, 0.44, 0.33), Vector3(0.58, 0.12, 0.14), "leather", lc, 0.055, Basis(Vector3.RIGHT, 0.25))
	var bb := Basis(Vector3.RIGHT, -0.38)
	k.box(Vector3(0, 0.78, -0.25), Vector3(0.6, 0.62, 0.16), "leather", lc, 0.07, bb)
	k.box(Vector3(0, 1.13, -0.4), Vector3(0.42, 0.18, 0.15), "leather", lc, 0.07, bb)
	for i in 3:
		k.box(Vector3(0, 0.62 + i * 0.16, -0.17 - i * 0.06), Vector3(0.5, 0.008, 0.02), "leather", lc * Color(0.8, 0.8, 0.8), 0.004, bb)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.34, 0.5, 0.02), Vector3(0.06, 0.28, 0.5), "leather", lc, 0.03)
		k.box(Vector3(s * 0.34, 0.655, 0.05), Vector3(0.09, 0.035, 0.56), "wood", OAK, 0.012)
	k.box(Vector3(0.3, 0.3, 0.1), Vector3(0.04, 0.03, 0.06), "plastic", BLACK, 0.008)
	# a folded blanket over one arm
	k.box(Vector3(-0.34, 0.69, 0.05), Vector3(0.14, 0.04, 0.4), "fabric", Color(0.55, 0.15, 0.12), 0.02)
	k.box(Vector3(-0.4, 0.55, 0.05), Vector3(0.03, 0.28, 0.38), "fabric", Color(0.55, 0.15, 0.12), 0.012)


## Round side table with a reading lamp, a mug and a field notebook.
static func _dome_table(k: MeshKit, d: Array) -> void:
	k.lathe(Transform3D(Basis.IDENTITY, Vector3.ZERO), PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.01), Vector2(0.04, 0.03), Vector2(0.025, 0.55), Vector2(0.025, 0.55), Vector2(0.25, 0.55), Vector2(0.26, 0.57), Vector2(0.25, 0.585), Vector2(0, 0.585)]), "wood", OAK, 36)
	_mug(k, Vector3(0.1, 0.585, 0.08), Color(0.85, 0.85, 0.82))
	k.box(Vector3(-0.08, 0.595, 0.04), Vector3(0.15, 0.018, 0.21), "leather", Color(0.15, 0.22, 0.18), 0.004, Basis(Vector3.UP, 0.3))
	k.box(Vector3(-0.08, 0.6, 0.04), Vector3(0.14, 0.012, 0.2), "paper", Color(0.92, 0.9, 0.84), 0.002, Basis(Vector3.UP, 0.3))
	k.cyl(Vector3(-0.12, 0.612, 0.1), Vector3(0.0, 0.612, -0.02), 0.004, "plastic", BLACK, 6)
	# low lamp: shade glows warm (glow finish follows the lamp switch)
	k.cyl(Vector3(0.1, 0.585, -0.12), Vector3(0.1, 0.6, -0.12), 0.06, "metal", DARK, 16)
	k.cyl(Vector3(0.1, 0.6, -0.12), Vector3(0.1, 0.86, -0.12), 0.008, "metal", DARK, 8)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0.1, 0.8, -0.12)), PackedVector2Array([Vector2(0.11, 0), Vector2(0.07, 0.13)]), "glow", Color(1.0, 0.78, 0.5), 20)


# --- hub, airlock and general fittings --------------------------------------------------

## Fire extinguisher on a wall bracket.
static func _extinguisher(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.35, -0.08), Vector3(0.1, 0.25, 0.01), "metal", DARK, 0.003)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.08, 0.02), Vector2(0.08, 0.5), Vector2(0.06, 0.56), Vector2(0.02, 0.58), Vector2(0.02, 0.6)]), "paint", RED, 20)
	k.box(Vector3(0, 0.63, 0), Vector3(0.03, 0.05, 0.08), "metal", BLACK, 0.006)
	k.box(Vector3(0, 0.66, 0.03), Vector3(0.02, 0.01, 0.1), "metal", BLACK, 0.004)
	k.tube(MeshKit.bend([Vector3(0.02, 0.62, 0.03), Vector3(0.09, 0.45, 0.06), Vector3(0.08, 0.2, 0.05)], 0.06), 0.008, "rubber", BLACK, 6)
	k.gauge(Vector3(-0.025, 0.63, 0.03), Vector3(-1, 0, 1).normalized(), 0.012, 0.6)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0.081)), Vector2(0.1, 0.14), "FIRE\nEXTINGUISHER\nCO2  5 KG", WHITE, RED, 22)


## Wall-mounted first aid and emergency breathing apparatus case.
static func _emergency_case(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.25, 0.08), Vector3(0.5, 0.5, 0.16), "paint", Color(0.2, 0.55, 0.3), 0.012)
	k.box(Vector3(0, 0.25, 0.165), Vector3(0.12, 0.035, 0.004), "label", WHITE, 0.0)
	k.box(Vector3(0, 0.25, 0.165), Vector3(0.035, 0.12, 0.004), "label", WHITE, 0.0)
	k.box(Vector3(0.2, 0.25, 0.17), Vector3(0.03, 0.12, 0.02), "plastic", BLACK, 0.006)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0.1615)), Vector2(0.4, 0.05), "FIRST AID  ·  EBA x2", WHITE, BLACK, 26)


## Escape trunk ladder up to the hub's top hatch.
static func _ladder(k: MeshKit, d: Array) -> void:
	for x in [-0.2, 0.2]:
		k.box(Vector3(x, 1.5, 0), Vector3(0.04, 3.0, 0.06), "paint", YELLOW, 0.008)
	for i in 10:
		k.cyl(Vector3(-0.2, 0.25 + i * 0.28, 0), Vector3(0.2, 0.25 + i * 0.28, 0), 0.014, "metal", STEEL, 10)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.9, 0.032)), Vector2(0.3, 0.06), "ESCAPE TRUNK  ·  NOT FOR USE AT DEPTH", YELLOW, BLACK, 22)


## Hull-penetrator panel: rows of cable glands with labelled cables.
static func _penetrators(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0, 0), Vector3(0.6, 0.4, 0.04), "paint", Color(0.55, 0.56, 0.55), 0.01)
	k.corner_screws(Vector3(0, 0, 0.02), Vector2(0.3, 0.2), Vector3.BACK, 0.02, 0.006)
	for r in 2:
		for i in 5:
			var p := Vector3(-0.2 + i * 0.1, 0.08 - r * 0.16, 0.02)
			k.cyl(p, p + Vector3(0, 0, 0.05), 0.022, "metal", BRASS, 12)
			k.cyl(p + Vector3(0, 0, 0.05), p + Vector3(0, 0, 0.07), 0.026, "metal", BRASS, 6)
			k.cable(p + Vector3(0, 0, 0.07), p + Vector3(0.05, -0.5, 0.25), 0.1, 0.01, "rubber", [BLACK, ORANGE, BLACK, YELLOW, BLACK][i])
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0.021)), Vector2(0.3, 0.035), "HULL PENETRATORS  HP-3", WHITE, BLACK, 24)


## Round pressure hatch (1 m clear) with dogging handwheel; ring frame
## around the opening is separate. Faces +Z, hinge on -X.
static func _pressure_hatch(k: MeshKit, d: Array) -> void:
	k.lathe(MeshKit._frame(Vector3(0, 0, -0.06), Vector3(0, 0, 0.06)), PackedVector2Array([Vector2(0, 0), Vector2(0.52, 0), Vector2(0.55, 0.02), Vector2(0.55, 0.1), Vector2(0.52, 0.12), Vector2(0.3, 0.14), Vector2(0, 0.15)]), "paint", Color(0.6, 0.62, 0.6), 40)
	k.torus(Vector3(0, 0, 0.12), Vector3.BACK, 0.22, 0.018, "paint", RED, 32, 8)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		k.cyl(Vector3(0, 0, 0.12), Vector3(cos(a) * 0.22, sin(a) * 0.22, 0.12), 0.01, "paint", RED, 8)
	k.cyl(Vector3(0, 0, 0.09), Vector3(0, 0, 0.16), 0.04, "metal", STEEL, 16)
	for i in 6:
		var a := i * TAU / 6.0
		k.box(Vector3(cos(a) * 0.5, sin(a) * 0.5, 0.08), Vector3(0.08, 0.04, 0.03), "metal", STEEL, 0.006, Basis(Vector3.BACK, a))
	k.box(Vector3(-0.58, 0, 0.0), Vector3(0.1, 0.25, 0.08), "metal", STEEL, 0.01)
	k.sphere(Vector3(0.2, 0.25, 0.14), 0.05, "glass", Color.WHITE, 12)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, -0.36, 0.13)), Vector2(0.3, 0.05), "EQUALISE BEFORE OPENING", YELLOW, BLACK, 24)


## Diving suit (hard-hat surface-supplied diver dress, stowed on a stand).
static func _dive_suit(k: MeshKit, d: Array) -> void:
	var y := YELLOW
	k.box(Vector3(0, 0.02, 0), Vector3(0.5, 0.04, 0.4), "metal", DARK, 0.006)
	k.cyl(Vector3(0, 0.04, -0.15), Vector3(0, 1.8, -0.15), 0.02, "metal", STEEL, 10)
	k.box(Vector3(0, 1.5, -0.13), Vector3(0.45, 0.04, 0.04), "metal", STEEL, 0.006)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0)), PackedVector2Array([Vector2(0.12, 0), Vector2(0.17, 0.1), Vector2(0.19, 0.3), Vector2(0.2, 0.48), Vector2(0.12, 0.56), Vector2(0.08, 0.6)]), "rubber", y, 16)
	for s in [-1.0, 1.0]:
		k.tube(MeshKit.bend([Vector3(s * 0.17, 1.42, 0), Vector3(s * 0.26, 1.2, 0.02), Vector3(s * 0.24, 0.98, 0.06)], 0.1), 0.055, "rubber", y, 10)
		k.cyl(Vector3(s * 0.24, 0.98, 0.06), Vector3(s * 0.24, 0.92, 0.08), 0.045, "rubber", BLACK, 10)
		k.tube(MeshKit.bend([Vector3(s * 0.08, 0.98, 0), Vector3(s * 0.1, 0.5, 0.02), Vector3(s * 0.1, 0.12, 0.0)], 0.1), 0.07, "rubber", Color(0.12, 0.12, 0.12), 10)
		k.box(Vector3(s * 0.1, 0.1, 0.05), Vector3(0.11, 0.1, 0.24), "rubber", BLACK, 0.03)
	k.torus(Vector3(0, 1.56, 0), Vector3.UP, 0.12, 0.025, "metal", BRASS, 24, 8)
	k.box(Vector3(0, 1.25, -0.12), Vector3(0.3, 0.4, 0.12), "metal", DARK, 0.03)
	k.cyl(Vector3(-0.08, 1.05, -0.2), Vector3(-0.08, 1.45, -0.2), 0.07, "paint", Color(0.75, 0.75, 0.73), 16, 0.04)


## Diving helmet on a shelf (rigid helmet with faceplate).
static func _helmet(k: MeshKit, d: Array) -> void:
	k.lathe(Transform3D(Basis.IDENTITY, Vector3.ZERO), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.15, 0.02), Vector2(0.17, 0.1), Vector2(0.17, 0.2), Vector2(0.14, 0.3), Vector2(0.07, 0.35), Vector2(0, 0.36)]), "paint", YELLOW, 24)
	k.box(Vector3(0, 0.17, 0.15), Vector3(0.18, 0.12, 0.04), "glass", Color.WHITE, 0.02)
	k.box(Vector3(0, 0.17, 0.145), Vector3(0.2, 0.14, 0.03), "metal", DARK, 0.02)
	k.cyl(Vector3(0.15, 0.15, 0.0), Vector3(0.22, 0.15, 0.0), 0.025, "chrome", BRASS, 12)
	k.torus(Vector3(0, 0.0, 0), Vector3.UP, 0.15, 0.02, "metal", BRASS, 24, 8)


# --- light fittings ----------------------------------------------------------------------

## Recessed LED ceiling luminaire (1.2 x 0.3 m) with opal diffuser.
static func _ceiling_light(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.03, 0), Vector3(1.2, 0.06, 0.3), "paint", WHITE, 0.006)
	k.box(Vector3(0, 0.0, 0), Vector3(1.14, 0.01, 0.24), "lamp", Color(1.0, 0.93, 0.82), 0.004)
	k.corner_screws(Vector3(0, -0.001, 0), Vector2(0.6, 0.15), Vector3.DOWN, 0.012, 0.004)


## Caged bulkhead lamp (wall mounted, faces +Z).
static func _bulkhead_light(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0, -0.02), Vector3(0.2, 0.26, 0.04), "cast", Color(0.3, 0.32, 0.3), 0.02)
	k.lathe(MeshKit._frame(Vector3(0, 0, 0.0), Vector3(0, 0, 1)), PackedVector2Array([Vector2(0.08, 0), Vector2(0.085, 0.03), Vector2(0.07, 0.08), Vector2(0.0, 0.1)]), "lamp", Color(1.0, 0.88, 0.7), 20)
	for i in 4:
		var a := i * PI * 0.25
		k.tube(PackedVector3Array([Vector3(cos(a) * 0.095, sin(a) * 0.095, 0.0), Vector3(cos(a) * 0.09, sin(a) * 0.09, 0.07), Vector3(0, 0, 0.115), Vector3(-cos(a) * 0.09, -sin(a) * 0.09, 0.07), Vector3(-cos(a) * 0.095, -sin(a) * 0.095, 0.0)]), 0.004, "cast", Color(0.3, 0.32, 0.3), 5)


## Red emergency light (alarm finish follows the emergency lighting).
static func _emergency_light(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0, -0.015), Vector3(0.22, 0.09, 0.03), "plastic", Color(0.85, 0.85, 0.82), 0.008)
	k.box(Vector3(0, 0, 0.005), Vector3(0.19, 0.065, 0.02), "alarm", Color(1.0, 0.12, 0.08), 0.008)
	text(d, Transform3D(Basis.IDENTITY, Vector3(0, -0.06, 0.001)), "EMERG", 20, Color(0.5, 0.1, 0.08))


# --- exterior ---------------------------------------------------------------------------

## Pan-tilt LED floodlight assembly (housing, finned body, yoke, motor).
## Faces +Z; the lens is a "led" finish (indicator_glow = flood level).
static func _floodlight(k: MeshKit, d: Array) -> void:
	k.cyl(Vector3(0, -0.36, 0), Vector3(0, -0.28, 0), 0.08, "metal", DARK, 16, 0.008)
	k.cyl(Vector3(0, -0.28, 0), Vector3(0, -0.18, 0), 0.06, "metal", Color(0.3, 0.3, 0.32), 16)
	k.box(Vector3(0, -0.15, 0), Vector3(0.36, 0.04, 0.1), "metal", Color(0.4, 0.4, 0.42), 0.01)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.17, -0.06, 0), Vector3(0.03, 0.18, 0.1), "metal", Color(0.4, 0.4, 0.42), 0.008)
		k.cyl(Vector3(s * 0.17, 0, 0), Vector3(s * 0.2, 0, 0), 0.04, "metal", DARK, 14)
	k.cyl(Vector3(0, 0, -0.16), Vector3(0, 0, 0.14), 0.13, "metal", Color(0.28, 0.29, 0.3), 28, 0.01)
	for i in 10:
		var a := i * TAU / 10.0
		k.box(Vector3(cos(a) * 0.14, sin(a) * 0.14, -0.06), Vector3(0.012, 0.03, 0.18), "metal", Color(0.28, 0.29, 0.3), 0.002, Basis(Vector3.BACK, a))
	k.ring(Vector3(0, 0, 0.14), Vector3(0, 0, 0.17), 0.135, 0.02, "metal", DARK, 28)
	k.cyl(Vector3(0, 0, 0.14), Vector3(0, 0, 0.155), 0.118, "led", Color(0.92, 0.96, 1.0), 28, 0.0)
	k.screws(_circle(Vector3(0, 0, 0.17), 0.125, 8), Vector3.BACK, 0.007, "metal", STEEL, true)
	k.cable(Vector3(0, -0.1, -0.16), Vector3(0, -0.4, -0.3), 0.06, 0.012)


static func _circle(c: Vector3, r: float, n: int) -> Array:
	var out := []
	for i in n:
		var a := i * TAU / n
		out.append(c + Vector3(cos(a) * r, sin(a) * r, 0))
	return out


## Ducted thruster (axis Z): nozzle, motor pod, stator vanes, guard grille.
static func _thruster(k: MeshKit, d: Array) -> void:
	k.lathe(MeshKit._frame(Vector3(0, 0, -0.3), Vector3(0, 0, 0.3)), PackedVector2Array([Vector2(0.36, 0), Vector2(0.4, 0.04), Vector2(0.42, 0.3), Vector2(0.4, 0.58), Vector2(0.38, 0.6), Vector2(0.36, 0.6), Vector2(0.33, 0.4), Vector2(0.33, 0.2), Vector2(0.36, 0)]), "paint", Color(0.2, 0.21, 0.22), 36)
	k.cyl(Vector3(0, 0, -0.25), Vector3(0, 0, 0.25), 0.11, "metal", Color(0.45, 0.46, 0.48), 22, 0.03)
	k.lathe(MeshKit._frame(Vector3(0, 0, 0.25), Vector3(0, 0, 0.4)), PackedVector2Array([Vector2(0.11, 0), Vector2(0.08, 0.08), Vector2(0, 0.12)]), "metal", Color(0.45, 0.46, 0.48), 22)
	for i in 4:
		var a := i * TAU / 4.0 + 0.3
		k.box(Vector3(cos(a) * 0.22, sin(a) * 0.22, -0.1), Vector3(0.22, 0.012, 0.12), "metal", Color(0.4, 0.4, 0.42), 0.003, Basis(Vector3.BACK, a))
	for i in 5:
		var a := i * TAU / 5.0
		k.box(Vector3(cos(a) * 0.2, sin(a) * 0.2, 0.08), Vector3(0.18, 0.008, 0.09), "plastic", BLACK, 0.003, Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.6))
	for i in 7:
		k.box(Vector3(-0.33 + i * 0.11, 0, 0.32), Vector3(0.012, 0.7 * sqrt(maxf(0.0, 1.0 - pow((-0.33 + i * 0.11) / 0.38, 2.0))), 0.012), "metal", STEEL, 0.0)
	k.cable(Vector3(0, 0.12, -0.2), Vector3(0.0, 0.5, -0.5), 0.05, 0.02)


## Landing leg: hydraulic strut with rod, knuckle and a broad foot pad.
## Built from the hip (origin) downwards to the pad at local y = -h.
static func _landing_leg(k: MeshKit, d: Array) -> void:
	var h := 1.55
	k.box(Vector3(0, 0.0, 0), Vector3(0.36, 0.2, 0.36), "paint", YELLOW, 0.03)
	k.sphere(Vector3(0, -0.1, 0), 0.12, "metal", DARK, 16)
	k.cyl(Vector3(0, -0.12, 0), Vector3(0, -0.8, 0), 0.13, "paint", YELLOW, 24, 0.02)
	k.cyl(Vector3(0, -0.8, 0), Vector3(0, -h + 0.25, 0), 0.075, "chrome", STEEL, 20)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, -h, 0)), PackedVector2Array([Vector2(0, 0), Vector2(0.48, 0), Vector2(0.5, 0.03), Vector2(0.46, 0.08), Vector2(0.15, 0.16), Vector2(0.1, 0.24), Vector2(0, 0.25)]), "paint", Color(0.3, 0.3, 0.3), 32)
	for i in 8:
		var a := i * TAU / 8.0
		k.box(Vector3(cos(a) * 0.3, -h + 0.08, sin(a) * 0.3), Vector3(0.3, 0.1, 0.02), "paint", Color(0.3, 0.3, 0.3), 0.004, Basis(Vector3.UP, -a))
	k.tube(MeshKit.bend([Vector3(0.12, -0.2, 0.05), Vector3(0.2, -0.5, 0.1), Vector3(0.15, -0.75, 0.1)], 0.1), 0.012, "rubber", BLACK, 6)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, -0.45, 0.131)), Vector2(0.14, 0.05), "LEG 2  SWL 12 T", WHITE, BLACK, 22)


## Forward-looking multibeam sonar head on a bracket.
static func _sonar_head(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.12, 0), Vector3(0.1, 0.24, 0.12), "metal", DARK, 0.01)
	k.cyl(Vector3(-0.18, 0, 0), Vector3(0.18, 0, 0), 0.11, "paint", Color(0.18, 0.18, 0.2), 24, 0.02)
	k.box(Vector3(0, 0, 0.1), Vector3(0.3, 0.12, 0.04), "rubber", Color(0.06, 0.06, 0.06), 0.03)
	k.cable(Vector3(0.18, 0.02, 0), Vector3(0.3, 0.3, -0.3), 0.08, 0.012)
	text(d, Transform3D(Basis.IDENTITY, Vector3(0, -0.07, 0.111)), "MBS-450", 26, Color(0.8, 0.8, 0.78))


## Communications mast: acoustic modem transducer, USBL transponder,
## strobe beacon and a short RF whip (for the surface).
static func _comms_mast(k: MeshKit, d: Array) -> void:
	k.cyl(Vector3(0, 0, 0), Vector3(0, 2.0, 0), 0.05, "paint", ORANGE, 14)
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.05, 0), 0.16, "metal", STEEL, 18, 0.01)
	k.screws(_circle(Vector3(0, 0.05, 0), 0.12, 6).map(func(p): return Vector3(p.x, 0.05, p.y)), Vector3.UP, 0.01, "metal", STEEL, true)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0)), PackedVector2Array([Vector2(0.05, 0), Vector2(0.11, 0.05), Vector2(0.11, 0.22), Vector2(0.06, 0.3), Vector2(0.05, 0.3)]), "rubber", Color(0.15, 0.15, 0.17), 22)
	k.box(Vector3(0.12, 1.6, 0), Vector3(0.18, 0.05, 0.05), "metal", STEEL, 0.008)
	k.cyl(Vector3(0.2, 1.45, 0), Vector3(0.2, 1.75, 0), 0.06, "paint", YELLOW, 18, 0.02)
	k.cyl(Vector3(0, 2.0, 0), Vector3(0, 2.18, 0), 0.06, "glow", Color(1.0, 1.0, 1.0), 16)
	k.cyl(Vector3(0, 2.18, 0), Vector3(0, 2.22, 0), 0.07, "metal", DARK, 16)
	k.cyl(Vector3(0, 2.22, 0), Vector3(0, 2.9, 0), 0.008, "metal", BLACK, 6)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0.2, 1.6, 0.061)), Vector2(0.09, 0.05), "USBL\nTX-7", BLACK, YELLOW, 20)


## Standardised equipment mounting bay (1.6 x 1.0 m interface plate):
## twist-lock receivers, guide pins, a wet-mate power/data receptacle and
## a bay placard. Empty bay variant.
static func _bay_plate(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0, 0), Vector3(1.6, 0.06, 1.0), "paint", Color(0.55, 0.56, 0.55), 0.01)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0, 0.032, s * 0.47), Vector3(1.6, 0.004, 0.06), "label", YELLOW, 0.0)
		for i in 8:
			k.box(Vector3(-0.75 + i * 0.2, 0.035, s * 0.47), Vector3(0.06, 0.003, 0.06), "label", BLACK, 0.0, Basis(Vector3.UP, 0.785))
	for p in [Vector3(-0.7, 0.03, -0.4), Vector3(0.7, 0.03, -0.4), Vector3(-0.7, 0.03, 0.4), Vector3(0.7, 0.03, 0.4)]:
		k.cyl(p, p + Vector3(0, 0.05, 0), 0.05, "metal", STEEL, 16, 0.006)
		k.box(p + Vector3(0, 0.055, 0), Vector3(0.05, 0.012, 0.02), "metal", Color(0.3, 0.3, 0.3), 0.003)
	for p in [Vector3(-0.5, 0.03, 0), Vector3(0.5, 0.03, 0)]:
		k.lathe(Transform3D(Basis.IDENTITY, p), PackedVector2Array([Vector2(0.03, 0), Vector2(0.03, 0.1), Vector2(0.0, 0.14)]), "chrome", STEEL, 12)
	k.cyl(Vector3(0, 0.03, 0.2), Vector3(0, 0.09, 0.2), 0.06, "metal", BRASS, 18)
	k.cyl(Vector3(0, 0.09, 0.2), Vector3(0, 0.1, 0.2), 0.045, "rubber", ORANGE, 18)
	k.cable(Vector3(0, 0.05, 0.25), Vector3(0, 0.3, 0.9), -0.1, 0.02, "rubber", ORANGE)


## Mounted module: sample collection skid (crates, push cores, a drawer).
static func _module_sampler(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.33, 0), Vector3(1.5, 0.6, 0.9), "paint", Color(0.2, 0.35, 0.55), 0.03)
	k.box(Vector3(0, 0.65, 0), Vector3(1.4, 0.04, 0.8), "metal", ALU, 0.006)
	for i in 6:
		k.cyl(Vector3(-0.55 + i * 0.22, 0.67, 0.2), Vector3(-0.55 + i * 0.22, 1.05, 0.2), 0.04, "plastic", Color(0.85, 0.85, 0.82), 14)
		k.cyl(Vector3(-0.55 + i * 0.22, 1.05, 0.2), Vector3(-0.55 + i * 0.22, 1.1, 0.2), 0.03, "plastic", RED, 14)
	k.box(Vector3(0.3, 0.85, -0.2), Vector3(0.6, 0.36, 0.36), "metal", STEEL, 0.01)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 0.33, 0.451)), Vector2(0.5, 0.1), "BAY 1  ·  SAMPLING MODULE SM-2\nMASS IN WATER 140 KG", WHITE, BLACK, 26, true)


## Mounted module: auxiliary battery pod.
static func _module_battery(k: MeshKit, d: Array) -> void:
	k.cyl(Vector3(-0.7, 0.45, 0), Vector3(0.7, 0.45, 0), 0.38, "paint", Color(0.85, 0.42, 0.1), 32, 0.12)
	for x in [-0.45, 0.45]:
		k.torus(Vector3(x, 0.45, 0), Vector3.RIGHT, 0.385, 0.02, "metal", STEEL, 32, 6)
		k.box(Vector3(x, 0.06, 0), Vector3(0.12, 0.12, 0.6), "metal", STEEL, 0.01)
	k.cyl(Vector3(0.7, 0.45, 0), Vector3(0.78, 0.45, 0), 0.08, "metal", BRASS, 16)
	k.cable(Vector3(0.78, 0.45, 0), Vector3(0.9, 0.05, 0.4), 0.1, 0.025, "rubber", ORANGE)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0.385)), Vector2(0.5, 0.1), "BAY 3  ·  AUX BATTERY 40 KWH\nPRESSURE COMPENSATED", BLACK, YELLOW, 26)


## ROV docking guide: funnel frame under the moon pool.
static func _dock_frame(k: MeshKit, d: Array) -> void:
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			k.tube(PackedVector3Array([Vector3(s * 1.25, 0, t * 1.0), Vector3(s * 0.95, -1.0, t * 0.75)]), 0.05, "paint", YELLOW, 10)
	for y in [0.0, -1.0]:
		var hw := 1.25 if y == 0.0 else 0.95
		var hd := 1.0 if y == 0.0 else 0.75
		k.tube(PackedVector3Array([Vector3(-hw, y, -hd), Vector3(hw, y, -hd), Vector3(hw, y, hd), Vector3(-hw, y, hd)]), 0.05, "paint", YELLOW, 10, true)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0.89)), Vector2(0.4, 0.06), "ROV DOCKING GUIDE", BLACK, YELLOW, 30)


## Watertight door coaming around a 1.0 x 1.95 m opening (faces +Z):
## heavy rounded frame, sill with hazard striping, dog lugs and bolts.
static func _door_frame(k: MeshKit, d: Array) -> void:
	var c := Color(0.5, 0.52, 0.51)
	k.box(Vector3(-0.6, 1.05, 0), Vector3(0.2, 2.1, 0.3), "paint", c, 0.05)
	k.box(Vector3(0.6, 1.05, 0), Vector3(0.2, 2.1, 0.3), "paint", c, 0.05)
	k.box(Vector3(0, 2.05, 0), Vector3(1.4, 0.2, 0.3), "paint", c, 0.05)
	k.box(Vector3(0, 0.06, 0), Vector3(1.4, 0.12, 0.3), "paint", c, 0.03)
	k.box(Vector3(0, 0.125, 0), Vector3(1.0, 0.01, 0.3), "label", YELLOW, 0.0)
	for i in 7:
		k.box(Vector3(-0.45 + i * 0.15, 0.131, 0), Vector3(0.05, 0.002, 0.3), "label", BLACK, 0.0, Basis(Vector3.UP, 0.6))
	for s in [-1.0, 1.0]:
		for z in [0.155, -0.155]:
			var pts := []
			for i in 9:
				pts.append(Vector3(s * 0.6, 0.25 + i * 0.22, z))
			k.screws(pts, Vector3(0, 0, signf(z)), 0.012, "metal", STEEL, true)
		for y in [0.5, 1.5]:
			k.box(Vector3(s * 0.53, y, 0.17), Vector3(0.06, 0.1, 0.05), "metal", STEEL, 0.008)


# === VP003: compact fittings built into a 3.0 m pressure hull =============================
# Local frame for wall fittings: the hull wall is at -Z (behind), the aisle at
# +Z. Hull inner radius 1.5 m, axis 0.85 m above the deck; a fitting whose
# back sits at z = 0 is mounted where the wall is ~0.25 m behind it at desk
# height and curves in towards the top (the riser and monitors lean with it).

const HULL_LEAN := 0.32   ## radians the upper fittings lean in with the hull


## Slim console set into the hull side: kick plinth, 0.42 m cabinet,
## 0.5 m desk with padded edge, a leaning instrument panel that follows the
## hull, two monitors on the curve. w = width along the hull.
static func _compact_console(k: MeshKit, d: Array, w: float, modes: Array, title: String) -> void:
	k.box(Vector3(0, 0.04, 0.2), Vector3(w - 0.04, 0.08, 0.36), "rubber", BLACK, 0.004)
	_cabinet(k, Vector3(0, 0.38, 0.2), Vector3(w, 0.6, 0.4), LIGHT_GREY, 2)
	k.box(Vector3(0, 0.705, 0.27), Vector3(w + 0.02, 0.03, 0.54), "plastic", LAMINATE, 0.006)
	k.box(Vector3(0, 0.71, 0.53), Vector3(w, 0.04, 0.05), "leather", Color(0.09, 0.09, 0.1), 0.018)
	var lb := Basis(Vector3.RIGHT, -HULL_LEAN)
	# leaning riser with the panel and the displays
	var rc := Vector3(0, 1.18, 0.12)
	k.box(rc, Vector3(w, 0.9, 0.05), "paint", LIGHT_GREY, 0.01, lb)
	var pc := rc + lb * Vector3(0, -0.24, 0.03)
	k.box(pc, Vector3(w - 0.06, 0.3, 0.012), "paint", PANEL, 0.006, lb)
	k.corner_screws(pc + lb * Vector3(0, 0, 0.007), Vector2(w * 0.5 - 0.03, 0.15), lb * Vector3.BACK, 0.014, 0.0032)
	var n := lb * Vector3.BACK
	var cols := [LED_G, LED_G, LED_A, LED_G, LED_B]
	var cnt := int((w - 0.2) / 0.08)
	for i in cnt:
		var u := -w * 0.5 + 0.14 + i * 0.08
		k.toggle(pc + lb * Vector3(u, 0.06, 0.008), n, i % 3 != 1)
		k.indicator(pc + lb * Vector3(u, 0.11, 0.008), n, 0.004, cols[i % cols.size()])
	for i in 3:
		k.knob(pc + lb * Vector3(-w * 0.3 + i * w * 0.3, -0.08, 0.008), n, 0.014)
	var strip := pc + lb * Vector3(0, -0.005, 0.0075)
	k.box(strip, Vector3(w - 0.2, 0.018, 0.001), "label", Color(0.86, 0.86, 0.82), 0.0, lb)
	text(d, Transform3D(lb, strip + n * 0.0008), title, 26, BLACK)
	var mw := minf(0.42, (w - 0.12) / modes.size() - 0.04)
	for i in modes.size():
		var x := -w * 0.5 + (i + 0.5) * w / modes.size()
		_monitor(k, d, rc + lb * Vector3(x, 0.17, 0.05), mw, mw * 0.62, modes[i], 0.0, false)
	# cable loom dropping behind the cabinet
	k.cable(rc + lb * Vector3(-w * 0.45, 0.4, -0.02), Vector3(-w * 0.45, 0.1, 0.02), 0.05, 0.012, "rubber", BLACK)


static func _console_rov_c(k: MeshKit, d: Array) -> void:
	_compact_console(k, d, 1.5, ["rov_cam", "rov", "sonar"], "ROV-1 PILOT  ·  THRUSTERS  LIGHTS  CAMERAS  MANIPULATOR")
	for s in [-1.0, 1.0]:
		var base := Vector3(s * 0.48, 0.72, 0.4)
		k.box(base + Vector3(0, 0.025, 0), Vector3(0.15, 0.05, 0.13), "paint", PANEL, 0.012)
		k.lathe(Transform3D(Basis(Vector3.RIGHT, -0.12), base + Vector3(0, 0.05, 0)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.017, 0.03), Vector2(0.019, 0.09), Vector2(0.017, 0.12), Vector2(0.0, 0.13)]), "rubber", Color(0.06, 0.06, 0.065), 16)
		k.button(base + Vector3(0, 0.18, -0.02), Vector3(0, 0.6, 0.8).normalized(), 0.012, RED, false)
	var es := Vector3(0.0, 0.74, 0.42)
	k.cyl(es, es + Vector3(0, 0.01, 0), 0.03, "plastic", YELLOW, 20)
	k.lathe(Transform3D(Basis.IDENTITY, es + Vector3(0, 0.01, 0)), PackedVector2Array([Vector2(0.012, 0), Vector2(0.012, 0.018), Vector2(0.024, 0.022), Vector2(0.022, 0.034), Vector2(0.0, 0.038)]), "plastic", RED, 18)


static func _console_sys_c(k: MeshKit, d: Array) -> void:
	_compact_console(k, d, 1.6, ["comms", "diag", "nav"], "COMMS  ·  RIG SYSTEMS  ·  NAV / DEPTH  ·  FLOODS  ·  MAIN BREAKER")
	k.box(Vector3(0.55, 0.735, 0.35), Vector3(0.1, 0.02, 0.08), "plastic", BLACK, 0.008)
	k.tube(MeshKit.bend([Vector3(0.55, 0.745, 0.34), Vector3(0.55, 0.83, 0.32), Vector3(0.5, 0.9, 0.4)], 0.04), 0.004, "rubber", BLACK, 6)
	k.lathe(MeshKit._frame(Vector3(0.5, 0.9, 0.4), Vector3(0.495, 0.91, 0.44)), PackedVector2Array([Vector2(0.008, 0), Vector2(0.014, 0.02), Vector2(0.014, 0.045), Vector2(0, 0.05)]), "metal", Color(0.25, 0.25, 0.27), 12)
	# breaker with a guarded lever and the depth repeater
	k.box(Vector3(-0.62, 0.79, 0.3), Vector3(0.12, 0.14, 0.08), "paint", YELLOW, 0.01)
	k.box(Vector3(-0.62, 0.86, 0.35), Vector3(0.03, 0.1, 0.03), "plastic", RED, 0.008, Basis(Vector3.RIGHT, -0.5))
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(-0.62, 0.79, 0.341)), Vector2(0.1, 0.04), "MAIN\nBREAKER", BLACK, YELLOW, 18)
	k.box(Vector3(0.1, 0.78, 0.36), Vector3(0.2, 0.1, 0.03), "plastic", BLACK, 0.006, Basis(Vector3.RIGHT, -0.4))
	screen(d, Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(0.1, 0.78, 0.36) + Basis(Vector3.RIGHT, -0.4) * Vector3(0, 0, 0.0155)), Vector2(0.18, 0.08), "depth")


## The observer's couch in the bow sphere: a low recliner on a pedestal with
## a forward footrest and a small armrest panel (floods, intercom).
static func _obs_couch(k: MeshKit, d: Array) -> void:
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.04, 0), 0.26, "metal", DARK, 24, 0.006)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)), PackedVector2Array([Vector2(0.07, 0), Vector2(0.05, 0.05), Vector2(0.05, 0.26), Vector2(0.0, 0.27)]), "chrome", ALU, 20)
	k.box(Vector3(0, 0.31, 0.02), Vector3(0.5, 0.05, 0.52), "metal", DARK, 0.012)
	var lc := Color(0.3, 0.18, 0.11)
	k.box(Vector3(0, 0.39, 0.04), Vector3(0.52, 0.13, 0.54), "leather", lc, 0.055)
	k.box(Vector3(0, 0.4, 0.4), Vector3(0.48, 0.1, 0.24), "leather", lc, 0.045, Basis(Vector3.RIGHT, 0.3))
	var bb := Basis(Vector3.RIGHT, -0.45)
	k.box(Vector3(0, 0.74, -0.24), Vector3(0.52, 0.6, 0.15), "leather", lc, 0.065, bb)
	k.box(Vector3(0, 1.08, -0.42), Vector3(0.36, 0.16, 0.14), "leather", lc, 0.06, bb)
	for i in 3:
		k.box(Vector3(0, 0.6 + i * 0.15, -0.15 - i * 0.08), Vector3(0.44, 0.007, 0.02), "leather", lc * Color(0.8, 0.8, 0.8), 0.003, bb)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.3, 0.48, 0.0), Vector3(0.06, 0.22, 0.46), "leather", lc, 0.025)
		k.box(Vector3(s * 0.3, 0.6, 0.02), Vector3(0.09, 0.03, 0.5), "rubber", BLACK, 0.012)
	# armrest panel: two switches and an intercom button
	k.box(Vector3(0.3, 0.62, 0.18), Vector3(0.08, 0.012, 0.12), "plastic", PANEL, 0.004)
	k.toggle(Vector3(0.3, 0.627, 0.15), Vector3.UP, true)
	k.toggle(Vector3(0.3, 0.627, 0.19), Vector3.UP, false)
	k.button(Vector3(0.3, 0.626, 0.225), Vector3.UP, 0.012, LED_G, true)
	k.box(Vector3(-0.3, 0.64, 0.05), Vector3(0.1, 0.04, 0.3), "fabric", Color(0.55, 0.15, 0.12), 0.015)


## Bunk recessed into the hull side: storage drawers, mattress, rumpled
## duvet, pillow, a cubby shelf in the frame, reading light, curtain rail.
static func _bunk_recess(k: MeshKit, d: Array) -> void:
	var L := 1.95
	var W := 0.75
	k.box(Vector3(0, 0.25, W * 0.5), Vector3(L, 0.5, W), "paint", Color(0.42, 0.44, 0.43), 0.008)
	for i in 3:
		var x := -L * 0.5 + 0.33 + i * 0.645
		k.box(Vector3(x, 0.25, W + 0.008), Vector3(0.61, 0.4, 0.016), "wood", OAK, 0.005)
		k.box(Vector3(x, 0.37, W + 0.022), Vector3(0.16, 0.022, 0.014), "metal", STEEL, 0.005)
	k.box(Vector3(0, 0.58, W * 0.5), Vector3(L - 0.04, 0.16, W - 0.04), "fabric", Color(0.86, 0.86, 0.83), 0.06)
	k.box(Vector3(0.2, 0.68, W * 0.5 + 0.02), Vector3(L - 0.5, 0.06, W - 0.02), "fabric", Color(0.3, 0.38, 0.5), 0.03, Basis(Vector3.FORWARD, 0.015))
	k.box(Vector3(-0.38, 0.71, W * 0.5 + 0.03), Vector3(0.28, 0.05, W - 0.04), "fabric", Color(0.88, 0.88, 0.85), 0.025, Basis(Vector3.FORWARD, -0.12))
	k.box(Vector3(-0.76, 0.71, W * 0.5), Vector3(0.32, 0.1, 0.5), "fabric", Color(0.92, 0.92, 0.9), 0.045, Basis(Vector3.FORWARD, 0.2))
	k.box(Vector3(0, 0.79, W - 0.015), Vector3(L - 0.6, 0.06, 0.025), "wood", OAK, 0.01)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * (L * 0.5 - 0.012), 0.95, W * 0.4), Vector3(0.025, 0.9, W * 0.8), "paint", Color(0.42, 0.44, 0.43), 0.006)
	# cubby shelf and reading light in the curved frame above
	k.box(Vector3(-0.2, 1.42, 0.2), Vector3(0.9, 0.02, 0.24), "wood", OAK, 0.004)
	var x := -0.6
	for i in 7:
		var bw := 0.025 + 0.015 * fmod(i * 0.53, 1.0)
		var bh := 0.16 + 0.05 * fmod(i * 0.71, 1.0)
		k.box(Vector3(x + bw * 0.5, 1.43 + bh * 0.5, 0.18), Vector3(bw, bh, 0.14), "paper", [Color(0.5, 0.12, 0.1), Color(0.15, 0.25, 0.4), Color(0.2, 0.35, 0.2), Color(0.8, 0.75, 0.6), Color(0.1, 0.1, 0.12)][i % 5], 0.002)
		x += bw + 0.003
	k.torus(Vector3(0.05, 1.5, 0.2), Vector3(0, 0, 1), 0.065, 0.008, "plastic", BLACK, 16, 6)
	# (the reading light is the brass wall sconce, placed by Station._fittings)
	k.cyl(Vector3(-L * 0.5, 1.95, W + 0.02), Vector3(L * 0.5, 1.95, W + 0.02), 0.008, "chrome", STEEL, 10)
	for i in 9:
		var cx := L * 0.5 - 0.05 - i * 0.04
		k.box(Vector3(cx, 1.4, W + 0.02), Vector3(0.048, 1.1, 0.004), "fabric", Color(0.36, 0.25, 0.2), 0.0015, Basis(Vector3.UP, 0.55 if i % 2 == 0 else -0.55))
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0.6, 1.25, 0.05)), Vector2(0.12, 0.05), "BUNK 1\nSTOW BEFORE TRANSIT", YELLOW, BLACK, 18)


## Compact galley unit: cabinet, stainless top with a small sink, espresso
## machine, grinder, kettle, mugs on hooks, a wall cupboard following the
## hull; a fold-down table on a wall bracket and a flip-up jump seat.
static func _galley_c(k: MeshKit, d: Array) -> void:
	var w := 1.0
	_cabinet(k, Vector3(0, 0.44, 0.26), Vector3(w, 0.76, 0.48), Color(0.86, 0.84, 0.78), 2, false)
	k.box(Vector3(0, 0.84, 0.28), Vector3(w + 0.02, 0.035, 0.54), "metal", STEEL, 0.006)
	k.box(Vector3(-0.27, 0.845, 0.3), Vector3(0.32, 0.005, 0.28), "chrome", Color(0.55, 0.56, 0.57), 0.015)
	k.lathe(Transform3D(Basis.IDENTITY, Vector3(-0.27, 0.86, 0.1)), PackedVector2Array([Vector2(0.02, 0), Vector2(0.018, 0.07), Vector2(0.012, 0.09)]), "chrome", STEEL, 12)
	k.tube(MeshKit.bend([Vector3(-0.27, 0.95, 0.1), Vector3(-0.27, 1.06, 0.12), Vector3(-0.27, 1.04, 0.24)], 0.05), 0.009, "chrome", STEEL, 8)
	var e := Vector3(0.16, 0.86, 0.22)
	k.box(e + Vector3(0, 0.17, 0), Vector3(0.26, 0.34, 0.3), "metal", Color(0.72, 0.73, 0.74), 0.018)
	k.box(e + Vector3(0, 0.28, 0.152), Vector3(0.22, 0.1, 0.004), "plastic", BLACK, 0.003)
	k.gauge(e + Vector3(-0.05, 0.28, 0.153), Vector3.BACK, 0.022, 0.55)
	k.button(e + Vector3(0.04, 0.28, 0.153), Vector3.BACK, 0.012, LED_A, true)
	k.box(e + Vector3(0, 0.025, 0.1), Vector3(0.22, 0.012, 0.09), "metal", DARK, 0.003)
	k.cyl(e + Vector3(0, 0.18, 0.15), e + Vector3(0, 0.15, 0.17), 0.026, "chrome", STEEL, 14)
	k.cyl(e + Vector3(0, 0.16, 0.17), e + Vector3(0, 0.155, 0.27), 0.01, "plastic", BLACK, 10, 0.003)
	_mug(k, e + Vector3(0, 0.035, 0.1), Color(0.85, 0.85, 0.82))
	var g := Vector3(0.4, 0.86, 0.2)
	k.box(g + Vector3(0, 0.11, 0), Vector3(0.1, 0.22, 0.15), "plastic", BLACK, 0.018)
	k.lathe(Transform3D(Basis.IDENTITY, g + Vector3(0, 0.22, 0)), PackedVector2Array([Vector2(0.025, 0), Vector2(0.06, 0.1), Vector2(0.06, 0.11)]), "glass", Color.WHITE, 14)
	k.lathe(Transform3D(Basis.IDENTITY, g + Vector3(0, 0.22, 0)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.05, 0.07), Vector2(0.0, 0.075)]), "plastic", Color(0.22, 0.12, 0.06), 12)
	# wall cupboard leaning with the hull, mugs on hooks beneath
	var lb := Basis(Vector3.RIGHT, -HULL_LEAN)
	k.box(Vector3(0, 1.55, 0.2), Vector3(w, 0.42, 0.28), "paint", Color(0.86, 0.84, 0.78), 0.008, lb)
	k.box(Vector3(0, 1.55, 0.2) + lb * Vector3(0, 0, 0.145), Vector3(w - 0.02, 0.4, 0.012), "paint", Color(0.84, 0.82, 0.76), 0.004, lb)
	k.box(Vector3(0, 1.55, 0.2) + lb * Vector3(0.3, -0.12, 0.16), Vector3(0.08, 0.018, 0.015), "metal", STEEL, 0.005, lb)
	k.box(Vector3(0, 1.33, 0.27), Vector3(w - 0.1, 0.012, 0.03), "lamp", Color(1.0, 0.82, 0.6), 0.004)
	for i in 3:
		var hp := Vector3(-0.35 + i * 0.12, 1.3, 0.34)
		k.cyl(hp, hp + Vector3(0, -0.03, 0.02), 0.003, "chrome", STEEL, 6)
		k.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), hp + Vector3(0, -0.1, 0.06)))
		_mug(k, Vector3.ZERO, [Color(0.75, 0.2, 0.12), Color(0.2, 0.35, 0.55), Color(0.9, 0.85, 0.6)][i])
		k.pop()
	k.cyl(Vector3(-w * 0.5, 1.82, 0.36), Vector3(w * 0.5, 1.82, 0.36), 0.006, "chrome", STEEL, 8)
	placard(k, d, Transform3D(lb, Vector3(0, 1.55, 0.2) + lb * Vector3(-0.25, 0.1, 0.152)), Vector2(0.14, 0.06), "GALLEY\nSECURE FOR TRANSIT", YELLOW, BLACK, 18)


## Fold-down table on a hinged wall bracket with a flip-up jump seat.
static func _fold_table(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.74, 0.08), Vector3(0.7, 0.06, 0.08), "metal", DARK, 0.006)
	k.box(Vector3(0, 0.76, 0.38), Vector3(0.68, 0.025, 0.56), "wood", OAK, 0.008)
	k.hinge(Vector3(-0.3, 0.75, 0.11), Vector3(0.3, 0.75, 0.11), 0.007)
	for s in [-1.0, 1.0]:
		k.tube(PackedVector3Array([Vector3(s * 0.3, 0.48, 0.05), Vector3(s * 0.3, 0.745, 0.5)]), 0.008, "chrome", STEEL, 6)
	_mug(k, Vector3(0.12, 0.775, 0.48), Color(0.2, 0.35, 0.55))
	k.box(Vector3(0.05, 0.778, 0.4), Vector3(0.14, 0.012, 0.2), "paper", Color(0.92, 0.9, 0.84), 0.002, Basis(Vector3.UP, 0.4))
	# wall jump seat beside the table (folded down for use)
	k.box(Vector3(0.62, 0.45, 0.25), Vector3(0.38, 0.06, 0.36), "leather", Color(0.42, 0.22, 0.14), 0.025)
	k.box(Vector3(0.62, 0.41, 0.25), Vector3(0.38, 0.03, 0.36), "metal", DARK, 0.006)
	k.box(Vector3(0.62, 0.42, 0.06), Vector3(0.4, 0.06, 0.04), "metal", DARK, 0.006)
	k.tube(PackedVector3Array([Vector3(0.45, 0.15, 0.04), Vector3(0.45, 0.4, 0.4)]), 0.008, "chrome", STEEL, 6)
	k.tube(PackedVector3Array([Vector3(0.79, 0.15, 0.04), Vector3(0.79, 0.4, 0.4)]), 0.008, "chrome", STEEL, 6)
	k.box(Vector3(0.62, 0.75, 0.06), Vector3(0.36, 0.3, 0.04), "leather", Color(0.42, 0.22, 0.14), 0.02)


## Compact wet-lab bench: ULT freezer drawers built in under the worktop,
## microscope, centrifuge, analyser with display, specimen bins above.
static func _lab_c(k: MeshKit, d: Array) -> void:
	var w := 1.7
	k.box(Vector3(0, 0.04, 0.24), Vector3(w - 0.04, 0.08, 0.4), "rubber", BLACK, 0.004)
	# freezer: two insulated drawers with a control panel
	k.box(Vector3(-0.45, 0.44, 0.24), Vector3(0.78, 0.72, 0.44), "paint", WHITE, 0.01)
	for i in 2:
		k.box(Vector3(-0.45, 0.25 + i * 0.33, 0.47), Vector3(0.74, 0.3, 0.03), "paint", WHITE * Color(0.97, 0.97, 0.99), 0.008)
		k.box(Vector3(-0.45, 0.36 + i * 0.33, 0.495), Vector3(0.4, 0.025, 0.025), "metal", STEEL, 0.008)
	k.box(Vector3(-0.2, 0.74, 0.471), Vector3(0.2, 0.06, 0.006), "plastic", Color(0.2, 0.3, 0.45), 0.003)
	screen(d, Transform3D(Basis.IDENTITY, Vector3(-0.2, 0.74, 0.475)), Vector2(0.17, 0.045), "lab")
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(-0.62, 0.74, 0.472)), Vector2(0.2, 0.05), "-80 °C SAMPLE STORE", Color(0.15, 0.35, 0.65), WHITE, 20)
	_cabinet(k, Vector3(0.42, 0.44, 0.24), Vector3(0.84, 0.72, 0.44), WHITE, 2, false)
	k.box(Vector3(0, 0.82, 0.27), Vector3(w + 0.02, 0.03, 0.54), "plastic", Color(0.16, 0.17, 0.18), 0.008)
	k.box(Vector3(0, 0.845, 0.535), Vector3(w + 0.02, 0.02, 0.012), "plastic", Color(0.16, 0.17, 0.18), 0.004)
	# utility rail on the leaning back panel
	var lb := Basis(Vector3.RIGHT, -HULL_LEAN)
	k.box(Vector3(0, 1.1, 0.08), Vector3(w, 0.5, 0.03), "paint", WHITE, 0.006, lb)
	k.box(Vector3(0, 0.93, 0.13), Vector3(w, 0.06, 0.05), "metal", ALU, 0.006)
	for i in 5:
		var x := -0.7 + i * 0.35
		k.box(Vector3(x, 0.93, 0.158), Vector3(0.07, 0.045, 0.008), "plastic", WHITE, 0.003)
		k.cyl(Vector3(x - 0.01, 0.93, 0.16), Vector3(x - 0.01, 0.93, 0.164), 0.008, "plastic", BLACK, 10)
	# instruments on the worktop
	# (the microscope is the Poly Haven model, placed by Station._fittings)
	_sub(k, d, Transform3D(Basis.IDENTITY, Vector3(0.3, 0.835, 0.27)), "_bench_instruments")
	# specimen bins on the shelf above, leaning with the hull, sea rail
	k.box(Vector3(0, 1.45, 0.17), Vector3(w, 0.02, 0.22), "metal", ALU, 0.003)
	k.cyl(Vector3(-w * 0.5, 1.52, 0.28), Vector3(w * 0.5, 1.52, 0.28), 0.006, "chrome", STEEL, 8)
	for i in 6:
		var x := -0.7 + i * 0.28
		var r := 0.05
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(x, 1.46, 0.17)), PackedVector2Array([Vector2(0, 0), Vector2(r, 0), Vector2(r, 0.15)]), "glass", Color.WHITE, 14)
		k.cyl(Vector3(x, 1.46, 0.17), Vector3(x, 1.58, 0.17), r * 0.92, "plastic", Color(0.85, 0.82, 0.6), 12, 0.0)
		k.sphere(Vector3(x, 1.52, 0.17), r * 0.5, "plastic", [Color(0.9, 0.75, 0.68), Color(0.85, 0.5, 0.4), Color(0.95, 0.92, 0.85)][i % 3], 8)
		k.cyl(Vector3(x, 1.61, 0.17), Vector3(x, 1.63, 0.17), r * 1.03, "plastic", [BLUE, RED, WHITE][i % 3], 14)
		placard(k, d, Transform3D(Basis.IDENTITY, Vector3(x, 1.53, 0.17 + r + 0.001)), Vector2(0.07, 0.04), "%s-%03d" % [["A", "B", "C"][i % 3], 17 + i * 11], Color(0.97, 0.97, 0.94), BLACK, 18)
	placard(k, d, Transform3D(lb, Vector3(0, 1.1, 0.08) + lb * Vector3(0.55, 0.12, 0.016)), Vector2(0.26, 0.08), "WET LAB  ·  GLOVES AND EYE PROTECTION.\nFIXATIVES IN THE SEALED LOCKER.", YELLOW, BLACK, 18)


## Fold-down maintenance bench with tool board, vice and bins.
static func _work_c(k: MeshKit, d: Array) -> void:
	var w := 1.4
	k.box(Vector3(0, 0.86, 0.3), Vector3(w, 0.045, 0.55), "wood", Color(0.5, 0.36, 0.22), 0.006)
	k.box(Vector3(0, 0.84, 0.04), Vector3(w, 0.05, 0.05), "metal", DARK, 0.006)
	k.hinge(Vector3(-w * 0.45, 0.85, 0.06), Vector3(w * 0.45, 0.85, 0.06), 0.008)
	for s in [-1.0, 1.0]:
		k.tube(PackedVector3Array([Vector3(s * 0.6, 0.4, 0.03), Vector3(s * 0.6, 0.835, 0.5)]), 0.01, "metal", STEEL, 6)
	_cabinet(k, Vector3(0, 0.2, 0.2), Vector3(w - 0.1, 0.36, 0.36), RED, 3, false)
	# tool board leaning with the hull
	var lb := Basis(Vector3.RIGHT, -HULL_LEAN)
	k.push(Transform3D(lb, Vector3(0, 1.3, 0.1)))
	k.box(Vector3(0, 0, -0.01), Vector3(w, 0.7, 0.02), "paint", Color(0.62, 0.6, 0.55), 0.004)
	for ix in 27:
		for iy in 13:
			if (ix + iy) % 2 == 0:
				k.box(Vector3(-0.65 + ix * 0.05, -0.3 + iy * 0.05, 0.0005), Vector3(0.008, 0.008, 0.001), "rubber", BLACK, 0.0)
	for i in 4:
		var p := Vector3(-0.55 + i * 0.12, 0.12, 0.02)
		k.box(p, Vector3(0.022, 0.26 - i * 0.03, 0.006), "chrome", STEEL, 0.003)
		k.torus(p + Vector3(0, 0.13 - i * 0.015, 0), Vector3.BACK, 0.018, 0.006, "chrome", STEEL, 12, 6)
	for i in 3:
		var p := Vector3(-0.02 + i * 0.09, 0.12, 0.02)
		k.cyl(p + Vector3(0, 0.1, 0), p + Vector3(0, 0.0, 0), 0.012, "plastic", [RED, YELLOW, BLUE][i], 10, 0.003)
		k.cyl(p, p - Vector3(0, 0.1, 0), 0.0035, "chrome", STEEL, 6)
	k.cyl(Vector3(0.4, -0.05, 0.02), Vector3(0.4, 0.2, 0.02), 0.012, "wood", OAK, 10)
	k.box(Vector3(0.4, 0.22, 0.02), Vector3(0.1, 0.03, 0.03), "cast", DARK, 0.006)
	for i in 4:
		var c := Vector3(-0.5 + i * 0.32, -0.25, 0.08)
		k.box(c, Vector3(0.28, 0.12, 0.14), "plastic", [BLUE, YELLOW, BLUE, RED][i], 0.008)
		k.box(c + Vector3(0, 0, 0.071), Vector3(0.14, 0.03, 0.002), "label", WHITE, 0.0)
		text(d, Transform3D(Basis.IDENTITY, c + Vector3(0, 0, 0.0725)), ["O-RINGS", "FUSES", "M6 / M8", "CONNECTORS"][i], 20, BLACK)
	k.pop()
	# a thruster motor under repair (the vice is the Poly Haven scan, placed
	# by Station._refinements at the front edge)
	var mm := Vector3(0.05, 0.885, 0.32)
	k.cyl(mm + Vector3(-0.1, 0.08, 0), mm + Vector3(0.12, 0.08, 0), 0.07, "metal", Color(0.3, 0.3, 0.32), 20, 0.01)
	k.ring(mm + Vector3(0.12, 0.08, 0), mm + Vector3(0.135, 0.08, 0), 0.07, 0.018, "metal", ALU, 20)
	k.torus(mm + Vector3(0.25, 0.004, 0.05), Vector3.UP, 0.04, 0.004, "rubber", BLACK, 16, 6)
	k.box(Vector3(0.4, 0.89, 0.25), Vector3(0.3, 0.02, 0.22), "rubber", Color(0.12, 0.13, 0.12), 0.008)
	k.box(Vector3(0.4, 0.99, 0.15), Vector3(0.3, 0.19, 0.015), "rubber", Color(0.12, 0.13, 0.12), 0.008, Basis(Vector3.RIGHT, -0.3))
	screen(d, Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0.4, 0.99, 0.15) + Basis(Vector3.RIGHT, -0.3) * Vector3(0, 0, 0.0085)), Vector2(0.26, 0.15), "diag")
	placard(k, d, Transform3D(lb, Vector3(0, 1.3, 0.1) + lb * Vector3(0, 0.31, 0.002)), Vector2(0.5, 0.04), "RETURN EVERY TOOL. FOD KILLS THRUSTERS.", YELLOW, BLACK, 24)


## Electrical distribution set into the hull side (two sections, breaker
## rows, meters, lockout) - the compact successor of the switchboard.
static func _switch_c(k: MeshKit, d: Array) -> void:
	var w := 1.2
	k.box(Vector3(0, 0.05, 0.2), Vector3(w, 0.1, 0.36), "paint", DARK, 0.004)
	var lb := Basis(Vector3.RIGHT, -HULL_LEAN * 0.6)
	for i in 2:
		var x := -w * 0.25 + i * w * 0.5
		k.box(Vector3(x, 0.85, 0.18), Vector3(w * 0.5 - 0.006, 1.5, 0.36), "paint", LIGHT_GREY, 0.008, lb)
		var door := Vector3(x, 0.85, 0.18) + lb * Vector3(0, 0, 0.188)
		k.box(door, Vector3(w * 0.5 - 0.03, 1.42, 0.016), "paint", LIGHT_GREY, 0.005, lb)
		k.gauge(door + lb * Vector3(-0.12, 0.55, 0.01), lb * Vector3.BACK, 0.045, 0.45 + i * 0.15)
		k.gauge(door + lb * Vector3(0.06, 0.55, 0.01), lb * Vector3.BACK, 0.045, 0.6)
		for j in 3:
			k.indicator(door + lb * Vector3(-0.12 + j * 0.05, 0.43, 0.009), lb * Vector3.BACK, 0.005, [LED_G, LED_A, LED_R][j], "led" if j == 0 else "plastic")
		for r in 3:
			var ry := 0.18 - r * 0.15
			k.box(door + lb * Vector3(0, ry, 0.012), Vector3(0.48, 0.03, 0.006), "metal", ALU, 0.001, lb)
			for mo in 11:
				k.box(door + lb * Vector3(-0.18 + mo * 0.036, ry, 0.02), Vector3(0.017, 0.08, 0.018), "plastic", WHITE, 0.002, lb)
				k.box(door + lb * Vector3(-0.18 + mo * 0.036, ry + (0.011 if (mo + r + i) % 7 != 0 else -0.011), 0.031), Vector3(0.008, 0.016, 0.008), "plastic", [BLUE, BLACK, RED][r], 0.002, lb)
		placard(k, d, Transform3D(lb, door + lb * Vector3(0, 0.33, 0.009)), Vector2(0.32, 0.035), ["DB-1  300 V DC  ·  LIFE SUPPORT", "DB-2  230 V AC  ·  AUX"][i], WHITE, BLACK, 24, true)
		placard(k, d, Transform3D(lb, door + lb * Vector3(0, -0.45, 0.009)), Vector2(0.16, 0.1), "DANGER\n300 V DC\nISOLATE FIRST", YELLOW, BLACK, 20)
		k.hinge(door + lb * Vector3(-w * 0.25 + 0.02, 0.6, 0.012), door + lb * Vector3(-w * 0.25 + 0.02, -0.6, 0.012))
	var lk := Vector3(w * 0.25 + 0.2, 0.75, 0.38)
	k.torus(lk + Vector3(0, 0.03, 0), Vector3(0, 0, 1), 0.012, 0.0025, "chrome", STEEL, 12, 6)
	k.box(lk, Vector3(0.03, 0.035, 0.014), "plastic", RED, 0.004)
	k.box(lk + Vector3(0.0, -0.07, 0.004), Vector3(0.05, 0.09, 0.002), "paper", RED, 0.0)
	text(d, Transform3D(Basis.IDENTITY, lk + Vector3(0, -0.07, 0.0055)), "DANGER\nDO NOT\nOPERATE", 16, WHITE)


## Floor hatch lifted for maintenance: the bilge below with battery modules,
## a pump, pipework; a chain guard around the opening.
static func _floor_pit(k: MeshKit, d: Array) -> void:
	var hw := 0.4
	var hl := 0.5
	k.box(Vector3(0, -0.3, 0), Vector3(hw * 2.0 + 0.04, 0.6, hl * 2.0 + 0.04), "paint", Color(0.25, 0.27, 0.27), 0.01, Basis.IDENTITY, 4)
	for r in 2:
		for c in 3:
			var p := Vector3(-0.25 + c * 0.25, -0.42, -0.2 + r * 0.42)
			k.box(p, Vector3(0.22, 0.3, 0.36), "paint", Color(0.2, 0.22, 0.24), 0.005)
			k.indicator(p + Vector3(0.06, 0.15, 0.1), Vector3.UP, 0.004, LED_G)
	k.tube(PackedVector3Array([Vector3(-hw - 0.1, -0.12, -0.3), Vector3(hw + 0.1, -0.12, -0.3)]), 0.035, "paint", GREEN, 12)
	k.tube(PackedVector3Array([Vector3(-hw - 0.1, -0.15, 0.32), Vector3(hw + 0.1, -0.15, 0.32)]), 0.025, "paint", RED, 10)
	# lifted plate leaning on the frame, chain guard on posts
	k.box(Vector3(-hw - 0.32, 0.4, 0), Vector3(0.025, 0.85, hl * 2.0), "metal", Color(0.46, 0.48, 0.46), 0.004, Basis(Vector3.BACK, 0.25))
	var posts := [Vector3(-hw - 0.08, 0, -hl - 0.08), Vector3(hw + 0.08, 0, -hl - 0.08), Vector3(hw + 0.08, 0, hl + 0.08), Vector3(-hw - 0.08, 0, hl + 0.08)]
	for p in posts:
		k.cyl(p, p + Vector3(0, 0.75, 0), 0.02, "paint", YELLOW, 10)
	for i in 4:
		k.cable(posts[i] + Vector3(0, 0.7, 0), posts[(i + 1) % 4] + Vector3(0, 0.7, 0), 0.12, 0.007, "paint", RED)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 0.55, hl + 0.081)), Vector2(0.22, 0.07), "OPEN DECK HATCH\nBATTERY MAINTENANCE", YELLOW, BLACK, 20)


## Overhead escape hatch with its ladder (engineering).
static func _escape_ladder(k: MeshKit, d: Array) -> void:
	for x in [-0.2, 0.2]:
		k.box(Vector3(x, 1.2, 0), Vector3(0.04, 2.4, 0.06), "paint", YELLOW, 0.008)
	for i in 8:
		k.cyl(Vector3(-0.2, 0.25 + i * 0.28, 0), Vector3(0.2, 0.25 + i * 0.28, 0), 0.014, "metal", STEEL, 10)
	k.cyl(Vector3(0, 2.32, 0), Vector3(0, 2.45, 0), 0.42, "paint", Color(0.5, 0.52, 0.51), 32, 0.02)
	k.torus(Vector3(0, 2.3, 0), Vector3.UP, 0.22, 0.016, "paint", RED, 24, 8)
	for i in 4:
		var a := i * PI * 0.5 + 0.4
		k.cyl(Vector3(0, 2.3, 0), Vector3(cos(a) * 0.22, 2.3, sin(a) * 0.22), 0.008, "paint", RED, 6)
	placard(k, d, Transform3D(Basis.IDENTITY, Vector3(0, 1.75, 0.032)), Vector2(0.3, 0.06), "ESCAPE TRUNK\nSURFACE USE ONLY", YELLOW, BLACK, 20)


## The bow viewport's thick acrylic/sapphire edge and retaining hardware
## are built in Station; this is the inspection placard on the ring.
static func _viewport_plate(k: MeshKit, d: Array) -> void:
	k.box(Vector3.ZERO, Vector3(0.42, 0.14, 0.006), "metal", Color(0.7, 0.68, 0.6), 0.002)
	k.corner_screws(Vector3(0, 0, 0.003), Vector2(0.21, 0.07), Vector3.BACK, 0.012, 0.004)
	text(d, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0035)), "VIEWPORT VP-1  ·  SN 0417-S\nSAPPHIRE-PMMA LAMINATE  t = 200 MM\nRATED 1 250 BAR  ·  CYCLES 0412 / 2000\nLAST INSPECTION 14 OCT  ·  NEXT 400 CYCLES", 22, Color(0.08, 0.08, 0.08))
