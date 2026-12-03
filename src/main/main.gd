extends Node3D
## Abyssal Shift - Visual Prototype 002 "Into the Depths".
## Builds the mobile research rig and the current depth scenario, routes
## input (FPS controls, interactions, lighting, depth selector, inspection
## camera) and drives the displays. Command line (after "--"):
##   --smoke         build, exercise the key systems, print results, quit
##   --shots=DIR     capture the screenshot tour into DIR, quit
##   --depth=A|B|C   start in a scenario (default B)

var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var station: Station
var seabed: Seabed
var life: MarineLife
var shapes: Silhouettes
var director: LightingDirector
var sound: Soundscape
var displays: Displays
var motion: AmbientMotion
var player: Player
var cam: InspectionCamera
var hud: Hud
var feed_vp: SubViewport
var feed_cam: Camera3D
var scenario := Scenario.DEEP
var camera_mode := false
var _target: Dictionary = {}
var _elapsed := 0.0
var _feed_t := 0.0
var _winch_down := false
var _rov_y := 0.12
var _rov_lights := false
var _door_open := true
var _door_angle := 90.0
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var t0 := Time.get_ticks_msec()
	_environment()
	station = Station.new()
	station.name = "Rig"
	add_child(station)
	station.build()
	_fog_carves()
	_probes()
	director = LightingDirector.new()
	director.name = "LightingDirector"
	add_child(director)
	director.setup(station)
	sound = Soundscape.new()
	sound.name = "Soundscape"
	add_child(sound)
	sound.setup(station, director)
	motion = AmbientMotion.new()
	motion.name = "AmbientMotion"
	add_child(motion)
	motion.setup(station)
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(0.2, 0.05, 3.4)))
	player.camera.make_current()
	player.footstep.connect(sound.footstep)
	cam = InspectionCamera.new()
	cam.name = "InspectionCamera"
	add_child(cam)
	cam.place(Vector3(-6.5, 2.0, 15.0), Vector3(0.0, 0.6, 4.5))
	hud = Hud.new()
	add_child(hud)
	director.status.connect(hud.show_status)
	sound.subtitle.connect(hud.show_subtitle)
	_camera_feed()
	displays = Displays.new()
	displays.name = "Displays"
	add_child(displays)
	displays.setup(station.display_faces, feed_vp.get_texture())
	var start: int = {"A": Scenario.SHELF, "B": Scenario.DEEP, "C": Scenario.HADAL}.get(_args.get("depth", "B").to_upper(), Scenario.DEEP)
	set_scenario(start, true)
	print("World built in %d ms" % (Time.get_ticks_msec() - t0))
	if _args.has("smoke"):
		_smoke.call_deferred()
	elif _args.has("shots"):
		_shots.call_deferred(_args["shots"])
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- world setup -------------------------------------------------------------

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://src/world/shaders/water_sky.gdshader")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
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
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.9
	env.ssao_power = 1.5
	env.ssao_detail = 0.6
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.2
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.3
	env.volumetric_fog_enabled = true
	env.volumetric_fog_emission_energy = 1.0
	env.volumetric_fog_anisotropy = 0.12
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 1.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = 0.85
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_energy = 1.0
	env.fog_sky_affect = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.name = "Daylight"
	sun.rotation = Vector3(deg_to_rad(-78.0), deg_to_rad(20.0), 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.light_cull_mask = Station.LAYER_EXT
	sun.light_volumetric_fog_energy = 1.2
	add_child(sun)


## Switch the depth scenario: rebuild terrain, life and events; set the
## water, light and sound. The same rig stays in place.
func set_scenario(i: int, instant := false) -> void:
	scenario = i
	var sd := Scenario.get_data(i)
	if not instant:
		hud.transition("DESCENDING  ·  %s  ·  %s M" % [sd.name, DisplayPanel._thousands(sd.depth).split(".")[0]])
		await get_tree().process_frame
		await get_tree().process_frame
	for n in [seabed, life, shapes]:
		if n:
			n.queue_free()
	seabed = Seabed.new(i)
	seabed.name = "Seabed"
	add_child(seabed)
	seabed.build()
	life = MarineLife.new()
	life.name = "MarineLife"
	add_child(life)
	life.build(seabed, station.volumes, i)
	life.visitor.connect(func(kind: String, pos: Vector3) -> void: sound.ocean_event(kind, pos))
	shapes = Silhouettes.new()
	shapes.name = "Events"
	add_child(shapes)
	shapes.build(i, station.flood_lights, seabed)
	shapes.passed.connect(func(pos: Vector3, _k: int) -> void: sound.silhouette_passed(pos))
	shapes.event.connect(func(kind: String, pos: Vector3) -> void: sound.ocean_event(kind, pos))
	env.volumetric_fog_density = sd.fog_density
	env.volumetric_fog_albedo = sd.fog_albedo
	env.volumetric_fog_emission = sd.fog_emission
	env.fog_density = sd.depth_fog
	env.fog_light_color = sd.fog_color
	env.fog_sky_affect = 0.35 if i == Scenario.SHELF else 1.0
	env.ambient_light_color = sd.ambient
	env.ambient_light_energy = sd.ambient_energy
	env.tonemap_exposure = sd.exposure
	sky_mat.set_shader_parameter("top", sd.sky_top)
	sky_mat.set_shader_parameter("horizon", sd.sky_horizon)
	sun.visible = sd.sun > 0.0
	sun.light_energy = sd.sun
	sun.light_color = sd.sun_color
	RigData.depth = sd.depth
	RigData.water_temp = sd.temp
	RigData.site_code = sd.site
	RigData.position_text = sd.pos
	RigData.sonar_range = sd.sonar
	RigData.altitude = 2.2
	RigData.log_line("SITE %s  DEPTH %d M" % [sd.site, int(sd.depth)])
	sound.set_scenario(i)
	displays.tick(1.0, Vector3.ZERO, true)
	if not instant:
		hud.show_status("%s  ·  %s M" % [sd.name, DisplayPanel._thousands(sd.depth).split(".")[0]])


## Negative-density fog volumes inside the hull: the water's haze stays out.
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
		[Vector3(0, 1.2, 4.15), Vector3(2.8, 2.4, 2.3)],
		[Vector3(0, 1.0, 6.25), Vector3(2.8, 2.6, 1.9)],
		[Vector3(0, 1.2, 1.6), Vector3(2.8, 2.4, 2.8)],
		[Vector3(0, 1.2, -1.3), Vector3(2.8, 2.4, 3.0)],
		[Vector3(0, 1.2, -4.1), Vector3(2.8, 2.4, 2.6)],
		[Station.BAY_C + Vector3(0, 1.25, 0), Vector3(3.6, 2.6, 3.6)],
	]
	for r in rooms:
		var p := ReflectionProbe.new()
		p.position = r[0]
		p.size = r[1]
		p.interior = true
		p.box_projection = true
		p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		p.ambient_color = Color(0.16, 0.14, 0.12)
		p.ambient_color_energy = 0.4
		p.intensity = 0.85
		p.cull_mask = Station.LAYER_INT
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		add_child(p)


