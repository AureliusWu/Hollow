shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform bool keeper;
uniform vec3 tint : source_color;
uniform sampler2D pigment_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 pos;
void vertex() { pos = VERTEX; }
void fragment() {
    float line=UV.x+0.016*sin(7.3*UV.y+UV.x*12.0)+.016*cos(28.*UV.y+3.*UV.x);
    float fade=1.-smoothstep(.018,.211,fwidth(line));
    float strokes=(sin(line*49.)*.22+cos(line*19.)*.145+cos(line*82.)*.174)*fade;
    strokes+=.103*cos(line*13.+.32*cos(pos.y*287.))*(1.-smoothstep(.061,.275,fwidth(line)));
    float pigment=(.71+strokes*.83)*mix(.56,1.,smoothstep(.0,.22,UV.y));
    vec2 coord=vec2(.645-pos.z*1.85,.071+(.27-pos.y)*1.68);
    coord.x=.679-.612*pos.z+.080*smoothstep(.19,.36,coord.y)+.015*sin(pos.x*27.0+UV.x);
    coord.y=.107+(.27-pos.y)*1.08+.024*cos(pos.x*57.+pos.z*9.);
    vec3 painted=texture(pigment_map,coord).rgb;
    painted=min(painted,vec3(.104,.097,.084));
    float side=smoothstep(.048,.087,abs(pos.x))*(1.-smoothstep(.133,.222,pos.y));
    vec3 base=tint*.73+painted*.52;
    float silver=smoothstep(.061,.244,tint.g)*.48+side*(keeper?.084:.284);
    vec3 ash=mix(base,vec3(.072,.081,.093)+tint*vec3(.53,.73,.87),silver);
    ash*=keeper?vec3(.63,.71,.779):vec3(.751,.879,.97);
    ALBEDO=ash*pigment*(.84+.16*cos(pos.x*121.+pos.y*88.+UV.y*9.));
    SPECULAR=.092;
    ROUGHNESS=.72;
    RIM=.083;
    RIM_TINT=.61;
}
