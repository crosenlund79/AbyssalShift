class_name RigSchematic
extends Control
## OBS-006: top-down and side-view schematic of the rig, drawn from the
## Station's layout constants and its interactables (positions stay
## authoritative in Station). Shown as a tab of the operating manual and on
## its own with the M key. The operator's position is marked while aboard.

## action -> [label, category]; only these interactables are marked
const MAP := {
	"sit:0": ["Observation seat  ·  biosignature overlay", "research"],
	"hatch:0": ["Observation deck lock (aft hatch)", "research"],
	"rov_pilot": ["ROV pilot station", "rov"],
	"rov_lights": ["ROV lights", "rov"],
	"radio": ["Comms console 通信  ·  assignments, store, ledger", "systems"],
	"camera": ["Exterior inspection camera", "systems"],
	"panel:power": ["Systems console  ·  supplemental power card", "power"],
	"blackout": ["Main breaker (blackout test)", "power"],
	"silent": ["Silent running switch", "systems"],
	"manual": ["Operating manual", "general"],
	"freezer": ["Sample store", "research"],
	"power_breaker": ["Supplemental power breaker  補助電源", "power"],
	"panel:scrubber": ["CO2 scrubber", "life"],
	"airlock_door": ["Wet porch door", "general"],
	"launch_panel": ["ROV launch / recovery panel", "rov"],
	"panel:rov": ["ROV and winch card", "rov"],
	"airlock_cycle": ["Diver hatch (100 m site)", "rov"],
	"logistics": ["Logistics panel 物流  ·  bay 4 transport", "general"],
}
const CAT_COLOR := {
	"power": Color(1.0, 0.82, 0.2),
	"systems": Color(0.45, 0.85, 1.0),
	"rov": Color(1.0, 0.55, 0.25),
	"research": Color(0.5, 0.95, 0.55),
	"life": Color(1.0, 0.42, 0.42),
	"general": Color(0.78, 0.8, 0.8),
}
const LINE := Color(0.55, 0.72, 0.72)
const DIM := Color(0.32, 0.42, 0.44)
const TEXT := Color(0.85, 0.9, 0.88)

var station: Station
var player_pos := Vector3.INF
var player_yaw := 0.0
var _points: Array = []   ## [n, pos, label, cat]


func set_station(s: Station) -> void:
	station = s
	_points.clear()
	if s == null:
		queue_redraw()
		return
	var seen := {}
	for it in s.interactables:
		var a := String(it.action)
		if MAP.has(a) and not seen.has(a):
			seen[a] = true
			_points.append([0, it.pos, MAP[a][0], MAP[a][1]])
	# number bow to stern
	_points.sort_custom(func(p, q) -> bool: return p[1].z > q[1].z)
	for i in _points.size():
		_points[i][0] = i + 1
	queue_redraw()


func set_player(pos: Vector3, yaw: float) -> void:
	player_pos = pos
	player_yaw = yaw
	queue_redraw()


## points in drawing order (for verification)
func marked_actions() -> Array:
	var out := []
	for it in station.interactables if station else []:
		if MAP.has(String(it.action)):
			out.append(String(it.action))
	return out


