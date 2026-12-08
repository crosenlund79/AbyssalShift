extends Node3D
## Abyssal Shift - Operation 001 "First Research Shift".
## Builds the mobile research rig and the current depth scenario, routes
## input (FPS controls, interactions, lighting, depth selector, inspection
## camera) and drives the displays. Command line (after "--"):
##   --smoke         build, exercise the key systems, print results, quit
##   --shots=DIR     capture the screenshot tour into DIR, quit
##   --depth=A|B|C   start in a scenario (default B; verification modes)
## The shift itself (time, power, equipment, menus, saving) lives in Operation.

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
var op: Operation
var power_site: PowerSite
var transport: TransportVessel   ## O002 D: the supply shuttle at module bay 4
var cine: CinematicCamera        ## O002 D: skippable cinematic camera (Esc / Space)
var geology: Geology      ## O002 B: seeps, vents, deposits, sampling stakes and monitoring stations
var deck: ObservationDeck    ## O002 A3: lock hatches and viewport shutters
var player: Player
var cam: InspectionCamera
var rov: RovPilot
var diver: Diver
var hud: Hud
var feed_vp: SubViewport
var feed_cam: Camera3D
var scenario := Scenario.DEEP
var camera_mode := false
var _target: Dictionary = {}
var _elapsed := 0.0
var _feed_t := 0.0
var _door_open := true
var _door_angle := 90.0
var _args := {}
var menu: MainMenu
var built := false        ## the world exists (after New Shift / Continue)
var _focused := true      ## the game window has focus (Alt+Tab releases the mouse)
var _verify := false
var _klook := Vector2.ZERO   ## keyboard-only test mode: smoothed arrow-key look


func _exit_tree() -> void:
	PropLibrary.clear()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_verify = _args.has("smoke") or _args.has("shots")
	GraphicsSettings.load_settings()
	UserSettings.load_settings()
	UserSettings.apply_audio()
	if not _verify:
		UserSettings.apply_display(get_window())
	GraphicsSettings.apply(get_viewport(), null)
	hud = Hud.new()
	add_child(hud)
	menu = MainMenu.new()
	menu.name = "Menu"
	add_child(menu)
	menu.graphics_changed.connect(_graphics_changed)
	menu.settings_changed.connect(_settings_changed)
	if _args.has("preset") and String(_args.preset) in GraphicsSettings.PRESETS:
		GraphicsSettings.preset = String(_args.preset)   # verification only; not stored
		GraphicsSettings.apply(get_viewport(), null)
	var verify := _args.has("smoke") or _args.has("shots")
	if verify:
		var start: int = {"A": Scenario.SHELF, "B": Scenario.DEEP, "C": Scenario.ABYSSAL}.get(_args.get("depth", "B").to_upper(), Scenario.DEEP)
		_build_world(start)
		op.save_path = "user://verify_save.json"   # never touch the player's shift
		op.journal_dir = "user://verify_journal"
		await op.start_new(start)
		if _args.has("smoke"):
			_smoke.call_deferred()
		else:
			_shots.call_deferred(_args["shots"])
		return
	# Operation 002: a standalone title screen; the world is built only once
	# the player starts or continues a shift.
	hud.skip_intro()
	menu.new_shift.connect(func(site: int) -> void: _launch(site, true))
	menu.continue_shift.connect(func() -> void: _launch(int(SaveGame.read().get("site", Scenario.DEEP)), false))
	menu.quit_game.connect(func() -> void:
		if built and (op.running or menu.mode == "pause"):
			op.save()
		get_tree().quit())
	menu.open_main(SaveGame.exists(), Operation.save_info(SaveGame.PATH))


## A2: preset changed in a menu: apply it to the renderer; school sizes and
## decorative density follow when the site is next built.
func _graphics_changed() -> void:
	GraphicsSettings.apply(get_viewport(), env)
	if built:
		_apply_decor()


## Settings page: display, audio, field of view (mouse settings are read live).
func _settings_changed() -> void:
	if not _verify:
		UserSettings.apply_display(get_window())
	UserSettings.apply_audio()
	GraphicsSettings.apply(get_viewport(), env)
	_apply_fov()


func _apply_fov() -> void:
	if player:
		player.camera.fov = UserSettings.fov
	if diver:
		diver.camera.fov = UserSettings.fov + 2.0


## The mouse is captured (hidden, unrestricted look) whenever the game is
## played, and free whenever a menu, the manual or settings are open or the
## window has lost focus (Alt+Tab); it is recaptured on return.
func _update_mouse() -> void:
	var want := built and _focused and not menu.is_open()
	UserSettings.play_input = want and UserSettings.keyboard_mode and not _verify
	if _verify:
		return
	if UserSettings.keyboard_mode:
		want = false   # keyboard-only test mode: never capture the mouse
	if want and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not want and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_focused = false
		if not _verify:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_focused = true


## Decorative seabed instances and marine snow (never journal species).
func _apply_decor() -> void:
	var f := float(GraphicsSettings.value("decor"))
	if seabed:
		for c in seabed.get_children():
			if c is MultiMeshInstance3D and (c.name.begins_with("Life") or c.name.begins_with("Scatter")) and c.has_meta("decor"):
				var mm := (c as MultiMeshInstance3D).multimesh
				mm.visible_instance_count = mm.instance_count if f >= 1.0 else int(mm.instance_count * f)


## Title screen -> loading screen -> build the rig and the site -> the shift.
func _launch(site: int, fresh: bool) -> void:
	if built:
		return
	menu.show_loading("Lowering MRV-1 Haldane to site %s  ·  %s m" % [Scenario.get_data(site).key, DisplayPanel._thousands(Scenario.get_data(site).depth).split(".")[0]])
	await _frames(3)
	_build_world(site)
	if fresh:
		await op.start_new(site)
	else:
		await op.continue_saved()
	var sd := Scenario.get_data(site)
	_apply_fov()
	hud.transition("%s  ·  %s M\n%s  ·  %s" % [sd.name, DisplayPanel._thousands(sd.depth).split(".")[0], sd.get("area", ""), sd.get("area_jp", "")])


## Everything in the world: environment, rig, systems, player, vehicles,
## displays, the operation, and the site's seabed and life.
func _build_world(site: int) -> void:
	var t0 := Time.get_ticks_msec()
	_environment()
	station = Station.new()
	station.name = "Rig"
	add_child(station)
	station.build()
	menu.schematic.set_station(station)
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
	deck = ObservationDeck.new()
	deck.name = "ObservationDeck"
	add_child(deck)
	deck.setup(station, sound)
	deck.set_state([true, false], 0.0)
	RenderingServer.global_shader_parameter_set("bio_dome", Vector4(Station.DOME_C.x, Station.DOME_C.y, Station.DOME_C.z, Station.VP_IN))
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
	rov = RovPilot.new()
	rov.name = "ROV"
	add_child(rov)
	rov.setup(station)
	diver = Diver.new()
	diver.name = "Diver"
	add_child(diver)
	transport = TransportVessel.new()
	transport.name = "Transport"
	add_child(transport)
	transport.setup(station, AssetResolver.shared())
	cine = CinematicCamera.new()
	cine.name = "CinematicCamera"
	add_child(cine)
	director.status.connect(hud.show_status)
	sound.subtitle.connect(hud.say)
	_camera_feed()
	displays = Displays.new()
	displays.name = "Displays"
	add_child(displays)
	displays.setup(station.display_faces, feed_vp.get_texture())
	op = Operation.new()
	op.name = "Operation"
	add_child(op)
	op.setup(self)
	set_scenario(site, true)
	built = true
	print("World built in %d ms" % (Time.get_ticks_msec() - t0))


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
	GraphicsSettings.apply(get_viewport(), env)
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
	for n in [seabed, life, shapes, power_site, geology]:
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
	life.visitor.connect(func(kind: String, pos: Vector3) -> void:
		sound.ocean_event(kind, pos)
		op.on_visitor(kind))
	shapes = Silhouettes.new()
	shapes.name = "Events"
	add_child(shapes)
	shapes.build(i, station.flood_lights, seabed)
	shapes.passed.connect(func(pos: Vector3, _k: int) -> void: sound.silhouette_passed(pos))
	shapes.event.connect(func(kind: String, pos: Vector3) -> void: sound.ocean_event(kind, pos))
	power_site = PowerSite.new()
	power_site.name = "PowerSite"
	add_child(power_site)
	power_site.build(i, seabed)
	geology = Geology.new()
	geology.name = "Geology"
	add_child(geology)
	geology.build(i, seabed)
	rov.seabed = seabed
	rov.site_depth = sd.depth
	diver.seabed = seabed
	diver.site_depth = sd.depth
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
	if not built or menu.is_open():
		return   # the menus use the mouse
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not UserSettings.keyboard_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(UserSettings.look(e.relative))
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and op.mode == "rov" and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		op.rov_wheel(e.button_index == MOUSE_BUTTON_WHEEL_UP)
		get_viewport().set_input_as_handled()


## Mouse (or arrow-key) look to whichever view is active.
func _look(rel: Vector2) -> void:
	if op.mode == "rov":
		rov.mouse_look(rel)
	elif op.mode == "dive":
		diver.mouse_look(rel)
	elif camera_mode:
		cam.mouse_look(rel)
	else:
		player.mouse_look(rel)


