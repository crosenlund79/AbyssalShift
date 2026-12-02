// Abyssal Shift VP002: equipment screen face. The display's viewport texture
// glows through a glossy cover glass that still reflects the room; faint
// pixel structure up close; dims and flickers on UPS power.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D content : source_color, filter_linear_mipmap;
uniform float brightness = 1.6;
uniform float crt = 0.0;
instance uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	if (crt > 0.5) {
		vec2 cc = uv - 0.5;
		uv = 0.5 + cc * (1.0 + 0.05 * dot(cc, cc));
	}
	vec3 c = texture(content, uv).rgb;
	vec2 px = fract(UV * vec2(512.0, 320.0));
	float grid = 0.88 + 0.12 * step(0.15, px.x) * step(0.15, px.y);
	float scan = crt > 0.5 ? 0.85 + 0.15 * sin(UV.y * 900.0) : 1.0;
	float pw = power;
	if (pw < 0.99) {
		pw *= 0.75 + 0.25 * step(0.35, hash(vec2(floor(TIME * 12.0), UV.x * 0.0)));
	}
	ALBEDO = vec3(0.005);
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
	EMISSION = c * brightness * grid * scan * pw;
}
