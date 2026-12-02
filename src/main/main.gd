extends Node3D
## Abyssal Shift - Visual Prototype 001 "Beneath the Surface".
## Builds the world (station, seabed, life, lighting, sound), routes input,
## and runs the interaction targeting. Command line (after "--"):
##   --smoke         build, exercise the key systems, print results, quit
##   --shots=DIR     capture the screenshot tour into DIR, quit

const DEPTH := 612.0

var env: Environment
var station: Station
var seabed: Seabed
var life: MarineLife
var shapes: Silhouettes
var director: LightingDirector
var sound: Soundscape
var player: Player
var cam: InspectionCamera
var hud: Hud
var feed_vp: SubViewport
var feed_cam: Camera3D
var camera_mode := false
var _target: Dictionary = {}
var _elapsed := 0.0
var _feed_t := 0.0
var _winch_down := false
var _rov_y := 0.15
var _door_open := true
var _door_angle := -100.0
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_environment()
	station = Station.new()
	station.name = "Station"
	add_child(station)
	station.build()
	seabed = Seabed.new()
	seabed.name = "Seabed"
	add_child(seabed)
	seabed.build()
	_fog_carves()
	_probes()
	life = MarineLife.new()
	life.name = "MarineLife"
	add_child(life)
	life.build(seabed, station.volumes)
	shapes = Silhouettes.new()
	shapes.name = "Silhouettes"
	add_child(shapes)
	shapes.build()
	director = LightingDirector.new()
	director.name = "LightingDirector"
	add_child(director)
	director.setup(station)
	sound = Soundscape.new()
	sound.name = "Soundscape"
	add_child(sound)
	sound.setup(station, director)
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.place(Transform3D(Basis.IDENTITY, Vector3(0.3, 0.05, -4.2)))
	player.camera.make_current()
	player.footstep.connect(sound.footstep)
	cam = InspectionCamera.new()
	cam.name = "InspectionCamera"
	add_child(cam)
	cam.place(Vector3(-9.0, 3.5, 21.0), Vector3(0.0, 0.0, 8.0))
	hud = Hud.new()
	add_child(hud)
	director.status.connect(hud.show_status)
	sound.subtitle.connect(hud.show_subtitle)
	shapes.passed.connect(func(pos: Vector3, _k: int) -> void: sound.silhouette_passed(pos))
	_camera_feed()
	if _args.has("smoke"):
		_smoke.call_deferred()
	elif _args.has("shots"):
		_shots.call_deferred(_args["shots"])
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- world setup -------------------------------------------------------------

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.004, 0.007)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.05, 0.075, 0.09)
	env.ambient_light_energy = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(0, 0.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.6)
	env.set_glow_level(5, 0.3)
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.8
	env.ssao_power = 1.4
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.2
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.3
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.03
	env.volumetric_fog_albedo = Color(0.62, 0.8, 0.85)
	env.volumetric_fog_emission = Color(0.0, 0.006, 0.01)
	env.volumetric_fog_emission_energy = 1.0
	env.volumetric_fog_anisotropy = 0.12
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = 0.85
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.0, 0.008, 0.012)
	env.fog_light_energy = 1.0
	env.fog_density = 0.011
	env.fog_sky_affect = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## Negative-density fog volumes inside the habitat: the water's haze stays
## outside the hull and glass.
func _fog_carves() -> void:
	var fm := FogMaterial.new()
	fm.density = -8.0
	for v in station.volumes:
		var a: Vector3 = v.a
		var b: Vector3 = v.b
		var r: float = v.r
		var fv := FogVolume.new()
		fv.shape = RenderingServer.FOG_VOLUME_SHAPE_CYLINDER
		fv.size = Vector3(r * 2.0, a.distance_to(b) + 0.2, r * 2.0)
		fv.material = fm
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y).normalized()
		fv.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
		add_child(fv)


