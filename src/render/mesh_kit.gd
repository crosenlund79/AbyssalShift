class_name MeshKit
extends RefCounted
## Conventional procedural modelling for equipment and furniture (VP002).
## Builds one ArrayMesh with a surface per finish (Mats): bevelled boxes
## with true rounded edges, lathed (revolved) parts, cylinders with chamfers,
## spheres, tori, swept tubes, sagging cables, screw / bolt heads and flat
## plates. Vertex colour RGB = the part's colour (paint, plastic, fabric...),
## vertex colour A = edge factor (worn edges in surface.gdshader). UV is in
## metres. A transform stack (push / pop) places sub-assemblies.
##
## Voxel models (VoxModel) remain for organic / smoothed shapes; this kit is
## for machined, moulded and fabricated objects seen at arm's length.

var _st := {}            ## finish -> SurfaceTool
var _xf := Transform3D.IDENTITY
var _stack: Array[Transform3D] = []


func push(t: Transform3D) -> void:
	_stack.append(_xf)
	_xf = _xf * t


func pop() -> void:
	_xf = _stack.pop_back()


func _tool(finish: String) -> SurfaceTool:
	if not _st.has(finish):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[finish] = st
	return _st[finish]


func _v(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, c: Color) -> void:
	st.set_color(c)
	st.set_uv(uv)
	st.set_normal((_xf.basis * n).normalized())
	st.add_vertex(_xf * p)


## Triangle list helper (local coordinates), clockwise = front (Godot).
func _tri(st: SurfaceTool, ps: Array, ns: Array, uvs: Array, cs: Array) -> void:
	for i in 3:
		_v(st, ps[i], ns[i], uvs[i], cs[i])


# --- boxes -------------------------------------------------------------------

const _FACES := [
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
]


