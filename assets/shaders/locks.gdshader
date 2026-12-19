shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 tint : source_color;
uniform sampler2D pigment_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 pos;
void vertex() { pos = VERTEX; }
void fragment() {
    float line=UV.x+0.016*sin(7.3*UV.y+UV.x*12.0)+.016*cos(28.*UV.y+3.*UV.x);
    float strokes=sin(line*109.)*.17+cos(line*53.)*.105+cos(line*194.)*.16;
    strokes*=1.-smoothstep(.005,.032,fwidth(line));
    float pigment=(.7+strokes)*mix(.56,1.,smoothstep(.0,.22,UV.y));
    vec2 coord=vec2(.645-pos.z*1.85,.071+(.27-pos.y)*1.68);
    coord.x=.679-.612*pos.z+.080*smoothstep(.19,.36,coord.y)+.015*sin(pos.x*27.0+UV.x);
    coord.y=.107+(.27-pos.y)*1.08+.024*cos(pos.x*57.+pos.z*9.);
    vec3 painted=texture(pigment_map,coord).rgb;
    ALBEDO=(tint*.46+painted*.71)*pigment;
    SPECULAR=.12;
    ROUGHNESS=.78;
}
