// Abyssal Shift: sea-floor rock with scanned detail (Poly Haven CC0 maps).
// Triplanar in world space for the smooth-voxel boulders (vertex colour =
// the site's rock colour), or the mesh's own UVs for scanned outcrops
// (coast_rocks_03). The texture contributes structure (relative brightness,
// a little hue, normal, roughness, AO); the site palette keeps the colour.
// Sediment settles on upward faces (fouling).
shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;
#include "res://src/world/shaders/bio.gdshaderinc"

uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float use_uv = 0.0;            // 1: mesh UVs (scans); 0: world triplanar
uniform float scale = 0.45;            // triplanar repeats per metre
uniform vec3 base_color : source_color = vec3(0.3, 0.29, 0.28);
uniform float use_vertex_color = 1.0;
uniform float hue_keep = 0.25;         // how much of the scan's own hue survives
uniform float normal_strength = 1.0;
uniform float fouling = 0.0;
uniform vec3 sediment_color : source_color = vec3(0.38, 0.34, 0.27);

varying vec3 v_world;
varying vec3 v_wn;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float lum(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec2 nxy(vec2 t) {
	return (t * 2.0 - 1.0) * normal_strength;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 base = use_vertex_color > 0.5 ? to_linear(COLOR.rgb) : to_linear(base_color);
	vec3 alb;
	vec3 arm;
	vec3 wn = v_wn;
	if (use_uv > 0.5) {
		alb = texture(rock_albedo, UV).rgb;
		arm = texture(rock_arm, UV).rgb;
		vec2 t = nxy(texture(rock_normal, UV).rg);
		NORMAL_MAP = vec3(t * 0.5 + 0.5, 1.0);
		NORMAL_MAP_DEPTH = 1.0;
	} else {
		vec3 w = pow(abs(v_wn), vec3(4.0));
		w /= dot(w, vec3(1.0));
		vec3 p = v_world * scale;
		alb = texture(rock_albedo, p.zy).rgb * w.x + texture(rock_albedo, p.xz).rgb * w.y + texture(rock_albedo, p.xy).rgb * w.z;
		arm = texture(rock_arm, p.zy).rgb * w.x + texture(rock_arm, p.xz).rgb * w.y + texture(rock_arm, p.xy).rgb * w.z;
		// whiteout-style blend of the three planar normal maps
		vec2 tx = nxy(texture(rock_normal, p.zy).rg);
		vec2 ty = nxy(texture(rock_normal, p.xz).rg);
		vec2 tz = nxy(texture(rock_normal, p.xy).rg);
		wn = normalize(vec3(0.0, tx.y, tx.x) * w.x + vec3(ty.x, 0.0, ty.y) * w.y + vec3(tz.x, tz.y, 0.0) * w.z + v_wn);
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	}
	vec3 avg = textureLod(rock_albedo, vec2(0.5), 12.0).rgb;
	vec3 detail = mix(vec3(lum(alb) / max(lum(avg), 0.02)), alb / max(avg, vec3(0.02)), hue_keep);
	vec3 c = base * clamp(detail, vec3(0.0), vec3(2.5));
	float rough = clamp(arm.g * 1.05 + 0.05, 0.4, 1.0);
	if (fouling > 0.0) {
		float up = smoothstep(0.3, 0.9, wn.y + (lum(alb) - lum(avg)) * 0.8);
		c = mix(c, to_linear(sediment_color) * (0.75 + 0.5 * detail.g), up * fouling);
		rough = mix(rough, 1.0, up * fouling);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	AO = arm.r;
	EMISSION = bio_emission((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD, NORMAL, VIEW);
}
