shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float a=atan(p.y,p.x);
 float t=fract(TIME*.64);
 float shape=r+.075*sin(a*7.)+.065*sin(a*11.+1.8)+.1*sin(a*3.+.4);
 float ring=1.-smoothstep(.004,.023,abs(r-t*.78));
 float wave=sin(18.*p.y+3.*sin(11.*p.x+TIME*.35));
 vec3 sky=mix(vec3(.009,.015,.018),vec3(.08,.095,.099),smoothstep(.58,.86,abs(p.x+.27*sin(p.y*4.)+.05*wave)));
 ALBEDO=vec3(.013,.019,.021);
 EMISSION=vec3(.065,.095,.113)*ring*(1.-t)*1.56+sky*.42;
 ROUGHNESS=.29;
 SPECULAR=.46;
 ALPHA=.71*(1.-smoothstep(.68,.78,shape));
}
