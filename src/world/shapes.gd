class_name Shapes
extends RefCounted
## Procedural modelling of the large curved station surfaces: pressure-hull
## tubes, vertical modules with door openings, decks with a moon pool, the
## observation dome, ring frames and swept pipes/cables. UV is in metres
## (u around, v along) so hull.gdshader can draw panel seams and rivets.
## Small and detailed parts are voxel models (PropKit); these are the shells.


static func _commit(st: SurfaceTool, mat: Material) -> ArrayMesh:
	st.generate_tangents()
	var m := st.commit()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, mat)
	return m


## Horizontal pressure tube along +Z (0..length), axis at the origin.
## inward: the inner skin (faces the axis) only above floor_y; else the
## whole outer skin. Ring frames are separate (ring()).
static func tube(radius: float, length: float, inward: bool, floor_y: float, mat: Material, seg: int = 64) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a0 := -PI * 0.5
	var a1 := PI * 1.5
	if inward:
		# angles (measured from +X, CCW towards +Y) whose height >= floor_y
		var lim := asin(clampf(floor_y / radius, -1.0, 1.0))
		a0 = lim
		a1 = PI - lim
	var nz := maxi(2, int(length / 0.75) + 1)
	for i in seg:
		var t0 := a0 + (a1 - a0) * float(i) / seg
		var t1 := a0 + (a1 - a0) * float(i + 1) / seg
		var p0 := Vector3(cos(t0), sin(t0), 0.0)
		var p1 := Vector3(cos(t1), sin(t1), 0.0)
		for j in nz - 1:
			var z0 := length * float(j) / (nz - 1)
			var z1 := length * float(j + 1) / (nz - 1)
			var q := [p0 * radius + Vector3(0, 0, z0), p1 * radius + Vector3(0, 0, z0),
				p1 * radius + Vector3(0, 0, z1), p0 * radius + Vector3(0, 0, z1)]
			var n := [p0, p1, p1, p0]
			var uv := [Vector2(t0 * radius, z0), Vector2(t1 * radius, z0), Vector2(t1 * radius, z1), Vector2(t0 * radius, z1)]
			_quad(st, q, n, uv, inward)
	return _commit(st, mat)


## Quad helper: q in CCW order seen from outside (normal side) when not flipped.
static func _quad(st: SurfaceTool, q: Array, n: Array, uv: Array, flip: bool) -> void:
	var order := [0, 2, 1, 0, 3, 2] if not flip else [0, 1, 2, 0, 2, 3]
	for k in order:
		st.set_normal(-n[k] if flip else n[k])
		st.set_uv(uv[k])
		st.add_vertex(q[k])


