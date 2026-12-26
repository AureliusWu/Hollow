shader_type sky;

uniform sampler2D valley : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 zenith : source_color = vec3(0.16,0.29,0.36);
uniform float phase = 0.0;
uniform float blue_hour = 0.0;
uniform float morning = 0.0;

// A cylinder of distant painted hill country surrounds the actual street.
// Blend a short overlap at the join and fade to a uniform cap at the pole.
void sky() {
    vec3 ray = EYEDIR;
    float angle = atan(ray.x, -ray.z) / 6.2831853;
    float u = fract(angle*2.0 + 0.54 + phase);
    float height = asin(clamp(ray.y, -1.0, 1.0));
    // Keep the painted horizon unchanged. Bend the top 0.23 radians into
    // the dome, reaching the zenith tint before the last texel is clamped.
    float cap = clamp((height - 0.60) / 0.46, 0.0, 1.0);
    float painted = min(height, 0.60) + 0.23 * cap * (2.0 - cap);
    float v = clamp(0.957 - painted * 1.15, 0.001, 0.999);
    vec3 left = textureLod(valley, vec2(u*0.939, v), 0.0).rgb;
    vec3 right = textureLod(valley, vec2(u*0.939+0.939, v), 0.0).rgb;
    vec3 day = mix(right,left,smoothstep(0.0,0.065,u));
    float luminance = dot(day,vec3(0.255,0.645,0.1));
    vec3 late = vec3(0.026,0.058,0.094)*luminance + day*vec3(0.017,0.05,0.11);
    late += vec3(0.005,0.012,0.022);
    vec3 early = mix(day*vec3(0.90,1.10,1.43),vec3(0.65,0.76,0.83),0.22);
    vec3 lit = mix(mix(day,late,blue_hour),early,morning);
    vec3 sky_top = mix(lit,zenith,smoothstep(0.66,1.06,height));
    COLOR = mix(sky_top,vec3(0.044,0.065,0.072),smoothstep(0.0,0.44,-height));
}
