shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying float life;
void vertex(){
 vec3 world=MODEL_MATRIX[3].xyz;
 float h=fract(TIME*INSTANCE_CUSTOM.z+INSTANCE_CUSTOM.x);
 float seed=INSTANCE_CUSTOM.y*6.28;
 float w=INSTANCE_CUSTOM.w;
 world.y+=h*w;
 world.x+=sin(seed+3.*h)*h*w*.22;
 world.z+=cos(seed+4.*h)*h*w*.18;
 float size=(.1+.44*h)*w;
 if(w<.1){
   size=w;
   world.x+=sin(seed+TIME*.57)*.44;
   world.y+=cos(seed+TIME*.63)*.53;
 }
 POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(world,1.)+vec4(VERTEX.xy*size,0.,0.));
 life=sin(h*3.14159)*(w<.1?.78:.15);
}
void fragment(){
 vec2 p=UV-.5;
 ALBEDO=COLOR.rgb;
 ALPHA=life*(1.-smoothstep(.09,.47,length(p)));
}
