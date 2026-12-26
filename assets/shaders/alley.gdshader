shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D mineral: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool paving;
varying vec3 wp;

void vertex() {
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float salt(vec2 p) {
    vec3 s=fract(p.xyx*vec3(.1059,.1393,.1367));
    s+=dot(s,s.yzx+31.39);
    return fract((s.x+s.y)*s.z);
}

void fragment() {
    vec2 position=paving ? wp.xz : vec2(wp.z+wp.x,wp.y);
    vec2 uv=position*(paving ? vec2(1.65,2.15) : vec2(2.69,6.19));
    uv.x+=.5*mod(floor(uv.y),2.);
    float brick=salt(floor(uv));
    vec2 seam=abs(fract(uv)-.5);
    float inset=1.-smoothstep(.473,.495,max(seam.x,seam.y));
    vec3 washed=texture(mineral,position*.397+vec2(.027*brick,.0)).rgb;
    vec3 mask=texture(mineral,position*.137).rgb;
    float mottling=dot(washed,vec3(.21,.71,.08));
    float moist=clamp(.77-mask.g+sin(position.y*5.+position.x*1.4)*.142,.0,1.);
    if(paving){
        vec3 slate=vec3(.117,.156,.155)*(.67+brick*.52+mottling*.59);
        vec3 pool=mix(slate,vec3(.078,.14,.145),moist);
        ALBEDO=mix(vec3(.042,.056,.05),pool,inset);
        ROUGHNESS=mix(.68,.18,moist);
        SPECULAR=.41;
    }else{
        vec3 base=mix(vec3(.119,.157,.143),vec3(.269,.179,.123),brick*.67);
        base=mix(base,vec3(.04,.093,.066),1.-smoothstep(0.,.76,wp.y+mottling*.148));
        ALBEDO=mix(vec3(.063,.071,.064),base*(.69+mottling*.91),inset)*(.84+.192*brick);
        ROUGHNESS=.754;
        SPECULAR=.21;
    }
}