## Keyboard-only test mode: held arrow keys turn the view smoothly (ramping
## in and out); not while a panel that uses the arrows is open.
func _key_look(dt: float) -> void:
	var t := Vector2.ZERO
	if UserSettings.keyboard_mode and UserSettings.play_input and op.mode != "cine" and not op.panel.is_open():
		t = Vector2(
			float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	_klook = _klook.move_toward(t, dt * 6.0)
	if _klook == Vector2.ZERO:
		return
	var rel := _klook * deg_to_rad(UserSettings.key_look_speed) * dt / Player.SENS
	if UserSettings.invert_y:
		rel.y = -rel.y
	_look(rel)


func _unhandled_input(e: InputEvent) -> void:
	if not built or not (e is InputEventKey and e.pressed and not e.echo):
		return
	if op.handle_key(e.physical_keycode) or not op.running:
		return
	match e.physical_keycode:
		KEY_E:
			if camera_mode:
				return
			if player.seated and _target.is_empty():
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
		KEY_F3:
			hud.toggle_perf()
		KEY_F12:
			_screenshot("user://screenshots")
		KEY_P:
			if OS.is_debug_build():
				shapes.trigger_random()


const INSPECT := {
	"inspect_switchboard": "DB-1 300 V DC main  ·  DB-2 life support  ·  DB-3 230 V AC auxiliary  ·  insulation monitor OK  ·  DB-3 locked out for maintenance",
	"inspect_pump": "Seawater cooling pump P-2  ·  7.5 kW  ·  discharge 4.2 bar  ·  bearing 41 °C  ·  next service in 120 h",
	"inspect_thruster": "Spare vertical thruster VT-3  ·  magnetic coupling, new shaft seals  ·  awaiting pressure test",
	"microscope": "Specimen B-0417  ·  amphipod, 11 mm  ·  collected at 1,512 m, fixed in ethanol",
	"freezer": "-79.6 °C  ·  214 samples logged  ·  door seal OK",
}


func _do(action: String) -> void:
	if op.do_action(action):
		return
	if action.begins_with("hatch:"):
		hud.show_status(deck.request_hatch(int(action.substr(6))))
		return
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
		"airlock_door":
			_door_open = not _door_open
			sound.play("foley/hatch_open" if _door_open else "foley/hatch_close", at, -2.0)
		"airlock_cycle":
			sound.play("foley/airlock_cycle", at, -2.0)
			op.event.emit("hatch_sealed", {})
			hud.show_status("DIVER LOCK: PRESSURE TEST  ·  THE OUTER HATCH STAYS SEALED BELOW 300 M (DIVING AT THE 100 M SITE ONLY)")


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
	_update_mouse()
	if not built:
		return
	_key_look(dt)
	_elapsed += dt
	op.tick(dt)
	var view: Camera3D = op.view_camera()
	if view == null:
		view = cam.camera if camera_mode else player.camera
	if life:
		life.update(dt, view.global_position)
	if shapes:
		shapes.update(dt)
	motion.update(dt, director.power, sound.tape_on)
	deck.tick(dt, station.to_local(player.global_position), player.seated, director.power > 0.5)
	sound.set_listener(view.global_position, camera_mode or op.mode != "")
	if op.mode != "":
		hud.set_prompt("")
		_target = {}
	elif camera_mode:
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
	# ROV telemetry for the pilot console (the vehicle itself runs in Operation)
	RigData.rov_deployed = rov.body.visible
	RigData.rov_state = rov.state_name().to_upper()
	RigData.tether_out = rov.tether.path_length(rov.body.global_position) if rov.body.visible else 0.0
	RigData.rov_depth = rov.depth() if rov.body.visible else RigData.depth + 1.2
	RigData.rov_heading = rov.heading_deg()
	_door_angle = move_toward(_door_angle, 90.0 if _door_open else 0.0, dt * 70.0)
	station.airlock_door.rotation.y = deg_to_rad(_door_angle)
	# displays and the exterior camera feed
	displays.tick(dt, view.global_position)
	_feed_t -= dt
	if _feed_t <= 0.0 and view.global_position.distance_to(Vector3(-1.0, 1.3, 4.2)) < 9.0:
		_feed_t = float(GraphicsSettings.value("feed_interval"))
		if rov.body.visible and rov.state != RovPilot.State.LOST:
			feed_cam.global_transform = rov.camera.global_transform   # the pilot console shows the ROV camera
		else:
			feed_cam.look_at_from_position(Vector3(2.05, -0.6, 6.1), Vector3(4.5, -2.2, 16.0))
		feed_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _update_target() -> void:
	var c := player.camera
	var o := c.global_position
	var f := -c.global_basis.z
	var best := {}
	var best_d := 2.6
	for it in station.interactables:
		if player.seated and it.action != "overlay":
			continue   # seated: only the overlay switch beside the seat is in reach
		var v: Vector3 = it.pos - o
		var along := v.dot(f)
		if along < 0.15 or along > best_d:
			continue
		var perp := (v - f * along).length()
		if perp < float(it.radius) + along * 0.06:
			best = it
			best_d = along
	_target = best
	if player.seated and best.is_empty():
		hud.set_prompt("Stand")
		return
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
	LogicChecks.run(ok)
	if _args.get("smoke", "") == "logic":
		_smoke_end(fails)
		return
	if _args.get("smoke", "") == "signs":     # Operation 001 stage 3 checks only
		await _smoke_signs(ok)
		_smoke_end(fails)
		return
	if _args.get("smoke", "") == "a1":        # Operation 002 stage A1 checks only
		await _smoke_a1(ok)
		_smoke_end(fails)
		return
	if _args.get("smoke", "") == "deck":      # Operation 002 stage A3
		await _smoke_deck(ok)
		_smoke_end(fails)
		return
	if _args.get("smoke", "") == "perf":      # Operation 002 stage A2
		await _smoke_perf(ok)
		_smoke_end(fails)
		return
	if _args.get("smoke", "") == "ops":       # Operation 002 stages C, B, D
		await _smoke_ops(ok)
		_smoke_end(fails)
		return
	await _smoke_operation(ok)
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
	ok.call(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and op.menu.is_open() and not op.running, "Escape opens the pause menu and releases the mouse")
	Input.parse_input_event(esc)
	await _frames(4)
	ok.call(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and op.running, "Escape again resumes and recaptures the mouse")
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
	deck.set_state([false, true], 1.0)   # O002: the deck shutters stand open (verification)
	ok.call(player.seated, "sit at the bow viewport")
	player.stand()
	_toggle_camera()
	await _wait(0.3)
	ok.call(get_viewport().get_camera_3d() == cam.camera, "exterior inspection camera active")
	_toggle_camera()
	await _smoke_research(ok)
	await _smoke_signs(ok)
	# depth scenarios
	for i in [Scenario.SHELF, Scenario.ABYSSAL, Scenario.DEEP]:
		await set_scenario(i)
		await _wait(0.5)
		var sd := Scenario.get_data(i)
		ok.call(seabed.scenario == i and seabed.get_node_or_null("Terrain") != null and is_equal_approx(env.volumetric_fog_density, sd.fog_density) and sun.visible == (i == Scenario.SHELF), "scenario %s builds (%s)" % [sd.key, sd.name])
		var fr := power_site.get_node_or_null("Fracture")
		ok.call((fr == null) == (i == Scenario.SHELF), "scenario %s: supplemental power is %s" % [sd.key, "a solar umbilical" if i == Scenario.SHELF else "a heat exchanger on a glowing fracture"])
		if i == Scenario.ABYSSAL:
			var floor_y := seabed.height(Seabed.TRENCH_X + 100.0, 20.0)
			var wall := 0
			for x in range(int(Seabed.TRENCH_X), int(Seabed.TRENCH_X) + 70, 3):
				wall += int(seabed.rocky(float(x), 20.0))
			ok.call(sd.depth > 5900.0 and sd.depth < 6000.0 and sd.depth - floor_y > 6050.0 and wall > 5 and seabed.get_node_or_null("Nodules0") != null, "6,000 m site: nodule plain, rocky trench edge down to %d m" % int(sd.depth - floor_y))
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
	var want := {Scenario.SHELF: "whale", Scenario.DEEP: "shark", Scenario.ABYSSAL: ""}
	for i in [Scenario.SHELF, Scenario.ABYSSAL, Scenario.DEEP]:
		await set_scenario(i)
		await _wait(0.3)
		ok.call(life.visitor_kind() == want[i] and life.get_child_count() > 10, "scenario %s: life nodes %d, visitor '%s'" % [Scenario.get_data(i).key, life.get_child_count(), life.visitor_kind()])
	shapes.trigger_random()
	shapes.puff()
	shapes.flash()
	ok.call(true, "ocean events run")
	_smoke_end(fails)


## Stand `back` metres from an interactable position (station frame), along
## the horizontal direction `away`, look at it and update the target.
func _aim_at(pos: Vector3, away: Vector3, back := 0.75) -> String:
	var tgt := station.to_global(pos)
	var stand := tgt + away.normalized() * back
	player.stand()
	player.place(Transform3D(Basis.IDENTITY, Vector3(stand.x, station.global_position.y + 0.05, stand.z)))
	await _frames(2)
	var d := tgt - player.camera.global_position
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _frames(2)
	_update_target()
	return String(_target.get("action", ""))


func _find_action(action: String) -> Dictionary:
	for it in station.interactables:
		if it.action == action:
			return it
	return {}


## Operation 002 stage A1: menu, manual tabs and schematic, the power
## breaker and the overlap fix, the inspection card, the launch / recovery
## panel, the subtitle stack, JST. Screenshots with --shotdir=<dir>.
func _smoke_a1(ok: Callable) -> void:
	var dir: String = _args.get("shotdir", "")
	var snap := func(nm: String) -> void:
		if dir == "":
			return
		DirAccess.make_dir_recursive_absolute(dir)
		await _frames(4)
		get_viewport().get_texture().get_image().save_png(dir.path_join(nm + ".png"))
		print("shot ", nm)
	ok.call(op.clock.text().ends_with(" JST"), "clock keeps JST (%s)" % op.clock.text())
	# standalone title screen and loading screen (a second menu instance)
	var m2 := MainMenu.new()
	add_child(m2)
	m2.open_main(true, "Day 3  14:20 JST  ·  site B")
	ok.call(m2._backdrop.visible and m2._backdrop.texture != null and m2._col.visible, "title screen: opaque backdrop and buttons")
	await snap.call("a1_01_title")
	m2._choose_site()
	await snap.call("a1_02_sites")
	m2.show_loading("Lowering MRV-1 Haldane to site B  ·  1,512 m")
	ok.call(m2.mode == "loading" and m2._loading.visible and not m2._col.visible, "loading screen")
	await snap.call("a1_03_loading")
	m2.open_manual(0)
	ok.call(m2._tabs.get_tab_count() == ManualText.TABS.size() + 1, "manual in %d tabs incl. the schematic" % m2._tabs.get_tab_count())
	await snap.call("a1_04_manual_tabs")
	m2.queue_free()
	# schematic (M) with the operator marked
	var acts: Array = menu.schematic.marked_actions()
	ok.call(acts.has("power_breaker") and acts.has("launch_panel") and acts.has("panel:scrubber") and acts.has("rov_pilot") and acts.has("panel:power"), "schematic marks the key locations (%d)" % acts.size())
	player.stand()
	player.place(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 2.0)))
	op.handle_key(KEY_M)
	await _frames(3)
	ok.call(menu.manual_open() and menu._tabs.current_tab == menu.schematic_tab() and menu.schematic.player_pos != Vector3.INF, "M opens the rig schematic with the operator marked")
	await snap.call("a1_05_schematic")
	op.handle_key(KEY_M)
	await _frames(2)
	ok.call(not menu.is_open(), "M closes the schematic")
	# supplemental power breaker in engineering (OBS-006)
	var br := _find_action("power_breaker")
	ok.call(not br.is_empty() and br.pos.z < Station.BULKHEAD_Z, "breaker in engineering")
	var got := await _aim_at(br.pos, Vector3(-1, 0, -0.7), 1.0)
	ok.call(got == "power_breaker", "the breaker is targetable (%s)" % got)
	await snap.call("a1_06_breaker_on")
	_do(got)
	await _frames(2)
	ok.call(not op.power.connected and is_equal_approx(station.breaker_handle.rotation.z, Station.BREAKER_OFF) and not op.power.supply_ok(op.equipment), "breaker disconnects the supply (handle down)")
	await snap.call("a1_07_breaker_off")
	_do(got)
	await _frames(2)
	ok.call(op.power.connected and is_zero_approx(station.breaker_handle.rotation.z) and op.power.supply_ok(op.equipment), "breaker restores the supply")
	# silent running switch and power card no longer overlap
	got = await _aim_at(_find_action("silent").pos, Vector3(-1, 0.0, 0.0), 0.7)
	ok.call(got == "silent", "silent running switch targets itself (%s)" % got)
	got = await _aim_at(_find_action("panel:power").pos, Vector3(-1, 0.0, 0.0), 0.8)
	ok.call(got == "panel:power", "power card on the systems display (%s)" % got)
	# graphical inspection card (OBS-005)
	_do("panel:power")
	await _wait(0.3)
	ok.call(op.panel.card.visible and op.panel.card.items.size() == 2 and op.panel.card.items[0].selected and op.panel.card.footer.size() >= 1, "graphical inspection card")
	await snap.call("a1_08_inspect_card")
	op.equipment.add_wear(op.equipment.supply_id(), 70.0)
	op.handle_key(KEY_2)
	op._refresh_panel()
	await snap.call("a1_09_inspect_card_risk")
	op.close_panel()
	op.equipment.service(op.equipment.supply_id())
	# launch / recovery panel (OBS-009)
	var lp := _find_action("launch_panel")
	var inward: Vector3 = Station.BAY_C - lp.pos
	got = await _aim_at(lp.pos, Vector3(inward.x, 0, inward.z), 0.45)
	ok.call(got == "launch_panel" and _find_action("winch").is_empty(), "launch / recovery panel replaces the winch hotspot (%s)" % got)
	await _wait(0.5)
	await snap.call("a1_10_launch_panel")
	_do(got)
	await _wait(1.0)
	ok.call(rov.state == RovPilot.State.LAUNCHING or rov.state == RovPilot.State.OUT, "panel launches the ROV")
	op._update_readouts()
	ok.call(station.launch_status.text.begins_with("LAUNCHING") or station.launch_status.text.begins_with("DEPLOYED"), "panel status window (%s)" % station.launch_status.text.replace("\n", " / "))
	var t0 := 0.0
	while rov.state != RovPilot.State.OUT and t0 < 40.0:
		await _wait(0.5)
		t0 += 0.5
	_do(got)
	await _wait(0.5)
	ok.call(rov.state in [RovPilot.State.RETURNING, RovPilot.State.RECOVERING], "panel recovers the ROV")
	# subtitle stack (OBS-010)
	hud.say("EMMA", "Scrubber service recommended.", 6.0)
	hud.say("TOPSIDE", "Haldane, Meridian. Comms check. Over.", 6.0, "TOPSIDE  ·  acoustic link, 2 s delay")
	hud.say("EMMA", "Supplemental power restored.", 6.0)
	var lines: Array = hud.subtitle_lines()
	ok.call(lines.size() == 2 and lines[0] == ["TOPSIDE", "Haldane, Meridian. Comms check. Over."] and lines[1] == ["EMMA", "Supplemental power restored."], "subtitle stack: speakers kept apart, each replaces only its own line")
	player.place(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 2.0)))
	player.set_look(0.0, 0.0)
	await snap.call("a1_11_subtitles")
	await _wait(6.5)
	# other announcements may have started meanwhile: only these two must be gone
	var left: Array = hud.subtitle_lines().filter(func(l: Array) -> bool: return l[1] in ["Haldane, Meridian. Comms check. Over.", "Supplemental power restored."])
	ok.call(left.is_empty(), "subtitles expire")
	# chair moved towards the ROV console (OBS-004)
	await _aim_at(Vector3(-0.9, 0.7, 4.25), Vector3(1, 0, 0), 1.3)
	await snap.call("a1_12_chair")


