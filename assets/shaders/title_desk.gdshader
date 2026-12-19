shader_type spatial;
varying vec3 point;
float hash(vec2 p){
    vec3 q = fract(vec3(p.xyx) * vec3(0.1231, 0.1397, 0.1373));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
    vec2 i = floor(p);
    vec2 f = smoothstep(vec2(0),vec2(1),fract(p));
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}
void vertex(){
    point=VERTEX;
}
void fragment(){
    vec2 p = point.xy;
    p.y += 0.12 * noise(vec2(p.x*0.38,p.y));
    float wood = noise(p * vec2(1.15,17.0)) * 0.42 + noise(p * vec2(3.7,99.0)) * 0.20 +
        noise(p * vec2(0.41,4.2)) * 0.25 + noise(p * vec2(15,190)) * 0.13;
    float scratch = smoothstep(0.73,0.88,noise(p*vec2(3,133))) * noise(p*vec2(1.6,12.0));
    float marks = abs(length(p-vec2(3.4,-1.3))-1.12);
    float stain = (1.0-smoothstep(0.02,0.065,marks))*0.43;
    ALBEDO = mix(vec3(0.018,0.009,0.007),vec3(0.28,0.115,0.037),pow(wood,1.5)) + scratch*0.11 - vec3(0.10,0.047,0.013) * stain;
    ROUGHNESS = clamp(0.7-wood*0.35+scratch*0.2,0.1,0.97);
    NORMAL_MAP = vec3(0.50,0.47+0.08*wood,1.0);
}
