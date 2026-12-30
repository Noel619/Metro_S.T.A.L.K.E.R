shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Sombra de contacto sobre la lona, independiente del sol del escenario.
void fragment() {
	float r = length((UV - 0.5) * 2.0);
	ALBEDO = vec3(0.012, 0.009, 0.007);
	ALPHA = (1.0 - smoothstep(0.31, 1.0, r)) * 0.67;
}
