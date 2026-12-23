shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D flecks : source_color, filter_linear_mipmap, repeat_enable;
uniform bool keeper;

// Coordinates belong to the hand in its rest pose. In particular the marks
// on the skin stay put when the wrist lifts the book or the palm turns over.
float pigment_spot(vec2 st) {
    vec2 cell = floor(st);
    vec2 f = fract(st);
    vec3 n = fract(cell.xyx * vec3(.1031, .1079, .0973));
    n += dot(n, n.yzx + 33.33);
    vec3 r = fract((n.xxy+n.yxx)*n.zyx);
    float radius = .034+.079*r.y;
    float d = length(f-(r.xy*.64+.18));
    return (1.-smoothstep(.45*radius,1.7*radius,d))*smoothstep(.57,.94,r.z);
}

void fragment(){
    vec2 st = UV;
    float arm=smoothstep(.89,1.32,st.y);
    vec2 sample_at=vec2(.50,.856)+vec2(.305,.105)*(st-vec2(.5,.47));
    sample_at.y=mix(sample_at.y,.855+.046*cos(st.y*7.1),arm);
    vec3 pigment=texture(face,clamp(sample_at,vec2(.348,.806),vec2(.653,.932))).rgb;
    vec3 base=keeper?vec3(.345,.146,.062):vec3(.298,.106,.041);
    if(OUTPUT_IS_SRGB) base=pow(base,vec3(.49));
    pigment=mix(pigment,base,.325)*vec3(.904,1.036,1.167);
    float skin=texture(flecks,st*1.61+vec2(.61,.85)).r;
    float grain=texture(flecks,st*.419).r;
    float focal=1.-smoothstep(.0011,.009,length(fwidth(st)));
    float dorsal=mix(clamp(UV2.y,0.,1.),.61,arm);
    float back=smoothstep(.40,.55,st.y)*(1.-smoothstep(.889,1.06,st.y));
    float tendons=cos((st.x-.5)*(40.+(st.y-.47)*29.)+skin*.67+sin(st.y*7.))*.060;
    float phase=UV2.x/.24+.075*cos(34.*st.x)+.028*grain;
    float d=abs(fract(phase+.5)-.5);
    float joint=(1.-smoothstep(.052,.26,d))*smoothstep(.123,.18,UV2.x);
    float ridges=.49+.35*cos(phase*51.+skin*3.)+.16*cos(phase*82.);
    float flex=joint*(.069+.213*ridges*focal);
    float freckles=(pigment_spot(st*14.)+.61*pigment_spot(st*22.+.21))*focal*dorsal;
    float detail=.71+.38*grain+.19*skin;
    detail*=1.-.22*smoothstep(keeper?1.38:.919,keeper?1.566:.996,st.y);
    detail*=(1.+dorsal*back*tendons)*(1.-flex);
    detail*=1.-(keeper?.21:.43)*freckles;
    vec3 warmth=mix(vec3(.98,1.,1.04),vec3(1.11,.86,.83),.38*joint+.45*smoothstep(.65,1.,UV2.x));
    vec3 result=pigment*warmth*clamp(detail,.51,1.20);
    float axis=clamp((UV2.x-.858)/.070,-2.,2.);
    float cuticle=UV2.y-.443*axis*axis*axis*axis;
    float bed=smoothstep(.435,.597,cuticle);
    float tip=smoothstep(.886,.927,UV2.x);
    vec3 nail=mix(vec3(.311,.143,.077),vec3(.41,.244,.155),tip);
    if(OUTPUT_IS_SRGB)nail=pow(nail,vec3(.48));
    result=mix(result,nail,.91*bed);
    ALBEDO=result;
    EMISSION=result*.032;
    SPECULAR=.157+.194*bed;
    ROUGHNESS=.716+skin*.098-.286*bed;
}
