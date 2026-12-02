// Abyssal Shift VP002: what lies beyond the fog - the water column itself.
// Brighter towards the surface where daylight still reaches (100 m), black
// at depth. The volumetric fog does the rest.
shader_type sky;

uniform vec3 top : source_color = vec3(0.0);
uniform vec3 horizon : source_color = vec3(0.0);

void sky() {
	float up = EYEDIR.y;
	vec3 c = mix(horizon * 0.25, horizon, smoothstep(-0.6, 0.0, up));
	c = mix(c, top, smoothstep(0.0, 0.9, up));
	// the bright smear of the sun far above, through 100 m of water
	float sunv = pow(max(dot(EYEDIR, normalize(vec3(0.15, 1.0, 0.1))), 0.0), 12.0);
	c += top * sunv * 1.5;
	COLOR = c;
}
