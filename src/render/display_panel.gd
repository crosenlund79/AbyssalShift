class_name DisplayPanel
extends Control
## One equipment display, drawn as 2D vector UI into its own SubViewport and
## shown on a screen face (lcd.gdshader). Modes show plausible, animated
## readouts driven by RigData: sonar PPI, ROV telemetry, ROV camera OSD,
## acoustic comms, power / life-support diagnostics, bathymetric nav map,
## lab spectrum analysis, depth / pressure.

var mode := "diag"
var accent := Color(0.4, 1.0, 0.6)
var feed: Texture2D
var t := 0.0
var _font: Font
var _rng := RandomNumberGenerator.new()
var _contacts: Array = []
var _map: Texture2D

static var _mono: Font


static func mono() -> Font:
	if _mono == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Consolas", "Lucida Console", "DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"])
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_mono = f
	return _mono


func _ready() -> void:
	_font = mono()
	_rng.seed = hash(mode) + int(position.x)
	for i in 7:
		_contacts.append(Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).limit_length(0.95))
	if mode == "nav":
		_map = _bathymetry()


func tick(dt: float) -> void:
	t += dt
	queue_redraw()


func _txt(p: Vector2, s: String, size: int = 14, c: Color = Color(-1, 0, 0)) -> void:
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, accent if c.r < 0 else c)


func _header(title: String, right: String = "") -> void:
	var w := size.x
	draw_rect(Rect2(0, 0, w, 22), accent * Color(1, 1, 1, 0.18))
	_txt(Vector2(8, 16), title, 14)
	if right != "":
		var tw := _font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_txt(Vector2(w - tw - 8, 16), right, 13)


func _bar(r: Rect2, v: float, c: Color) -> void:
	draw_rect(r, c * Color(1, 1, 1, 0.15))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0.0, 1.0), r.size.y)), c)
	draw_rect(r, c * Color(1, 1, 1, 0.5), false, 1.0)


func _clock() -> String:
	if RigData.clock_text != "":
		return RigData.clock_text
	var s := int(RigData.clock)
	return "%02d:%02d:%02d" % [(s / 3600 + 6) % 24, (s / 60) % 60, s % 60]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.005, 0.012, 0.01))
	match mode:
		"sonar": _sonar()
		"rov": _rov()
		"rov_cam": _rov_cam()
		"comms": _comms()
		"diag": _diag()
		"nav": _nav()
		"lab": _lab()
		"depth": _depth()
		"hull": _hull()


# --- modes ------------------------------------------------------------------------

