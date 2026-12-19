shader_type sky;
uniform vec3 horizon : source_color = vec3(0.90,0.70,0.51);
uniform vec3 zenith : source_color = vec3(0.15,0.39,0.49);
uniform vec3 mist : source_color = vec3(0.51,0.60,0.61);
uniform float cloud_seed = 0.0;
float n_hash(vec2 p){
    vec3 p3=fract(p.xyx*0.1031);
    p3+=dot(p3,p3.yzx+33.33);
    return fract((p3.x+p3.y)*p3.z);
}
float n(vec2 p) {
    vec2 ip = floor(p);
    vec2 uv = fract(p);
    uv=uv*uv*(3.0-2.0*uv);
    return mix(mix(n_hash(ip),n_hash(ip+vec2(1.0,0.0)),uv.x),mix(n_hash(ip+vec2(0.0,1.0)),n_hash(ip+vec2(1.0)),uv.x),uv.y);
}
float banks(vec2 p) {
    float f=0.0;
    float a=0.54;
    for(int i=0;i<5;i++){
        f+=n(p)*a;
        p = mat2(vec2(1.94,0.79),vec2(-0.79,1.94))*p+vec2(12.3,7.6);
        a*=0.49;
    }
    return f;
}
void sky() {
    vec3 ray = EYEDIR;
    float y = max(ray.y,0.0);
    float directional = 0.5+0.5*dot(ray,normalize(vec3(-0.33,0.11,-1.0)));
    float glow = pow(directional,9.0);
    vec3 dusk = mix(mist,horizon,0.19+glow*0.81);
    vec3 color = mix(dusk,zenith,1.0-exp(-3.7*y));
    vec2 pos = ray.xz / (y+0.085) * vec2(1.1,0.77) + vec2(4.3+cloud_seed,1.9);
    float cloud = banks(pos);
    float shadow = smoothstep(0.43,0.79,cloud);
    color = mix(color, mix(mist,zenith,0.61)*(0.65+0.36*directional), shadow*0.82);
    color += glow*horizon*0.85*pow(1.0-y,5.0)*(1.3-cloud);
    float mountain = 0.024 + banks(ray.xz*3.5 + 0.9)*0.236;
    float ridge = 1.0-smoothstep(mountain-0.006,mountain+0.005,ray.y);
    color = mix(color, mix(mist,zenith,0.55)*0.59,ridge);
    COLOR = color;
}
