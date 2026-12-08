extends SceneTree
## Renders one studio thumbnail per Poly Haven library asset (models and
## tiling materials) and prints each model's size and components; the
## contact sheet in docs/screenshots/assets/ is assembled from these.
## Development tool (tools/ is not exported). Needs a window (not --headless):
##   godot --path . -s tools/asset_gallery.gd -- --out=<dir> [--info]

const MODELS := ["modular_industrial_pipes_01", "modular_pipes", "modular_electric_cables",
	"modular_airduct_rectangular_01", "modular_airduct_circular_01", "power_box_01",
	"industrial_microscope", "metal_toolbox", "tool_cart", "worn_metal_rack",
	"korean_fire_extinguisher_01", "fire_alarm", "industrial_wall_sconce", "desk_lamp_arm_01",
	"potted_plant_04", "binder_notebook", "metal_office_desk", "coast_rocks_03"]
const MATERIALS := ["metal_plate", "rubber_tiles", "rusty_metal_sheet", "rusty_metal_02",
	"rusty_metal_06", "rusty_metal_grid", "coral_gravel", "rock_ground", "rock_face_03", "gray_rocks"]

var _out := ""
var _info := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		if a == "--info":
			_info = true
	_run.call_deferred()


func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in PropLibrary.meshes(n):
		if mi.mesh == null:
			continue
		var b: AABB = n.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(768, 768)
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.135, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-40), deg_to_rad(35), 0)
	key.light_energy = 1.6
	key.shadow_enabled = true
	world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(deg_to_rad(-15), deg_to_rad(-140), 0)
	fill.light_energy = 0.5
	world.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 35.0
	world.add_child(cam)
	cam.make_current()
	for id in MODELS:
		var n := PropLibrary.instance(id, 1)
		world.add_child(n)
		var b := _bounds(n)
		var c := b.get_center()
		var r := b.size.length() * 0.5
		var dir := Vector3(0.75, 0.55, 1.0).normalized()
		cam.near = r * 0.02
		cam.far = r * 20.0
		cam.look_at_from_position(c + dir * r / tan(deg_to_rad(cam.fov * 0.5)) * 1.05, c)
		print("MODEL %s size %.3f x %.3f x %.3f m  min %s" % [id, b.size.x, b.size.y, b.size.z, b.position])
		if _info:
			for p in PropLibrary.parts(id):
				var pb := PropLibrary.part_aabb(id, p)
				print("   part %s  %.3f x %.3f x %.3f  min %s" % [p, pb.size.x, pb.size.y, pb.size.z, pb.position])
		await _snap("model_" + id)
		n.queue_free()
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 96
	sm.rings = 48
	sphere.mesh = sm
	world.add_child(sphere)
	cam.near = 0.05
	cam.far = 20.0
	cam.look_at_from_position(Vector3(0, 0.25, 1.85), Vector3.ZERO)
	for id in MATERIALS:
		sphere.material_override = PropLibrary.material(id, Vector3(2, 1, 1))
		await _snap("material_" + id)
	quit()


func _snap(nm: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(_out.path_join(nm + ".png"))
