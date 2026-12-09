shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// PRD §7.6: ONE material for both teams; only team_color changes at runtime.
// The mesh carries two vertex masks: R = glow strip, G = quilted under-suit.
uniform vec4 team_color : source_color = vec4(0.18, 0.82, 1.0, 1.0);
uniform float glow_energy : hint_range(0.0, 8.0) = 3.0;

varying vec4 masks;

void vertex() {
	masks = COLOR;
}

void fragment() {
	ALBEDO = mix(vec3(0.012, 0.013, 0.016), vec3(0.030, 0.033, 0.038), masks.g);
	METALLIC = 0.55;
	ROUGHNESS = 0.48;
	EMISSION = team_color.rgb * masks.r * glow_energy;
}
