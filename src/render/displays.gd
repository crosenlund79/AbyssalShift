class_name Displays
extends Node
## Drives every equipment display face: one SubViewport + DisplayPanel per
## face (vector UI at 512 px), shown through lcd.gdshader. Panels redraw a
## few times a second, only while the viewer is close enough to read them.

const RATE := 0.15
const NEAR := 9.0

var _items: Array = []   ## {face, vp, panel}
var _acc := 0.0
var _feed: Texture2D


func setup(faces: Array, feed: Texture2D) -> void:
	_feed = feed
	var accents := {"sonar": Color(0.35, 1.0, 0.55), "rov": Color(0.45, 0.85, 1.0), "comms": Color(1.0, 0.75, 0.3), "diag": Color(0.4, 1.0, 0.6), "nav": Color(0.45, 0.9, 1.0), "lab": Color(0.6, 0.85, 1.0), "depth": Color(1.0, 0.68, 0.25), "hull": Color(0.5, 1.0, 0.7), "rov_cam": Color.WHITE}
	for f in faces:
		var mode: String = f.get_meta("mode")
		var size: Vector2 = (f.mesh as QuadMesh).size
		var px := Vector2i(512, maxi(64, int(512.0 * size.y / size.x)))
		var vp := SubViewport.new()
		vp.size = px
		vp.transparent_bg = false
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)
		var panel := DisplayPanel.new()
		panel.mode = mode
		panel.accent = accents.get(mode, Color(0.4, 1.0, 0.6))
		panel.size = Vector2(px)
		panel.feed = feed if mode == "rov_cam" else null
		vp.add_child(panel)
		var m := ShaderMaterial.new()
		m.shader = load("res://src/render/shaders/lcd.gdshader")
		m.set_shader_parameter("content", vp.get_texture())
		m.set_shader_parameter("crt", 1.0 if f.get_meta("crt", false) else 0.0)
		m.set_shader_parameter("brightness", 1.9 if mode != "rov_cam" else 1.3)
		(f.mesh as QuadMesh).material = m
		_items.append({"face": f, "vp": vp, "panel": panel})


## Redraw nearby displays; all of them once in a while.
func tick(dt: float, viewer: Vector3, force := false) -> void:
	_acc += dt
	if _acc < float(GraphicsSettings.value("display_rate")) and not force:
		return
	var step := _acc
	_acc = 0.0
	for it in _items:
		var face: Node3D = it.face
		if force or face.global_position.distance_to(viewer) < NEAR:
			(it.panel as DisplayPanel).tick(step)
			(it.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
