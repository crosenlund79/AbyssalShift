class_name Hud
extends CanvasLayer
## Minimal on-screen layer: opening fade and title, crosshair, interaction
## prompt, radio subtitles, short status notices, the key help (F1), and
## the exterior camera's recorder overlay (timecode, depth, heading, grain).

var _fade: ColorRect
var _title: Label
var _sub: Label
var _dot: ColorRect
var _prompt: Label
var _subtitle: RichTextLabel
var _subs: Array = []   ## OBS-010 stack: {speaker, label, text, t}
var _status: Label
var _help: Label
var _perf: Label     ## O002 A2: F3 performance overlay
var _perf_t := 0.0
var _cam: Control
var _cam_text: Label
var _grain: ColorRect
var _flash: ColorRect
var _sub_t := 0.0
var _status_t := 0.0
var _t := 0.0
var _help_t := 14.0

const HELP := "WASD move · Shift brisk · Mouse look · E interact / sit / stand · F torch · Tab systems · J journal · Q document (deck seat) · X watch transport\nH biosignature overlay (deck seat) · Z silent running · L floodlights · B blackout test · N interior lights · C exterior camera\nROV: pilot station in the control room · diving: the diver hatch (100 m site) · F1 help · F12 screenshot · Esc menu · manual: menu and ROV desk"


func _ready() -> void:
	layer = 10
	var font_col := Color(0.86, 0.88, 0.84)
	_dot = ColorRect.new()
	_dot.size = Vector2(4, 4)
	_dot.color = Color(1, 1, 1, 0.55)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE  # never swallow the captured cursor's motion
	add_child(_dot)
	_prompt = _label(18, Color(0.95, 0.92, 0.82))
	_prompt.size = Vector2(600, 30)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle = RichTextLabel.new()
	_subtitle.bbcode_enabled = true
	_subtitle.fit_content = true
	_subtitle.scroll_active = false
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.size = Vector2(1080, 40)
	_subtitle.add_theme_font_size_override("normal_font_size", 19)
	_subtitle.add_theme_font_size_override("bold_font_size", 19)
	_subtitle.add_theme_color_override("default_color", Color(0.88, 0.94, 0.9))
	_subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_subtitle.add_theme_constant_override("outline_size", 5)
	add_child(_subtitle)
	_status = _label(15, Color(1.0, 0.8, 0.45))
	_status.position = Vector2(40, 104)
	_status.size = Vector2(700, 30)
	_perf = _label(14, Color(0.6, 1.0, 0.7))
	_perf.position = Vector2(14, 10)
	_perf.size = Vector2(420, 90)
	_perf.add_theme_font_override("font", DisplayPanel.mono())
	_perf.visible = false
	_help = _label(15, font_col)
	_help.size = Vector2(1100, 90)
	_help.text = HELP
	_cam = Control.new()
	_cam.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cam)
	var grain := ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gm := ShaderMaterial.new()
	gm.shader = load("res://src/ui/camera_overlay.gdshader")
	grain.material = gm
	_cam.add_child(grain)
	_grain = grain
	_cam_text = Label.new()
	_cam_text.add_theme_font_size_override("font_size", 17)
	_cam_text.add_theme_color_override("font_color", Color(0.9, 0.95, 0.9, 0.9))
	_cam_text.position = Vector2(40, 34)
	_cam_text.size = Vector2(900, 80)
	_cam.add_child(_cam_text)
	_cam.visible = false
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_title = _label(30, Color(0.9, 0.9, 0.86))
	_title.size = Vector2(1000, 120)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.text = "ABYSSAL SHIFT\n\nOperation 001  ·  First Research Shift"
	_sub = _title


