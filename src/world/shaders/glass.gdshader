// Abyssal Shift: thick acrylic viewport / dome glass. Mostly clear, a cold
// fresnel sheen, faint scratches and condensation near the base; reflects
// the interior. `cut_*`: a cylinder (the access tube) cut out of the glass.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform vec3 tint : source_color = vec3(0.55, 0.72, 0.75);
uniform float base_alpha = 0.06;
uniform float fresnel_alpha = 0.5;
uniform vec3 cut_a = vec3(0.0, -100.0, 0.0);
uniform vec3 cut_b = vec3(0.0, -100.0, 0.0);
uniform float cut_r = 0.0;

varying vec3 v_world;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (cut_r > 0.0) {
		vec3 ab = cut_b - cut_a;
		float h = clamp(dot(v_world - cut_a, ab) / dot(ab, ab), 0.0, 1.0);
		if (length(v_world - cut_a - ab * h) < cut_r) {
			discard;
		}
	}
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	vec2 s = UV * vec2(40.0, 30.0);
	float scratch = step(0.995, hash2(floor(s * vec2(1.0, 18.0)))) * 0.25;
	ALBEDO = tint * 0.2;
	ROUGHNESS = 0.03 + scratch;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	ALPHA = clamp(base_alpha + fres * fresnel_alpha + scratch * 0.1, 0.0, 0.85);
}
