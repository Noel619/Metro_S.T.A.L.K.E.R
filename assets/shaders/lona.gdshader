shader_type spatial;
render_mode unshaded, cull_disabled;

// Pespuntes en el tejido de la mochila, medidos en casillas.
float seam(vec2 p) {
	vec2 d = abs(fract(p) - 0.5);
	float line = 1.0 - smoothstep(0.012, 0.032, d.x);
	float thread = 1.0 - smoothstep(0.22, 0.33, abs(fract(p.y * 7.0) - 0.5));
	return thread * line;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv * vec2(6., 5.);
	vec2 d = abs(fract(p) - 0.5);
	float rim = smoothstep(0.30, 0.51, max(d.x, d.y));
	float stitch = max(seam(p + vec2(.5,0.)), seam(p.yx + vec2(.5,0.)));
	float weave = sin(uv.x * 498.0) * sin(uv.y * 430.0);
	float dirt = fract(sin(dot(floor(uv * 252.), vec2(32.54, 76.61))) * 396.74);
	float age = sin(uv.x*24. + sin(uv.y*16.)) * sin(uv.y*32.);
	vec3 base = mix(vec3(.205,.169,.098),vec3(.127,.115,.068),rim);
	base *= 1.0 + 0.08 * weave + 0.24 * (dirt-.5) + .075 * age;
	base *= 1.0 - .51 * smoothstep(.38,.52,max(abs(uv.x-.5),abs(uv.y-.5)));
	ALBEDO = mix(base, vec3(.47,.35,.19),stitch*.86);
}
