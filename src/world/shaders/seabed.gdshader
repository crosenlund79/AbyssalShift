// Abyssal Shift: sea floor. Fine grey-beige sediment with ripples, burrow
// pocks and darker patches; steep slopes turn to rock.
// Scanned ground (Poly Haven CC0, chosen per site by Seabed): the sediment /
// gravel map, a talus band at the foot of slopes and a rock face on them add
// structure, normal and roughness; the site palette keeps the colour.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 mud : source_color = vec3(0.42, 0.39, 0.33);
uniform vec3 mud_dark : source_color = vec3(0.25, 0.24, 0.21);
uniform vec3 rock : source_color = vec3(0.30, 0.29, 0.28);
uniform float caustics = 0.0;
uniform float ripples = 0.35;
uniform float use_textures = 0.0;
uniform sampler2D ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D talus_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D talus_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground_scale = 0.5;     // repeats per metre
uniform float talus_scale = 0.55;
uniform float rock_scale = 0.35;
uniform float ground_amount = 1.0;    // strength of the scanned structure
uniform float hue_keep = 0.2;
// consolidated baseline: a second ground scan in large irregular patches
// (exposed bedrock, gravel) and a stain around a point (hydrothermal oxides)
uniform sampler2D patch_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patch_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float patch_amount = 0.0;
uniform float patch_scale = 0.3;
uniform float patch_freq = 0.05;
uniform vec3 patch_tint : source_color = vec3(1.0);
uniform vec2 stain_center = vec2(0.0);
uniform float stain_radius = 0.0;
uniform vec3 stain_color : source_color = vec3(0.45, 0.28, 0.12);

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

float lum(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// relative structure of a scan: brightness against its own mean, a little hue
vec3 detail_of(vec3 t, vec3 avg) {
	return clamp(mix(vec3(lum(t) / max(lum(avg), 0.02)), t / max(avg, vec3(0.02)), hue_keep), vec3(0.0), vec3(2.5));
}

vec3 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}

vec3 tri_n(sampler2D t, vec3 p, vec3 w, vec3 n) {
	vec2 tx = texture(t, p.zy).rg * 2.0 - 1.0;
	vec2 ty = texture(t, p.xz).rg * 2.0 - 1.0;
	vec2 tz = texture(t, p.xy).rg * 2.0 - 1.0;
	return normalize(vec3(0.0, tx.y, tx.x) * w.x + vec3(ty.x, 0.0, ty.y) * w.y + vec3(tz.x, tz.y, 0.0) * w.z + n);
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
	float rough = 0.95;
	float ao = 1.0 - 0.35 * pock;
	if (use_textures > 0.5) {
		// sediment / gravel: two scales against visible tiling
		vec2 gp = p * ground_scale;
		vec2 gp2 = vec2(gp.y, -gp.x) * 0.29 + 0.37;
		vec3 g = mix(texture(ground_albedo, gp).rgb, texture(ground_albedo, gp2).rgb, 0.35);
		vec3 garm = texture(ground_arm, gp).rgb;
		vec3 gd = detail_of(g, textureLod(ground_albedo, vec2(0.5), 12.0).rgb);
		c *= mix(vec3(1.0), gd, ground_amount);
		rough = clamp(0.75 + 0.3 * garm.g, 0.6, 1.0);
		ao *= mix(1.0, garm.r, ground_amount);
		// talus: broken rock collecting at the foot of slopes
		vec3 w = pow(abs(v_wn), vec3(4.0));
		w /= dot(w, vec3(1.0));
		float talus = smoothstep(0.88, 0.75, v_wn.y) * (1.0 - slope) * smoothstep(0.35, 0.6, big + mid * 0.3);
		vec3 tal = tri(talus_albedo, v_world * talus_scale, w);
		vec3 td = detail_of(tal, textureLod(talus_albedo, vec2(0.5), 12.0).rgb);
		c = mix(c, to_linear(rock) * 1.2 * td, talus);
		// rock face on the slopes
		vec3 rk = tri(rock_albedo, v_world * rock_scale, w);
		vec3 rd = detail_of(rk, textureLod(rock_albedo, vec2(0.5), 12.0).rgb);
		r = to_linear(rock) * (0.75 + 0.4 * fbm(v_world.xy * 0.5 + v_world.zy * 0.5)) * rd;
		vec2 gn = texture(ground_normal, gp).rg * 2.0 - 1.0;
		// patches of the second scan where the large-scale noise peaks
		float pm = 0.0;
		if (patch_amount > 0.0) {
			pm = smoothstep(0.52, 0.62, fbm(p * patch_freq + 7.3) + mid * 0.08) * patch_amount;
			vec2 pp = p * patch_scale;
			vec3 pa = texture(patch_albedo, pp).rgb;
			vec3 pd = detail_of(pa, textureLod(patch_albedo, vec2(0.5), 12.0).rgb);
			c = mix(c, to_linear(patch_tint) * pd * (0.85 + 0.3 * mid), pm);
			gn = mix(gn, texture(patch_normal, pp).rg * 2.0 - 1.0, pm);
		}
		if (stain_radius > 0.0) {
			float sd = length(p - stain_center) / stain_radius;
			float st = (1.0 - smoothstep(0.35, 1.0, sd)) * smoothstep(0.35, 0.65, fbm(p * 0.35 + 3.1));
			c = mix(c, to_linear(stain_color) * (0.7 + 0.6 * mid), st * 0.75);
		}
		vec3 n_ground = normalize(vec3(gn.x * ground_amount, 1.0, gn.y * ground_amount));
		vec3 n_ground_w = normalize(v_wn + n_ground - vec3(0.0, 1.0, 0.0));
		vec3 wn = n_ground_w;
		wn = normalize(mix(wn, tri_n(talus_normal, v_world * talus_scale, w, v_wn), talus));
		wn = normalize(mix(wn, tri_n(rock_normal, v_world * rock_scale, w, v_wn), slope));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	}
	c = mix(c, r, slope);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.2;
	AO = ao;
}
