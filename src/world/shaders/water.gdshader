// Abyssal Shift: moon pool surface (the ocean, at habitat pressure).
// Dark, glossy, slowly heaving, with faint light from the ROV lamps below.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec3 deep : source_color = vec3(0.01, 0.04, 0.05);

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
	VERTEX.y += sin(TIME * 0.7 + VERTEX.x * 2.0) * 0.01 + sin(TIME * 0.9 + VERTEX.z * 2.6) * 0.008;
}

void fragment() {
	vec2 p = v_world.xz * 3.0;
	float t = TIME * 0.35;
	float h1 = noise2(p + vec2(t, t * 0.7));
	float h2 = noise2(p * 1.7 - vec2(t * 0.8, t));
	float dx = dFdx(h1 + h2);
	float dy = dFdy(h1 + h2);
	NORMAL = normalize(NORMAL + (TANGENT * dx + BINORMAL * dy) * 2.5);
	vec3 c = deep;
	float glow = smoothstep(1.2, 0.0, length(v_world.xz - vec2(15.0, 0.0))) * (0.5 + 0.5 * h1);
	ALBEDO = c;
	ROUGHNESS = 0.04;
	SPECULAR = 0.8;
	METALLIC = 0.0;
	EMISSION = vec3(0.05, 0.25, 0.3) * glow * 0.35;
}