func _shot_to(nm: String) -> void:
	var dir: String = _args.get("shotdir", "")
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(4)
	get_viewport().get_texture().get_image().save_png(dir.path_join(nm + ".png"))
	print("shot ", nm)


## A free camera for verification views (outside the rig).
func _look_from(from: Vector3, at: Vector3) -> Camera3D:
	var c := Camera3D.new()
	c.fov = 60.0
	c.far = 400.0
	add_child(c)
	c.look_at_from_position(from, at)
	c.make_current()
	return c


## Operation 002 stage A3: the lock's interlocked hatches, the shutters
## (open on the deck, close after leaving, stationary without power), the
## overlay only with the shutters open.
## O002 C / B / D in the running world (site B, then a dive at site A).
func _smoke_ops(ok: Callable) -> void:
	var events: Array = []
	op.event.connect(func(k: String, d: Dictionary) -> void: events.append([k, d]))
	var has_ev := func(k: String) -> bool:
		for e in events:
			if e[0] == k:
				return true
		return false
	# O002 A1 menu backdrop source: the rig in the dark, no HUD
	if _args.get("shotdir", "") != "":
		hud.visible = false
		var bc := _look_from(station.to_global(Vector3(10.5, 1.2, 15.0)), station.to_global(Vector3(-0.5, -0.6, 1.5)))
		await _wait(2.0)
		await _shot_to("ops_00_menu_backdrop")
		bc.queue_free()
		player.camera.make_current()
		hud.visible = true
	# --- C: funds, priced orders, the scrubber advance, the loaner lease
	ok.call(op.economy.balance == 40000 and op.funds_line().contains("40,000 cr"), "funds: 40,000 cr at the start of the shift")
	op.order("heat_exchanger")
	var hx: Dictionary = op.equipment.item("heat_exchanger")
	ok.call(op.economy.balance == 25000 and is_equal_approx(float(hx.due), op.logistics.next_arrival), "part paid (15,000 cr) and booked on the next transport")
	op.economy.balance = 1000
	ok.call(not op.order("power_tether") and float(op.equipment.item("power_tether").due) < 0.0 and has_ev.call("order_unaffordable"), "order refused when the funds fall short (balance kept)")
	ok.call(op.order("scrubber") and op.economy.owed == 4000 and op.economy.balance == 1000, "scrubber always available: advanced against earnings")
	rov.state = RovPilot.State.LOST
	op.economy.balance = 0
	ok.call(not op.order("rov") and op.order_rov(true) and op.rov_order == "loaner", "ROV lost, no funds: a free loaner ROV is ordered")
	op.equipment.item("rov").due = op.clock.minutes
	op._advance(0.0)
	op.install("rov")
	ok.call(op.economy.lease and rov.loaner and rov.basket_size() == 2 and rov.speed < 1.5 and rov.state == RovPilot.State.STOWED, "loaner installed: lease, 2-sample basket, slower")
	op.economy.balance = 70000
	ok.call(op.order("rov") and op.rov_order == "new" and op.economy.balance == 10000, "buying a new ROV (60,000 cr) while leased")
	op.equipment.item("rov").due = op.clock.minutes
	op._advance(0.0)
	op.install("rov")
	ok.call(not op.economy.lease and not rov.loaner and rov.basket_size() == 4, "new ROV installed: the lease ends")
	op.economy.balance = 40000
	op.economy.owed = 0
	# --- B: geology at site B, the comms console, assignments
	ok.call(geology != null and geology.features().size() == 4 and geology.stations().size() == 2 and geology.markers().size() == 4, "vent field: 4 survey features, 2 stations, 4 sampling stakes")
	op.do_action("radio")
	ok.call(op.panel.kind == "comms" and player.frozen and op.comms_list().size() == 3, "comms console opens with three offers")
	op.handle_key(KEY_ENTER)                                  # B-PH1
	op._comms_sel = 1
	op.handle_key(KEY_ENTER)                                  # B-EM1
	op._comms_sel = 2
	op.handle_key(KEY_ENTER)                                  # third: refused
	ok.call(op.assignments.active.size() == 2 and op.assignments.is_active("B-EM1"), "two assignments accepted at the console, a third refused")
	await _wait(0.3)
	ok.call(op.emma.is_speaking() and op.emma._player.playing and op.emma._player.stream != null and not op.emma.current.get("placeholder", false), "EMMA speaks with her recorded voice (%s)" % (op.emma.text_of(op.emma.current.frags) if op.emma.is_speaking() else "silent"))
	await _shot_to("ops_01_comms_assignments")
	op.handle_key(KEY_2)
	await _shot_to("ops_02_comms_store")
	op.handle_key(KEY_E)
	op.assignments.abandon("B-PH1")
	ok.call(op.assignments.accept("B-MN1") == "", "photo survey abandoned (free), mineral recovery accepted")
	# station readings with the ROV (digital: paid at once)
	var bal := op.economy.balance
	rov.state = RovPilot.State.STOWED
	op.mode = "rov"
	for st in geology.stations():
		rov._deploy(st.pos + Vector3(0, 0.6, 1.2), 0.0)
		await _wait(3.6)
	ok.call(not op.assignments.is_active("B-EM1") and op.economy.balance == bal + 7000 and has_ev.call("station_reading"), "station readings M1 and M2 complete the monitoring assignment (+7,000 cr)")
	# a survey feature in the ROV camera
	var ch: Vector3 = geology.features()[0].pos
	var from := ch + Vector3(0.0, 1.2, 6.5)
	rov._deploy(from, atan2(-(ch.x - from.x), -(ch.z - from.z)))
	rov._set_lights(2)
	rov.camera.make_current()
	await _wait(1.0)
	var f := op.find_feature(rov.camera, "ROV camera")
	ok.call(not f.is_empty() and String(f.id) in ["chimneys", "shimmer"], "vent chimneys recognised in the ROV camera (%s)" % f.get("id", "-"))
	await _shot_to("ops_03_vent_field_rov")
	# sulfide from the stakes, gas at the orifice, the rare spire
	for d in geology.markers():
		if d.kind == "sulfide":
			rov._deploy(d.pos + Vector3(-0.14, 0.75, 1.05), 0.0)
			op._take_sample()
	var top := geology._ground(Vector2(Geology.CHIMNEYS[0].x, Geology.CHIMNEYS[0].z)) + Vector3(0, Geology.CHIMNEYS[0].y, 0)
	rov._deploy(top + Vector3(-0.14, 0.9, 1.05), 0.0)
	op._gas_sample()
	ok.call(rov.basket_count() == 2 and rov.gas_count() == 1, "two sulfide samples and a vent gas bottle (basket %d, gas %d)" % [rov.basket_count(), rov.gas_count()])
	var brought := rov.samples.duplicate()
	rov.samples.clear()
	op._on_rov_event("rov_recovered", {"samples": brought})
	rov.replace_vehicle()
	op.mode = ""
	player.camera.make_current()
	ok.call(op.cargo.size() == 3 and op.assignments.shipping.size() == 1 and int(op.cargo[0].value) >= 1500, "samples aboard: cargo with values, assignment waits for shipment")
	# --- D: the transport
	events.clear()
	op.clock.minutes = op.logistics.next_arrival - 29.0
	op._advance(0.0)
	ok.call(has_ev.call("transport_inbound") and op.logistics.phase(op.clock.minutes) == "inbound", "transport announced (topside, EMMA)")
	player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(0.2, 0.05, 3.4)))
	op.watch_arrival()
	await _wait(1.5)
	ok.call(op.mode == "cine" and get_viewport().get_camera_3d() == cine and transport.visible, "optional arrival view: cinematic camera on the approaching shuttle")
	await _wait(4.0)
	await _shot_to("ops_04_transport_approach")
	op.handle_key(KEY_SPACE)
	ok.call(op.mode == "" and get_viewport().get_camera_3d() == player.camera, "Space skips the cinematic")
	op.clock.minutes = op.logistics.next_arrival
	op._advance(0.0)
	await _frames(3)
	ok.call(op.logistics.docked() and hx.part and has_ev.call("transport_docked") and station._crates[0].visible, "docked at bay 4: the part unloaded as a crate in the wet porch")
	var c := _look_from(station.to_global(TransportVessel.dock_local() + Vector3(5.0, 2.0, 4.0)), station.to_global(TransportVessel.dock_local()))
	await _wait(0.5)
	await _shot_to("ops_05_transport_docked")
	c.queue_free()
	player.camera.make_current()
	player.place(Transform3D(Basis.IDENTITY, station.to_global(Station.BAY_C + Vector3(-1.25, 0.05, -0.3))))
	player.set_look(PI, -0.3)
	await _wait(0.5)
	await _shot_to("ops_06_porch_crates_panel")
	op.do_action("logistics")
	op.handle_key(KEY_L)
	ok.call(op.cargo.is_empty() and op.logistics.loaded.size() == 3, "logistics panel: cargo loaded")
	await _shot_to("ops_07_logistics_panel")
	bal = op.economy.balance
	var value := 0
	for it in op.logistics.loaded:
		value += int(it.value)
	op.handle_key(KEY_D)
	op.handle_key(KEY_E)
	ok.call(not op.logistics.docked() and op.economy.balance == bal + value + 15000 and op.assignments.shipping.is_empty() and has_ev.call("transport_departed"), "dispatched: items (%d cr) and the assignment (15,000 cr) paid" % value)
	op._ship()
	ok.call(op.economy.balance == bal + value + 15000, "no duplicate payout")
	# persistence
	op.save()
	var d := SaveGame.read(op.save_path)
	ok.call(int(d.version) == 2 and d.has("economy") and d.has("assignments") and d.has("logistics") and int(d.economy.balance) == op.economy.balance, "save v2 holds funds, assignments, cargo and the transport")
	# --- site A: a diver takes two samples at the stakes
	await op.start_new(Scenario.SHELF)
	ok.call(geology.scenario == Scenario.SHELF and geology.markers().size() == 4, "cold seep at site A with stakes S1-S4")
	op.start_dive()
	await _wait(0.5)
	for d2 in geology.markers().slice(0, 3):
		diver.global_position = d2.pos + Vector3(0, 0.6, 0)
		op._dive_sample()
	ok.call(diver.bag.size() == 2, "a diver carries two samples per dive")
	var seep: Vector3 = geology.features()[0].pos
	diver.global_position = seep + Vector3(4.0, 1.8, 4.0)
	diver._yaw = atan2(4.0, 4.0)
	diver._pitch = -0.35
	diver._apply()
	await _wait(1.5)
	await _shot_to("ops_08_cold_seep_diving")
	diver.global_position = diver.hatch
	op.end_dive()
	ok.call(op.cargo.size() == 2 and op.journal.samples.size() == 2, "dive samples aboard as cargo and in the sample log")