func _sonar() -> void:
	_header("SONAR  MBS-450", "RNG %dM  GAIN 62" % RigData.sonar_range)
	var c := Vector2(size.x * 0.42, size.y * 0.57)
	var rad := minf(size.x * 0.4, size.y * 0.46)
	var sweep := fmod(t * 0.9, TAU)
	# afterglow wedge
	for i in 40:
		var a := sweep - i * 0.025
		var col := accent * Color(1, 1, 1, 0.5 * (1.0 - i / 40.0))
		draw_line(c, c + Vector2(cos(a), sin(a)) * rad, col, 2.0)
	for k in 4:
		draw_arc(c, rad * (k + 1) / 4.0, 0, TAU, 64, accent * Color(1, 1, 1, 0.35), 1.0)
		_txt(c + Vector2(4, -rad * (k + 1) / 4.0 + 12), "%d" % (RigData.sonar_range * (k + 1) / 4), 11, accent * Color(1, 1, 1, 0.6))
	for k in 12:
		var a := k * TAU / 12.0
		draw_line(c + Vector2(cos(a), sin(a)) * rad * 0.97, c + Vector2(cos(a), sin(a)) * rad, accent, 1.0)
	# seabed returns: a speckled band, stronger where the sweep has passed
	_rng.seed = 1234
	for i in 260:
		var a := _rng.randf() * TAU
		var r := (0.55 + 0.42 * _rng.randf()) * rad
		var age := fposmod(sweep - a, TAU) / TAU
		var intensity := (1.0 - age) * _rng.randf_range(0.2, 1.0)
		draw_rect(Rect2(c + Vector2(cos(a), sin(a)) * r, Vector2(2, 2)), accent * Color(1, 1, 1, intensity * 0.8))
	# contacts (one drifts slowly)
	for i in _contacts.size():
		var p: Vector2 = _contacts[i]
		if i == 0:
			p = Vector2(cos(t * 0.02 + 1.0), sin(t * 0.02 + 1.0)) * 0.7
		var a := p.angle()
		var age := fposmod(sweep - a, TAU) / TAU
		draw_circle(c + p * rad, 3.0 + (2.0 if i == 0 else 0.0), accent * Color(1, 1, 1, 1.0 - age))
	draw_circle(c, 3, accent)
	var x := size.x * 0.84
	_txt(Vector2(x - 40, 46), "CONTACTS", 12)
	for i in 4:
		var brg := int(fposmod(rad_to_deg((_contacts[i] as Vector2).angle()) + 90.0, 360.0))
		var rng := int((_contacts[i] as Vector2).length() * RigData.sonar_range)
		_txt(Vector2(x - 40, 66 + i * 18), "%02d %03d %3dM" % [i + 1, brg, rng], 12)
	_txt(Vector2(x - 40, size.y - 30), "ALT %4.1fM" % RigData.altitude, 12)
	_txt(Vector2(x - 40, size.y - 12), "HDG %03d" % int(RigData.heading), 12)


func _rov() -> void:
	_header("ROV-1 TETHYS  TELEMETRY", RigData.rov_state)
	var y := 40.0
	_txt(Vector2(10, y), "DEPTH   %8.1f M" % RigData.rov_depth, 14)
	_txt(Vector2(10, y + 20), "HEADING      %03d" % int(RigData.rov_heading if RigData.rov_deployed else fposmod(RigData.heading + sin(t * 0.1) * 4.0, 360.0)), 14)
	_txt(Vector2(10, y + 40), "TETHER OUT %5.1f M" % RigData.tether_out, 14)
	_txt(Vector2(10, y + 60), "HPU     %5.0f BAR" % (180.0 + sin(t) * 2.0 if RigData.power > 0.5 else 0.0), 14)
	_txt(Vector2(10, y + 80), "BUS      %5.1f V" % (RigData.power * 300.0 + sin(t * 3.0)), 14)
	_txt(Vector2(10, y + 100), "LEAK DET      DRY", 14)
	var names := ["FWD-P", "FWD-S", "AFT-P", "AFT-S", "VRT-1", "VRT-2"]
	for i in 6:
		var v := 0.05 + (0.3 + 0.25 * sin(t * 0.7 + i) if RigData.rov_deployed else 0.0)
		_txt(Vector2(size.x * 0.56, 46 + i * 22), names[i], 12)
		_bar(Rect2(size.x * 0.56 + 52, 36 + i * 22, size.x * 0.3, 10), v, accent)
	# attitude ball
	var c := Vector2(size.x * 0.78, size.y * 0.78)
	draw_arc(c, 30, 0, TAU, 32, accent, 1.5)
	var roll := sin(t * 0.5) * 0.05
	draw_line(c + Vector2(-28, 0).rotated(roll), c + Vector2(28, 0).rotated(roll), accent, 2.0)
	_txt(Vector2(10, size.y - 12), "CAM-1 HD  CAM-2 SD  LIGHTS 4x 12KLM  MANIP 7-FN", 11, accent * Color(1, 1, 1, 0.7))