func _draw() -> void:
	var font := get_theme_default_font()
	var legend_w := minf(380.0, size.x * 0.34)
	var area := Rect2(Vector2.ZERO, Vector2(size.x - legend_w - 16.0, size.y))
	# extent along the rig (z): aft cap to the viewport sphere; across (x):
	# port hull to the starboard wet porch
	var z0 := Station.AFT_Z - Station.R - 2.0
	var z1 := Station.BOW_Z + Station.VP_OUT + 0.8
	var x0 := -Station.R - 1.4
	var x1 := Station.BAY_C.x + Station.BAY_R + 0.6
	var y0 := Station.SEABED_Y - 0.2
	var y1 := Station.AXIS + Station.R + 1.6
	var top_h := (x1 - x0)
	var side_h := (y1 - y0)
	# the side view is drawn smaller: the top view carries the locations
	var side_k := 0.6
	var sc := minf(area.size.x / (z1 - z0), (area.size.y - 70.0) / (top_h + side_h * side_k))
	var ssc := sc * side_k
	var top_org := Vector2(area.position.x, 26.0)
	var side_org := Vector2(area.position.x + (z1 - z0) * (sc - ssc) * 0.5, 26.0 + top_h * sc + 40.0)
	var tp := func(p: Vector3) -> Vector2:   # top view: bow right, starboard down
		return top_org + Vector2((p.z - z0) * sc, (p.x - x0) * sc)
	var spt := func(p: Vector3) -> Vector2:  # side view from starboard: bow right
		return side_org + Vector2((p.z - z0) * ssc, (y1 - p.y) * ssc)
	draw_string(font, top_org + Vector2(0, -8), "TOP VIEW  ·  bow →  ·  starboard ↓", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
	draw_string(font, Vector2(top_org.x, side_org.y - 8), "SIDE VIEW FROM STARBOARD", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
	_draw_top(tp, sc, font)
	_draw_side(spt, ssc, font)
	# markers
	for p in _points:
		var c: Color = CAT_COLOR[p[3]]
		for f in [tp, spt]:
			var at: Vector2 = f.call(p[1])
			draw_circle(at, 8.0, Color(0, 0, 0, 0.75))
			draw_arc(at, 8.0, 0, TAU, 20, c, 1.6, true)
			draw_string(font, at + Vector2(-8, 4.5), str(p[0]), HORIZONTAL_ALIGNMENT_CENTER, 16, 11, c)
	# you are here
	if player_pos != Vector3.INF:
		var a: Vector2 = tp.call(player_pos)
		var look := Vector3(-sin(player_yaw), 0, -cos(player_yaw))   # Godot: -Z forward
		var dir := Vector2(look.z, look.x).normalized()
		draw_colored_polygon(PackedVector2Array([a + dir * 13.0, a + dir.orthogonal() * 6.0 - dir * 5.0, a - dir.orthogonal() * 6.0 - dir * 5.0]), Color(1, 1, 1))
		draw_string(font, a + Vector2(10, -10), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1))
		var b: Vector2 = spt.call(player_pos + Vector3(0, 1.6, 0))
		draw_circle(b, 5.0, Color(1, 1, 1))
	# legend
	var lx := size.x - legend_w
	var ly := 30.0
	draw_string(font, Vector2(lx, ly - 8), "KEY LOCATIONS", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
	if _points.is_empty():
		draw_string(font, Vector2(lx, ly + 18), "Locations are marked once aboard.", HORIZONTAL_ALIGNMENT_LEFT, legend_w, 14, DIM)
	for p in _points:
		ly += 21.0
		var c: Color = CAT_COLOR[p[3]]
		draw_circle(Vector2(lx + 9, ly - 5), 8.0, Color(0, 0, 0, 0.75))
		draw_arc(Vector2(lx + 9, ly - 5), 8.0, 0, TAU, 20, c, 1.6, true)
		draw_string(font, Vector2(lx + 1, ly - 0.5), str(p[0]), HORIZONTAL_ALIGNMENT_CENTER, 16, 11, c)
		draw_string(font, Vector2(lx + 24, ly), p[2], HORIZONTAL_ALIGNMENT_LEFT, legend_w - 24, 14, TEXT)
	ly += 30.0
	var cats := ["power", "systems", "rov", "research", "life", "general"]
	for i in cats.size():
		var k: String = cats[i]
		var at := Vector2(lx + (i % 2) * legend_w * 0.5, ly + (i / 2) * 18.0)
		draw_rect(Rect2(at.x, at.y - 10, 10, 10), CAT_COLOR[k])
		draw_string(font, at + Vector2(16, 0), {"power": "Power", "systems": "Systems and comms", "rov": "ROV and diving", "research": "Research", "life": "Life support", "general": "General"}[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)


func _draw_top(tp: Callable, sc: float, font: Font) -> void:
	var r := Station.R
	# pressure hull: cylinder with the aft cap and the bow viewport sphere
	draw_line(tp.call(Vector3(-r, 0, Station.AFT_Z)), tp.call(Vector3(-r, 0, Station.BOW_Z)), LINE, 2.0)
	draw_line(tp.call(Vector3(r, 0, Station.AFT_Z)), tp.call(Vector3(r, 0, Station.BOW_Z)), LINE, 2.0)
	draw_arc(tp.call(Vector3(0, 0, Station.AFT_Z)), r * sc, PI * 0.5, PI * 1.5, 24, LINE, 2.0, true)
	draw_arc(tp.call(Vector3(0, 0, Station.BOW_Z)), Station.VP_OUT * sc, -PI * 0.5, PI * 0.5, 24, LINE, 2.0, true)
	# compartments
	var bounds := [Station.BOW_Z, Station.FRAMES[0], Station.FRAMES[1], Station.BULKHEAD_Z, Station.AFT_Z]
	var names := ["CONTROL", "LAB", "LIVING", "ENGINEERING"]
	for i in bounds.size():
		var z: float = bounds[i]
		var w := 2.0 if z == Station.BULKHEAD_Z or z == Station.AFT_Z else 1.0
		draw_line(tp.call(Vector3(-r, 0, z)), tp.call(Vector3(r, 0, z)), LINE if w > 1.0 else DIM, w)
		if i < names.size():
			var mid: float = (bounds[i] + bounds[i + 1]) * 0.5
			draw_string(font, tp.call(Vector3(-r * 0.72, 0, mid)) - Vector2(60, 0), names[i], HORIZONTAL_ALIGNMENT_CENTER, 120, 12, DIM)
	draw_string(font, tp.call(Vector3(0, 0, Station.BOW_Z + Station.VP_OUT * 0.5)) - Vector2(30, -4), "DOME", HORIZONTAL_ALIGNMENT_CENTER, 60, 11, DIM)
	# trunk and wet porch
	var dz := 0.55
	draw_line(tp.call(Vector3(r, 0, Station.DOOR_Z - dz)), tp.call(Vector3(Station.BAY_C.x - Station.BAY_R, 0, Station.DOOR_Z - dz)), LINE, 1.5)
	draw_line(tp.call(Vector3(r, 0, Station.DOOR_Z + dz)), tp.call(Vector3(Station.BAY_C.x - Station.BAY_R, 0, Station.DOOR_Z + dz)), LINE, 1.5)
	draw_arc(tp.call(Station.BAY_C), Station.BAY_R * sc, 0, TAU, 40, LINE, 2.0, true)
	draw_arc(tp.call(Station.BAY_C), 0.55 * sc, 0, TAU, 24, DIM, 1.0, true)
	draw_string(font, tp.call(Station.BAY_C + Vector3(1.0, 0, 0)) - Vector2(50, 0), "WET PORCH", HORIZONTAL_ALIGNMENT_CENTER, 100, 12, DIM)
	draw_string(font, tp.call(Station.BAY_C) - Vector2(40, -4), "moon pool", HORIZONTAL_ALIGNMENT_CENTER, 80, 10, DIM)
	# module bays on the skid
	for b in [[Vector3(-2.35, 0, 2.8), "1"], [Vector3(-2.35, 0, 0.0), "2"], [Vector3(-2.35, 0, -2.8), "3"], [Vector3(2.35, 0, -2.9), "4"]]:
		var c: Vector2 = tp.call(b[0])
		draw_rect(Rect2(c - Vector2(0.7, 0.35) * sc, Vector2(1.4, 0.7) * sc), DIM, false, 1.0)
		draw_string(font, c + Vector2(-30, 4), "BAY " + b[1], HORIZONTAL_ALIGNMENT_CENTER, 60, 10, DIM)


func _draw_side(spt: Callable, sc: float, font: Font) -> void:
	var r := Station.R
	var ax := Station.AXIS
	draw_line(spt.call(Vector3(0, Station.SEABED_Y, Station.AFT_Z - r - 2.0)), spt.call(Vector3(0, Station.SEABED_Y, Station.BOW_Z + Station.VP_OUT + 0.8)), DIM, 1.0)
	draw_string(font, spt.call(Vector3(0, Station.SEABED_Y, Station.AFT_Z - r - 1.9)) + Vector2(0, 14), "seabed", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, DIM)
	draw_line(spt.call(Vector3(0, ax + r, Station.AFT_Z)), spt.call(Vector3(0, ax + r, Station.BOW_Z)), LINE, 2.0)
	draw_line(spt.call(Vector3(0, ax - r, Station.AFT_Z)), spt.call(Vector3(0, ax - r, Station.BOW_Z)), LINE, 2.0)
	draw_arc(spt.call(Vector3(0, ax, Station.AFT_Z)), r * sc, PI * 0.5, PI * 1.5, 24, LINE, 2.0, true)
	draw_arc(spt.call(Vector3(0, ax, Station.BOW_Z)), Station.VP_OUT * sc, -PI * 0.5, PI * 0.5, 24, LINE, 2.0, true)
	draw_line(spt.call(Vector3(0, 0, Station.AFT_Z)), spt.call(Vector3(0, 0, Station.BOW_Z)), DIM, 1.0)   # deck
	for z in [Station.FRAMES[0], Station.FRAMES[1], Station.BULKHEAD_Z]:
		draw_line(spt.call(Vector3(0, ax - r, z)), spt.call(Vector3(0, ax + r, z)), DIM, 1.0)
	# the wet porch stands to starboard: drawn dashed behind the hull
	var c0 := Station.BAY_C.z - Station.BAY_R
	var c1 := Station.BAY_C.z + Station.BAY_R
	var y_lo := Station.BAY_C.y - 1.0
	var y_hi := Station.BAY_C.y + Station.BAY_H
	for seg in [[Vector3(0, y_lo, c0), Vector3(0, y_hi, c0)], [Vector3(0, y_hi, c0), Vector3(0, y_hi, c1)], [Vector3(0, y_hi, c1), Vector3(0, y_lo, c1)]]:
		draw_dashed_line(spt.call(seg[0]), spt.call(seg[1]), DIM, 1.0, 6.0)
	# legs and mast
	for z in [-4.6, 4.6]:
		draw_line(spt.call(Vector3(0, -0.65, z)), spt.call(Vector3(0, Station.SEABED_Y, z)), DIM, 2.0)
	draw_line(spt.call(Vector3(0, ax + r, -3.6)), spt.call(Vector3(0, ax + r + 1.2, -3.6)), DIM, 1.5)
	draw_string(font, spt.call(Vector3(0, ax + r + 1.25, -3.6)) - Vector2(40, 2), "comms mast", HORIZONTAL_ALIGNMENT_CENTER, 80, 10, DIM)
