shader_type canvas_item;
uniform float wet;
uniform float sickness;
void fragment() {
	vec2 d = UV-.5;
	d.x *= 1.42;
	float glass = length(d*vec2(1.,1.27));
	float edge = smoothstep(.37,.59,glass);
	float breath = sin(TIME*2.25 + sin(TIME*.38))*.5+.5;
	float v = wet*(edge*.82 + breath*.19*smoothstep(.04,.45,glass));
	float mist = smoothstep(.28,.43,glass)*(1.-edge);
	COLOR = vec4(mix(vec3(.05,.055,.055),vec3(.63,.74,.75),mist),clamp(v+sickness*.4*edge,0.,.94));
}