func _rov_cam() -> void:
	if feed:
		draw_texture_rect(feed, Rect2(Vector2.ZERO, size), false, Color(0.9, 1.0, 0.95))
	var c := size * 0.5
	draw_line(c - Vector2(18, 0), c - Vector2(6, 0), Color.WHITE, 1.5)
	draw_line(c + Vector2(6, 0), c + Vector2(18, 0), Color.WHITE, 1.5)
	draw_line(c - Vector2(0, 18), c - Vector2(0, 6), Color.WHITE, 1.5)
	draw_line(c + Vector2(0, 6), c + Vector2(0, 18), Color.WHITE, 1.5)
	var w := Color(1, 1, 1, 0.9)
	_txt(Vector2(10, 18), "CAM-1  %s  ●REC" % _clock(), 13, w)
	_txt(Vector2(10, size.y - 12), "D %.1fM  HDG %03d  ALT %.1fM" % [RigData.depth, int(RigData.heading), RigData.altitude], 13, w)
	# heading tape
	for i in range(-6, 7):
		var h := int(RigData.heading / 10.0) * 10 + i * 10
		var x := c.x + (h - RigData.heading) * 4.0
		draw_line(Vector2(x, 26), Vector2(x, 32 if h % 30 != 0 else 36), w, 1.0)
		if h % 30 == 0:
			_txt(Vector2(x - 10, 48), "%03d" % posmod(h, 360), 11, w)


func _comms() -> void:
	_header("ACOUSTIC MODEM / VHF RELAY", "LINK %s" % ("OK" if RigData.power > 0.3 else "UPS"))
	var snr := clampf(28.0 - RigData.depth / 600.0 + sin(t * 0.3) * 2.0, 3.0, 30.0)
	_txt(Vector2(10, 42), "CH 3   %s" % ("VHF RELAY 156.8" if RigData.depth < 300.0 else "ACOUSTIC 12 KHZ"), 13)
	_txt(Vector2(10, 60), "SNR %4.1f DB   LATENCY %4.1f S" % [snr, RigData.depth / 1500.0 * 2.0 + 0.2], 13)
	for i in 12:
		_bar(Rect2(10 + i * 14, 70, 10, 30), (snr / 30.0) * (0.6 + 0.4 * sin(t * 2.0 + i)), accent)
	var o := Vector2(190, 85)
	var prev := o
	for i in 120:
		var x := o.x + i * (size.x - 200) / 120.0
		var amp := 14.0 * (0.4 + 0.6 * float(RigData.radio_active))
		var yv := o.y + sin(i * 0.4 + t * 9.0) * amp * sin(i * 0.05 + t) + _rng.randf_range(-2, 2)
		if i > 0:
			draw_line(prev, Vector2(x, yv), accent, 1.0)
		prev = Vector2(x, yv)
	draw_line(Vector2(0, 112), Vector2(size.x, 112), accent * Color(1, 1, 1, 0.4))
	var y := 132.0
	for line in RigData.log_lines.slice(maxi(0, RigData.log_lines.size() - 9)):
		_txt(Vector2(10, y), line, 12)
		y += 17.0


func _diag() -> void:
	if not RigData.systems_rows.is_empty():
		_systems()
		return
	_header("RIG SYSTEMS", _clock())
	var p := RigData.power
	var rows := [
		["MAIN BUS A", "%5.1f V" % (p * 298.0 + sin(t * 2.0) * 0.6), p],
		["MAIN BUS B", "%5.1f V" % (p * 297.0 + sin(t * 1.7) * 0.6), p],
		["BATTERY SOC", "%3d %%" % int(86.0 - (1.0 - p) * (t * 0.02 if p < 0.5 else 0.0)), 0.86],
		["CABIN O2", "%4.1f %%" % (20.9 + sin(t * 0.05) * 0.1), 0.7],
		["CABIN CO2", "%4d PPM" % int(820.0 + sin(t * 0.03) * 40.0 + (1.0 - p) * 30.0), 0.35],
		["CABIN PRESS", "1.01 BAR", 0.5],
		["HULL TEMP", "%4.1f C" % RigData.water_temp, 0.2],
		["SCRUBBER", "RUN" if p > 0.5 else "STBY", p],
	]
	for i in rows.size():
		var y := 44 + i * 23
		_txt(Vector2(10, y), rows[i][0], 13)
		_txt(Vector2(150, y), rows[i][1], 13)
		_bar(Rect2(250, y - 11, size.x - 262, 9), rows[i][2], accent if p > 0.5 or i > 2 else Color(1.0, 0.35, 0.2))
	var alarm := "NO ACTIVE ALARMS" if p > 0.5 else "ALARM  MAINS LOST  EMERG LIGHTING ON  UPS"
	var ac := accent if p > 0.5 else Color(1, 0.3, 0.2)
	if p <= 0.5 and fmod(t, 1.0) > 0.5:
		ac = ac * Color(1, 1, 1, 0.4)
	_txt(Vector2(10, size.y - 12), alarm, 13, ac)