func _smoke_deck(ok: Callable) -> void:
	deck.set_state([true, false], 0.0)
	ok.call(Station.BOW_Z - 5.6 > 1.1 and Station.LOCK_A < Station.LOCK_B and station.deck_hatches.size() == 2 and station.shutter_lids.size() == 2, "bow extended %.1f m: lock with two hatches, two shutter lids" % (Station.BOW_Z - 5.6))
	var msg := deck.request_hatch(1)
	var both := false
	for i in 120:
		await get_tree().physics_frame
		if deck.hatch_angle(0) < -0.05 and deck.hatch_angle(1) < -0.05:
			both = true
	ok.call(msg.begins_with("INTERLOCK") and not both and deck.hatch_open[1] and not deck.hatch_open[0] and deck.hatch_angle(1) < -1.5, "interlock: the aft hatch shuts before the forward hatch opens (%s)" % msg)
	deck.request_hatch(0)
	for i in 120:
		await get_tree().physics_frame
		if deck.hatch_angle(0) < -0.05 and deck.hatch_angle(1) < -0.05:
			both = true
	ok.call(not both and deck.hatch_open[0] and not deck.hatch_open[1], "interlock both ways: never both hatches open")
	# walk-through: control -> lock -> deck
	player.stand()
	player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.05, (Station.LOCK_A + Station.LOCK_B) * 0.5)))
	player.set_look(PI, -0.1)
	await _wait(0.6)
	await _shot_to("a3_01_lock")
	deck.request_hatch(1)
	await _wait(2.0)
	player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.05, Station.LOCK_B + 0.35)))
	player.set_look(PI, -0.05)
	ok.call(not deck.shutters_open(), "shutters shut before entering")
	await _wait(0.5)
	await _shot_to("a3_02_deck_shut")
	await _wait(3.0)
	ok.call(deck.shutter > 0.2 and deck.shutter < 0.95, "shutters opening on entering (%.2f)" % deck.shutter)
	await _shot_to("a3_03_deck_opening")
	await _wait(4.5)
	ok.call(deck.shutters_open(), "shutters open")
	await _shot_to("a3_04_deck_open")
	# blackout: stationary (power off first, then leave the deck)
	director.start_blackout()
	await _wait(4.0)
	player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.05, 3.6)))
	await _wait(5.0)
	ok.call(deck.shutters_open(), "shutters stay put without main power (%.2f)" % deck.shutter)
	director.restore_power()
	await _wait(13.0)
	ok.call(deck.shutter < 0.05, "shutters close after leaving the deck (%.2f)" % deck.shutter)
	# overlay needs the open dome
	player.sit(station.seats[0].eye, station.seats[0].yaw)
	deck.set_state([false, true], 0.0)
	op.power.overlay = op.power.overlay_max
	op.toggle_overlay()
	ok.call(not op.overlay_on, "overlay refused with the shutters shut")
	deck.set_state([false, true], 1.0)
	op.toggle_overlay()
	ok.call(op.overlay_on, "overlay with the shutters open")
	op.set_overlay(false, true)
	player.stand()
	# exterior views
	var c := _look_from(station.to_global(Station.DOME_C + Vector3(4.5, 1.6, 5.0)), station.to_global(Station.DOME_C))
	deck.set_state([false, false], 0.0)
	await _wait(1.0)
	await _shot_to("a3_05_ext_shut")
	deck.set_state([false, false], 0.5)
	await _wait(0.5)
	await _shot_to("a3_06_ext_half")
	deck.set_state([false, false], 1.0)
	await _wait(0.5)
	await _shot_to("a3_07_ext_open")
	c.queue_free()
	player.camera.make_current()


