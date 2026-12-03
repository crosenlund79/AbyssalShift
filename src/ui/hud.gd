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
var _subtitle: Label
var _status: Label
var _help: Label
var _cam: Control
var _cam_text: Label
var _grain: ColorRect
var _flash: ColorRect
var _sub_t := 0.0
var _status_t := 0.0
var _t := 0.0
var _help_t := 14.0

const HELP := "WASD move · Shift brisk · Mouse look · E interact / sit / stand · F torch · Tab systems · J journal · Q document (dome seat)\nH biosignature overlay (dome seat) · Z silent running · L floodlights · B blackout test · N interior lights · C exterior camera\nROV: pilot station in the control room · diving: the diver hatch (100 m site) · F1 help · F12 screenshot · Esc menu · manual: menu and ROV desk"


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
	_subtitle = _label(19, Color(0.85, 0.95, 0.85))
	_subtitle.size = Vector2(1040, 60)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status = _label(15, Color(1.0, 0.8, 0.45))
	_status.position = Vector2(40, 104)
	_status.size = Vector2(700, 30)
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


func show_subtitle(text: String, seconds: float) -> void:
	_subtitle.text = text
	_sub_t = seconds


func show_status(text: String) -> void:
	_status.text = text
	_status_t = 3.5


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
	_subtitle.position = Vector2(vs.x * 0.5 - 520, vs.y - 130)
	_help.position = Vector2(28, vs.y - 110)
	_title.position = vs * 0.5 + Vector2(-500, -60)


func _process(dt: float) -> void:
	_layout()
	_t += dt
	_fade.color.a = clampf(1.0 - (_t - 1.2) / 3.0, 0.0, 1.0)
	_title.modulate.a = clampf(1.0 - (_t - 3.5) / 1.5, 0.0, 1.0) * clampf(_t / 1.0, 0.0, 1.0)
	_sub_t -= dt
	_subtitle.modulate.a = clampf(_sub_t, 0.0, 1.0)
	_status_t -= dt
	_status.modulate.a = clampf(_status_t, 0.0, 1.0)
	_flash.color.a = maxf(0.0, _flash.color.a - dt * 2.5)
	_help_t -= dt
	_help.modulate.a = clampf(_help_t, 0.0, 1.0) * 0.85
