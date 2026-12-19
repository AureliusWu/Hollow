shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec4 sunlight : source_color = vec4(1.0, 0.7, 0.35, 0.36);
uniform float skew = 0.2;
uniform float divisions = 3.0;
uniform sampler2D dust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool blinds = false;

void fragment() {
    float reach = UV.x;
    float y = (UV.y - 0.5 - (reach - 0.5) * skew) / (0.55 + reach*0.24) + 0.5;
    float edge = 0.006 + 0.033 * reach;
    float frame = smoothstep(0.0, edge*2.0, min(y, 1.0-y));
    frame *= smoothstep(0.0,0.085,reach) * (1.0 - smoothstep(0.79,1.0,reach));
    float mullion = abs(fract(y*divisions + 0.5)-0.5);
    float crossbar = abs(reach-0.46);
    float glass = smoothstep(0.022,0.043+edge*1.5,mullion) * smoothstep(0.008,0.024+edge,crossbar);
    if (blinds) {
        glass *= 0.15 + 0.85 * smoothstep(0.14,0.35,abs(fract(reach*12.0)-0.5));
    }
    float film = texture(dust, UV*vec2(2.26,1.0)).g;
    ALBEDO = sunlight.rgb * (0.31 + film);
    ALPHA = sunlight.a * frame * (0.13+0.87*glass) * (1.0-0.69*reach);
}