## Operation 002 stage A2: presets apply, persist, keep research life, and
## a rough frame-time comparison (software renderer here: relative only).
func _smoke_perf(ok: Callable) -> void:
	var before := GraphicsSettings.preset
	var organisms_high := seabed.organisms.size() + life.organisms().size()
	var results := {}
	var views := [["control", Vector3(0.0, 0.05, 3.3), PI], ["deck", Vector3(0.0, 0.05, Station.LOCK_B + 0.4), PI]]
	deck.set_state([false, true], 1.0)
	for p in ["high", "medium", "low"]:
		GraphicsSettings.preset = p
		GraphicsSettings.apply(get_viewport(), env)
		await set_scenario(scenario, true)
		_apply_decor()
		ok.call(seabed.organisms.size() + life.organisms().size() == organisms_high, "%s: research organisms unchanged (%d)" % [p, seabed.organisms.size() + life.organisms().size()])
		for v in views:
			player.stand()
			player.place(Transform3D(Basis(Vector3.UP, v[2]), v[1]))
			player.set_look(v[2], -0.05)
			await _wait(2.0)
			var t0 := Time.get_ticks_usec()
			var n := 0
			var dc := 0.0
			while Time.get_ticks_usec() - t0 < 4000000:
				await get_tree().process_frame
				n += 1
				dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / n
			results["%s/%s" % [p, v[0]]] = [ms, dc / n]
			print("PERF %-6s %-8s %.1f ms/frame  %.0f draw calls" % [p, v[0], ms, dc / n])
			await _shot_to("a2_%s_%s" % [p, v[0]])
	ok.call(get_viewport().scaling_3d_scale < 0.7 and not env.ssr_enabled and not env.ssao_enabled, "low preset: 67 % render scale, no SSR, no SSAO")
	ok.call(float(results["low/control"][0]) < float(results["high/control"][0]), "low renders faster than high in the control room (%.1f vs %.1f ms)" % [results["low/control"][0], results["high/control"][0]])
	# persistence
	GraphicsSettings.preset = "medium"
	GraphicsSettings.save_settings()
	GraphicsSettings._loaded = false
	GraphicsSettings.preset = "high"
	ok.call(GraphicsSettings.load_settings() == "medium", "preset persists in user://settings.cfg")
	GraphicsSettings.preset = before
	GraphicsSettings.save_settings()
	GraphicsSettings.apply(get_viewport(), env)
	hud.toggle_perf()
	await _wait(0.6)
	ok.call(hud.perf_visible() and hud.perf_text().contains("draw calls"), "F3 overlay: " + hud.perf_text().replace("\n", " / "))
	await _shot_to("a2_f3_overlay")
	hud.toggle_perf()


