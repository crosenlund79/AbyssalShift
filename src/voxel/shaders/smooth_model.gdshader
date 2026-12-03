// Abyssal Shift: smoothed voxel surfaces (SmoothMesher): pressure vessels,
// cushions, rocks, organic life. Vertex colour = albedo (sRGB), UV.x = kind
// (Vox.K_*). Detail comes from object-space noise so the surface keeps
// texture without textures.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;
#include "res://src/world/shaders/bio.gdshaderinc"

uniform float detail = 1.0;
uniform float fouling = 0.0;      // exterior: sediment dusting on top faces
uniform vec3 sediment_color : source_color = vec3(0.38, 0.34, 0.27);

instance uniform float lamp_glow = 1.0;
instance uniform float indicator_glow = 1.0;
instance uniform float alarm_glow = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform float glow = 0.0;

varying vec3 v_obj;
varying vec3 v_wn;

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

float fbm(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return s;
}

// VP004: sessile life bending in the bottom current (MultiMesh instances get
// their own phase from their position). sway = metres of tip travel at
// sway_h metres above the base; 0 = rigid.
uniform float sway = 0.0;
uniform float sway_h = 1.0;
uniform vec2 current = vec2(0.8, 0.6);

void vertex() {
	v_obj = VERTEX;
	if (sway > 0.0) {
		float h = max(VERTEX.y, 0.0) / sway_h;
		vec3 wp = MODEL_MATRIX[3].xyz;
		float ph = wp.x * 0.37 + wp.z * 0.29;
		float s = 0.6 + 0.4 * sin(TIME * 0.55 + ph) + 0.25 * sin(TIME * 1.7 + ph * 2.3 + VERTEX.y * 3.0);
		vec3 push = vec3(current.x, 0.0, current.y) * s * sway * h * h;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * push;
	}
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb) * tint.rgb;
	float kind = UV.x;
	float n = fbm(v_obj * 6.0);
	float rough = 0.6;
	float metal = 0.0;
	float spec = 0.5;
	vec3 em = vec3(0.0);
	if (kind < 0.5) {            // paint
		c *= 1.0 - 0.12 * detail * (n - 0.5);
		rough = 0.45 + 0.2 * n;
	} else if (kind < 1.5) {     // metal
		c *= 1.0 - 0.2 * detail * (n - 0.5);
		rough = 0.25 + 0.25 * n;
		metal = 0.75;
	} else if (kind < 2.5) {     // rock
		float n2 = fbm(v_obj * 23.0);
		c *= 0.7 + 0.6 * n * detail;
		c *= 0.85 + 0.3 * n2;
		rough = 0.92;
		spec = 0.25;
	} else if (kind < 3.5) {     // organic
		c *= 0.85 + 0.3 * fbm(v_obj * 14.0);
		rough = 0.4;
		spec = 0.45;
	} else if (kind < 4.5) {     // glow
		em = c * (0.25 + glow * 3.5);
		rough = 0.3;
	} else if (kind < 5.5) {     // rubber / fabric
		c *= 0.9 + 0.2 * fbm(v_obj * 30.0);
		rough = 0.95;
		spec = 0.15;
	} else {                     // sediment
		c *= 0.8 + 0.4 * n;
		rough = 1.0;
		spec = 0.1;
	}
	if (fouling > 0.0) {
		float up = smoothstep(0.25, 0.85, v_wn.y + (n - 0.5) * 0.5);
		c = mix(c, to_linear(sediment_color) * (0.8 + 0.4 * n), up * fouling);
		rough = mix(rough, 1.0, up * fouling);
		metal *= 1.0 - up * fouling;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = em;
	EMISSION += bio_emission((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD, NORMAL, VIEW);
}
