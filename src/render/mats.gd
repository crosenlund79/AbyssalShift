class_name Mats
extends RefCounted
## Shared materials for MeshKit finishes (one ShaderMaterial per finish, the
## part colour travels in the vertex colour).

const FINISHES := {
	"paint": 0, "metal": 1, "chrome": 2, "cast": 3, "rubber": 4, "plastic": 5,
	"fabric": 6, "leather": 7, "wood": 8, "paper": 9, "lamp": 10, "led": 11,
	"alarm": 12, "screen": 13, "label": 14, "glow": 15,
}

static var _cache := {}


static func get_mat(finish: String) -> Material:
	if _cache.has(finish):
		return _cache[finish]
	var m: ShaderMaterial = ShaderMaterial.new()
	if finish == "viewport" or finish == "viewport_edge":
		m.shader = load("res://src/world/shaders/viewport.gdshader")
		m.set_shader_parameter("edge", 1.0 if finish == "viewport_edge" else 0.0)
		m.render_priority = 1
	elif finish == "glass":
		m.shader = load("res://src/world/shaders/glass.gdshader")
		m.set_shader_parameter("base_alpha", 0.1)
		m.set_shader_parameter("fresnel_alpha", 0.45)
	else:
		m.shader = load("res://src/render/shaders/surface.gdshader")
		m.set_shader_parameter("finish", FINISHES.get(finish, 0))
	_cache[finish] = m
	return m
