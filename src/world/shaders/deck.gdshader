// Abyssal Shift: deck plates (world-space XZ): diamond tread plate panels
// with worn walking paths, or an open grating with a dark void below.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 plate : source_color = vec3(0.46, 0.48, 0.46);
uniform float grating = 0.0;
uniform float panel = 1.0;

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

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
}
