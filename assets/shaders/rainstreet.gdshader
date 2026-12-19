shader_type spatial;
varying vec3 p;
uniform float wet = 0.5;
float cell(vec2 a){
    vec3 q = fract(a.xyx * vec3(0.1031, 0.1309,0.1119));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float n(vec2 a){
    vec2 g = floor(a);
    vec2 b = smoothstep(vec2(0.0),vec2(1.0),fract(a));
    return mix(mix(cell(g),cell(g+vec2(1.0,0.0)),b.x),mix(cell(g+vec2(0,1)),cell(g+1.0),b.x),b.y);
}
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
    vec2 xz=p.xz;
    float grain = n(xz*120.0);
    float strain = n(xz*12.1);
    float fade = 1.0-smoothstep(0.003,0.024,length(fwidth(xz)));
    grain = mix(0.5,grain,fade);
    float patches = n(xz*vec2(0.66,0.35))*0.67+n(xz*vec2(2.2,2.9))*0.23+strain*0.10;
    float tracks = (1.0-smoothstep(0.05,0.20,abs(abs(p.x+sin(p.z*0.64)*0.06)-1.76)));
    float pool = smoothstep(0.79-wet*0.28,0.85-wet*0.27,patches+0.14*smoothstep(2.0,3.6,abs(p.x)));
    float pale = smoothstep(3.42,3.46,abs(p.x))*(1.0-smoothstep(3.50,3.56,abs(p.x)))*smoothstep(0.3,0.8,strain);
    vec3 tar = vec3(0.065,0.078,0.078)*(0.51 + 0.35*strain+grain*0.65+patches*0.27-tracks*0.13);
    ALBEDO = mix(tar+vec3(0.27,0.22,0.15)*pale,vec3(0.028,0.044,0.056),pool);
    SPECULAR = 0.35 + pool * 0.56;
    ROUGHNESS = mix(0.83-0.11*grain,0.14+0.08*strain,pool);
    vec2 normal_xy = vec2(grain-0.5,strain-0.5)*mix(0.17,0.012,pool);
    NORMAL_MAP = vec3(vec2(0.5)+normal_xy,1.0);
}
