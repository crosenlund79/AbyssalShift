// Abyssal Shift: marine snow. Tiny lit flakes, visible only where light
// reaches them; discarded inside the habitat's volumes.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, shadows_disabled;

uniform vec4 vol_a[12];
uniform vec4 vol_b[12];
uniform int vol_count = 0;
uniform vec3 flake : source_color = vec3(0.85, 0.85, 0.8);

varying vec3 v_world;
varying float v_alpha;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
	v_world = MODEL_MATRIX[3].xyz;
	v_alpha = 1.0;
	for (int i = 0; i < 12; i++) {
		if (i >= vol_count) break;
		vec3 a = vol_a[i].xyz;
		vec3 b = vol_b[i].xyz;
		vec3 ab = b - a;
		float h = clamp(dot(v_world - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		if (length(v_world - a - ab * h) < vol_a[i].w) {
			v_alpha = 0.0;
		}
	}
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = (1.0 - smoothstep(0.3, 1.0, d)) * v_alpha * COLOR.a;
	if (a < 0.01) discard;
	ALBEDO = flake * COLOR.rgb;
	ALPHA = a * 0.9;
	ROUGHNESS = 1.0;
}
