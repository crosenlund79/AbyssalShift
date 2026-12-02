// Abyssal Shift: exterior camera recorder overlay - grain, slight vignette,
// corner brackets and a blinking record dot area. Drawn over the 3D view.
shader_type canvas_item;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float g = hash(uv * vec2(1920.0, 1080.0) + fract(TIME * 7.0) * 100.0) - 0.5;
	vec2 c = uv - 0.5;
	float vig = smoothstep(0.35, 0.85, length(c * vec2(1.4, 1.0)));
	vec2 e = abs(c) * 2.0;
	float bracket = 0.0;
	if (e.x > 0.9 && e.x < 0.905 && e.y > 0.78 && e.y < 0.9) bracket = 1.0;
	if (e.y > 0.9 && e.y < 0.908 && e.x > 0.82 && e.x < 0.9) bracket = 1.0;
	float scan = step(0.5, fract(uv.y * 270.0 + TIME * 3.0)) * 0.03;
	vec3 col = vec3(0.9, 0.95, 0.9) * bracket;
	float a = clamp(vig * 0.55 + abs(g) * 0.12 + scan + bracket * 0.7, 0.0, 1.0);
	COLOR = vec4(mix(vec3(0.0), col + vec3(g * 0.6), step(0.001, bracket + abs(g))), a);
}
