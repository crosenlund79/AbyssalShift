// Abyssal Shift: the glowing part of an imported light fitting (Poly Haven
// models, PropLibrary.lamp). The LightingDirector dims it with the interior
// lights through the same instance uniforms as the MeshKit lamps.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 color : source_color = vec3(1.0, 0.78, 0.55);
uniform float energy = 3.0;
instance uniform float lamp_glow = 1.0;
instance uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	ALBEDO = color * 0.35;
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
	EMISSION = color * tint.rgb * lamp_glow * energy;
}