## Box with rounded edges of radius `bevel` (0 = sharp, 12 triangles).
## basis rotates the box about its centre. Faces can be skipped (bitmask
## over +X -X +Y -Y +Z -Z) where they are hidden against something.
func box(center: Vector3, size: Vector3, finish: String, color: Color, bevel: float = 0.004, basis := Basis.IDENTITY, skip: int = 0) -> void:
	var st := _tool(finish)
	var h := size * 0.5
	var r := clampf(bevel, 0.0, minf(h.x, minf(h.y, h.z)) * 0.95)
	push(Transform3D(basis, center))
	for fi in 6:
		if skip & (1 << fi):
			continue
		var f: Array = _FACES[fi]
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var hu: float = absf(u.dot(h))
		var hv: float = absf(v.dot(h))
		var hn: float = absf(n.dot(h))
		var su := _samples(hu, r)
		var sv := _samples(hv, r)
		var grid := []
		for a in su:
			var row := []
			for b in sv:
				var p: Vector3 = n * hn + u * a + v * b
				if r > 0.0:
					var inner := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
					var d := p - inner
					var dn := d.normalized() if d.length() > 1e-7 else n
					row.append([inner + dn * r, dn])
				else:
					row.append([p, n])
			grid.append(row)
		for i in su.size() - 1:
			for j in sv.size() - 1:
				var q := [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
				var uvq := [Vector2(su[i], sv[j]), Vector2(su[i + 1], sv[j]), Vector2(su[i + 1], sv[j + 1]), Vector2(su[i], sv[j + 1])]
				var cs := []
				for k in 4:
					var nn: Vector3 = q[k][1]
					cs.append(Color(color.r, color.g, color.b, clampf((1.0 - nn.dot(n)) * 5.0, 0.0, 1.0)))
				# u x v = n: (0,1,2) is counter-clockwise from outside -> emit (0,2,1)
				for k in [0, 2, 1, 0, 3, 2]:
					_v(st, q[k][0], q[k][1], uvq[k], cs[k])
	pop()


static func _samples(hh: float, r: float) -> PackedFloat32Array:
	if r <= 0.0:
		return PackedFloat32Array([-hh, hh])
	var out := PackedFloat32Array([-hh, -hh + r * 0.35, -hh + r])
	if hh - r > -hh + r + 1e-5:
		out.append(hh - r)
	out.append_array([hh - r * 0.35, hh])
	return out


## Box between two corners (axis aligned in the current frame).
func box2(a: Vector3, b: Vector3, finish: String, color: Color, bevel: float = 0.004) -> void:
	box((a + b) * 0.5, (b - a).abs(), finish, color, bevel)


# --- revolved parts ------------------------------------------------------------

## Lathe: profile of (radius, height) points revolved about the local Y axis
## of frame `t` (origin = profile height 0). Smooth normals along the
## profile; repeat a point to make a hard edge.
func lathe(t: Transform3D, profile: PackedVector2Array, finish: String, color: Color, seg: int = 24, a0: float = 0.0, a1: float = TAU) -> void:
	var st := _tool(finish)
	push(t)
	var n := profile.size()
	# per-segment outward normals; a repeated point marks a hard edge
	var sn := []
	for i in n - 1:
		var d := profile[i + 1] - profile[i]
		sn.append(Vector2(d.y, -d.x).normalized() if d.length() > 1e-7 else Vector2.ZERO)
	var vlen := 0.0
	for i in n - 1:
		var p0 := profile[i]
		var p1 := profile[i + 1]
		if p0 == p1:
			continue
		var n0: Vector2 = sn[i]
		var n1: Vector2 = sn[i]
		if i > 0 and sn[i - 1] != Vector2.ZERO:
			n0 = (sn[i - 1] + sn[i]).normalized()
		if i < n - 2 and sn[i + 1] != Vector2.ZERO:
			n1 = (sn[i] + sn[i + 1]).normalized()
		var e0 := clampf((1.0 - maxf(absf(n0.x), absf(n0.y))) * 4.0, 0.0, 1.0)
		var e1 := clampf((1.0 - maxf(absf(n1.x), absf(n1.y))) * 4.0, 0.0, 1.0)
		var l := p0.distance_to(p1)
		var r := maxf(p0.x, p1.x)
		for k in seg:
			var t0 := lerpf(a0, a1, float(k) / seg)
			var t1 := lerpf(a0, a1, float(k + 1) / seg)
			var c0 := Vector3(cos(t0), 0, sin(t0))
			var c1 := Vector3(cos(t1), 0, sin(t1))
			var q := [c0 * p0.x + Vector3(0, p0.y, 0), c1 * p0.x + Vector3(0, p0.y, 0), c1 * p1.x + Vector3(0, p1.y, 0), c0 * p1.x + Vector3(0, p1.y, 0)]
			var nq := [c0 * n0.x + Vector3(0, n0.y, 0), c1 * n0.x + Vector3(0, n0.y, 0), c1 * n1.x + Vector3(0, n1.y, 0), c0 * n1.x + Vector3(0, n1.y, 0)]
			var uv := [Vector2(t0 * r, vlen), Vector2(t1 * r, vlen), Vector2(t1 * r, vlen + l), Vector2(t0 * r, vlen + l)]
			var cc := [Color(color, e0), Color(color, e0), Color(color, e1), Color(color, e1)]
			# angle grows from +X towards +Z, profile outward on its right: clockwise from outside
			for kk in [0, 1, 2, 0, 2, 3]:
				_v(st, q[kk], nq[kk], uv[kk], cc[kk])
		vlen += l
	pop()


## Cylinder from a to b with chamfered rims (cap = closed ends).
func cyl(a: Vector3, b: Vector3, r: float, finish: String, color: Color, seg: int = 20, bevel: float = 0.003, cap_a := true, cap_b := true) -> void:
	var len := a.distance_to(b)
	var bv := minf(bevel, minf(r * 0.4, len * 0.3))
	var prof := PackedVector2Array()
	if cap_a:
		prof.append(Vector2(0, 0))
		prof.append(Vector2(r - bv, 0))
	else:
		prof.append(Vector2(r, 0))
	if bv > 0.0 and cap_a:
		prof.append(Vector2(r, bv))
	if bv > 0.0 and cap_b:
		prof.append(Vector2(r, len - bv))
	else:
		prof.append(Vector2(r, len))
	if cap_b:
		prof.append(Vector2(r - bv, len) if bv > 0.0 else Vector2(r, len))
		prof.append(Vector2(0, len))
	lathe(_frame(a, b), prof, finish, color, seg)


## Hollow pipe section (tube wall), open ends: outer r, wall thickness.
func ring(a: Vector3, b: Vector3, r: float, wall: float, finish: String, color: Color, seg: int = 24) -> void:
	var len := a.distance_to(b)
	var prof := PackedVector2Array([Vector2(r - wall, len), Vector2(r - wall, 0), Vector2(r - wall, 0), Vector2(r, 0), Vector2(r, 0), Vector2(r, len), Vector2(r, len), Vector2(r - wall, len)])
	lathe(_frame(a, b), prof, finish, color, seg)


func sphere(c: Vector3, r: float, finish: String, color: Color, seg: int = 16) -> void:
	var prof := PackedVector2Array()
	var rings := maxi(4, seg / 2)
	for i in rings + 1:
		var t := PI * float(i) / rings
		prof.append(Vector2(sin(t) * r, -cos(t) * r))
	lathe(Transform3D(Basis.IDENTITY, c), prof, finish, color, seg)


## Ellipsoid (soft goods, plush, cushions): radii along the basis axes, with
## correct normals (a scaled sphere through the transform stack would not).
func ellipsoid(c: Vector3, radii: Vector3, finish: String, color: Color, basis := Basis.IDENTITY, seg: int = 16) -> void:
	var st := _tool(finish)
	var rings := maxi(4, seg / 2)
	var pts := []
	for i in rings + 1:
		var th := PI * float(i) / rings
		var row := []
		for j in seg + 1:
			var ph := TAU * float(j) / seg
			var u := Vector3(sin(th) * cos(ph), -cos(th), sin(th) * sin(ph))
			row.append([c + basis * (u * radii), (basis * (u / radii)).normalized(), Vector2(ph * radii.x, th * radii.y)])
		pts.append(row)
	var col := Color(color, 0.0)
	for i in rings:
		for j in seg:
			var q := [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]]
			for kk in [0, 2, 1, 0, 3, 2]:
				_v(st, q[kk][0], q[kk][1], q[kk][2], col)