func _probes() -> void:
	var rooms := [
		[Vector3(0, 1.5, 0), Vector3(6.2, 3.2, 6.2)],
		[Vector3(0, 1.7, -6.5), Vector3(4.8, 3.5, 9.2)],
		[Vector3(-6.5, 1.7, 0), Vector3(9.2, 3.5, 4.8)],
		[Vector3(6.9, 1.7, 0), Vector3(9.8, 3.5, 4.8)],
		[Vector3(15, 2.0, 0), Vector3(8.2, 4.2, 8.2)],
		[Vector3(0, 2.5, 10.5), Vector3(8.8, 5.4, 8.8)],
	]
	for r in rooms:
		var p := ReflectionProbe.new()
		p.position = r[0]
		p.size = r[1]
		p.interior = true
		p.box_projection = true
		p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		p.ambient_color = Color(0.16, 0.13, 0.1)
		p.ambient_color_energy = 0.35
		p.intensity = 0.7
		p.cull_mask = Station.LAYER_INT
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		add_child(p)


## The control room's camera-feed monitors: a small viewport from a fixed
## exterior camera (EXT CAM 1), refreshed a few times a second when nearby.
func _camera_feed() -> void:
	feed_vp = SubViewport.new()
	feed_vp.size = Vector2i(320, 220)
	feed_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(feed_vp)
	feed_cam = Camera3D.new()
	feed_cam.fov = 70.0
	feed_cam.far = 120.0
	feed_cam.cull_mask = Station.LAYER_EXT
	feed_vp.add_child(feed_cam)
	feed_cam.look_at_from_position(Vector3(-6.3, 2.0, 8.6), Vector3(0.0, 0.0, 16.0))
	var tex := feed_vp.get_texture()
	for s in station.feed_screens:
		var m := (s.mesh as QuadMesh).material as ShaderMaterial
		m.set_shader_parameter("feed", tex)


# --- input -------------------------------------------------------------------

## Mouse look and capture run in _input, before the GUI: no HUD control can
## swallow them (the captured cursor sits at screen centre, under the HUD).
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if camera_mode:
			cam.mouse_look(e.relative)
		else:
			player.mouse_look(e.relative)
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.physical_keycode:
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		KEY_E:
			if camera_mode:
				return
			if player.seated:
				player.stand()
				sound.play("foley/chair", player.global_position + Vector3(0, 0.5, 0), -6.0)
			elif not _target.is_empty():
				_do(_target.action)
		KEY_F:
			if not camera_mode:
				player.toggle_torch()
				sound.play("foley/switch", player.global_position + Vector3(0, 1.4, 0), -10.0)
		KEY_L:
			director.toggle_floods()
		KEY_B:
			director.toggle_blackout()
		KEY_N:
			director.cycle_interior()
		KEY_C:
			_toggle_camera()
		KEY_R:
			if camera_mode:
				cam.toggle_lamp()
		KEY_F1:
			hud.toggle_help()
		KEY_F12:
			_screenshot("user://screenshots")
		KEY_P:
			if OS.is_debug_build():
				shapes.trigger()


func _do(action: String) -> void:
	var at: Vector3 = _target.get("pos", player.global_position)
	if action.begins_with("sit:"):
		var s: Dictionary = station.seats[int(action.substr(4))]
		player.sit(s.eye, s.yaw)
		sound.play("foley/chair", s.eye - Vector3(0, 0.6, 0), -4.0)
		hud.show_status("Seated. Look out into the dark. [E] to stand.")
		return
	match action:
		"toggle_floods":
			sound.play("foley/switch", at, -4.0)
			director.toggle_floods()
		"blackout":
			director.toggle_blackout()
		"toggle_interior":
			sound.play("foley/switch", at, -4.0)
			director.cycle_interior()
		"camera":
			sound.play("foley/button", at, -6.0)
			_toggle_camera()
		"radio":
			sound.play("foley/button", at, -6.0)
			sound.radio_call()
		"desk_lamp":
			sound.play("foley/switch", at, -8.0)
			director.toggle_desk()
		"work_lamp":
			sound.play("foley/switch", at, -8.0)
			director.toggle_work()
		"valve":
			sound.play("foley/hatch_open", at, -10.0, "SFX", false, 1.15)
			hud.show_status("BALLAST LINE 2: VALVE CHECKED")
		"winch":
			_winch_down = not _winch_down
			sound.play("foley/winch", at, -2.0)
			hud.show_status("ROV: LOWERING TO THE MOON POOL" if _winch_down else "ROV: RECOVERING")
		"airlock_door":
			_door_open = not _door_open
			sound.play("foley/hatch_open" if _door_open else "foley/hatch_close", at, -2.0)
		"airlock_cycle":
			sound.play("foley/airlock_cycle", at, -2.0)
			hud.show_status("AIRLOCK 1: PRESSURE TEST CYCLE (OUTER HATCH STAYS SEALED)")


