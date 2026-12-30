// El vano se mide en plantas. Los deterioros se anclan al mundo, no a la cámara.
// x = zona, y = daños, z = incendio, w = fase por edificio.
instance uniform vec4 barrio = vec4(0.0);

vec3 fachada_cercana(vec3 original, vec3 wall, vec2 uv, vec3 pos, float dist) {
	if (dist > 148. || barrio.x < .5) return original;
	float z = barrio.x;
	vec2 f = fract(uv);
	vec2 tile = floor(uv);
	float seed = hash(vec3(tile,barrio.w));
	float damage = barrio.y * .16 + barrio.z * .31;
	vec3 paint = vec3(.43,.55,.53);
	if(z==1.) paint=vec3(.68,.38,.24);
	if(z==2.) paint=vec3(.32,.52,.57);
	if(z==3.) paint=vec3(.62,.28,.24);
	if(z==4.) paint=vec3(.55,.34,.22);
	if(z==5.) paint=vec3(.37,.40,.38);
	if(z==6.) paint=vec3(.28,.54,.49);
	if(z==7.) paint=vec3(.76,.60,.38);
	if(z==8.) paint=vec3(.32,.28,.27);
	float wide=value_noise(pos*.86);
	float grain=value_noise(pos*9.0);
	float rain=value_noise(pos*vec3(5.,.38,5.));
	float wear=.46*wide+.32*grain+.22*rain;
	vec3 stone = wall*(.48+.44*wear+.13*rain);
	float low=1.-smoothstep(.26,.28,uv.y);
	stone*=mix(vec3(1.),paint,low+.14*(1.-low));
	float seam=step(.988,f.y)+step(.987,f.x)*.56;
	stone*=1.-seam*.37;
	stone*=1.-.38*smoothstep(.58,.64,rain)*smoothstep(.62,.99,f.y);
	float chips=smoothstep(.68,.717,wear+damage*.086);
	stone=mix(stone,vec3(.061,.043,.034)*(.5+grain),chips);
	// Los incendios nacen en un hueco, se ensanchan hacia el dintel.
	vec2 d=abs(f-.5);
	float fire=step(1.-damage*.62,seed)*smoothstep(.25,.67,f.y);
	stone*=1.-.89*fire*(1.-smoothstep(.13,.38,d.x+.24*(rain-.5)));
	vec2 extent=vec2(.266,.23);
	if(z==5.) extent=vec2(.37,.315);
	float edge=max(d.x-extent.x,d.y-extent.y);
	vec3 c=stone;
	if(edge<.043) c=wall*mix(.16,.58,step(.023,edge));
	if(edge<0.) {
		float panel=hash(vec3(floor(uv*vec2(8.,6.)),barrio.w));
		float intact=step(.17+damage*.38,panel);
		vec3 glass=mix(vec3(.009,.009,.012),vec3(.072,.106,.12)*(.44+f.y*.6),intact);
		// Crujías fabriles con más montantes, carpinterías rotas y tablas.
		float bars=step(.474,abs(fract((f.x-.5)*(z==5.?8.:4.))-.5));
		float crossbar=1.-step(.014,abs(f.y-.591));
		c=mix(glass,wall*.54,max(bars,crossbar)*step(.08,seed));
		if(seed>.63&&seed<.78) {
			float slat=f.y+(seed-.68)*f.x*4.;
			if(abs(slat-.51)<.041||abs(slat-.36)<.028) c=vec3(.172,.108,.067)*(.6+grain);
		}
	}
	if(abs(f.y-.5+extent.y+.037)<.018&&d.x<extent.x+.051)
		c=mix(wall*.22,vec3(.54,.53,.48),step(.49-extent.y-.026,f.y));
	return mix(original,c,1.-smoothstep(86.,148.,dist));
}