## Frame whose Y axis runs from a to b (for lathed parts).
static func _frame(a: Vector3, b: Vector3) -> Transform3D:
	var y := (b - a)
	if y.length() < 1e-6:
		return Transform3D(Basis.IDENTITY, a)
	y = y.normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	return Transform3D(Basis(x, y, z), a)


# --- swept parts ---------------------------------------------------------------

func tube(path: PackedVector3Array, r: float, finish: String, color: Color, sides: int = 10, closed := false) -> void:
	var st := _tool(finish)
	var n := path.size()
	if n < 2:
		return
	var frames := []
	var acc := 0.0
	var prev_s := Vector3.ZERO
	for i in n:
		var a := path[(i - 1 + n) % n] if (closed or i > 0) else path[i]
		var b := path[(i + 1) % n] if (closed or i < n - 1) else path[i]
		var t := (b - a).normalized()
		var s: Vector3
		if i == 0:
			var up := Vector3.UP if absf(t.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
			s = t.cross(up).normalized()
		else:
			s = (prev_s - t * prev_s.dot(t)).normalized()   # parallel transport: no twisting
			if s.length() < 0.5:
				s = t.cross(Vector3.UP).normalized()
		prev_s = s
		var u := s.cross(t).normalized()
		if i > 0:
			acc += path[i].distance_to(path[i - 1])
		frames.append([s, u, acc])
	var count := n if closed else n - 1
	for i in count:
		var i2 := (i + 1) % n
		var f0: Array = frames[i]
		var f1: Array = frames[i2]
		for k in sides:
			var a0 := TAU * float(k) / sides
			var a1 := TAU * float(k + 1) / sides
			var d00: Vector3 = f0[0] * cos(a0) + f0[1] * sin(a0)
			var d01: Vector3 = f0[0] * cos(a1) + f0[1] * sin(a1)
			var d10: Vector3 = f1[0] * cos(a0) + f1[1] * sin(a0)
			var d11: Vector3 = f1[0] * cos(a1) + f1[1] * sin(a1)
			var q := [path[i] + d00 * r, path[i2] + d10 * r, path[i2] + d11 * r, path[i] + d01 * r]
			var nq := [d00, d10, d11, d01]
			var uv := [Vector2(a0 * r, f0[2]), Vector2(a0 * r, f1[2]), Vector2(a1 * r, f1[2]), Vector2(a1 * r, f0[2])]
			var c := Color(color, 0.0)
			for kk in [0, 2, 1, 0, 3, 2]:
				_v(st, q[kk], nq[kk], uv[kk], c)


## Points of a polyline with rounded corners (pipe runs).
static func bend(pts: Array, br: float, steps: int = 6) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.append(pts[0])
	for i in range(1, pts.size() - 1):
		var p: Vector3 = pts[i]
		var a: Vector3 = (pts[i - 1] - p).normalized()
		var b: Vector3 = (pts[i + 1] - p).normalized()
		var rr := minf(br, minf(p.distance_to(pts[i - 1]), p.distance_to(pts[i + 1])) * 0.45)
		var s := p + a * rr
		var e := p + b * rr
		for k in steps + 1:
			var t := float(k) / steps
			out.append(s.lerp(p, t).lerp(p.lerp(e, t), t))
	out.append(pts[pts.size() - 1])
	return out


## A hanging cable between a and b, sagging by `sag` metres.
func cable(a: Vector3, b: Vector3, sag: float, r: float, finish := "rubber", color := Color(0.08, 0.08, 0.085), steps: int = 12) -> void:
	var p := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / steps
		p.append(a.lerp(b, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0))
	tube(p, r, finish, color, 6)


func torus(c: Vector3, axis: Vector3, big_r: float, small_r: float, finish: String, color: Color, seg: int = 24, sides: int = 8) -> void:
	var ax := axis.normalized()
	var ref := Vector3.UP if absf(ax.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var d := ax.cross(ref).normalized()
	var p := PackedVector3Array()
	for i in seg:
		p.append(c + d.rotated(ax, TAU * i / seg) * big_r)
	tube(p, small_r, finish, color, sides, true)


# --- fasteners and small parts ---------------------------------------------------

## Pan-head screw / bolt heads at points, facing `normal`.
func screws(points: Array, normal: Vector3, r: float = 0.005, finish := "metal", color := Color(0.55, 0.56, 0.57), hex := false) -> void:
	var prof: PackedVector2Array
	if hex:
		prof = PackedVector2Array([Vector2(0, 0), Vector2(r, 0), Vector2(r, 0), Vector2(r, r * 0.7), Vector2(r, r * 0.7), Vector2(r * 0.85, r * 0.8), Vector2(0, r * 0.8)])
	else:
		prof = PackedVector2Array([Vector2(0, 0), Vector2(r, 0), Vector2(r, 0), Vector2(r, r * 0.25), Vector2(r * 0.8, r * 0.55), Vector2(0, r * 0.65)])
	for p in points:
		lathe(_frame(p, p + normal), prof, finish, color, 6 if hex else 8)


## Screws along the four corners of a rectangle (panel fixings).
func corner_screws(center: Vector3, half: Vector2, normal: Vector3, inset: float = 0.015, r: float = 0.0045) -> void:
	var u := Vector3.RIGHT if absf(normal.dot(Vector3.RIGHT)) < 0.9 else Vector3.BACK
	var v := normal.cross(u).normalized()
	u = v.cross(normal).normalized()
	var pts := []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			pts.append(center + u * sx * (half.x - inset) + v * sy * (half.y - inset))
	screws(pts, normal, r)


## Knob (lathed, knurled look comes from the material) facing `normal`.
func knob(p: Vector3, normal: Vector3, r: float, color := Color(0.08, 0.08, 0.08)) -> void:
	var h := r * 1.1
	lathe(_frame(p, p + normal), PackedVector2Array([Vector2(r * 1.15, 0), Vector2(r * 1.15, h * 0.2), Vector2(r, h * 0.3), Vector2(r * 0.95, h), Vector2(r * 0.6, h * 1.08), Vector2(0, h * 1.1)]), "plastic", color, 14)
	box(p + normal * (h * 1.1), Vector3(r * 0.25, r * 0.25, r * 0.25), "plastic", Color(0.9, 0.9, 0.88), 0.0)


## Toggle switch with a guard plate.
func toggle(p: Vector3, normal: Vector3, up := true, color := Color(0.75, 0.75, 0.76)) -> void:
	var u := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
	cyl(p, p + normal * 0.008, 0.008, "metal", Color(0.4, 0.4, 0.42), 10)
	var tip := p + normal * 0.028 + u * (0.008 if up else -0.008)
	cyl(p + normal * 0.006, tip, 0.0022, "metal", color, 6)
	sphere(tip, 0.0035, "metal", color, 8)


## Square push button with lens (emissive finish when `lit`).
func button(p: Vector3, normal: Vector3, s: float, color: Color, lit := false) -> void:
	var b := _frame(p, p + normal).basis
	box(p + normal * 0.003, Vector3(s * 1.25, 0.006, s * 1.25), "plastic", Color(0.12, 0.12, 0.12), 0.0015, b)
	box(p + normal * 0.008, Vector3(s, 0.006, s), "led" if lit else "plastic", color, 0.0015, b)


## Small round indicator lamp (bezel + emissive lens).
func indicator(p: Vector3, normal: Vector3, r: float, color: Color, finish := "led") -> void:
	cyl(p, p + normal * 0.006, r * 1.4, "metal", Color(0.5, 0.5, 0.52), 12, 0.001)
	lathe(_frame(p + normal * 0.006, p + normal * 0.012), PackedVector2Array([Vector2(r, 0), Vector2(r, 0.002), Vector2(r * 0.7, 0.005), Vector2(0, 0.006)]), finish, color, 12)


## Analogue gauge: bezel, dial face (paper), needle at `value` (0..1).
func gauge(p: Vector3, normal: Vector3, r: float, value: float = 0.4, face := Color(0.93, 0.92, 0.86)) -> void:
	var f := _frame(p, p + normal)
	cyl(p, p + normal * r * 0.35, r * 1.12, "metal", Color(0.22, 0.22, 0.23), 24, r * 0.08)
	cyl(p + normal * r * 0.3, p + normal * r * 0.36, r * 0.95, "paper", face, 24, 0.0)
	push(f)
	var ang := lerpf(-2.3, 2.3, value)
	var tip := Vector3(sin(ang), r * 0.39, cos(ang)) * Vector3(r * 0.8, 1.0, r * 0.8)
	tip.y = r * 0.39
	box((Vector3(0, r * 0.39, 0) + tip) * 0.5, Vector3(r * 0.04, 0.001, r * 0.8), "plastic", Color(0.7, 0.08, 0.05), 0.0, Basis(Vector3.UP, ang))
	for i in 9:
		var ta := lerpf(-2.3, 2.3, i / 8.0)
		box(Vector3(sin(ta), 0, cos(ta)) * r * 0.82 + Vector3(0, r * 0.37, 0), Vector3(r * 0.025, 0.0008, r * 0.12), "plastic", Color(0.1, 0.1, 0.1), 0.0, Basis(Vector3.UP, ta))
	sphere(Vector3(0, r * 0.39, 0), r * 0.07, "metal", Color(0.2, 0.2, 0.2), 8)
	pop()
	# glass cover
	cyl(p + normal * r * 0.37, p + normal * r * 0.42, r * 1.0, "glass", Color(1, 1, 1), 24, 0.0)


## Hinge knuckles along a vertical edge.
func hinge(top: Vector3, bottom: Vector3, r: float = 0.008) -> void:
	var n := 3
	for i in n:
		var a := top.lerp(bottom, float(i) / n + 0.04)
		var b := top.lerp(bottom, float(i + 1) / n - 0.04)
		cyl(a, b, r, "metal", Color(0.5, 0.5, 0.5), 10, 0.001)


## Louvred vent grille: slats across a rectangle in the frame of `t`.
func grille(t: Transform3D, w: float, h: float, slats: int, color := Color(0.25, 0.26, 0.27)) -> void:
	push(t)
	box(Vector3(0, 0, -0.004), Vector3(w + 0.02, h + 0.02, 0.006), "paint", color, 0.002)
	box(Vector3(0, 0, -0.006), Vector3(w, h, 0.006), "rubber", Color(0.02, 0.02, 0.02), 0.0)
	for i in slats:
		var y := lerpf(-h * 0.5, h * 0.5, (i + 0.5) / slats)
		box(Vector3(0, y, 0.0), Vector3(w, 0.004, h / slats * 0.9), "paint", color, 0.001, Basis(Vector3.RIGHT, 0.7))
	pop()


func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for finish in _st:
		var st: SurfaceTool = _st[finish]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Mats.get_mat(finish))
	return mesh