func _toggle_camera() -> void:
	camera_mode = not camera_mode
	cam.set_active(camera_mode)
	hud.set_camera_mode(camera_mode)
	if camera_mode:
		if player.torch.visible:
			player.toggle_torch()
		hud.show_status("EXTERIOR INSPECTION CAMERA  ·  WASD / Space / Ctrl  ·  R lamp  ·  C return")
	else:
		player.camera.make_current()


# --- per frame -----------------------------------------------------------------

func _process(dt: float) -> void:
	_elapsed += dt
	var view := cam.camera if camera_mode else player.camera
	life.update(dt, view.global_position)
	shapes.update(dt)
	sound.set_listener(view.global_position, camera_mode)
	if camera_mode:
		hud.camera_info(DEPTH - view.global_position.y, cam.heading_deg(), _elapsed)
		hud.set_prompt("")
		_target = {}
	else:
		_update_target()
	# ROV winch and the airlock hatch
	_rov_y = move_toward(_rov_y, -1.25 if _winch_down else 0.15, dt * 0.18)
	station.rov.position.y = _rov_y + sin(_elapsed * 0.6) * 0.015
	station.rov.rotation.y = sin(_elapsed * 0.13) * 0.05
	var top := Vector3(0.0, 2.95 + 0.15, 0.0)
	var bot := station.rov.position + Vector3(0, 1.24, 0)
	station.tether.position = (top + bot) * 0.5
	station.tether.scale = Vector3(1, top.distance_to(bot), 1)
	_door_angle = move_toward(_door_angle, -100.0 if _door_open else 0.0, dt * 70.0)
	station.airlock_door.rotation.y = deg_to_rad(_door_angle)
	# exterior camera feed for the control room monitors
	_feed_t -= dt
	if _feed_t <= 0.0 and (camera_mode or player.global_position.z < -1.0):
		_feed_t = 0.15
		feed_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _update_target() -> void:
	var c := player.camera
	var o := c.global_position
	var f := -c.global_basis.z
	var best := {}
	var best_d := 2.6
	if player.seated:
		hud.set_prompt("Stand")
		_target = {}
		return
	for it in station.interactables:
		var v: Vector3 = it.pos - o
		var along := v.dot(f)
		if along < 0.15 or along > best_d:
			continue
		var perp := (v - f * along).length()
		if perp < float(it.radius) + along * 0.06:
			best = it
			best_d = along
	_target = best
	hud.set_prompt(best.prompt if not best.is_empty() else "")


func _screenshot(dir: String) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("abyssal_%s.png" % Time.get_datetime_string_from_system().replace(":", "-"))
	get_viewport().get_texture().get_image().save_png(path)
	hud.show_status("Screenshot saved: " + ProjectSettings.globalize_path(path))
	return path


