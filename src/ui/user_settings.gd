class_name UserSettings
extends RefCounted
## Player settings (display, controls, audio, subtitles), stored beside the
## graphics preset in user://settings.cfg (GraphicsSettings), apart from the
## shift save. Applied at start and whenever the Settings page changes them.

const PATH := GraphicsSettings.PATH
const MODES := ["windowed", "borderless", "fullscreen"]
const MODE_NAMES := {"windowed": "Windowed", "borderless": "Borderless", "fullscreen": "Fullscreen"}
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160)]
## volume channels -> audio bus (each sends to Master)
const CHANNELS := {"master": "Master", "effects": "Effects", "ambient": "Ambient", "voice": "Voice", "music": "Music"}
const BASE_FOV := 72.0

static var window_mode := "windowed"
static var resolution := Vector2i(1600, 900)
static var vsync := true
static var fov := BASE_FOV
static var sensitivity := 1.0      ## multiplier on each view's own mouse rate
static var invert_y := false
static var subtitles := true
## Keyboard-only test mode (development / playtesting, e.g. Shadow PC in a
## browser): arrow keys look, the mouse is never captured or needed.
static var keyboard_mode := false
static var key_look_speed := 110.0  ## degrees per second at full arrow-key deflection
## set by Main each frame: gameplay input is live without mouse capture
## (keyboard mode, game window focused, no menu open)
static var play_input := false
static var volume := {"master": 1.0, "effects": 1.0, "ambient": 1.0, "voice": 1.0, "music": 1.0}
static var _loaded := false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	GraphicsSettings.load_settings()
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	var m := String(cf.get_value("display", "window_mode", window_mode))
	if m in MODES:
		window_mode = m
	var r: Variant = cf.get_value("display", "resolution", resolution)
	if r is Vector2i and r.x >= 640 and r.y >= 360:
		resolution = r
	vsync = bool(cf.get_value("display", "vsync", vsync))
	fov = clampf(float(cf.get_value("display", "fov", fov)), 55.0, 110.0)
	sensitivity = clampf(float(cf.get_value("controls", "sensitivity", sensitivity)), 0.1, 4.0)
	invert_y = bool(cf.get_value("controls", "invert_y", invert_y))
	keyboard_mode = bool(cf.get_value("controls", "keyboard_mode", keyboard_mode))
	key_look_speed = clampf(float(cf.get_value("controls", "key_look_speed", key_look_speed)), 20.0, 360.0)
	subtitles = bool(cf.get_value("interface", "subtitles", subtitles))
	for k in volume:
		volume[k] = clampf(float(cf.get_value("audio", k, volume[k])), 0.0, 1.0)


static func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.load(PATH)   # keep the graphics preset
	cf.set_value("display", "window_mode", window_mode)
	cf.set_value("display", "resolution", resolution)
	cf.set_value("display", "vsync", vsync)
	cf.set_value("display", "fov", fov)
	cf.set_value("controls", "sensitivity", sensitivity)
	cf.set_value("controls", "invert_y", invert_y)
	cf.set_value("controls", "keyboard_mode", keyboard_mode)
	cf.set_value("controls", "key_look_speed", key_look_speed)
	cf.set_value("interface", "subtitles", subtitles)
	for k in volume:
		cf.set_value("audio", k, volume[k])
	cf.save(PATH)


## The resolutions offered: the list up to the screen's size, plus the screen's own.
static func resolutions() -> Array:
	var scr := DisplayServer.screen_get_size()
	var out: Array = []
	for r in RESOLUTIONS:
		if scr.x <= 0 or (r.x <= scr.x and r.y <= scr.y):
			out.append(r)
	if scr.x > 0 and not out.has(scr):
		out.append(scr)
	if not out.has(resolution):
		out.append(resolution)
	return out


## In windowed mode the resolution is the window size; in borderless and
## fullscreen the window fills the screen and the 3D view renders at the
## chosen resolution (scaled to the screen).
static func render_factor() -> float:
	if window_mode == "windowed":
		return 1.0
	var scr := DisplayServer.screen_get_size()
	if scr.y <= 0:
		return 1.0
	return clampf(float(resolution.y) / float(scr.y), 0.25, 1.0)


static func apply_display(win: Window) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	match window_mode:
		"fullscreen":
			win.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		"borderless":
			win.mode = Window.MODE_FULLSCREEN
		_:
			win.mode = Window.MODE_WINDOWED
			win.borderless = false
			var scr := DisplayServer.screen_get_usable_rect(win.current_screen)
			var sz := Vector2i(mini(resolution.x, scr.size.x), mini(resolution.y, scr.size.y))
			win.size = sz
			win.position = scr.position + (scr.size - sz) / 2


## Volume buses: Effects, Ambient, Voice and Music under Master. The game's
## own buses (Interior, Exterior, SFX, Radio) send into these.
static func ensure_buses() -> void:
	for nm in ["Effects", "Ambient", "Voice", "Music"]:
		if AudioServer.get_bus_index(nm) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nm)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var route := {"Interior": "Ambient", "Exterior": "Ambient", "SFX": "Effects", "Radio": "Voice"}
	for b in route:
		var i := AudioServer.get_bus_index(b)
		if i >= 0:
			AudioServer.set_bus_send(i, route[b])


static func apply_audio() -> void:
	ensure_buses()
	for k in CHANNELS:
		var i := AudioServer.get_bus_index(CHANNELS[k])
		if i < 0:
			continue
		var v: float = volume[k]
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


## Mouse motion as the views should read it: sensitivity and Y inversion.
static func look(rel: Vector2) -> Vector2:
	return Vector2(rel.x, -rel.y if invert_y else rel.y) * sensitivity


## Movement keys are live: the mouse is captured (standard), or the
## keyboard-only test mode is active and nothing else has the keyboard.
static func input_active() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or play_input


## Capture the mouse for gameplay, except in the keyboard-only test mode.
static func capture_mouse() -> void:
	if not keyboard_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