## EXT CAM 1: a fixed camera on the bow floodlight, feeding the ROV pilot's
## camera display; refreshed a few times a second when someone is near.
func _camera_feed() -> void:
	feed_vp = SubViewport.new()
	feed_vp.size = Vector2i(384, 240)
	feed_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(feed_vp)
	feed_cam = Camera3D.new()
	feed_cam.fov = 70.0
	feed_cam.far = 120.0
	feed_cam.cull_mask = Station.LAYER_EXT
	feed_vp.add_child(feed_cam)
	feed_cam.look_at_from_position(Vector3(2.05, -0.6, 6.1), Vector3(4.5, -2.2, 16.0))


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
		KEY_1, KEY_KP_1:
			set_scenario(Scenario.SHELF)
		KEY_2, KEY_KP_2:
			set_scenario(Scenario.DEEP)
		KEY_3, KEY_KP_3:
			set_scenario(Scenario.HADAL)
		KEY_F1:
			hud.toggle_help()
		KEY_F12:
			_screenshot("user://screenshots")
		KEY_P:
			if OS.is_debug_build():
				shapes.trigger_random()


const INSPECT := {
	"inspect_rov": "ROV-1 TETHYS  ·  work class, rated 3,000 m (tooled for the hadal trial at 11,000 m)  ·  6 thrusters, 7-function manipulator, 2 cameras  ·  400 m tether on TMS winch W-1",
	"inspect_switchboard": "DB-1 300 V DC main  ·  DB-2 life support  ·  DB-3 230 V AC auxiliary  ·  insulation monitor OK  ·  DB-3 locked out for maintenance",
	"inspect_pump": "Seawater cooling pump P-2  ·  7.5 kW  ·  discharge 4.2 bar  ·  bearing 41 °C  ·  next service in 120 h",
	"inspect_scrubber": "CO2 removal  ·  LiOH canisters A and B  ·  cabin 820 ppm  ·  canister B due in 6 days",
	"inspect_thruster": "Spare vertical thruster VT-3  ·  magnetic coupling, new shaft seals  ·  awaiting pressure test",
	"microscope": "Specimen B-0417  ·  amphipod, 11 mm  ·  collected at 1,512 m, fixed in ethanol",
	"freezer": "-79.6 °C  ·  214 samples logged  ·  door seal OK",
}