func _smoke_end(fails: Array[String]) -> void:
	SaveGame.erase(op.save_path)
	op._wipe_journal_photos()
	print("SMOKE %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
	get_tree().quit(0 if fails.is_empty() else 1)


## Operation 001 integration: the shift running in the world.
func _smoke_operation(ok: Callable) -> void:
	ok.call(op.running and op.equipment.ids.size() == 5 and SaveGame.exists(op.save_path), "shift running, five items tracked, autosave written")
	var m0 := op.clock.minutes
	await _wait(1.2)
	ok.call(op.clock.minutes - m0 > 0.15 and RigData.clock_text != "" and motion.game_minutes == op.clock.minutes, "shift clock runs 1:10 and drives the wall clock and consoles (%s)" % op.clock.text())
	op.handle_key(KEY_TAB)
	ok.call(op.panel.kind == "overview" and op.overview_text().contains("Seabed heat exchanger"), "systems overview opens (Tab)")
	op.handle_key(KEY_TAB)
	op.do_action("panel:power")
	ok.call(op.panel.kind == "inspect:power" and player.frozen and op.inspect_text("power", 0).contains("Next delivery window"), "supplemental power inspection panel")
	var t0 := op.clock.minutes
	op.handle_key(KEY_S)
	ok.call(op.clock.minutes - t0 >= 119.0 and float(op.equipment.item("heat_exchanger").wear) == 0.0, "servicing skips game time and restores wear")
	op.handle_key(KEY_O)
	ok.call(float(op.equipment.item("heat_exchanger").due) > 0.0, "replacement ordered from the panel")
	op.handle_key(KEY_D)
	ok.call(not op.power.supply_ok(op.equipment) and RigData.supply_text.begins_with("OFFLINE"), "playtest switch disconnects supplemental power")
	op.handle_key(KEY_D)
	op.handle_key(KEY_E)
	ok.call(not op.panel.is_open() and not player.frozen, "inspection panel closes")
	op.wait_hours(72.0)
	ok.call(op.equipment.item("heat_exchanger").part, "the part is delivered after its window")
	op.equipment.item("scrubber").wear = 99.9
	op.wait_hours(0.5)
	ok.call(op.equipment.is_failed("scrubber") and op.co2 > Operation.CO2_BASE, "scrubber failure lets CO2 rise (%d ppm)" % int(op.co2))
	op.service("scrubber")
	var saved_min := op.clock.minutes
	op.save()
	op.clock.minutes = 0.0
	op.equipment.item("rov").wear = 0.0
	await op.continue_saved()
	ok.call(is_equal_approx(op.clock.minutes, saved_min) and op.equipment.item("heat_exchanger").part and op.running, "continue restores the saved shift")
	op.pause()
	ok.call(not op.running and op.menu.is_open() and op.menu.mode == "pause", "pause menu stops the shift clock")
	op.resume()
	ok.call(op.running and not op.menu.is_open(), "resume")


## Operation 001 stage 2: ROV, tether, sampling, documenting, the journal,
## losing and replacing the ROV, and diving at the shelf site.
func _smoke_research(ok: Callable) -> void:
	if op.site != Scenario.DEEP:
		await op.start_new(Scenario.DEEP)
	op.equipment.item("rov").wear = 0.0
	op.equipment.item("rov_tether").wear = 0.0
	op.do_action("rov_pilot")
	ok.call(op.mode == "rov" and rov.state == RovPilot.State.LAUNCHING and get_viewport().get_camera_3d() == rov.camera, "pilot station launches the ROV, full-screen camera")
	await _wait(6.0)
	ok.call(rov.state == RovPilot.State.OUT and rov.body.visible and not station.rov.visible and op.rov_out, "ROV through the moon pool and in the water")
	op.handle_key(KEY_F)
	op.handle_key(KEY_F)
	ok.call(rov.light_level == 2, "ROV lights: high")
	# fly it out to starboard with real key input
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var p0 := rov.body.global_position
	var w := InputEventKey.new()
	w.physical_keycode = KEY_W
	w.pressed = true
	Input.parse_input_event(w)
	await _wait(3.0)
	w = w.duplicate()
	w.pressed = false
	Input.parse_input_event(w)
	var moved := rov.body.global_position - p0
	ok.call(moved.x > 1.5 and rov.body.global_position.y >= seabed.height(rov.body.global_position.x, rov.body.global_position.z) + 0.3, "W drives the ROV forward, clear of the seabed (moved %.1f m)" % moved.length())
	ok.call(RigData.rov_deployed and RigData.tether_out > 2.0 and op.rov.hud_text("x").contains("TETHER"), "pilot overlay and console telemetry (%.1f m tether)" % RigData.tether_out)
	# hard contact with the seabed wears the ROV
	var w0 := float(op.equipment.item("rov").wear)
	rov._vel = Vector3(0, -2.0, 0)
	rov._hit_cd = 0.0
	rov._constrain(rov.body.global_position, rov.body.global_position + Vector3(0, -1.0, 0))
	ok.call(float(op.equipment.item("rov").wear) > w0, "hard seabed contact wears the ROV")
	# the arm takes a sample
	var g := seabed.height(rov.body.global_position.x, rov.body.global_position.z)
	rov.body.global_position.y = g + 0.42
	op.handle_key(KEY_G)
	await _wait(2.6)
	ok.call(rov.samples.size() == 1, "manipulator takes a sample (%s)" % [rov.samples])
	# document an organism through the ROV camera
	var org := {}
	for o in life.organisms() + seabed.organisms:
		if o.id == "glass_sponge":
			org = o
			break
	if not org.is_empty():
		var tp: Vector3 = org.pos
		rov.body.global_position = tp + Vector3(0, 1.4, 3.5)
		rov._yaw = 0.0
		rov._tilt = -atan2(1.4, 3.5)
		rov._apply_rot()
		await _frames(3)
		op.handle_key(KEY_Q)
		await _wait(0.5)
		var e: Dictionary = op.journal.entries.get("glass_sponge", {})
		ok.call(not e.is_empty() and FileAccess.file_exists(String(e.photo)), "Q documents the glass sponge, photo saved (%s)" % e.get("photo", ""))
		op.handle_key(KEY_J)
		ok.call(op.panel.kind == "journal" and op.journal.count() >= 1, "journal opens with the entry")
		op.handle_key(KEY_J)
	# tether: snag over rock, descend, warning; back up to clear
	rov.body.global_position = Vector3(12.0, seabed.height(12.0, 20.0) + 6.0, 20.0)
	rov.tether.reset(rov.anchor(), rov.body.global_position)
	rov.tether._check_t = 99.0
	rov.tether.update(0.1, rov.body.global_position, true)
	ok.call(rov.tether.snags.size() == 1, "tether check records a snag point over rock")
	rov.body.global_position.y -= 5.0
	await _wait(0.5)
	ok.call(rov.tether.stage >= 1, "descending after the snag: obstruction warning (risk %d %%)" % int(rov.tether.risk * 100.0))
	await _wait(0.4)
	ok.call(op.rov.get_node("TetherCable").visible and (op.rov.get_node("TetherCable") as MeshInstance3D).mesh != null, "tether drawn as a curve")
	# recall: back along the tether, winched up, samples logged
	op.handle_key(KEY_R)
	ok.call(rov.state == RovPilot.State.RETURNING, "R recalls the ROV")
	var t_end := _elapsed + 60.0
	while rov.state != RovPilot.State.STOWED and _elapsed < t_end:
		await _wait(0.5)
	ok.call(rov.state == RovPilot.State.STOWED and op.journal.samples.size() == 1 and rov.tether.snags.is_empty() and not op.rov_out, "ROV back on the cradle, snag cleared, sample logged (%d)" % op.journal.samples.size())
	# losing it: the tether parts
	if op.mode == "rov":
		rov.launch()
	else:
		op.do_action("rov_pilot")
	await _wait(6.0)
	rov.body.global_position = Vector3(10.0, seabed.height(10.0, 18.0) + 4.0, 18.0)
	rov.tether.reset(rov.anchor(), rov.body.global_position)
	rov.tether.snags.append(rov.body.global_position)
	rov.tether.risk = 0.99
	rov.body.global_position.y -= 2.0
	await _wait(0.5)
	ok.call(rov.state == RovPilot.State.LOST and op.equipment.is_failed("rov_tether") and rov.hud_text("x").contains("NO SIGNAL"), "tether parts: ROV lost, feed lost, tether failed")
	op.handle_key(KEY_E)
	ok.call(op.mode == "" and get_viewport().get_camera_3d() == player.camera, "E leaves the pilot view")
	op.do_action("rov_pilot")
	ok.call(op.mode == "" and rov.state == RovPilot.State.LOST, "no launch without a vehicle")
	ok.call(not op.service("rov"), "a lost ROV cannot be serviced")
	op.economy.balance = maxi(op.economy.balance, 100000)   # O002: a new ROV is bought (60,000 cr)
	op.order("rov")
	op.wait_hours((float(op.equipment.item("rov").due) - op.clock.minutes) / 60.0 + 0.5)
	op.install("rov")
	op.service("rov_tether")
	await _frames(2)
	ok.call(rov.state == RovPilot.State.STOWED and station.rov.visible and not op.equipment.is_failed("rov_tether") and not op.equipment.is_failed("rov"), "replacement ROV delivered and installed, tether re-terminated")
	# save / continue keeps the journal and the ROV state
	op.save()
	op.journal = Journal.new()
	await op.continue_saved()
	ok.call(op.journal.count() >= 1 and op.journal.samples.size() == 1 and rov.state == RovPilot.State.STOWED, "journal and ROV state survive save / continue")
	# diving at the 100 m site
	await op.start_new(Scenario.SHELF)
	ok.call(op.journal.count() == 0 and (not DirAccess.dir_exists_absolute(op.journal_dir) or DirAccess.get_files_at(op.journal_dir).is_empty()), "new shift starts an empty journal, photos discarded")
	op.do_action("airlock_cycle")
	ok.call(op.mode == "dive" and get_viewport().get_camera_3d() == diver.camera and diver.global_position.x > 5.0, "diver locks out through the hatch (100 m)")
	var d0 := diver.global_position
	var wk := InputEventKey.new()
	wk.physical_keycode = KEY_W
	wk.pressed = true
	Input.parse_input_event(wk)
	await _wait(2.0)
	wk = wk.duplicate()
	wk.pressed = false
	Input.parse_input_event(wk)
	ok.call(diver.global_position.distance_to(d0) > 1.0, "swimming (%.1f m)" % diver.global_position.distance_to(d0))
	diver.global_position = diver.hatch + Vector3(80, 0, 0)
	await _frames(3)
	ok.call(diver.distance_to_hatch() <= diver.range_m + 0.01, "dive range limit holds")
	diver.global_position = diver.hatch
	op.handle_key(KEY_E)
	ok.call(op.mode == "" and get_viewport().get_camera_3d() == player.camera, "E at the hatch locks back in")


## Operation 001 screenshot tour: menu, panels, power site, ROV, tether,
## overlay, silent running, journal, diving, the trench, the porch floor.
func _shots_op(dir: String, only: String) -> void:
	var snap := func(nm: String) -> void:
		if only != "" and not nm.begins_with(only):
			return
		await _frames(3)
		get_viewport().get_texture().get_image().save_png(dir.path_join(nm + ".png"))
		print("shot ", nm)
	var want := func(prefixes: Array) -> bool:
		if only == "":
			return true
		for p in prefixes:
			if String(p).begins_with(only) or only.begins_with(String(p)):
				return true
		return false
	if want.call(["40"]):
		op.open_main_menu()
		await _wait(0.5)
		await snap.call("40_main_menu")
		op.menu._choose_site()
		await snap.call("40b_main_menu_sites")
		await op.start_new(Scenario.DEEP)
	if want.call(["41", "42", "43", "44", "45", "46", "47"]):
		if op.site != Scenario.DEEP:
			await op.start_new(Scenario.DEEP)
		player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.05, 3.3)))
		player.set_look(PI * 0.5 + 0.2, -0.25)
		op.open_overview()
		await _wait(1.0)
		await snap.call("41_systems_overview")
		op.close_panel()
		op.do_action("panel:rov")
		await _wait(0.3)
		await snap.call("41b_rov_panel")
		op.close_panel()
		# the heat exchanger and its fracture
		_toggle_camera()
		cam.place(Vector3(-8.0, 1.2, -1.5), (PowerSite.EXCHANGER[Scenario.DEEP] as Vector3) + Vector3(0, 0.3, 0))
		await _wait(2.0)
		await snap.call("42_power_site_heat_exchanger_B")
		_toggle_camera()
		# ROV out on the bottom with its camera
		op.pilot()
		await _wait(5.5)
		rov.body.global_position = Vector3(9.0, seabed.height(9.0, 12.0) + 1.4, 12.0)
		rov.tether.reset(rov.anchor(), rov.dock())
		rov.tether.snags.append(Vector3(6.5, seabed.height(6.5, 6.0) + 0.3, 6.0))
		rov._yaw = -PI * 0.6
		rov._tilt = -0.35
		rov._apply_rot()
		rov._set_lights(2)
		rov._draw_cable()
		await _wait(1.5)
		await snap.call("43_rov_pilot_feed_B")
		op.leave_pilot()
		_toggle_camera()
		cam.place(Vector3(13.0, 1.5, 3.0), rov.body.global_position)
		await _wait(1.5)
		await snap.call("44_rov_and_tether_exterior_B")
		_toggle_camera()
		player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.05, 3.3)))
		player.set_look(PI * 0.5 + 0.35, -0.3)
		await _wait(1.0)
		await snap.call("44b_pilot_console_with_rov_feed")
		rov.replace_vehicle()     # screenshots only: straight back on the cradle
		# the biosignature overlay at the dome
		player.sit(station.seats[0].eye, station.seats[0].yaw)
		deck.set_state([false, true], 1.0)   # O002: the deck shutters stand open (verification)
		player.set_look(player.look_angles().x + 0.25, 0.02)
		await _wait(1.0)
		await snap.call("45a_dome_without_overlay_B")
		op.toggle_overlay()
		await _wait(0.9)
		await snap.call("45b_dome_overlay_activating_B")
		await _wait(2.0)
		await snap.call("45c_dome_overlay_online_B")
		op.document(player.camera, "observation dome")
		await _wait(1.0)
		op.set_overlay(false)
		player.stand()
		# silent running, then the journal
		op.toggle_silent()
		player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(0.2, 0.05, 2.6)))
		player.set_look(PI - 0.04, -0.08)
		await _wait(3.0)
		await snap.call("46_silent_running_control")
		op.toggle_silent()
		op.open_journal()
		await _wait(0.5)
		await snap.call("47_journal")
		op.close_panel()
	if want.call(["48"]):
		await op.start_new(Scenario.SHELF)
		await _wait(2.0)
		player.sit(station.seats[0].eye, station.seats[0].yaw)
		deck.set_state([false, true], 1.0)   # O002: the deck shutters stand open (verification)
		player.set_look(player.look_angles().x - 0.3, -0.05)
		op.toggle_overlay()
		await _wait(3.0)
		await snap.call("48a_dome_overlay_A")
		op.set_overlay(false)
		player.stand()
		op.start_dive()
		await _wait(1.0)
		diver.global_position = Vector3(-6.0, seabed.height(-6.0, 12.0) + 1.6, 12.0)
		diver._yaw = PI * 0.75
		diver._pitch = -0.25
		diver._apply()
		await _wait(2.0)
		await snap.call("48b_diving_A")
		diver.global_position = Vector3(8.0, 0.5, 6.0)
		diver._yaw = PI * 0.8
		diver._pitch = -0.05
		diver._apply()
		await _wait(1.5)
		await snap.call("48c_diving_near_hatch_A")
		diver.global_position = diver.hatch
		op.end_dive()
	if want.call(["49"]):
		await op.start_new(Scenario.ABYSSAL)
		await _wait(2.0)
		_toggle_camera()
		cam.place(Vector3(-6.0, -0.6, 10.0), Vector3(-9.0, -2.2, 18.0))
		await _wait(1.5)
		await snap.call("49b_nodule_plain_C")
		cam.place(Vector3(-9.0, 1.0, 1.0), (PowerSite.EXCHANGER[Scenario.ABYSSAL] as Vector3))
		await _wait(1.5)
		await snap.call("49c_heat_exchanger_C")
		_toggle_camera()
	if want.call(["50"]):
		player.place(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.6, 0.05, 1.6)))
		player.set_look(-PI * 0.5, -0.75)
		await _wait(1.0)
		await snap.call("50_trunk_floor_to_porch")
		player.place(Transform3D(Basis(Vector3.UP, PI), Vector3(-0.4, 0.05, 3.6)))
		player.set_look(PI * 0.5 + 0.1, -0.7)
		await _wait(1.0)
		await snap.call("51_rov_desk")


