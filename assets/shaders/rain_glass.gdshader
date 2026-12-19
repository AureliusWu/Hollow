shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D exterior : source_color, filter_linear_mipmap, repeat_disable;
uniform float center = 0.64;
uniform bool night = false;
uniform bool still = false;
uniform float offset = 0.0;
uniform vec2 shape = vec2(2.0,1.5);

float hash(vec2 v) {
    vec3 p = fract(v.xyx * vec3(0.1063,0.1037,0.1137));
    p += dot(p, p.yzx + 33.3);
    return fract((p.x + p.y)*p.z);
}

vec3 beads(vec2 pos, float t) {
    float f = hash(vec2(floor(pos.x),offset));
    pos.y -= t * (0.01 + 0.25*step(0.71,f)) * f;
    vec2 cell = floor(pos);
    float s = hash(cell + 1.0);
    vec2 center_point = (vec2(s,hash(cell))-0.5)*0.74 + 0.5;
    vec2 d = (fract(pos) - center_point) * vec2(1.0,0.76);
    float r = length(d);
    float active_drop = step(0.43,s) * (1.0-smoothstep(0.12*s,0.18*s,r));
    return vec3(d * active_drop,active_drop);
}

void fragment(){
    // The view is projected onto a distant plane, behind the mullions.
    vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW,0.0)).xyz);
    vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL,0.0)).xyz);
    vec3 right = normalize(cross(vec3(0,1,0), n));
    vec2 look = vec2(-dot(v, right),v.y) / max(0.3,dot(v,n));
    vec2 view = vec2(center,0.51) + look*vec2(0.206,0.31);
    view += (UV-0.5)*shape*vec2(0.027,0.043);
    vec2 wet = UV*shape + offset;
    float t = still ? 0.0 : TIME;
    vec3 drop = beads(wet*vec2(18,19),t*2.5) + beads(wet*vec2(41,40),0.0)*0.48;
    vec2 q = view - drop.xy*0.13;
    q = abs(fract(q*0.5-0.5)*2.0-1.0);
    vec3 picture = textureLod(exterior, q, 1.65).rgb;
    vec3 filtered = picture * vec3(0.78,0.94,0.96) + vec3(0.018,0.04,0.048);
    if(night){
        filtered = picture*vec3(0.103,0.27,0.47) + vec3(0.003,0.015,0.026);
    }
    float rim = 1.0 - smoothstep(0.005,0.13,min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y)));
    filtered *= 1.0-0.36*rim;
    ALBEDO = filtered + vec3(0.58,0.86,0.92)*(max(0.0,-drop.y)*1.32+drop.z*0.009);
}
