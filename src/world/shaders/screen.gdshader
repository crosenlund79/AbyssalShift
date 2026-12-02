// Abyssal Shift: CRT monitor faces. mode 0 sonar sweep, 1 waveforms,
// 2 data columns, 3 camera feed (feed texture), 4 status / depth readout.
// power 0..1 (blackout: dims and flickers), phosphor colour per screen.
shader_type spatial;
render_mode unshaded, cull_back;

uniform int mode = 0;
uniform vec3 phosphor : source_color = vec3(0.35, 1.0, 0.55);
uniform sampler2D feed : source_color, filter_linear;
uniform float seed = 0.0;
instance uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 cc = uv - 0.5;
	uv = 0.5 + cc * (1.0 + 0.06 * dot(cc, cc));          // tube bulge
	float t = TIME + seed * 17.0;
	vec3 col = vec3(0.0);
	float v = 0.0;
	if (mode == 0) {
		vec2 p = (uv - 0.5) * vec2(1.33, 1.0) * 2.0;
		float r = length(p);
		float a = atan(p.y, p.x);
		float sweep = fract((a / 6.2831853) - t * 0.12);
		v = pow(1.0 - sweep, 18.0) * step(r, 0.95);
		v += (step(0.985, fract(r * 4.0)) + step(0.995, fract(a / 6.2831853 * 12.0))) * 0.25 * step(r, 0.95);
		float blip = step(0.9, hash(floor(p * 18.0) + floor(t * 0.12))) * step(r, 0.9) * pow(1.0 - sweep, 3.0);
		v += blip * 0.8;
		col = phosphor * v;
	} else if (mode == 1) {
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float y = 0.22 + fi * 0.28;
			float w = sin(uv.x * (14.0 + fi * 9.0) + t * (2.0 + fi)) * 0.06 + sin(uv.x * 51.0 - t * 4.0) * 0.015 * (fi + 1.0);
			v += smoothstep(0.012, 0.0, abs(uv.y - y - w));
		}
		v += step(0.98, fract(uv.x * 10.0)) * 0.15 + step(0.98, fract(uv.y * 8.0)) * 0.15;
		col = phosphor * v;
	} else if (mode == 2) {
		vec2 g = floor(uv * vec2(38.0, 22.0));
		float row_scroll = floor(t * 3.0);
		float ch = hash(vec2(g.x, g.y + row_scroll));
		float gap = step(0.25, hash(vec2(floor(g.x / 6.0), g.y + row_scroll)));
		vec2 f = fract(uv * vec2(38.0, 22.0));
		float glyph = step(0.3, ch) * step(0.15, f.x) * step(f.x, 0.8) * step(0.2, f.y) * step(f.y, 0.8);
		glyph *= step(0.5, hash(g + floor(f * 3.0) + row_scroll));
		v = glyph * gap;
		v += step(g.y, 1.0) * 0.6;
		col = phosphor * v;
	} else if (mode == 3) {
		vec3 tex = texture(feed, uv).rgb;
		float lum = dot(tex, vec3(0.3, 0.59, 0.11));
		col = mix(vec3(lum), tex, 0.35) * 1.6 + vec3(0.02, 0.03, 0.03);
		col += (hash(uv * 300.0 + t) - 0.5) * 0.06;
	} else {
		float bars = 0.0;
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			float x0 = 0.1 + fi * 0.14;
			float h = 0.35 + 0.3 * sin(t * 0.3 + fi * 1.7) * 0.5 + 0.2 * hash(vec2(fi, floor(t * 0.5)));
			bars += step(x0, uv.x) * step(uv.x, x0 + 0.08) * step(0.15, uv.y) * step(uv.y, 0.15 + h);
		}
		float frame = step(0.97, max(abs(uv.x - 0.5), abs(uv.y - 0.5)) * 2.0);
		v = bars * 0.8 + frame * 0.5;
		col = mix(phosphor, vec3(1.0, 0.6, 0.15), step(0.6, uv.y)) * v;
	}
	float scan = 0.82 + 0.18 * sin(uv.y * 520.0);
	float vign = smoothstep(0.75, 0.35, length(cc));
	float flick = 0.97 + 0.03 * sin(t * 61.0);
	float out_of = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec3 base = phosphor * 0.04;
	vec3 c = (col + base) * scan * vign * flick * out_of;
	float pw = power;
	if (pw < 0.99) {
		c *= pw * (0.7 + 0.3 * step(0.4, hash(vec2(floor(t * 14.0), seed))));
	}
	ALBEDO = vec3(0.0);
	EMISSION = c * 2.2;
}