## Operation 001 stage 3: the biosignature overlay, silent running, the
## wildlife's reaction inputs and EMMA.
func _smoke_signs(ok: Callable) -> void:
	await op.start_new(Scenario.DEEP)
	await _wait(1.0)
	ok.call(op.emma.online and op.emma.is_speaking() and op.emma.text_of(op.emma.current.frags).contains("fifteen hundred"), "EMMA greets the new shift (%s)" % (op.emma.text_of(op.emma.current.frags) if op.emma.is_speaking() else "silent"))
	# overlay: only seated at the dome
	op.handle_key(KEY_H)
	ok.call(not op.overlay_on, "overlay refuses unless seated at the dome")
	player.sit(station.seats[0].eye, station.seats[0].yaw)
	deck.set_state([false, true], 1.0)   # O002: the deck shutters stand open (verification)
	var r0 := op.power.overlay
	op.handle_key(KEY_H)
	await _wait(2.5)
	ok.call(op.overlay_on and op._overlay_lv > 0.9 and op.power.overlay < r0 - 1.5, "seated: overlay comes online, draws its reserve (%.1f s left)" % op.power.overlay)
	player.stand()
	await _wait(1.0)
	ok.call(not op.overlay_on and op._overlay_lv < 0.5, "standing up switches the overlay off")
	op.power.overlay = 0.5
	player.sit(station.seats[0].eye, station.seats[0].yaw)
	deck.set_state([false, true], 1.0)   # O002: the deck shutters stand open (verification)
	op.handle_key(KEY_H)
	await _wait(1.0)
	ok.call(not op.overlay_on and op.power.overlay < 1.0, "the overlay stops when its reserve runs out")
	op.power.connected = false
	var empty := op.power.overlay
	await _wait(1.0)
	ok.call(is_equal_approx(op.power.overlay, empty), "no recharge without supplemental power")
	ok.call(not op.emma.online and op.emma.is_speaking() and op.emma.current.frags == ["EMMA_System_Offline"], "EMMA offline without supplemental power: low-power circuit says \"AI assistant offline\"")
	op.equipment.add_wear("scrubber", 100.0)
	await _frames(2)
	ok.call(op.emma.queue.is_empty() or op.emma.current.kind == "offline", "offline EMMA makes no announcements")
	op.service("scrubber")
	op.power.connected = true
	await _wait(1.5)
	ok.call(op.emma.online and op.power.overlay > empty, "power back: EMMA online, overlay recharging")
	player.stand()
	# priorities: a critical message interrupts routine speech
	op.emma.say(["EMMA_Rov_Launching"], 0, "smoke_routine")
	op.emma.say(["EMMA_Word_Warning", "EMMA_Tether_Damaged"], 3, "smoke_critical")
	ok.call(op.emma.is_speaking() and int(op.emma.current.priority) == 3, "EMMA: a critical message interrupts routine information")
	ok.call(not op.emma.say(["EMMA_Tether_Snag"], 1, "smoke_critical_cd") or not op.emma.say(["EMMA_Tether_Snag"], 1, "smoke_critical_cd"), "EMMA: cooldown suppresses repeats")
	# silent running
	var floods_were := director.floods_on
	var lamp_col := station.interior_lights[0].light_color
	ok.call(director.level("silent") == 0.0 and lamp_col.r < lamp_col.b * 3.0, "normal interior lighting before silent running (%s)" % lamp_col)
	op.handle_key(KEY_Z)
	await _wait(2.5)
	ok.call(op.silent and director.silent and not director.floods_on and sound.machinery_db < -10.0 and station.interior_lights[0].light_color.r > station.interior_lights[0].light_color.b * 3.0, "silent running: floods off, red night lighting, machinery throttled")
	ok.call(life.calm > 0.0, "silent running calms the wildlife (%.2f)" % life.calm)
	op.handle_key(KEY_Z)
	await _wait(4.5)
	ok.call(not op.silent and director.floods_on == floods_were and sound.machinery_db == 0.0 and station.interior_lights[0].light_color.is_equal_approx(lamp_col), "silent running ends, floods and normal lighting restored")
	# wildlife reactions: animals move off from the ROV
	var fish: Dictionary = life._solos[0]
	var fp: Vector3 = (fish.n as Node3D).global_position
	life.disturbers = [fp + Vector3(1.0, 0, 0)]
	life.update(0.5, Vector3.ZERO)
	ok.call(not (fish.get("flee", Vector3.ZERO) as Vector3).is_zero_approx() and (fish.flee as Vector3).x < 0.0, "fish move off from the ROV / a diver")


## Screenshot tour (delivery screenshots). Interior positions are world
## coordinates; yaw 0 looks aft (-Z), PI looks forward (+Z).
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	hud.skip_intro()
	hud.toggle_help()
	await _wait(2.0)
	var only: String = _args.get("only", "")
	if only == "assets":
		await _shots_assets(dir)
		get_tree().quit()
		return
	if only == "compare":
		await _shots_compare(dir)
		return
	if only == "" or only.begins_with("4") or only.begins_with("5"):
		await _shots_op(dir, only)
		if only != "":
			get_tree().quit()
			return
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
	for sc in [Scenario.SHELF, Scenario.DEEP, Scenario.ABYSSAL]:
		var key: String = Scenario.get_data(sc).key
		if only != "" and not ("dome_" + key).begins_with(only) and not ("ext_" + key).begins_with(only):
			continue
		await set_scenario(sc)
		await _wait(4.0)
		if camera_mode:
			_toggle_camera()
		player.sit(station.seats[0].eye, station.seats[0].yaw)
		deck.set_state([false, true], 1.0)   # O002: the deck shutters stand open (verification)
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


## Poly Haven asset integration: before / after comparison tour
## (--shots=DIR --only=assets). Fixed viewpoints inside the rig, then the
## dome and the exterior at each site.
func _shots_assets(dir: String) -> void:
	var inside := [
		["a01_control_and_viewport", Vector3(0.2, 0.05, 2.6), PI - 0.04, -0.08],
		["a02_rov_pilot_station", Vector3(0.5, 0.05, 3.7), PI * 0.5 + 0.35, -0.3],
		["a03_wet_lab", Vector3(0.65, 0.05, 2.75), 0.85, -0.22],
		["a04_microscope_bench", Vector3(-0.2, 0.05, 1.35), PI * 0.5 + 0.45, -0.42],
		["a05_living_bunk", Vector3(0.5, 0.05, -0.35), 0.6, -0.2],
		["a06_galley_and_table", Vector3(-0.45, 0.05, -2.45), -2.35, -0.22],
		["a07_engineering", Vector3(0.0, 0.05, -2.55), 0.05, -0.15],
		["a08_switchboard_workbench", Vector3(-0.2, 0.05, -3.0), -0.75, -0.2],
		["a09_wet_porch_rov", Vector3(2.12, 0.05, 1.25), -PI * 0.5 + 0.25, -0.3],
		["a10_trunk_from_lab", Vector3(-0.45, 0.05, 1.55), -PI * 0.5, -0.06],
		["a11_workbench", Vector3(-0.1, 0.05, -3.0), 0.98, -0.6],
		["a12_overhead_services", Vector3(0.0, 0.05, 3.2), 0.0, 0.3],
		["a13_porch_to_door", Vector3(4.4, 0.05, 1.3), PI * 0.5 - 0.2, -0.15],
	]
	var pick: PackedStringArray = String(_args.get("pick", "")).split(",", false)
	var wanted := func(nm: String) -> bool:
		if pick.is_empty():
			return true
		for p in pick:
			if nm.begins_with(p):
				return true
		return false
	for s in inside:
		if not wanted.call(s[0]):
			continue
		player.stand()
		player.place(Transform3D(Basis(Vector3.UP, s[2]), s[1]))
		player.set_look(s[2], s[3])
		await _wait(2.0)
		displays.tick(1.0, player.camera.global_position, true)
		await _frames(3)
		get_viewport().get_texture().get_image().save_png(dir.path_join(s[0] + ".png"))
		print("shot ", s[0])
	var ext := [
		["overview", Vector3(-8.0, 3.6, 13.0), Vector3(0.2, 0.4, 0.8)],
		["seabed", Vector3(3.0, -0.6, 8.5), Vector3(7.0, -2.4, 22.0)],
		["stern", Vector3(6.0, 3.2, -13.0), Vector3(0.0, 0.6, -3.5)],
	]
	for sc in [Scenario.SHELF, Scenario.DEEP, Scenario.ABYSSAL]:
		var key: String = Scenario.get_data(sc).key
		var any: bool = wanted.call("b_dome_" + key) or wanted.call("c_outcrop_" + key)
		for e in ext:
			any = any or wanted.call("c_%s_%s" % [e[0], key])
		if not any:
			continue
		await set_scenario(sc)
		await _wait(3.0)
		if wanted.call("b_dome_" + key):
			player.sit(station.seats[0].eye, station.seats[0].yaw)
			player.set_look(player.look_angles().x + 0.5, 0.06)
			await _wait(2.0)
			get_viewport().get_texture().get_image().save_png(dir.path_join("b_dome_%s.png" % key))
			print("shot dome ", key)
			player.stand()
		_toggle_camera()
		for e in ext:
			if not wanted.call("c_%s_%s" % [e[0], key]):
				continue
			cam.place(e[1], e[2])
			await _wait(2.0)
			get_viewport().get_texture().get_image().save_png(dir.path_join("c_%s_%s.png" % [e[0], key]))
			print("shot ", e[0], " ", key)
		if wanted.call("c_outcrop_" + key) and Seabed.OUTCROPS.has(sc):
			# the scanned outcrop, seen from the rig's side
			var o: Vector3 = Seabed.OUTCROPS[sc][0]
			var p := o + (-o).normalized() * (14.0 * float(Seabed.OUTCROPS[sc][2]) + 8.0)
			p.y = seabed.height(p.x, p.z) + 4.5
			cam.place(p, o + Vector3(0, seabed.height(o.x, o.z) + 1.0, 0))
			cam.lamp.visible = sc != Scenario.SHELF      # beyond daylight: the camera lamp
			var reach := cam.lamp.spot_range
			cam.lamp.spot_range = 40.0
			await _wait(2.0)
			get_viewport().get_texture().get_image().save_png(dir.path_join("c_outcrop_%s.png" % key))
			cam.lamp.visible = false
			cam.lamp.spot_range = reach
			print("shot outcrop ", key)
		_toggle_camera()


