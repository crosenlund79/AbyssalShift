// Abyssal Shift: pressure-hull skins (procedural meshes, UV in metres).
// Painted plate panels with seams, rivet rows, worn edges and grime; the
// exterior variant adds rust bleed, biofouling and a sediment dusting on
// upward faces.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 paint : source_color = vec3(0.78, 0.74, 0.64);
uniform vec3 paint_b : source_color = vec3(0.70, 0.67, 0.58);
uniform vec2 panel = vec2(1.2, 1.5);
uniform float seam_width = 0.012;
uniform float exterior = 0.0;
uniform float stripe = 0.0;            // hazard stripe band (v range) on/off
uniform vec2 stripe_v = vec2(0.0, 0.0);
uniform float roughness_base = 0.55;
uniform float metal_amount = 0.0;
uniform vec3 lower_paint : source_color = vec3(0.36, 0.42, 0.38);
uniform float split_y = -100.0;
// clip: tube skins that start inside a vertical module (the node) are cut
// away inside its volume (centre xz, radius, below height)
uniform vec2 clip_c = vec2(0.0);
uniform float clip_r = 0.0;
uniform float clip_y = 0.0;
// clip box: an opening cut through skins where a passage joins two hulls
uniform vec3 box_min = vec3(0.0);
uniform vec3 box_max = vec3(0.0);
// exterior: rust colour from a scanned texture (Poly Haven rusty_metal_06)
uniform sampler2D rust_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float use_rust_texture = 0.0;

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

float fbm2(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * noise2(p);
		p *= 2.1;
		a *= 0.5;
	}
	return s;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (clip_r > 0.0 && length(v_world.xz - clip_c) < clip_r && v_world.y < clip_y) {
		discard;
	}
	if (all(greaterThan(v_world, box_min)) && all(lessThan(v_world, box_max)) && box_max.x > box_min.x) {
		discard;
	}
	vec2 uv = UV / panel;
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float pid = hash2(cell);
	vec3 c = to_linear(mix(paint, paint_b, step(0.6, pid) * 0.6));
	if (v_world.y < split_y) {
		c = to_linear(lower_paint);
	}
	float band = 1.0 - smoothstep(0.0, 0.03, abs(v_world.y - split_y));
	c *= 0.95 + 0.1 * pid;
	vec2 fw = fwidth(uv);
	vec2 sw = seam_width / panel;
	vec2 e = min(f, 1.0 - f);
	float seam = 1.0 - smoothstep(0.0, sw.x + fw.x, e.x) * smoothstep(0.0, sw.y + fw.y, e.y);
	// rivet rows just inside the seams
	vec2 rp = UV / 0.12;
	vec2 rf = fract(rp) - 0.5;
	float near_seam_u = 1.0 - smoothstep(0.03, 0.05, abs(e.x * panel.x - 0.05));
	float near_seam_v = 1.0 - smoothstep(0.03, 0.05, abs(e.y * panel.y - 0.05));
	float rivet = (1.0 - smoothstep(0.12, 0.22, length(rf))) * max(near_seam_u, near_seam_v);
	float g = fbm2(UV * 1.7 + pid * 7.0);
	float g2 = fbm2(UV * 9.0);
	c *= 1.0 - 0.18 * (g - 0.4) - 0.08 * (g2 - 0.5);
	c *= 1.0 - 0.55 * seam;
	c = mix(c, to_linear(vec3(0.1, 0.1, 0.1)), band * 0.8);
	c *= 1.0 + 0.12 * rivet;
	if (stripe > 0.5 && UV.y > stripe_v.x && UV.y < stripe_v.y) {
		float s = step(0.5, fract((UV.x + UV.y) * 2.5));
		c = mix(to_linear(vec3(0.85, 0.62, 0.08)), to_linear(vec3(0.06, 0.06, 0.05)), s) * (0.9 + 0.2 * g2);
	}
	float rough = roughness_base + 0.2 * (g2 - 0.5);
	float metal = metal_amount;
	if (exterior > 0.5) {
		// rust bleeding down from seams and rivets
		float bleed = smoothstep(0.55, 0.8, fbm2(vec2(UV.x * 6.0, UV.y * 0.8) + 3.0)) * (0.4 + 0.6 * seam);
		vec3 rust = to_linear(vec3(0.36, 0.2, 0.1)) * (0.7 + 0.6 * g2);
		if (use_rust_texture > 0.5) {
			// the scan's rusty parts (saturated orange), not its white paint
			vec3 rt = texture(rust_albedo, UV * vec2(0.6, 0.35)).rgb;
			float rm = clamp((rt.r - rt.b) * 5.0, 0.0, 1.0);
			rust = mix(rust, rt * 0.75, rm);
			bleed *= 0.55 + 0.6 * rm;
		}
		c = mix(c, rust, clamp(bleed + seam * 0.4, 0.0, 1.0) * 0.6);
		// biofouling / sediment on top
		float up = smoothstep(0.1, 0.8, v_wn.y + (g - 0.5) * 0.6);
		vec3 sed = to_linear(vec3(0.42, 0.38, 0.3)) * (0.75 + 0.5 * g2);
		c = mix(c, sed, up * 0.85);
		float spots = smoothstep(0.62, 0.75, fbm2(UV * 4.0 + 11.0));
		c = mix(c, to_linear(vec3(0.25, 0.27, 0.2)), spots * 0.5);
		rough = mix(rough, 0.95, up);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough + seam * 0.2, 0.05, 1.0);
	METALLIC = metal * (1.0 - seam);
	SPECULAR = 0.45;
	AO = 1.0 - seam * 0.6;
}
