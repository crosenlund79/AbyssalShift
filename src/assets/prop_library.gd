class_name PropLibrary
extends RefCounted
## The Poly Haven (CC0) asset library (assets/polyhaven/, catalogued in
## assets/polyhaven/CATALOGUE.md): one entry point for imported models and
## tiling PBR materials, so callers never hardcode file paths.
##   instance(id)            the whole model (a glTF scene), layers set
##   part(id, node)          one component of a modular kit as its own
##                           MeshInstance3D at the origin (shared mesh)
##   material(id, ...)       tiling ORM material (diffuse, normal, AO /
##                           roughness / metalness), optionally triplanar
##   texture(id, map)        one map ("diff", "nor_gl", "arm") of a material
##   lamp(mi, surface, ...)  turn a model's bulb surface into a lamp whose glow
##                           the LightingDirector drives (lamp_glow, tint)
##   retone(n, ...)          lighter / less metallic copies of a model's own
##                           materials, to sit with the painted interior
##   clear()                 drop the caches (on quit)
## Scenes are loaded once and cached. Models are metres, Y up, front +Z
## as Poly Haven ships them (most face +Z or -Y in Blender; see catalogue).

const ROOT := "res://assets/polyhaven"
const RESOLUTIONS := ["1k", "2k", "4k"]

static var _scenes := {}      ## id -> PackedScene
static var _templates := {}   ## id -> instantiated scene (not in the tree), for parts
static var _mats := {}
static var _bulb: Shader
static var _retoned := {}   ## [material, tint, metallic] -> copy


static func model_path(id: String) -> String:
	for r in RESOLUTIONS:
		var p := "%s/models/%s/%s_%s.gltf" % [ROOT, id, id, r]
		if ResourceLoader.exists(p):
			return p
	return ""


static func texture_path(id: String, map: String) -> String:
	for r in RESOLUTIONS:
		var p := "%s/materials/%s/%s_%s_%s.jpg" % [ROOT, id, id, map, r]
		if ResourceLoader.exists(p):
			return p
	return ""


## A map shipped with a model (its textures/ folder), e.g. for a custom shader.
static func model_texture(id: String, map: String) -> Texture2D:
	for r in RESOLUTIONS:
		var p := "%s/models/%s/textures/%s_%s_%s.jpg" % [ROOT, id, id, map, r]
		if ResourceLoader.exists(p):
			return load(p) as Texture2D
	return null


static func has_model(id: String) -> bool:
	return model_path(id) != ""


static func _scene(id: String) -> PackedScene:
	if not _scenes.has(id):
		var p := model_path(id)
		_scenes[id] = load(p) as PackedScene if p != "" else null
		if _scenes[id] == null:
			push_warning("PropLibrary: model '%s' is missing" % id)
	return _scenes[id]


## The whole model under one Node3D (named after the asset).
static func instance(id: String, layer: int = 2, shadows := true) -> Node3D:
	var ps := _scene(id)
	if ps == null:
		var empty := Node3D.new()
		empty.name = id
		return empty
	var n := ps.instantiate() as Node3D
	n.name = id.to_pascal_case()
	set_layers(n, layer, shadows)
	return n


static func _template(id: String) -> Node:
	if not _templates.has(id):
		var ps := _scene(id)
		_templates[id] = ps.instantiate() if ps else null
	return _templates[id]


## Exact node name first, then a prefix (Godot may sanitise "." in names).
static func _find_mesh(n: Node, node_name: String) -> MeshInstance3D:
	if n == null:
		return null
	var all := n.find_children("*", "MeshInstance3D", true, false)
	for mi in all:
		if mi.name == node_name:
			return mi
	for mi in all:
		if String(mi.name).begins_with(node_name.replace(".", "_")):
			return mi
	return null


