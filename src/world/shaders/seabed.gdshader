// Abyssal Shift: sea floor. Fine grey-beige sediment with ripples, burrow
// pocks and darker patches; steep slopes turn to rock.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 mud : source_color = vec3(0.42, 0.39, 0.33);
uniform vec3 mud_dark : source_color = vec3(0.25, 0.24, 0.21);
uniform vec3 rock : source_color = vec3(0.30, 0.29, 0.28);
uniform float caustics = 0.0;
uniform float ripples = 0.35;

varying vec3 v_world;
varying vec3 v_wn;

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

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * noise2(p);
		p = p * 2.07 + 1.3;
		a *= 0.5;
	}
	return s;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = v_world.xz;
	float big = fbm(p * 0.08);
	float mid = fbm(p * 0.6);
	float fine = noise2(p * 9.0);
	vec3 c = mix(to_linear(mud_dark), to_linear(mud), smoothstep(0.3, 0.7, big));
	c *= 0.85 + 0.25 * mid + 0.08 * (fine - 0.5);
	// current ripples
	float rip = sin(dot(p, vec2(0.8, 0.6)) * 5.0 + mid * 6.0);
	float rip_h = rip * 0.5 + 0.5;
	c *= 1.0 - ripples * 0.25 + ripples * 0.4 * rip_h;
	// sunlight caustics on the shelf (animated, two crossing layers)
	if (caustics > 0.0) {
		vec2 cp = p * 0.55;
		float t = TIME * 0.35;
		float c1 = abs(sin(cp.x * 3.1 + sin(cp.y * 2.3 + t) * 1.7 + t));
		float c2 = abs(sin(cp.y * 2.7 + sin(cp.x * 1.9 - t * 1.2) * 1.9 - t * 0.8));
		float caus = pow(1.0 - min(c1, c2), 6.0);
		c += c * caus * caustics * 1.4 * smoothstep(0.3, 0.9, v_wn.y);
	}
	// burrow pocks and specks of detritus
	vec2 cell = floor(p * 3.0);
	vec2 f = fract(p * 3.0) - 0.5;
	float pock = step(0.93, hash2(cell)) * (1.0 - smoothstep(0.05, 0.14, length(f)));
	c *= 1.0 - 0.5 * pock;
	float speck = step(0.985, hash2(floor(p * 25.0)));
	c = mix(c, to_linear(vec3(0.7, 0.68, 0.6)), speck * 0.4);
	float slope = 1.0 - smoothstep(0.55, 0.8, v_wn.y);
	vec3 r = to_linear(rock) * (0.6 + 0.7 * fbm(v_world.xy * 0.5 + v_world.zy * 0.5));
	c = mix(c, r, slope);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	AO = 1.0 - 0.35 * pock;
}
