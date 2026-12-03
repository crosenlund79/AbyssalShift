// Abyssal Shift VP002: one physically based surface shader for every
// conventionally modelled part (MeshKit). `finish` selects the material
// response; vertex colour RGB = the part's colour (sRGB), vertex colour A =
// edge factor (bevels / rims) used for worn paint on edges. Detail comes from
// object-space noise, so nothing tiles and no textures are needed.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://src/world/shaders/bio.gdshaderinc"

uniform int finish = 0;
uniform float wear = 0.5;
uniform float grime = 0.5;

instance uniform float lamp_glow = 1.0;
instance uniform float indicator_glow = 1.0;
instance uniform float alarm_glow = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform float glow = 0.0;
// VP004 foliage / soft hanging things: `sway` = reach in metres from the
// object origin (0 = rigid); `wind` xyz = push in object space (m), w = flutter.
instance uniform float sway = 0.0;
instance uniform vec4 wind = vec4(0.0);

varying vec3 v_obj;
varying vec3 v_wn;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.07 + 3.1;
		a *= 0.5;
	}
	return s;
}

void vertex() {
	v_obj = VERTEX;
	if (sway > 0.0) {
		float w = clamp(length(VERTEX) / sway, 0.0, 1.0);
		w *= w;
		float ph = dot(VERTEX, vec3(13.0, 9.0, 17.0));
		vec3 push = wind.xyz * (0.75 + 0.25 * sin(TIME * 1.7 + ph * 0.2));
		vec3 flutter = vec3(sin(TIME * 6.3 + ph), 0.5 * sin(TIME * 4.9 + ph * 1.3), cos(TIME * 5.7 + ph * 0.8)) * wind.w;
		vec3 idle = vec3(sin(TIME * 0.9 + ph * 0.1), 0.0, cos(TIME * 0.7 + ph * 0.1)) * 0.004;
		VERTEX += (push + flutter + idle) * w;
	}
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb) * tint.rgb;
	float edge = COLOR.a;
	float n = fbm(v_obj * 7.0);
	float n2 = vnoise(v_obj * 45.0);
	float rough = 0.5;
	float metal = 0.0;
	float spec = 0.5;
	vec3 em = vec3(0.0);
	if (finish == 0) {            // painted steel
		c *= 1.0 - 0.10 * grime * (n - 0.45);
		float chip = smoothstep(0.62, 0.8, edge * 0.75 + n2 * 0.35 + n * 0.25) * wear;
		float scratch = step(0.93, vnoise(vec3(v_obj.x * 6.0, v_obj.y * 160.0, v_obj.z * 6.0))) * 0.5 * wear;
		vec3 bare = vec3(0.42, 0.42, 0.43) * (0.85 + 0.3 * n2);
		c = mix(c, bare, max(chip, scratch * 0.6));
		rough = mix(0.48 + 0.14 * n, 0.32, chip);
		metal = mix(0.0, 0.85, chip);
		// dust settles on upward faces
		c = mix(c, c * 0.88 + vec3(0.02), smoothstep(0.6, 1.0, v_wn.y) * 0.4 * grime);
	} else if (finish == 1) {     // brushed steel / aluminium
		float streak = vnoise(vec3(UV.x * 400.0, UV.y * 4.0, 0.0));
		c *= 0.9 + 0.15 * streak;
		rough = 0.32 + 0.14 * streak + 0.1 * n;
		metal = 0.8;
	} else if (finish == 2) {     // chrome / polished
		rough = 0.06 + 0.04 * n;
		metal = 1.0;
	} else if (finish == 3) {     // cast / blackened metal
		c *= 0.75 + 0.35 * n;
		rough = 0.62 + 0.2 * n2;
		metal = 0.7;
	} else if (finish == 4) {     // rubber / matte elastomer
		c *= 0.92 + 0.12 * n;
		rough = 0.88;
		spec = 0.3;
	} else if (finish == 5) {     // moulded plastic
		c *= 0.96 + 0.06 * n;
		rough = 0.3 + 0.12 * n;
		spec = 0.5;
	} else if (finish == 6) {     // woven fabric
		vec2 w = UV * 420.0;
		float weave = 0.5 + 0.5 * sin(w.x) * sin(w.y);
		c *= 0.86 + 0.16 * weave + 0.08 * (n - 0.5);
		rough = 0.97;
		spec = 0.25;
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		c += c * rim * 0.35;
	} else if (finish == 7) {     // leather / vinyl upholstery
		float grain = vnoise(v_obj * 160.0);
		c *= 0.9 + 0.12 * grain + 0.1 * (n - 0.5);
		rough = 0.42 + 0.18 * grain + 0.2 * edge;
		spec = 0.45;
	} else if (finish == 8) {     // laminate / wood
		float g = fract(UV.x * 18.0 + fbm(vec3(UV * vec2(2.0, 0.3), 0.0)) * 4.0);
		c *= 0.82 + 0.22 * smoothstep(0.2, 0.8, g);
		rough = 0.42 + 0.1 * n;
		spec = 0.45;
	} else if (finish == 9) {     // paper, card
		c *= 0.95 + 0.07 * n2;
		rough = 0.92;
		spec = 0.2;
	} else if (finish == 10) {    // lamp diffuser (mains lighting)
		em = c * lamp_glow * 3.2;
		c *= 0.6;
		rough = 0.4;
	} else if (finish == 11) {    // indicator LED / lit button
		em = c * indicator_glow * 2.4;
		c *= 0.3;
		rough = 0.25;
	} else if (finish == 12) {    // emergency lamp
		em = c * alarm_glow * 5.0;
		c *= 0.35;
		rough = 0.3;
	} else if (finish == 13) {    // screen glass (off)
		c = vec3(0.01);
		rough = 0.06;
		spec = 0.65;
	} else if (finish == 14) {    // printed label / placard
		rough = 0.65;
		spec = 0.35;
	} else {                      // soft glow (local lamps: `glow`)
		em = c * glow * 3.0;
		c *= 0.5;
		rough = 0.35;
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.03, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = em;
	EMISSION += bio_emission((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD, NORMAL, VIEW);
}
