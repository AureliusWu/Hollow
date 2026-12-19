shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float speed = 1.0;
uniform float seed = 0.0;

void fragment() {
    float h = 1.0 - UV.y;
    float t = TIME * speed;
    float drift = h * (0.07 * sin(7.5 * h - t + seed) + 0.17 * sin(4.0 * h - t * 0.69));
    float d = (UV.x - 0.5 - drift) / (0.015 + h * 0.073);
    ALBEDO = vec3(0.9, 0.85, 0.73);
    ALPHA = 0.195 * exp(-d*d) * smoothstep(0.0, 0.09, h) * (1.0 - smoothstep(0.26, 1.0, h));
}