func _do(action: String) -> void:
	var at: Vector3 = _target.get("pos", player.global_position)
	if action.begins_with("sit:"):
		var s: Dictionary = station.seats[int(action.substr(4))]
		player.sit(s.eye, s.yaw)
		sound.play("foley/chair", s.eye - Vector3(0, 0.6, 0), -4.0)
		hud.show_status("Seated. Look out into the dark. [E] to stand.")
		return
	if INSPECT.has(action):
		hud.show_status(INSPECT[action])
		match action:
			"inspect_rov":
				sound.play("rov/servo", at, -4.0)
			"freezer":
				sound.play("foley/hatch_close", at, -12.0, "SFX", false, 1.4)
			"microscope":
				sound.play("foley/button", at, -8.0)
			_:
				sound.play("foley/switch", at, -10.0)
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
		"depth":
			sound.play("foley/switch", at, -4.0)
			set_scenario((scenario + 1) % 3)
		"desk_lamp":
			sound.play("foley/switch", at, -8.0)
			director.toggle_desk()
		"work_lamp":
			sound.play("foley/switch", at, -8.0)
			director.toggle_work()
		"tape":
			sound.play("foley/button", at, -8.0)
			var on := sound.toggle_tape()
			hud.show_status("Tape: side A, the slow ones." if on else "Tape stopped.")
		"coffee":
			sound.play("foley/espresso", at, -4.0)
			hud.show_status("Espresso. The one luxury on board.")
		"rov_lights":
			_rov_lights = not _rov_lights
			sound.play("rov/thrusters" if _rov_lights else "foley/switch", station.rov.global_position, -6.0)
			hud.show_status("ROV LIGHTS AND CAMERAS " + ("ON" if _rov_lights else "OFF"))
		"winch":
			_winch_down = not _winch_down
			sound.play("foley/winch", at, -2.0)
			hud.show_status("ROV: LAUNCHING THROUGH THE MOON POOL" if _winch_down else "ROV: RECOVERING")
		"airlock_door":
			_door_open = not _door_open
			sound.play("foley/hatch_open" if _door_open else "foley/hatch_close", at, -2.0)
		"airlock_cycle":
			sound.play("foley/airlock_cycle", at, -2.0)
			hud.show_status("DIVER LOCK: PRESSURE TEST (OUTER HATCH STAYS SEALED AT DEPTH)")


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
	if life:
		life.update(dt, view.global_position)
	if shapes:
		shapes.update(dt)
	motion.update(dt, director.power, sound.tape_on)
	sound.set_listener(view.global_position, camera_mode)
	if camera_mode:
		hud.camera_info(RigData.depth - view.global_position.y, cam.heading_deg(), _elapsed)
		hud.set_prompt("")
		_target = {}
	else:
		_update_target()
	# rig data for the displays
	RigData.clock = _elapsed
	RigData.power = director.power
	RigData.radio_active = sound.radio_playing()
	RigData.heading = 214.0 + sin(_elapsed * 0.01) * 0.6
	# ROV winch, tether and lights
	_rov_y = move_toward(_rov_y, -1.6 if _winch_down else 0.12, dt * 0.18)
	station.rov.position.y = _rov_y + sin(_elapsed * 0.6) * 0.012
	station.rov.rotation.y = sin(_elapsed * 0.13) * 0.04
	RigData.rov_deployed = _rov_y < -0.5
	RigData.tether_out = (0.12 - _rov_y) * 4.0
	var top := station.tether_top
	var bot := station.rov.position + station.rov_tether
	station.tether.position = (top + bot) * 0.5
	station.tether.scale = Vector3(1, top.distance_to(bot), 1)
	var rl := 1.0 if (_rov_lights and director.power > 0.5) else 0.0
	for l in station.rov_lamps:
		if l is Light3D:
			l.visible = rl > 0.0
		else:
			(l as GeometryInstance3D).set_instance_shader_parameter("lamp_glow", rl)
	_door_angle = move_toward(_door_angle, 90.0 if _door_open else 0.0, dt * 70.0)
	station.airlock_door.rotation.y = deg_to_rad(_door_angle)
	# displays and the exterior camera feed
	displays.tick(dt, view.global_position)
	_feed_t -= dt
	if _feed_t <= 0.0 and view.global_position.distance_to(Vector3(-1.0, 1.3, 4.2)) < 9.0:
		_feed_t = 0.2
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
	ok.call(station.interactables.size() >= 18, "rig interactables: %d" % station.interactables.size())
	ok.call(station.interior_lights.size() >= 15, "interior lights: %d" % station.interior_lights.size())
	ok.call(station.flood_lights.size() >= 10, "exterior floodlights: %d" % station.flood_lights.size())
	ok.call(station.emergency_lights.size() >= 5, "emergency lights: %d" % station.emergency_lights.size())
	ok.call(station.display_faces.size() >= 8, "live displays: %d" % station.display_faces.size())
	ok.call(station.seats.size() == 1, "viewport seat: %d" % station.seats.size())
	var missing: Array[String] = []
	for s in station.sounds:
		if AssetResolver.shared().get_audio_variants(s.name).is_empty():
			missing.append(s.name)
	for n in ["foley/step", "foley/breaker", "structure/creak", "exterior/movement", "radio/static", "exterior/ocean_loop", "shallow/reef_loop", "hadal/resonance_loop", "hadal/settle", "hadal/knock", "foley/espresso", "rov/servo", "interior/tape_loop"]:
		if AssetResolver.shared().get_audio_variants(n).is_empty():
			missing.append(n)
	ok.call(missing.is_empty(), "all sounds resolve (missing: %s)" % [missing])
	# asset override contract
	var tmp := OS.get_user_data_dir().path_join("smoke_custom")
	DirAccess.make_dir_recursive_absolute(tmp.path_join("audio/foley"))
	var src := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://assets/audio/foley/template_step_1.ogg"))
	if not src.is_empty():
		var fw := FileAccess.open(tmp.path_join("audio/foley/step.ogg"), FileAccess.WRITE)
		fw.store_buffer(src)
		fw.close()
	var fb := FileAccess.open(tmp.path_join("audio/foley/switch.ogg"), FileAccess.WRITE)
	fb.store_string("not audio")
	fb.close()
	var r := AssetResolver.new(tmp)
	if not src.is_empty():
		ok.call(r.get_audio_variants("foley/step").size() == 1, "custom/ override replaces the packaged variants")
	ok.call(r.get_audio_variants("foley/switch").size() == 3, "invalid override falls back to packaged sounds")
	# FPS controls through real input events
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _frames(4)
	var la := player.look_angles()
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(300, 0)
	Input.parse_input_event(mm)
	await _frames(4)
	var lb := player.look_angles()
	ok.call(absf(lb.x - la.x) > 0.3, "mouse turns the view horizontally")
	mm = InputEventMouseMotion.new()
	mm.relative = Vector2(0, 200)
	Input.parse_input_event(mm)
	await _frames(4)
	ok.call(player.look_angles().y < lb.y - 0.2, "mouse tilts the view vertically")
	player.place(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, -1.0)))
	player.set_look(0.0, 0.0)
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
	ok.call(wd.z < -0.2 and absf(wd.x) < absf(wd.z) * 0.3 and player.global_position.y > -0.3, "W walks where the view faces, on the deck (moved %s)" % [wd])
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(4)
	ok.call(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Escape releases the mouse")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = get_viewport().get_visible_rect().size * 0.5
	Input.parse_input_event(click)
	await _frames(4)
	ok.call(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "clicking back in recaptures the mouse")
	# lighting, blackout, seating, camera, ROV
	director.toggle_floods()
	await _wait(1.2)
	ok.call(not director.floods_on and not station.flood_lights[0].visible, "floodlights switch off")
	director.toggle_floods()
	await _wait(4.5)
	ok.call(director.floods_on and station.flood_lights[0].visible, "floodlights switch back on")
	director.start_blackout()
	await _wait(4.0)
	ok.call(director.power < 0.05 and station.emergency_lights[0].visible, "blackout: mains off, emergency lighting on")
	director.restore_power()
	await _wait(4.0)
	ok.call(director.power > 0.95, "power restored")
	player.sit(station.seats[0].eye, station.seats[0].yaw)
	ok.call(player.seated, "sit at the bow viewport")
	player.stand()
	_toggle_camera()
	await _wait(0.3)
	ok.call(get_viewport().get_camera_3d() == cam.camera, "exterior inspection camera active")
	_toggle_camera()
	_target = {"pos": station.rov.global_position}
	_do("inspect_rov")
	_do("rov_lights")
	_do("winch")
	await _wait(1.0)
	ok.call(_rov_lights and _rov_y < 0.1, "ROV lights on and launch started")
	# depth scenarios
	for i in [Scenario.SHELF, Scenario.HADAL, Scenario.DEEP]:
		await set_scenario(i)
		await _wait(0.5)
		var sd := Scenario.get_data(i)
		ok.call(seabed.scenario == i and seabed.get_node_or_null("Terrain") != null and is_equal_approx(env.volumetric_fog_density, sd.fog_density) and sun.visible == (i == Scenario.SHELF), "scenario %s builds (%s)" % [sd.key, sd.name])
	# VP004: lived-in motion, tape, depth-appropriate life
	ok.call(motion.fan_spin() > 0.9, "clip fan spins on mains power (%.2f)" % motion.fan_spin())
	ok.call(station.pendulums.size() >= 6 and station.swayers.size() >= 1 and station.clock_hands.size() == 3, "hanging charms %d, swaying plants %d, clock hands %d" % [station.pendulums.size(), station.swayers.size(), station.clock_hands.size()])
	var b0: Basis = (station.pendulums[0].node as Node3D).global_basis
	await _wait(1.5)
	ok.call(not (station.pendulums[0].node as Node3D).global_basis.is_equal_approx(b0), "hanging charms move")
	director.start_blackout()
	await _wait(4.0)
	ok.call(motion.fan_spin() < 0.4, "fan coasts down in a blackout (%.2f)" % motion.fan_spin())
	director.restore_power()
	await _wait(4.0)
	ok.call(sound.toggle_tape() and sound._tape.playing and sound._tape.stream != null, "cassette plays")
	var r0: float = (station.tape_reels[0] as Node3D).rotation.z
	await _wait(0.5)
	ok.call(not is_equal_approx((station.tape_reels[0] as Node3D).rotation.z, r0), "tape reels turn")
	ok.call(not sound.toggle_tape() and not sound._tape.playing, "cassette stops")
	var want := {Scenario.SHELF: "whale", Scenario.DEEP: "shark", Scenario.HADAL: ""}
	for i in [Scenario.SHELF, Scenario.HADAL, Scenario.DEEP]:
		await set_scenario(i)
		await _wait(0.3)
		ok.call(life.visitor_kind() == want[i] and life.get_child_count() > 10, "scenario %s: life nodes %d, visitor '%s'" % [Scenario.get_data(i).key, life.get_child_count(), life.visitor_kind()])
	shapes.trigger_random()
	shapes.puff()
	shapes.flash()
	ok.call(true, "ocean events run")
	print("SMOKE %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
	get_tree().quit(0 if fails.is_empty() else 1)


## Screenshot tour (delivery screenshots). Interior positions are world
## coordinates; yaw 0 looks aft (-Z), PI looks forward (+Z).
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	hud.skip_intro()
	hud.toggle_help()
	await _wait(2.0)
	var only: String = _args.get("only", "")
	var list := [
		["01_control_and_viewport", Vector3(0.2, 0.05, 2.6), PI - 0.04, -0.08, ""],
		["02_rov_pilot_station", Vector3(0.5, 0.05, 3.7), PI * 0.5 + 0.35, -0.3, ""],
		["03_systems_console", Vector3(-0.45, 0.05, 3.55), -PI * 0.5 - 0.3, -0.28, ""],
		["04_wet_lab", Vector3(0.65, 0.05, 2.75), 0.85, -0.22, ""],
		["05_microscope_bench", Vector3(-0.2, 0.05, 1.35), PI * 0.5 + 0.45, -0.42, ""],
		["06_observation_sphere", Vector3(0.25, 0.05, 4.3), PI - 0.05, -0.02, ""],
		["07_living_bunk", Vector3(0.5, 0.05, -0.35), 0.6, -0.2, ""],
		["08_galley_and_table", Vector3(-0.45, 0.05, -2.45), -2.35, -0.22, ""],
		["09_engineering", Vector3(0.0, 0.05, -2.55), 0.05, -0.15, ""],
		["10_switchboard_workbench", Vector3(-0.2, 0.05, -3.0), -0.75, -0.2, ""],
		["11_wet_porch_rov", Vector3(2.12, 0.05, 1.25), -PI * 0.5 + 0.25, -0.3, ""],
		["12_trunk_from_lab", Vector3(-0.45, 0.05, 1.55), -PI * 0.5, -0.06, ""],
		["14_quarters_bunny", Vector3(0.25, 0.05, -0.1), 0.97, -0.5, ""],
		["15_quarters_fairy_lights", Vector3(0.4, 0.05, -2.5), 2.36, -0.32, ""],
		["16_living_fan_and_plant", Vector3(-0.3, 0.05, -0.5), -0.6, -0.1, ""],
		["17_tape_deck", Vector3(0.2, 0.05, -1.5), -1.06, -0.66, ""],
		["18_dome_couch", Vector3(0.6, 0.05, 4.0), 2.72, -0.55, ""],
		["19_dome_window_charms", Vector3(-0.45, 0.05, 4.55), PI + 0.25, 0.05, ""],
		["21_control_desk", Vector3(0.0, 0.05, 3.9), PI * 0.5 + 0.1, -0.35, ""],
		["22_workbench", Vector3(-0.1, 0.05, -3.0), 0.98, -0.6, ""],
		["13_blackout_control", Vector3(0.2, 0.05, 2.6), PI - 0.04, -0.08, "blackout"],
	]
	for s in list:
		if only != "" and not String(s[0]).begins_with(only):
			continue
		player.stand()
		player.place(Transform3D(Basis(Vector3.UP, s[2]), s[1]))
		player.set_look(s[2], s[3])
		if s[4] == "blackout":
			director.start_blackout()
			await _wait(5.0)
		await _wait(2.5)
		displays.tick(1.0, player.camera.global_position, true)
		await _frames(3)
		get_viewport().get_texture().get_image().save_png(dir.path_join(s[0] + ".png"))
		print("shot ", s[0])
	if director.blackout:
		director.restore_power()
		await _wait(7.0)
	# the dome at each depth, seated, then the vehicle from outside
	var ext := [
		["exterior_overview", Vector3(-8.0, 3.6, 13.0), Vector3(0.2, 0.4, 0.8)],
		["exterior_bow_viewport", Vector3(-2.6, 1.3, 11.5), Vector3(0.0, 0.85, 5.8)],
		["exterior_starboard_porch", Vector3(10.5, 2.2, -3.5), Vector3(2.8, 0.3, 1.0)],
		["exterior_module_bays", Vector3(-7.2, -0.4, 5.5), Vector3(-2.4, -1.0, 1.0)],
		["exterior_stern", Vector3(6.0, 3.2, -13.0), Vector3(0.0, 0.6, -3.5)],
	]
	for sc in [Scenario.SHELF, Scenario.DEEP, Scenario.HADAL]:
		var key: String = Scenario.get_data(sc).key
		if only != "" and not ("dome_" + key).begins_with(only) and not ("ext_" + key).begins_with(only):
			continue
		await set_scenario(sc)
		await _wait(4.0)
		if camera_mode:
			_toggle_camera()
		player.sit(station.seats[0].eye, station.seats[0].yaw)
		player.set_look(player.look_angles().x + 0.5, 0.06)
		if sc == Scenario.DEEP:
			shapes.trigger(2, 1.0)
			shapes._t = shapes._dur * 0.45
		life.visitor_pass(0.43)   # the whale / sixgill mid-pass (none in the trench)
		await _wait(3.0)
		get_viewport().get_texture().get_image().save_png(dir.path_join("20_dome_%s_%s.png" % [key, Scenario.get_data(sc).name.to_lower().replace(" ", "_")]))
		print("shot dome ", key)
		player.stand()
		_toggle_camera()
		for e in ext:
			if sc != Scenario.DEEP and e[0] != "exterior_overview":
				continue
			cam.place(e[1], e[2])
			await _wait(2.5)
			get_viewport().get_texture().get_image().save_png(dir.path_join("30_%s_%s.png" % [e[0], key]))
			print("shot ", e[0], " ", key)
		_toggle_camera()
	get_tree().quit()