## Vertical cylinder wall (module) centred on the origin, 0..height, with door
## openings: doors = [[angle, half_width_m, door_height], ...] (angle 0 = +X,
## PI/2 = +Z). inward: inner skin; else outer.
static func vwall(radius: float, height: float, doors: Array, inward: bool, mat: Material, seg: int = 96, y0: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var angles: Array[float] = []
	for i in seg + 1:
		angles.append(TAU * float(i) / seg)
	for dr in doors:
		var w: float = dr[1] / radius
		angles.append(fposmod(dr[0] - w, TAU))
		angles.append(fposmod(dr[0] + w, TAU))
	angles.sort()
	for i in angles.size() - 1:
		var t0 := angles[i]
		var t1 := angles[i + 1]
		if t1 - t0 < 1e-4:
			continue
		var mid := (t0 + t1) * 0.5
		var bottom := y0
		for dr in doors:
			var w: float = dr[1] / radius
			if absf(angle_difference(mid, dr[0])) < w:
				bottom = dr[2]
		var p0 := Vector3(cos(t0), 0.0, sin(t0))
		var p1 := Vector3(cos(t1), 0.0, sin(t1))
		var rows := [bottom, lerpf(bottom, height, 0.5), height]
		for r in 2:
			var ya: float = rows[r]
			var yb: float = rows[r + 1]
			var q := [p0 * radius + Vector3(0, ya, 0), p0 * radius + Vector3(0, yb, 0),
				p1 * radius + Vector3(0, yb, 0), p1 * radius + Vector3(0, ya, 0)]
			var uv := [Vector2(t0 * radius, ya), Vector2(t0 * radius, yb), Vector2(t1 * radius, yb), Vector2(t1 * radius, ya)]
			_quad(st, q, [p0, p0, p1, p1], uv, inward)
	return _commit(st, mat)


## Flat annulus (deck, ceiling, cap) at height y; up = normal +Y.
static func disc(radius: float, y: float, up: bool, mat: Material, hole: float = 0.0, seg: int = 64) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := maxi(2, int((radius - hole) / 0.8) + 1)
	for i in seg:
		var t0 := TAU * float(i) / seg
		var t1 := TAU * float(i + 1) / seg
		var d0 := Vector3(cos(t0), 0, sin(t0))
		var d1 := Vector3(cos(t1), 0, sin(t1))
		for r in rings - 1:
			var ra := lerpf(hole, radius, float(r) / (rings - 1))
			var rb := lerpf(hole, radius, float(r + 1) / (rings - 1))
			var q := [d0 * ra + Vector3(0, y, 0), d1 * ra + Vector3(0, y, 0), d1 * rb + Vector3(0, y, 0), d0 * rb + Vector3(0, y, 0)]
			var uv := [Vector2(q[0].x, q[0].z), Vector2(q[1].x, q[1].z), Vector2(q[2].x, q[2].z), Vector2(q[3].x, q[3].z)]
			var n := Vector3.UP
			_quad(st, q, [n, n, n, n], uv, not up)
	return _commit(st, mat)


## Hemisphere (dome) of radius r above the origin; inward = inner skin.
static func dome(radius: float, inward: bool, mat: Material, seg: int = 72, rings: int = 24) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings:
		var e0 := PI * 0.5 * float(j) / rings
		var e1 := PI * 0.5 * float(j + 1) / rings
		for i in seg:
			var t0 := TAU * float(i) / seg
			var t1 := TAU * float(i + 1) / seg
			var n00 := Vector3(cos(e0) * cos(t0), sin(e0), cos(e0) * sin(t0))
			var n10 := Vector3(cos(e0) * cos(t1), sin(e0), cos(e0) * sin(t1))
			var n11 := Vector3(cos(e1) * cos(t1), sin(e1), cos(e1) * sin(t1))
			var n01 := Vector3(cos(e1) * cos(t0), sin(e1), cos(e1) * sin(t0))
			var q := [n00 * radius, n01 * radius, n11 * radius, n10 * radius]
			var uv := [Vector2(t0, e0), Vector2(t0, e1), Vector2(t1, e1), Vector2(t1, e0)]
			_quad(st, q, [n00, n01, n11, n10], uv, inward)
	return _commit(st, mat)


## Swept circular section along an arc or path. path: points; closed: loop.
static func sweep(path: PackedVector3Array, r: float, mat: Material, sides: int = 12, closed := false, up_hint := Vector3.UP) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := path.size()
	var frames := []
	var acc := 0.0
	for i in n:
		var a := path[(i - 1 + n) % n] if (closed or i > 0) else path[i]
		var b := path[(i + 1) % n] if (closed or i < n - 1) else path[i]
		var t := (b - a).normalized()
		var up := up_hint if absf(t.dot(up_hint)) < 0.95 else Vector3.RIGHT
		var s := t.cross(up).normalized()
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
			var uv := [Vector2(a0 * r, f0[2]), Vector2(a0 * r, f1[2]), Vector2(a1 * r, f1[2]), Vector2(a1 * r, f0[2])]
			_quad(st, q, [d00, d10, d11, d01], uv, false)
	return _commit(st, mat)


## Points of a circular arc: centre c, axis, starting direction, angle span.
static func arc(c: Vector3, axis: Vector3, start_dir: Vector3, radius: float, a0: float, a1: float, steps: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in steps + 1:
		var a := lerpf(a0, a1, float(i) / steps)
		out.append(c + start_dir.rotated(axis.normalized(), a) * radius)
	return out


## Polyline with rounded corners (pipe runs): bend radius br.
static func rounded_path(pts: Array, br: float, steps: int = 6) -> PackedVector3Array:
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
