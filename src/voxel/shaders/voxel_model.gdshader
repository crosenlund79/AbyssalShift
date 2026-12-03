// Abyssal Shift: sharp voxel models (consoles, furniture, frames, racks).
// Reused from VoxelRacing's voxel_model shader (vertex colour + baked AO,
// emissive kinds, bevel that fades when voxels get small on screen), with
// the edge-aware bevel of VoxelMesher: UV2 = corner + 2 * edge flags.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;
#include "res://src/world/shaders/bio.gdshaderinc"

uniform float bevel = 0.34;
uniform float bevel_width = 0.22;
uniform vec3 lamp_color : source_color = vec3(1.0, 0.82, 0.58);
uniform vec3 alarm_color : source_color = vec3(1.0, 0.07, 0.04);
uniform float grime = 0.18;

instance uniform float lamp_glow = 1.0;
instance uniform float indicator_glow = 1.0;
instance uniform float alarm_glow = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform float glow = 0.0;

varying vec3 v_pos;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float edge_dist(float e) {
	float bits = floor(e * 0.5 + 0.001);
	float f = clamp(e - bits * 2.0, 0.0, 1.0);
	float lo = mod(bits, 2.0);
	float hi = floor(bits * 0.5 + 0.001);
	float d = 1.0;
	if (lo > 0.5) d = min(d, f);
	if (hi > 0.5) d = min(d, 1.0 - f);
	return d;
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb) * tint.rgb;
	float rnd = fract(UV.y) / 0.9;
	float gl = floor(UV.y + 0.001);
	float edge = min(edge_dist(UV2.x), edge_dist(UV2.y));
	float px = length(fwidth(fract(UV2)));
	float show = 1.0 - smoothstep(0.45, 0.9, px);
	float bev = 1.0 - smoothstep(0.0, bevel_width, edge);
	c *= 1.0 - bevel * 0.55 * show * bev;
	c *= 1.0 + 0.16 * show * smoothstep(0.02, bevel_width * 0.6, edge) * (1.0 - smoothstep(bevel_width * 0.6, bevel_width * 1.3, edge));
	// fine grime: worn, handled, lived-in
	float n = vnoise(v_pos * 9.0) * 0.6 + vnoise(v_pos * 37.0) * 0.4;
	c *= 1.0 - grime * (n - 0.3);
	ALBEDO = c;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.6;
	float rough = 0.72 - 0.12 * n;
	float spec = 0.4;
	float metal = 0.0;
	if (gl > 0.5 && gl < 1.5) { rough = 0.22 + 0.15 * n; spec = 0.6; metal = 0.55; }
	if (gl > 1.5) { rough = 0.95; spec = 0.2; }
	ROUGHNESS = mix(rough, rough * 0.7, bev * show);
	SPECULAR = spec;
	METALLIC = metal;
	float kind = UV.x;
	vec3 em = vec3(0.0);
	if (kind > 0.5 && kind < 1.5) {
		em = to_linear(lamp_color) * lamp_glow * 4.0;
	} else if (kind > 1.5 && kind < 2.5) {
		em = c * indicator_glow * 3.0;
	} else if (kind > 2.5) {
		em = to_linear(alarm_color) * alarm_glow * 6.0;
	}
	EMISSION = em;
	EMISSION += bio_emission((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD, NORMAL, VIEW);
}
