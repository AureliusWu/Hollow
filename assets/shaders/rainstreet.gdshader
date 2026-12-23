shader_type spatial;

varying vec3 p;
uniform float wet = 0.66;
uniform bool animate = true;
uniform bool has_mirror = false;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D reflected : source_color, filter_linear, repeat_disable;

float cell(vec2 a) {
    vec3 q = fract(a.xyx * vec3(0.1031, 0.1309, 0.1119));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x+q.y)*q.z);
}
float n(vec2 a) {
    vec2 g = floor(a);
    vec2 b = smoothstep(vec2(0.0),vec2(1.0),fract(a));
    return mix(mix(cell(g),cell(g+vec2(1.0,0.0)),b.x),mix(cell(g+vec2(0,1)),cell(g+1.0),b.x),b.y);
}
vec2 ring(vec2 a) {
    vec2 id = floor(a);
    vec2 q = fract(a) - (vec2(cell(id),cell(id+7.0))*0.45+0.275);
    float t = fract(TIME*0.82 + cell(id+43.0));
    float r = (length(q)-t*0.26)*60.0;
    return q * (sin(r)*exp(-r*r*0.19)*(1.0-t));
}
void vertex(){
    p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
    vec2 xz = p.xz;
    vec2 uv = xz / vec2(2.1);
    vec3 sample_color = texture(stone,uv).rgb;
    float brightness = sample_color.g;
    float gradient_x = texture(stone,uv+vec2(0.0016,0.0)).g-brightness;
    float gradient_y = texture(stone,uv+vec2(0.0,0.0016)).g-brightness;
    float fine = n(xz*45.0);
    float warmth = n(xz*12.1);
    float patches = n(xz*vec2(0.62,0.38))*0.74+n(xz*vec2(2.2,2.9))*0.18+warmth*0.08;
    float pool = smoothstep(0.63-wet*0.21,0.72-wet*0.21,patches+0.11*smoothstep(2.0,3.6,abs(p.x)) - brightness*0.20);
    float fade = 1.0-smoothstep(0.006,0.12,length(fwidth(xz)));
    vec2 ripple = vec2(0.0);
    if (animate && fade>0.01) {
        ripple = ring(xz*1.63) * fade;
    }
    vec2 slope = vec2(-gradient_x,gradient_y) * 1.72 + vec2(fine-0.5,warmth-0.5)*0.066;
    slope = slope * (1.0-pool*0.93) + ripple*pool;
    float glancing = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
    // Preserve the dry stone grain and fine recessed joints through the rain reflection.
    // The new original albedo has a much shallower 1–50% luma range than v5's slate.
    // Threshold in a display-referred space to keep the same cutoff across renderers.
    float pigment = OUTPUT_IS_SRGB ? brightness : pow(max(brightness,0.0001),1.0/2.2);
    float joint = 1.0-smoothstep(0.475,0.557,pigment);
    float stone_value = 0.76 * mix(1.0,0.59,joint);
    ALBEDO = sample_color * stone_value * vec3(0.61,0.74,0.81) * (0.78+0.32*warmth) * (1.0-0.53*pool);
    SPECULAR = 0.46 + pool*0.37;
    ROUGHNESS = mix(0.65-0.12*fine,0.19+0.06*warmth,pool);
    ROUGHNESS = mix(ROUGHNESS,0.72,joint*0.36);
    NORMAL_MAP = vec3(vec2(0.5)+slope,1.0);
    if (has_mirror) {
        vec2 q = vec2(SCREEN_UV.x,1.0-SCREEN_UV.y);
        q += clamp(slope*0.21,vec2(-0.03),vec2(0.03))*fade;
        q.y += (fine-0.5)*0.019 + ripple.y*0.22;
        float d = (1.0-pool) * 0.009 + 0.0016;
        vec3 bounce = texture(reflected,q).rgb*0.56;
        bounce += texture(reflected,q+vec2(0.0,d)).rgb*0.22;
        bounce += texture(reflected,q-vec2(0.0,d)).rgb*0.22;
        EMISSION = bounce * (1.0-0.45*joint) * mix(0.019,0.48,pool) * (0.29 + glancing*0.78);
        SPECULAR *= 0.64;
    }
}
