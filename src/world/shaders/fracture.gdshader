shader_type spatial;
// Operation 001: a narrow geological fracture, faintly hot inside. A thin
// strip laid on the seabed: dark lips, a slim orange core that breathes
// slowly. Unshaded, and it lights nothing around it.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;

uniform vec3 hot : source_color = vec3(1.0, 0.32, 0.06);
uniform float glow = 1.0;

varying float along;

void vertex() {
	along = VERTEX.x + VERTEX.z;
}

void fragment() {
	float u = abs(UV.x * 2.0 - 1.0);          // 0 centre .. 1 lips
	float core = pow(clamp(1.0 - u / 0.38, 0.0, 1.0), 2.2);
	float shimmer = 0.75 + 0.25 * sin(TIME * 1.1 + along * 1.7) * sin(TIME * 0.37 + along * 0.6);
	float ends = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);
	vec3 lip = vec3(0.012, 0.010, 0.009);
	ALBEDO = mix(lip, hot * 1.6 * glow * shimmer, core * ends);
	ALPHA = smoothstep(1.0, 0.7, u);
}
