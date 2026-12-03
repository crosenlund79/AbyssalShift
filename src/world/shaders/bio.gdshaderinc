// Operation 001: the biosignature overlay. Organisms (instance uniform
// bio > 0, which is also their "heat") get a thermal-like highlight, but only
// where they are seen through the bow viewport's glass from inside it: the
// camera inside the viewport sphere and the line of sight leaving through
// its glass hemisphere (+Z). Other views, and anything behind walls, never
// see it: the highlight is part of the dome glass, not of the screen.
global uniform float bio_overlay;   // 0 off .. 1 online (Operation drives it)
global uniform vec4 bio_dome;       // viewport centre xyz, inner radius w
instance uniform float bio = 0.0;

vec3 bio_thermal(float h) {
	h = clamp(h, 0.0, 1.0);
	vec3 c = mix(vec3(0.04, 0.0, 0.3), vec3(0.7, 0.02, 0.55), smoothstep(0.0, 0.35, h));
	c = mix(c, vec3(1.0, 0.42, 0.02), smoothstep(0.35, 0.72, h));
	return mix(c, vec3(1.0, 0.95, 0.6), smoothstep(0.72, 1.0, h));
}

float bio_through_dome(vec3 cam, vec3 frag) {
	vec3 oc = cam - bio_dome.xyz;
	float r2 = bio_dome.w * bio_dome.w;
	if (dot(oc, oc) > r2) {
		return 0.0;
	}
	vec3 d = normalize(frag - cam);
	float b = dot(oc, d);
	float t = -b + sqrt(max(b * b - (dot(oc, oc) - r2), 0.0));
	vec3 e = oc + d * t;
	return smoothstep(0.03, 0.14, e.z / bio_dome.w);
}

// view-space normal and view vector, world-space positions
vec3 bio_emission(vec3 frag_world, vec3 cam_world, vec3 n, vec3 v) {
	if (bio <= 0.0 || bio_overlay <= 0.001) {
		return vec3(0.0);
	}
	float m = bio_through_dome(cam_world, frag_world);
	if (m <= 0.0) {
		return vec3(0.0);
	}
	float facing = clamp(abs(dot(n, v)), 0.0, 1.0);
	float h = bio * (0.45 + 0.55 * facing);        // warm core, cooler edges
	float shimmer = 0.9 + 0.1 * sin(TIME * 6.0 + frag_world.y * 9.0);
	return bio_thermal(h) * (0.5 + 1.1 * (1.0 - facing)) * 1.8 * bio_overlay * m * shimmer;
}