## Names of a kit's components (its mesh nodes).
static func parts(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var t := _template(id)
	if t:
		for mi in t.find_children("*", "MeshInstance3D", true, false):
			out.append(String(mi.name))
	return out


## One kit component as a new MeshInstance3D at the origin, keeping the
## component's own rotation / scale from the kit (its layout position is
## dropped). The mesh resource is shared, not copied.
static func part(id: String, node_name: String, layer: int = 2, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name.to_pascal_case()
	var t := _template(id)
	var src := _find_mesh(t, node_name) if t else null
	if src == null:
		push_warning("PropLibrary: %s has no part '%s'" % [id, node_name])
		return mi
	mi.mesh = src.mesh
	mi.transform = Transform3D(src.transform.basis, Vector3.ZERO)
	for s in src.get_surface_override_material_count():
		mi.set_surface_override_material(s, src.get_surface_override_material(s))
	set_layers(mi, layer, shadows)
	return mi


## Local bounds of a kit component (after its own rotation / scale).
static func part_aabb(id: String, node_name: String) -> AABB:
	var t := _template(id)
	var src := _find_mesh(t, node_name) if t else null
	if src == null or src.mesh == null:
		return AABB()
	return Transform3D(src.transform.basis, Vector3.ZERO) * src.mesh.get_aabb()


static func set_layers(n: Node, layer: int, shadows := true) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	if n is GeometryInstance3D and not shadows:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		set_layers(c, layer, shadows)


static func meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.find_children("*", "MeshInstance3D", true, false):
		out.append(c)
	return out


static func texture(id: String, map: String) -> Texture2D:
	var p := texture_path(id, map)
	return load(p) as Texture2D if p != "" else null


## Tiling PBR material from a texture set. uv = repeats per metre when
## triplanar (world space if `world`), else a UV multiplier. Cached per
## parameter set, so equal requests share one material.
static func material(id: String, uv := Vector3.ONE, triplanar := false, tint := Color.WHITE, normal_scale := 1.0, world := false) -> ORMMaterial3D:
	var key := "%s|%s|%s|%s|%s|%s" % [id, uv, triplanar, tint, normal_scale, world]
	if _mats.has(key):
		return _mats[key]
	var m := ORMMaterial3D.new()
	m.resource_name = id
	m.albedo_texture = texture(id, "diff")
	m.albedo_color = tint
	m.orm_texture = texture(id, "arm")
	var nt := texture(id, "nor_gl")
	if nt:
		m.normal_enabled = true
		m.normal_texture = nt
		m.normal_scale = normal_scale
	m.uv1_scale = uv
	m.uv1_triplanar = triplanar
	m.uv1_world_triplanar = world
	m.uv1_triplanar_sharpness = 4.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m


## Make surface `surface` of `mi` a lamp: emissive in `color`, scaled by the
## instance uniform lamp_glow (and tinted by `tint`), which LightingDirector
## sets on every node in Station.interior_lamps.
static func lamp(mi: MeshInstance3D, surface: int, color: Color, energy := 3.0) -> void:
	if _bulb == null:
		_bulb = load("res://src/render/shaders/bulb.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _bulb
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("energy", energy)
	mi.set_surface_override_material(surface, m)


## Bounds of one surface of `mi`'s mesh, in `mi`'s local space (e.g. where a
## lamp's bulb sits, to put its light there).
static func surface_bounds(mi: MeshInstance3D, surface: int) -> AABB:
	var v: PackedVector3Array = mi.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
	var b := AABB(v[0], Vector3.ZERO)
	for p in v:
		b = b.expand(p)
	return b


## Index of the surface whose material name contains `fragment` (-1 if none).
static func surface_named(mi: MeshInstance3D, fragment: String) -> int:
	if mi.mesh == null:
		return -1
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s)
		if m and fragment in m.resource_name:
			return s
	return -1


## Override every surface under `n` with a copy of its own material, albedo
## multiplied by `tint` and metalness scaled by `metallic` (copies shared).
static func retone(n: Node, tint: Color, metallic: float) -> void:
	for mi in meshes(n):
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if src == null:
				continue
			var key := [src, tint, metallic]
			if not _retoned.has(key):
				var m := src.duplicate() as BaseMaterial3D
				m.albedo_color *= tint
				m.metallic *= metallic
				_retoned[key] = m
			mi.set_surface_override_material(s, _retoned[key])


## Release the cached scenes, templates and materials.
static func clear() -> void:
	for t in _templates.values():
		if t:
			(t as Node).free()
	_templates.clear()
	_scenes.clear()
	_mats.clear()
	_retoned.clear()
	_bulb = null
