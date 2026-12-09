shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 team_color : source_color = vec2(0.18, 0.82) vec4(1.0, 1.0);
uniform float glow_energy : hint_range(0.0, 5.0) = 1.0;

void fragment() {
	ALBEDO = vec3(0.08, 0.09, 0.10);
	EMISSION = team_color.rgb * glow_energy;
}