# --- verification modes ---------------------------------------------------------

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _smoke() -> void:
	var fails: Array[String] = []
	var ok := func(cond: bool, what: String) -> void:
		print(("PASS  " if cond else "FAIL  ") + what)
		if not cond:
			fails.append(what)
	ok.call(station.interactables.size() >= 12, "station interactables: %d" % station.interactables.size())
	ok.call(station.interior_lights.size() >= 20, "interior lights: %d" % station.interior_lights.size())
	ok.call(station.flood_lights.size() >= 8, "exterior floodlights: %d" % station.flood_lights.size())
	ok.call(station.emergency_lights.size() >= 8, "emergency lights: %d" % station.emergency_lights.size())
	ok.call(station.screens.size() >= 10, "monitors: %d" % station.screens.size())
	ok.call(station.seats.size() == 2, "dome seats: %d" % station.seats.size())
	ok.call(seabed.get_node("Terrain") != null, "seabed terrain built")
	var missing: Array[String] = []
	for s in station.sounds:
		if AssetResolver.shared().get_audio_variants(s.name).is_empty():
			missing.append(s.name)
	for n in ["foley/step", "foley/breaker", "foley/lights_on", "foley/lights_off", "structure/creak", "structure/groan", "exterior/movement", "exterior/distant_call", "radio/static", "exterior/ocean_loop"]:
		if AssetResolver.shared().get_audio_variants(n).is_empty():
			missing.append(n)
	ok.call(missing.is_empty(), "all sounds resolve (missing: %s)" % [missing])
	ok.call(AssetResolver.shared().get_audio_variants("radio/topside").size() == 8, "8 topside radio lines")
	# asset override contract: precedence, invalid fallback, root selection
	var tmp := OS.get_user_data_dir().path_join("smoke_custom")
	DirAccess.make_dir_recursive_absolute(tmp.path_join("audio/foley"))
	var src := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://assets/audio/foley/template_step_1.ogg"))
	var ogg_ok := not src.is_empty()
	if ogg_ok:
		var fw := FileAccess.open(tmp.path_join("audio/foley/step.ogg"), FileAccess.WRITE)
		fw.store_buffer(src)
		fw.close()
	var fb := FileAccess.open(tmp.path_join("audio/foley/switch.ogg"), FileAccess.WRITE)
	fb.store_string("not audio")
	fb.close()
	var r := AssetResolver.new(tmp)
	if ogg_ok:
		ok.call(r.get_audio_variants("foley/step").size() == 1, "custom/ override replaces the packaged variants")
	else:
		print("SKIP  override precedence (packaged .ogg source not readable in this run)")
	ok.call(r.get_audio_variants("foley/switch").size() == 3, "invalid override falls back to packaged sounds")
	ok.call(AssetResolver.compute_override_root(false, "C:/Games/Abyssal/AbyssalShift.exe", "x") == "C:/Games/Abyssal/custom", "exported override root = custom/ beside the exe")
	# walk, interact, blackout, seat, camera
	await _wait(1.0)
	var p0 := player.global_position
	player.velocity = Vector3(0, 0, -1.6)
	for i in 40:
		player.move_and_slide()
		await get_tree().physics_frame
	ok.call(player.global_position.y > -0.3 and player.global_position.y < 0.5, "player stands on the deck (y %.2f)" % player.global_position.y)
	ok.call(player.global_position.distance_to(p0) > 0.2, "player moves")
	# conventional FPS controls through real input events
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _frames(4)
	var la := player.look_angles()
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(300, 0)
	Input.parse_input_event(mm)
	await _frames(4)
	var lb := player.look_angles()
	ok.call(absf(lb.x - la.x) > 0.3, "mouse turns the view horizontally (yaw %.2f -> %.2f)" % [la.x, lb.x])
	mm = InputEventMouseMotion.new()
	mm.relative = Vector2(0, 200)
	Input.parse_input_event(mm)
	await _frames(4)
	ok.call(player.look_angles().y < lb.y - 0.2, "mouse tilts the view vertically (pitch %.2f -> %.2f)" % [lb.y, player.look_angles().y])
	player.set_look(PI * 0.5, 0.0)   # face west (-X)
	var w0 := player.global_position
	var kw := InputEventKey.new()
	kw.physical_keycode = KEY_W
	kw.pressed = true
	Input.parse_input_event(kw)
	for i in 30:
		await get_tree().physics_frame
	kw = kw.duplicate()
	kw.pressed = false
	Input.parse_input_event(kw)
	var wd := player.global_position - w0
	ok.call(wd.x < -0.2 and absf(wd.z) < absf(wd.x) * 0.3, "W walks where the view faces (moved %s)" % [wd])
	player.place(Transform3D(Basis.IDENTITY, Vector3(0.3, 0.05, -4.2)))
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(4)
	ok.call(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Escape releases the mouse (mode %d)" % Input.mouse_mode)
	var yb := player.look_angles().x
	mm = InputEventMouseMotion.new()
	mm.relative = Vector2(300, 0)
	Input.parse_input_event(mm)
	await _frames(4)
	ok.call(is_equal_approx(player.look_angles().x, yb), "released mouse does not turn the view")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = get_viewport().get_visible_rect().size * 0.5
	Input.parse_input_event(click)
	await _frames(4)
	ok.call(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "clicking back in recaptures the mouse")
	director.toggle_floods()
	await _wait(1.2)
	ok.call(not director.floods_on and not station.flood_lights[0].visible, "floodlights switch off")
	director.toggle_floods()
	await _wait(4.5)
	ok.call(director.floods_on and station.flood_lights[0].visible, "floodlights switch back on")
	director.start_blackout()
	await _wait(4.0)
	ok.call(director.power < 0.05 and station.emergency_lights[0].visible and not station.interior_lights[0].visible, "blackout: mains off, emergency lighting on")
	director.restore_power()
	await _wait(4.0)
	ok.call(director.power > 0.95 and station.interior_lights[0].visible, "power restored")
	player.sit(station.seats[0].eye, station.seats[0].yaw)
	ok.call(player.seated, "sit in the dome")
	player.stand()
	_toggle_camera()
	await _wait(0.3)
	ok.call(get_viewport().get_camera_3d() == cam.camera, "exterior inspection camera active")
	_toggle_camera()
	shapes.trigger(0)
	ok.call(shapes.is_active(), "silhouette pass can start")
	print("SMOKE %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
	get_tree().quit(0 if fails.is_empty() else 1)


## Screenshot tour (used for the delivery screenshots).
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	hud.skip_intro()
	hud.toggle_help()
	await _wait(2.0)
	var list := [
		["01_control_room", Vector3(0.6, 0.05, -3.3), -0.12, -0.12, ""],
		["02_dive_control_console", Vector3(-0.45, 0.05, -8.4), 0.08, -0.2, ""],
		["03_living_quarters", Vector3(-3.0, 0.05, 1.1), 1.95, -0.1, ""],
		["04_engineering_workshop", Vector3(3.4, 0.05, 0.1), -PI * 0.5, -0.12, ""],
		["05_moon_pool_rov", Vector3(12.6, 0.05, -1.9), -2.21, -0.2, ""],
		["06_airlock", Vector3(-9.6, 0.05, 0.5), 1.62, -0.06, ""],
		["07_observation_dome", Vector3(0.6, 0.05, 7.0), PI - 0.1, 0.05, ""],
		["08_dome_seat_view", Vector3.ZERO, 0.0, -0.1, "sit"],
		["09_silhouette_from_dome", Vector3.ZERO, 0.0, -0.02, "sit_shape"],
		["10_blackout_control_room", Vector3(0.6, 0.05, -3.3), -0.12, -0.12, "blackout"],
		["11_blackout_dome", Vector3(0.6, 0.05, 7.0), PI - 0.1, 0.0, "blackout_keep"],
	]
	for s in list:
		var mode: String = s[4]
		if mode.begins_with("sit"):
			player.sit(station.seats[0].eye, station.seats[0].yaw)
			player.set_look(player.look_angles().x + 0.15, s[3])
			if mode == "sit_shape":
				shapes.trigger(2, 1.0)
				shapes._t = shapes._dur * 0.47
		else:
			player.stand()
			player.place(Transform3D(Basis(Vector3.UP, s[2]), s[1]))
			player.set_look(s[2], s[3])
		if mode == "blackout":
			director.start_blackout()
			await _wait(5.0)
		await _wait(2.5)
		get_viewport().get_texture().get_image().save_png(dir.path_join(s[0] + ".png"))
		print("shot ", s[0])
	director.restore_power()
	player.stand()
	await _wait(7.0)
	# exterior views through the inspection camera
	var ext := [
		["12_exterior_station_overview", Vector3(-15.0, 7.0, 26.0), Vector3(0.0, 0.0, 4.0)],
		["13_exterior_floodlit_seabed", Vector3(9.5, -0.6, 21.0), Vector3(-6.0, -1.6, 12.0)],
		["14_exterior_dome_from_outside", Vector3(-4.0, 1.2, 19.0), Vector3(0.0, 1.6, 10.5)],
		["15_exterior_drop_off", Vector3(2.0, 0.5, 21.0), Vector3(-2.0, -14.0, 44.0)],
		["16_exterior_moon_pool_side", Vector3(24.0, 2.0, -9.0), Vector3(12.0, 0.0, 0.0)],
	]
	_toggle_camera()
	for s in ext:
		cam.place(s[1], s[2])
		await _wait(2.5)
		get_viewport().get_texture().get_image().save_png(dir.path_join(s[0] + ".png"))
		print("shot ", s[0])
	director.start_blackout()
	cam.place(Vector3(-15.0, 7.0, 26.0), Vector3(0.0, 0.0, 4.0))
	await _wait(5.0)
	get_viewport().get_texture().get_image().save_png(dir.path_join("17_exterior_blackout.png"))
	print("shot 17_exterior_blackout")
	get_tree().quit()