## Operation 001: the real shift state - power, CO2, equipment wear / tear.
func _systems() -> void:
	_header("RIG SYSTEMS  DAY %d" % RigData.day, _clock())
	var p := RigData.power
	var warn := Color(1.0, 0.7, 0.25)
	var bad := Color(1.0, 0.35, 0.2)
	var y := 42
	_txt(Vector2(10, y), "PRIMARY BUS", 13)
	_txt(Vector2(150, y), "ONLINE" if p > 0.5 else "LOST", 13, accent if p > 0.5 else bad)
	y += 20
	_txt(Vector2(10, y), "SUPPLEMENTAL", 13)
	_txt(Vector2(150, y), RigData.supply_text, 13, bad if RigData.supply_text.begins_with("OFF") else accent)
	y += 20
	_txt(Vector2(10, y), "RESERVES", 13)
	_bar(Rect2(150, y - 10, 120, 9), RigData.reserves / 100.0, accent)
	_txt(Vector2(290, y), "CO2 %d PPM" % int(RigData.co2), 13, accent if RigData.co2 < 2500.0 else bad)
	y += 26
	_txt(Vector2(10, y), "EQUIPMENT", 12, accent * Color(1, 1, 1, 0.7))
	_txt(Vector2(size.x - 150, y), "WEAR    TEAR", 12, accent * Color(1, 1, 1, 0.7))
	for r in RigData.systems_rows:
		y += 20
		var c: Color = [accent, warn, bad, bad][int(r[3])]
		if int(r[3]) == 3 and fmod(t, 1.0) > 0.5:
			c = c * Color(1, 1, 1, 0.4)
		_txt(Vector2(10, y), String(r[0]).left(22), 13, c)
		_bar(Rect2(size.x - 150, y - 10, 50, 8), float(r[1]) / 100.0, c)
		_bar(Rect2(size.x - 80, y - 10, 50, 8), float(r[2]) / 100.0, accent * Color(0.8, 0.8, 0.8))


func _nav() -> void:
	_header("NAV / BATHYMETRY", "DEPTH %.0fM" % RigData.depth)
	if _map:
		draw_texture_rect(_map, Rect2(8, 28, size.x - 16, size.y - 52), false, accent * Color(1, 1, 1, 0.9))
	var c := Vector2(size.x * 0.5, size.y * 0.5 + 4)
	var hd := deg_to_rad(RigData.heading)
	var tri := PackedVector2Array([c + Vector2(0, -10).rotated(hd), c + Vector2(6, 7).rotated(hd), c + Vector2(-6, 7).rotated(hd)])
	draw_colored_polygon(tri, Color(1, 0.8, 0.3))
	draw_arc(c, 22 + fmod(t * 10.0, 20.0), 0, TAU, 32, Color(1, 0.8, 0.3, 1.0 - fmod(t * 10.0, 20.0) / 20.0), 1.0)
	_txt(Vector2(10, size.y - 8), "%s   GRID 50M   SITE %s" % [RigData.position_text, RigData.site_code], 12)


