// Las manchas continúan entre los paños. El yeso queda a la vista bajo la pintura.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec4 pigment : source_color;
uniform bool pane = false;
uniform float daylight = 0.5;
varying vec3 world;
varying vec3 normal_world;
varying vec3 local_pos;

float grain(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

float field(vec2 p) {
	vec2 i = floor(p), u = fract(p);
	u = u*u*(3.0-2.0*u);
	return mix(mix(grain(i),grain(i+vec2(1,0)),u.x),
		mix(grain(i+vec2(0,1)),grain(i+vec2(1,1)),u.x),u.y);
}

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	normal_world = (MODEL_MATRIX*vec4(NORMAL,0.0)).xyz;
	local_pos = VERTEX;
}

void fragment() {
	bool flat_face = abs(normal_world.y)>.8;
	vec2 p = flat_face ? world.xz : vec2(dot(abs(normal_world.xz),world.zx),world.y);
	float fine = field(p*48.0);
	float mid = field(p*9.0);
	float large = field(p*1.42);
	float wear = large * .51 + field(p*4.3)*.25 + mid*.14 + fine*.1;
	float drip = field(p*vec2(14.,.95))*.7 + field(p*vec2(45.,1.5))*.3;
	vec3 ink = pigment.rgb;
	if (pane) {
		vec2 frame = abs(local_pos.zy)/vec2(1.16,.82);
		float frost = smoothstep(.75,1.15,max(frame.x,frame.y)+wear*.38);
		float height = local_pos.y+.82;
		float block = step(height,.37+.6*grain(vec2(floor(p.x*1.83),2.0)));
		vec3 sky = mix(vec3(.26,.33,.40),vec3(.58,.69,.74),height*.6);
		sky *= 1.0 - block*.54;
		sky = mix(sky,vec3(.81,.86,.84),frost*.8) * (.53+.53*wear+.27*drip);
		ALBEDO = sky*.16;
		EMISSION = sky*(.045+daylight*1.23);
	} else {
		float h = mod(world.y+135.0,3.25);
		float stains = smoothstep(.47,.83,drip+large*.24);
		float damage = wear;
		if (!flat_face) {
			float bottom = 1.-smoothstep(0.,.39,h);
			float damp = smoothstep(1.2,3.2,h)*stains;
			damage += .15*bottom+.11*damp;
			ink *= 1.-.39*bottom-.36*damp-.12*stains;
		} else {
			vec2 tile = floor(p*vec2(1.,.5));
			ink *= .83+.27*grain(tile);
		}
		ink *= .72+.43*large+.17*fine;
		ink = mix(ink,vec3(.045,.031,.022),smoothstep(.665,.686,damage)*.68);
		ink = mix(ink,vec3(.275,.225,.165)*(.38+.62*mid),smoothstep(.691,.704,damage));
		ink *= 1.0-.28*smoothstep(.805,.824,damage);
		ALBEDO = ink;
	}
	ROUGHNESS = .94;
}
