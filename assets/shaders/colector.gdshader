// Agua somera. La misma fase alimenta el goteo y las coronas concéntricas.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform vec2 offset;
uniform float phase = 0.0;
uniform float period = 3.75;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec2 p = local.xz + offset;
	float time = mod(phase, period);
	vec2 leak = vec2(p.x + 0.9, mod(p.y+6.0,12.0)-6.0);
	float distance_to_leak = length(leak);
	float r = distance_to_leak - time*.86;
	float rings = sin(42.0*r) * smoothstep(-.55,-.12,r) * (1.0-smoothstep(-.1,.08,r));
	rings *= 1.0-smoothstep(.2,1.34,distance_to_leak);
	float wave = sin(p.y*13.0 + 1.8*TIME + sin(p.x*9.0+TIME)) + .65*sin(24.0*p.x+12.0*p.y-TIME);
	float wave2 = sin(p.y*22.0 + sin(14.0*p.x-TIME) + TIME);
	vec3 n = normalize(vec3(.045*wave,1.0,.05*wave2)+vec3(leak.x,0.,leak.y)*rings*.36);
	NORMAL = normalize(mat3(VIEW_MATRIX)*n);
	float fresnel = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	// El reflejo se alarga al mirar a ras de agua.
	vec3 eye = (INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
	vec2 mirror = p - eye.xz * (2.57/max(.04,eye.y));
	mirror += vec2(wave,wave2)*(.11+.48*fresnel);
	float d = length(vec2(mirror.x*.95, (mod(mirror.y+6.,12.)-6.)*.44));
	float glint = 1.0-smoothstep(.16,1.04,d);
	ALBEDO = vec3(.016,.035,.036) + vec3(.025,.035,.036)*wave*.25;
	EMISSION = vec3(.034,.074,.081)*fresnel + vec3(.57,.32,.114)*(glint*.63+max(rings,0.)*.24);
	ROUGHNESS = .25;
	SPECULAR = .76;
}