func _bathymetry() -> Texture2D:
	var w := 160
	var h := 100
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var nz := FastNoiseLite.new()
	nz.seed = 9
	nz.frequency = 0.03
	for y in h:
		for x in w:
			var v := nz.get_noise_2d(x, y) * 0.5 + 0.5 + y * 0.004
			var band := fmod(v * 12.0, 1.0)
			var line := 1.0 if band < 0.08 else 0.0
			img.set_pixel(x, y, Color(1, 1, 1, line * 0.8 + v * 0.18))
	return ImageTexture.create_from_image(img)


func _lab() -> void:
	_header("SPECTRAL ANALYSIS  SAMPLE %s" % RigData.sample_id, "RUN %02d" % (int(t / 20.0) % 40 + 1))
	var o := Vector2(30, size.y - 40)
	var w := size.x - 50
	var hh := size.y - 90
	draw_line(o, o + Vector2(w, 0), accent, 1.0)
	draw_line(o, o - Vector2(0, hh), accent, 1.0)
	var prev := o
	var peaks := [0.18, 0.31, 0.47, 0.52, 0.74, 0.86]
	for i in 200:
		var xf := i / 199.0
		var v := 0.05 + 0.03 * sin(xf * 60.0 + t * 0.5)
		for k in peaks.size():
			v += (0.25 + 0.5 * fmod(k * 0.37, 1.0)) * exp(-pow((xf - peaks[k]) * 60.0, 2.0))
		var sweep := clampf(fmod(t * 0.05, 1.2), 0.0, 1.0)
		if xf > sweep:
			break
		var p := o + Vector2(xf * w, -v * hh)
		if i > 0:
			draw_line(prev, p, accent, 1.5)
		prev = p
	for k in peaks.size():
		_txt(o + Vector2(peaks[k] * w - 12, 14), "%d" % int(400 + peaks[k] * 300), 10, accent * Color(1, 1, 1, 0.7))
	_txt(Vector2(10, 42), "FREEZER  %5.1f C   INCUBATOR %4.1f C   CENTRIFUGE %4d RPM" % [-79.6 + sin(t * 0.1) * 0.2, RigData.water_temp, 0 if RigData.power < 0.5 else 4200], 12)


func _depth() -> void:
	var big := "%s" % _thousands(RigData.depth)
	draw_string(_font, Vector2(14, size.y * 0.48), big + " M", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, accent)
	_txt(Vector2(16, 22), "DEPTH (CTD)", 13)
	_txt(Vector2(16, size.y * 0.66), "EXT PRESSURE %8.1f BAR" % (RigData.depth * 0.1005 + 1.0), 14)
	_txt(Vector2(16, size.y * 0.66 + 20), "WATER TEMP   %8.2f C" % (RigData.water_temp + sin(t * 0.07) * 0.01), 14)
	_txt(Vector2(16, size.y * 0.66 + 40), "SALINITY     %8.2f PSU" % 34.69, 14)


func _hull() -> void:
	_header("HULL MONITORING  STRAIN / ACOUSTIC", _clock())
	var load_f := RigData.depth / 11000.0
	for i in 8:
		var v := 0.15 + load_f * 0.55 + 0.02 * sin(t * 0.4 + i)
		_txt(Vector2(10, 46 + i * 21), "SG-%02d" % (i + 1), 12)
		_bar(Rect2(70, 36 + i * 21, size.x * 0.45, 10), v, accent if v < 0.8 else Color(1, 0.6, 0.2))
		_txt(Vector2(80 + size.x * 0.45, 46 + i * 21), "%4d µε" % int(v * 1800.0), 12)
	_txt(Vector2(10, size.y - 12), "ACOUSTIC EMISSION  %d EVENTS / HR   STATUS NOMINAL" % int(2 + load_f * 30.0), 12)


static func _thousands(v: float) -> String:
	var i := int(v)
	var s := str(i)
	if i >= 1000:
		s = "%d %03d" % [i / 1000, i % 1000]
	return s + ".%d" % int(fmod(v, 1.0) * 10.0)
