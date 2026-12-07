// Abyssal Shift: deck plates (world-space XZ): diamond tread plate panels
// with worn walking paths, or an open grating with a dark void below.
// With textures (Poly Haven CC0, set by Station): rubber floor tiles in the
// living and working spaces forward of `rubber_z` (and inboard of
// `rubber_x`), steel diamond plate elsewhere (engineering, wet porch).
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 plate : source_color = vec3(0.46, 0.48, 0.46);
uniform float grating = 0.0;
uniform float panel = 1.0;
uniform float use_textures = 0.0;
uniform sampler2D rubber_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rubber_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rubber_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plate_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plate_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plate_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rubber_z = -2.8;
uniform float rubber_x = 1.3;
uniform float rubber_scale = 0.5;      // repeats per metre (the scan is 2 m)
uniform float plate_scale = 1.6;
uniform vec3 rubber_tint : source_color = vec3(1.0);
uniform vec3 plate_tint : source_color = vec3(1.0);

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

varying vec3 v_world;
varying vec3 v_wn;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// GL normal map (BC5: x, y only) on a level floor with u = world x, v = world z.
vec3 floor_normal(vec2 t) {
	vec2 xy = t * 2.0 - 1.0;
	float z = sqrt(max(1.0 - dot(xy, xy), 0.0));
	return normalize(vec3(xy.x, z, xy.y));
}

void fragment() {
	vec2 p = v_world.xz;
	vec3 c = to_linear(plate);
	float wear = noise2(p * 1.3) * 0.6 + noise2(p * 7.0) * 0.4;
	vec2 f = fract(p / panel);
	vec2 e = min(f, 1.0 - f) * panel;
	float seam = 1.0 - smoothstep(0.004, 0.012, min(e.x, e.y));
	float rough = 0.5;
	float metal = 0.25;
	if (grating < 0.5) {
		// diamond tread
		vec2 q = p * 14.0;
		vec2 r = vec2(q.x + q.y, q.x - q.y) * 0.7071;
		vec2 g = fract(r) - 0.5;
		float lug = 1.0 - smoothstep(0.1, 0.16, abs(g.x) * 0.35 + abs(g.y));
		lug *= mod(floor(r.x) + floor(r.y), 2.0) < 1.0 ? 1.0 : 0.0;
		float lug2 = 1.0 - smoothstep(0.1, 0.16, abs(g.y) * 0.35 + abs(g.x));
		lug2 *= mod(floor(r.x) + floor(r.y), 2.0) >= 1.0 ? 1.0 : 0.0;
		float l = max(lug, lug2);
		c *= 0.85 + 0.3 * l;
		c *= 0.8 + 0.4 * wear;
		rough = mix(0.55, 0.3, l) + 0.15 * (1.0 - wear);
	} else {
		vec2 q = fract(p * vec2(30.0, 6.0));
		float bar = step(0.75, q.x) + step(0.85, q.y);
		bar = clamp(bar, 0.0, 1.0);
		c = mix(c * 0.03, c * (0.85 + 0.3 * wear), bar);
		rough = mix(1.0, 0.45, bar);
		metal = bar * 0.7;
	}
	c *= 1.0 - seam * 0.6;
	float ao = 1.0;
	if (use_textures > 0.5 && grating < 0.5) {
		bool rubber = v_world.z > rubber_z && v_world.x < rubber_x;
		vec2 uv = p * (rubber ? rubber_scale : plate_scale);
		vec3 alb = rubber ? texture(rubber_albedo, uv).rgb * rubber_tint : texture(plate_albedo, uv).rgb * plate_tint;
		vec3 arm = rubber ? texture(rubber_arm, uv).rgb : texture(plate_arm, uv).rgb;
		vec2 nt = rubber ? texture(rubber_normal, uv).rg : texture(plate_normal, uv).rg;
		// walking paths: slightly polished, a little lighter
		float path = (0.85 + 0.3 * wear);
		c = alb * path * (1.0 - (rubber ? 0.0 : seam * 0.5));
		rough = clamp(arm.g * (rubber ? 1.0 : 0.9 + 0.2 * wear), 0.05, 1.0);
		metal = rubber ? 0.0 : arm.b;
		ao = arm.r;
		float up = smoothstep(0.7, 0.95, v_wn.y);
		vec3 wn = normalize(mix(v_wn, floor_normal(nt), up));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	AO = ao;
}
