shader_type canvas_item;
render_mode unshaded;
uniform bool is_title = false;
uniform bool still = false;
uniform bool heavy = false;
float hash(vec2 p){
    vec3 q = fract(vec3(p.xyx)*0.1031);
    q += dot(q, q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
void fragment(){
    vec2 q = UV - vec2(0.5);
    float vignette = smoothstep(0.12, 0.79, length(q)) * (is_title ? 0.68 : 0.38);
    float grain = hash(FRAGCOORD.xy + (still ? 0.0 : floor(TIME*11.0)))-0.5;
    float left = (1.0-smoothstep(0.25,0.65,UV.x)) * (is_title ? 0.88 : 0.0);
    float lower = smoothstep(0.81,1.0,UV.y) * (is_title ? 0.56 : 0.0);
    float alpha = 1.0 - (1.0-vignette)*(1.0-left)*(1.0-lower);
    vec3 color = vec3(0.022,0.069,0.068) + vec3(is_title ? 0.032 : 0.010)*grain;
    if (heavy) {alpha = max(alpha,0.84);}
    COLOR = vec4(color, clamp(alpha+0.007*grain,0.0,1.0));
}
