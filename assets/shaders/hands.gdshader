shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D face : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D flecks : source_color,filter_linear_mipmap,repeat_enable;
uniform bool keeper;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
    // A tilted sample of the same skin used on the throat. Use three axes
    // for pore variation to avoid a long smear along an extended finger.
    vec2 uv=vec2(.5,.86)+vec2((UV.x-.5)*.228,(UV.y-.47)*.109);
    vec3 pigment=texture(face,uv).rgb;
    vec3 p=pos*8.;
    float pore=texture(flecks,p.xy*1.47).r+texture(flecks,p.yz*1.2).r+texture(flecks,p.xz*1.41).r;
    float age=texture(flecks,p.xy*.38).r;
    pigment=mix(pigment,keeper?vec3(.512,.274,.146):vec3(.443,.226,.126),.58);
    float warm=smoothstep(.58,.89,1.-UV.y)*.09;
    ALBEDO=pigment*vec3(.88+warm,1.02,1.19)*clamp(.79+.18*age+.087*pore,.73,1.21);
    EMISSION=.026*pigment;
    SPECULAR=.16;
    ROUGHNESS=.81;
}
