// Capas de nieve arrastrada y hollín. Cada bocanada se deshilacha a sotavento.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec4 tone : source_color;
uniform float phase;
uniform float speed;
uniform float opacity;
uniform bool plume;
void vertex() {
    vec3 up = vec3(0., 1., 0.);
    vec3 right = normalize(cross(up,INV_VIEW_MATRIX[2].xyz));
    vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.);
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * scale.x, 0.),vec4(up * scale.y,0.),vec4(cross(right,up),0.),MODEL_MATRIX[3]);
}
void fragment() {
    vec2 p = UV;
    vec2 drift = vec2(TIME * speed, phase);
    if(plume) {
        p.x += (p.y-.55)*.16 + .043*sin(p.y*8.+TIME*.56+phase);
        drift = vec2(phase,TIME*.041);
    }
    vec2 t = p * vec2(.6,.29);
    float n = texture(cloud,t+drift).r*.68 + texture(cloud,t*2.71+drift*1.37).g*.32;
    float edge = 1.-smoothstep(.05,1.,length((p-.5)*2.));
    ALBEDO = tone.rgb * (.68 + n*.65);
    ALPHA = opacity * edge * smoothstep(.31,.7,n) * smoothstep(.5,3.,-VERTEX.z);
}
