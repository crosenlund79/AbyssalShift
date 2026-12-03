// Abyssal Shift VP003: thick pressure viewport (200 mm sapphire-PMMA
// laminate). Used on both spherical faces of the bow viewport and on its
// edge. The water behind is seen through a slight refraction offset and a
// faint green-blue thickness tint that deepens at grazing angles (more
// material in the line of sight); the faces add their own fresnel
// reflections, so from inside two layered sheens betray the thickness.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.78, 0.9, 0.88);
uniform float refraction = 0.018;
uniform float base_alpha = 0.12;
uniform float fresnel_alpha = 0.5;
uniform float edge = 0.0;          // 1 = the cut edge of the laminate
// Operation 001: the biosignature overlay lives in the glass (seen from inside)
global uniform float bio_overlay;
global uniform float bio_glass;    // activation shimmer 1 -> 0
global uniform vec4 bio_dome;

varying vec3 v_obj;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	v_obj = VERTEX;
}

void fragment() {
	float nv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - nv, 4.0);
	vec2 off = NORMAL.xy * refraction * (0.4 + 1.6 * (1.0 - nv));
	vec3 behind = textureLod(screen_tex, SCREEN_UV - off, 0.0).rgb;
	vec3 path_tint = mix(vec3(1.0), tint, 0.5 + 0.5 * (1.0 - nv));
	// polishing marks and the laminate's faint internal banding
	float band = 0.5 + 0.5 * sin(v_obj.y * 260.0 + v_obj.x * 40.0);
	float marks = step(0.997, hash2(floor(v_obj.xz * 900.0)));
	vec3 c = behind * path_tint * (0.86 - 0.12 * (1.0 - nv));
	if (edge > 0.5) {
		c = c * tint * (0.45 + 0.1 * band);
	}
	// overlay: a sweeping scan shimmer on activation, then a faint holographic
	// grid at the rim of the glass while it runs (only from inside the dome)
	if (edge < 0.5 && length(CAMERA_POSITION_WORLD - bio_dome.xyz) < bio_dome.w && (bio_overlay > 0.0 || bio_glass > 0.0)) {
		float scan = 0.5 + 0.5 * sin(v_obj.y * 90.0 - TIME * 9.0);
		float sweep = smoothstep(0.0, 0.15, 1.0 - abs(fract(v_obj.y * 0.6 - TIME * 0.9) - 0.5) * 2.0);
		float grid = step(0.94, fract(v_obj.x * 14.0)) + step(0.94, fract(v_obj.y * 14.0));
		float rim = smoothstep(0.55, 0.95, 1.0 - nv);
		vec3 holo = vec3(0.25, 0.85, 0.95);
		c += holo * (bio_glass * (0.18 + 0.25 * scan + 0.5 * sweep) + bio_overlay * (0.025 * scan + 0.05 * grid * rim));
	}
	ALBEDO = vec3(0.0);
	EMISSION = c;
	ROUGHNESS = 0.03 + marks * 0.3;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	ALPHA = clamp(base_alpha + fres * fresnel_alpha + edge * 0.6 + marks * 0.2, 0.0, 0.92);
}