func _label(size: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Black-out transition with a caption (depth changes).
func transition(text: String) -> void:
	_t = 0.6
	_title.text = text
	_title.modulate.a = 1.0


func skip_intro() -> void:
	_t = 100.0


func set_prompt(text: String) -> void:
	_prompt.text = ("[E]  " + text) if not text.is_empty() else ""


## OBS-010: subtitles stack, one line per speaker, each with the speaker's
## name; a new line from a speaker replaces only that speaker's own line, so
## EMMA and topside never overwrite each other. Independent of audio.
const SPEAKER_COL := {"EMMA": "8fe3ff", "TOPSIDE": "ffd27a"}
const MAX_SUBS := 4


func say(speaker: String, text: String, seconds: float, label := "") -> void:
	if not UserSettings.subtitles:
		return
	for i in _subs.size():
		if _subs[i].speaker == speaker:
			_subs.remove_at(i)
			break
	_subs.append({"speaker": speaker, "label": label if label != "" else speaker, "text": text, "t": seconds})
	while _subs.size() > MAX_SUBS:
		_subs.pop_front()
	_render_subs()


## Compatibility: "SPEAKER: text" (or plain text: no speaker).
func show_subtitle(text: String, seconds: float) -> void:
	var i := text.find(":")
	if i > 0 and i < 48 and text.left(i) == text.left(i).to_upper():
		say(text.left(i).split(" (")[0].strip_edges(), text.substr(i + 1).strip_edges(), seconds, text.left(i).strip_edges())
	else:
		say("", text, seconds)


## Lines on screen now (speaker, text), oldest first (verification).
func subtitle_lines() -> Array:
	return _subs.map(func(l) -> Array: return [l.speaker, l.text])


func _render_subs() -> void:
	var t := "[center]"
	for l in _subs:
		var a := clampf(float(l.t), 0.0, 1.0)
		var ah := "%02x" % int(a * 255.0)
		if l.label != "":
			t += "[b][color=#%s%s]%s[/color][/b]  " % [SPEAKER_COL.get(l.speaker, "c8d2cc"), ah, l.label]
		t += "[color=#e0efe6%s]%s[/color]\n" % [ah, l.text]
	_subtitle.text = t.trim_suffix("\n") + "[/center]"


func show_status(text: String) -> void:
	_status.text = text
	_status_t = 3.5


func toggle_perf() -> void:
	_perf.visible = not _perf.visible
	_perf_t = 0.0


func perf_visible() -> bool:
	return _perf.visible


func perf_text() -> String:
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	return "FPS %d   frame %.1f ms\ndraw calls %d   objects %d\npreset %s   render %d %%" % [int(fps), 1000.0 / maxf(fps, 1.0), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), GraphicsSettings.NAMES[GraphicsSettings.preset], int(float(GraphicsSettings.value("render_scale")) * 100.0)]


func toggle_help() -> void:
	_help_t = 0.0 if _help_t > 0.0 else 9999.0


func set_camera_mode(on: bool) -> void:
	set_feed("camera" if on else "")


## Full-screen views: "" (first person), "camera" (exterior inspection
## camera), "rov" (ROV pilot feed), "dive" (dive computer, no grain).
func set_feed(kind: String) -> void:
	_cam.visible = kind != ""
	_grain.visible = kind in ["camera", "rov"]
	_dot.visible = kind in ["", "dive"]
	_cam_text.size = Vector2(1100, 160)
	_status.position.y = 160.0 if kind != "" else 104.0     # below the feed readout


func feed_text(text: String) -> void:
	_cam_text.text = text


## Camera shutter: a short white flash.
func flash() -> void:
	_flash.color.a = 0.55


func camera_info(depth: float, heading: float, elapsed: float) -> void:
	var h := int(elapsed) / 3600
	var m := (int(elapsed) / 60) % 60
	var s := int(elapsed) % 60
	var f := int(fmod(elapsed, 1.0) * 30.0)
	_cam_text.text = "EXT CAM 2   ● REC   %02d:%02d:%02d:%02d\nDEPTH %.1f M   HDG %03d°   HALDANE STN" % [h, m, s, f, depth, int(heading)]


func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	_dot.position = vs * 0.5 - Vector2(2, 2)
	_prompt.position = vs * 0.5 + Vector2(-300, 26)
	_subtitle.size.x = minf(1180.0, vs.x - 80.0)
	var low := vs.y - (125.0 if _help_t > 0.0 else 40.0)   # above the key help while it shows
	_subtitle.position = Vector2(vs.x * 0.5 - _subtitle.size.x * 0.5, low - _subtitle.get_content_height())
	_help.position = Vector2(28, vs.y - 110)
	_title.position = vs * 0.5 + Vector2(-500, -60)


func _process(dt: float) -> void:
	_layout()
	_t += dt
	_fade.color.a = clampf(1.0 - (_t - 1.2) / 3.0, 0.0, 1.0)
	_title.modulate.a = clampf(1.0 - (_t - 3.5) / 1.5, 0.0, 1.0) * clampf(_t / 1.0, 0.0, 1.0)
	if not _subs.is_empty():
		for l in _subs:
			l.t -= dt
		_subs = _subs.filter(func(l) -> bool: return l.t > 0.0)
		_render_subs()
	_status_t -= dt
	if _perf.visible:
		_perf_t -= dt
		if _perf_t <= 0.0:
			_perf_t = 0.25
			_perf.text = perf_text()
	_status.modulate.a = clampf(_status_t, 0.0, 1.0)
	_flash.color.a = maxf(0.0, _flash.color.a - dt * 2.5)
	_help_t -= dt
	_help.modulate.a = clampf(_help_t, 0.0, 1.0) * 0.85
