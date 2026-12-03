// Abyssal Shift: animated sea life. mode 0 fish (tail beat), 1 jellyfish
// (bell pulse, translucent glow), 2 silhouette (slow body wave, near black).
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://src/world/shaders/bio.gdshaderinc"

uniform int mode = 0;
uniform float length_m = 0.3;
uniform float speed = 7.0;
uniform float amount = 0.04;
uniform vec3 glow_tint : source_color = vec3(0.3, 0.7, 1.0);
uniform float shine = 1.0;          // 1 = wet scales; 0 = matte skin, kelp
instance uniform float phase = 0.0;
instance uniform float glow = 0.0;

varying float v_t;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	float ph = phase + float(INSTANCE_ID) * 1.37;
	if (mode == 0) {
		// body along +Z (head at +Z): sideways wave growing towards the tail
		float t = clamp((length_m * 0.5 - VERTEX.z) / length_m, 0.0, 1.0);
		v_t = t;
		VERTEX.x += sin(TIME * speed + ph - t * 4.0) * amount * t * t;
	} else if (mode == 1) {
		float p = sin(TIME * speed + ph);
		float up = clamp(VERTEX.y / 0.3, -1.0, 1.0);
		VERTEX.xz *= 1.0 + 0.12 * p * (1.0 - abs(up));
		VERTEX.y *= 1.0 - 0.08 * p;
		v_t = up;
	} else if (mode == 3) {
		// ray / skate: the wings undulate in a wave running nose to tail
		float t = clamp((length_m * 0.5 - VERTEX.z) / length_m, 0.0, 1.0);
		v_t = t;
		VERTEX.y += sin(TIME * speed + ph - t * 3.5) * amount * pow(abs(VERTEX.x) / (length_m * 0.5), 1.5);
	} else if (mode == 4) {
		// whale / cetacean: the flukes beat up and down
		float t = clamp((length_m * 0.5 - VERTEX.z) / length_m, 0.0, 1.0);
		v_t = t;
		VERTEX.y += sin(TIME * speed + ph - t * 2.5) * amount * t * t;
	} else {
		float t = clamp((length_m * 0.5 - VERTEX.z) / length_m, 0.0, 1.0);
		v_t = t;
		VERTEX.x += sin(TIME * speed + ph - t * 3.0) * amount * (0.2 + t * t);
		VERTEX.y += sin(TIME * speed * 0.7 + ph - t * 2.0) * amount * 0.4 * t;
	}
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb);
	if (mode == 0 || mode == 3 || mode == 4) {
		ALBEDO = c * (0.8 + 0.3 * v_t);
		ROUGHNESS = mix(0.62, 0.35, shine);
		SPECULAR = mix(0.4, 0.7, shine);
		METALLIC = 0.3 * shine;
	} else if (mode == 1) {
		float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
		ALBEDO = c * 0.3;
		EMISSION = to_linear(glow_tint) * (0.15 + glow) * (0.3 + rim);
		ROUGHNESS = 0.2;
	} else {
		ALBEDO = vec3(0.012, 0.014, 0.016);
		ROUGHNESS = 0.6;
		SPECULAR = 0.25;
	}
	EMISSION += bio_emission((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD, NORMAL, VIEW);
}
