shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec3 viento;
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = dot(origin.xz, vec2(.34,.19));
	float k = TIME * (1.8 + min(length(viento),8.)*.23) + phase;
	float fold = sin(k - UV.y * 4. + UV.x * 3.) + .26*sin(3.*k+UV.x*8.);
	float free_end = UV.y * UV.y;
	float strength = min(length(viento)*.105,.82);
	vec3 local_wind = transpose(mat3(MODEL_MATRIX)) * viento;
	VERTEX.z += (.024+strength*.09)*sin(UV.x*17.+k*.47)*UV.y;
	VERTEX += free_end * (local_wind * (.029+.013*fold) + vec3(.02*fold, strength*(.15+.05*fold), .09*fold));
}
void fragment() {
	float dust=fract(52.982*fract(dot(floor(UV*160.),vec2(.06711,.00584))));
	ALBEDO=COLOR.rgb*(.64+.16*dust+.2*abs(sin(UV.x*15.+.7))) * (1.-.32*UV.y);
	ROUGHNESS=1.;
}
