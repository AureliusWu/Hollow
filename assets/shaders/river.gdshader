shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 deep : source_color = vec3(0.055, 0.18, 0.20);
uniform vec3 sky : source_color = vec3(0.40, 0.59, 0.59);
uniform float speed = 1.0;
varying vec3 world;
void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    VERTEX.y += sin(world.x * 1.5 + TIME * speed) * 0.021 + cos(world.z * 4.6 - TIME * speed) * 0.013;
}
void fragment() {
    vec2 p = world.xz;
    float t = TIME * speed;
    float ripples = sin(23.0*p.y + sin(1.13*p.x - 0.4*t)*2.1 + t) * 0.38 +
        sin(39.0*p.y + 2.05*p.x + 2.1*t) * 0.29 + cos(14.0*p.y + sin(2.12*p.x+0.78*t)*1.17 - t) * 0.33;
    vec3 col = mix(deep, sky, clamp(0.46 + 0.29*ripples + abs(p.y+6.0)*0.017, 0., 1.));
    float band = exp(-abs(p.x+1.8+0.42*ripples)*1.3) * smoothstep(0.2,0.85,ripples);
    ALBEDO = col + vec3(1.0, 0.54, 0.21) * band * 0.85;
}