## Before / after comparison tour (--shots=DIR --only=compare): the same
## fixed viewpoints in any build - interior compartments, the porch and the
## deck, then per site the dome, the exterior, the seabed, the geology and
## the vehicle up close.
func _shots_compare(dir: String) -> void:
	var pick: PackedStringArray = String(_args.get("pick", "")).split(",", false)
	var wanted := func(nm: String) -> bool:
		if pick.is_empty():
			return true
		for p in pick:
			if nm.begins_with(p):
				return true
		return false
	var save := func(nm: String) -> void:
		await _frames(3)
		get_viewport().get_texture().get_image().save_png(dir.path_join(nm + ".png"))
		print("shot ", nm)
	var inside := [
		["i01_control_and_viewport", Vector3(0.2, 0.05, 2.6), PI - 0.04, -0.08],
		["i02_rov_pilot_station", Vector3(0.5, 0.05, 3.7), PI * 0.5 + 0.35, -0.3],
		["i03_wet_lab", Vector3(0.65, 0.05, 2.75), 0.85, -0.22],
		["i04_lab_bench", Vector3(-0.2, 0.05, 1.35), PI * 0.5 + 0.45, -0.42],
		["i05_living_bunk", Vector3(0.5, 0.05, -0.35), 0.6, -0.2],
		["i06_galley_and_table", Vector3(-0.45, 0.05, -2.45), -2.35, -0.22],
		["i07_living_to_bow", Vector3(0.0, 0.05, -2.2), PI, -0.1],
		["i08_engineering", Vector3(0.0, 0.05, -2.55), 0.05, -0.15],
		["i09_workbench", Vector3(-0.1, 0.05, -3.0), 0.98, -0.6],
		["i10_switchboard", Vector3(-0.2, 0.05, -3.0), -0.75, -0.2],
		["i11_porch_rov", Vector3(2.12, 0.05, 1.25), -PI * 0.5 + 0.25, -0.3],
		["i12_porch_aft_wall", Vector3(3.6, 0.05, 2.4), 0.35, -0.2],
		["i13_porch_to_door", Vector3(4.4, 0.05, 1.3), PI * 0.5 - 0.2, -0.15],
		["i14_overhead_services", Vector3(0.0, 0.05, 3.2), 0.0, 0.3],
		["i15_porch_diver_hatch", Vector3(2.4, 0.05, 1.0), -2.04, -0.12],
	]
	for s in inside:
		if not wanted.call(s[0]):
			continue
		player.stand()
		player.place(Transform3D(Basis(Vector3.UP, s[2]), s[1]))
		player.set_look(s[2], s[3])
		await _wait(2.0)
		displays.tick(1.0, player.camera.global_position, true)
		await save.call(s[0])
	var ext := [
		["e1_overview", Vector3(-8.0, 3.6, 13.0), Vector3(0.2, 0.4, 0.8)],
		["e2_seabed_ahead", Vector3(3.0, -0.6, 8.5), Vector3(7.0, -2.4, 22.0)],
		["e3_wide_port", Vector3(-14.0, 6.0, 2.0), Vector3(-30.0, -2.0, 20.0)],
		["e4_wide_aft", Vector3(4.0, 6.0, -12.0), Vector3(8.0, -2.0, -34.0)],
		["v1_bow", Vector3(-2.6, 1.3, 11.5), Vector3(0.0, 0.85, 5.8)],
		["v2_porch_side", Vector3(10.5, 2.2, -3.5), Vector3(2.8, 0.3, 1.0)],
		["v3_stern", Vector3(6.0, 3.2, -13.0), Vector3(0.0, 0.6, -3.5)],
		["v4_rov_cradle", Vector3(6.6, -0.8, 4.4), Vector3(3.5, -1.2, 1.6)],
		["v5_hull_detail", Vector3(-4.6, 1.4, -1.0), Vector3(-1.5, 0.9, 1.5)],
	]
	for sc in [Scenario.SHELF, Scenario.DEEP, Scenario.ABYSSAL]:
		var key: String = Scenario.get_data(sc).key
		var site_wanted := pick.is_empty()
		for p in pick:
			site_wanted = site_wanted or p.begins_with(key) or p.begins_with("d_" + key)
		if not site_wanted:
			continue
		await set_scenario(sc)
		await _wait(3.0)
		if wanted.call("d_" + key):
			player.sit(station.seats[0].eye, station.seats[0].yaw)
			player.set_look(player.look_angles().x + 0.5, 0.06)
			await _wait(2.0)
			await save.call("d_%s_dome" % key)
		player.stand()
		_toggle_camera()
		for e in ext:
			if sc != Scenario.DEEP and String(e[0]).begins_with("v") and e[0] != "v1_bow":
				continue
			if not wanted.call("%s_%s" % [key, e[0]]):
				continue
			var p: Vector3 = e[1]
			var t: Vector3 = e[2]
			if String(e[0]).begins_with("e3") or String(e[0]).begins_with("e4"):
				p.y = seabed.height(p.x, p.z) + 4.0
				t.y = seabed.height(t.x, t.z)
			cam.place(p, t)
			cam.lamp.visible = sc != Scenario.SHELF
			var reach: float = cam.lamp.spot_range
			cam.lamp.spot_range = 40.0
			await _wait(2.0)
			await save.call("%s_%s" % [key, e[0]])
			cam.lamp.spot_range = reach
		# a fixed close view of new ground (consolidated baseline set pieces)
		var form: Array = {Scenario.SHELF: [Vector3(-15.0, 3.0, 4.0), Vector3(-6.0, 0.5, 13.0)], Scenario.DEEP: [Vector3(9.8, 2.2, -1.2), Vector3(13.7, 1.0, -5.1)], Scenario.ABYSSAL: [Vector3(-15.5, 3.5, 6.5), Vector3(-25.5, 2.5, 4.4)]}[sc]
		if wanted.call("%s_e5" % key):
			var fp: Vector3 = form[0]
			var ft: Vector3 = form[1]
			fp.y += seabed.height(fp.x, fp.z)
			ft.y += seabed.height(ft.x, ft.z)
			cam.place(fp, ft)
			cam.lamp.visible = sc != Scenario.SHELF
			var reach3: float = cam.lamp.spot_range
			cam.lamp.spot_range = 40.0
			await _wait(2.0)
			await save.call("%s_e5_formation" % key)
			cam.lamp.spot_range = reach3
		# the site's geology: each feature from 7 m, camera lamp on
		var feats: Array = Geology.SITES[sc].features
		for fi in feats.size():
			var f: Dictionary = feats[fi]
			if f.id == "shimmer" or f.id == "seep_vent" or not wanted.call("%s_g%d" % [key, fi]):
				continue
			var at := Vector3(f.pos.x, 0.0, f.pos.y)
			at.y = seabed.height(at.x, at.z) + 0.6
			var back := Vector3(-at.x, 0, -at.z).normalized()
			var p := at + back * 7.0
			p.y = maxf(seabed.height(p.x, p.z), at.y) + 3.0
			cam.place(p, at)
			cam.lamp.visible = sc != Scenario.SHELF
			var reach2: float = cam.lamp.spot_range
			cam.lamp.spot_range = 30.0
			await _wait(1.5)
			await save.call("%s_g%d_%s" % [key, fi, f.id])
			cam.lamp.spot_range = reach2
		cam.lamp.visible = false
		_toggle_camera()
	get_tree().quit()
