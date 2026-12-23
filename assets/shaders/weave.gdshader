shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D atlas: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 swatch;
uniform bool knit;
uniform vec3 gain;
varying vec3 cloth_point;
void vertex() {cloth_point=VERTEX;}
void fragment() {
    vec2 uv=swatch*.5+.014+.472*UV;
    vec2 tile = fract(UV*vec2(2.8,1.96));
    vec2 grain = swatch*.5+.017+.466*tile;
    vec3 c = mix(textureLod(atlas,uv,3.26).rgb,texture(atlas,uv).rgb,.19);
    c = mix(c,texture(atlas,grain).rgb,.37);
    float dye=1.+.085*sin(dot(cloth_point,vec3(97.,13.,31.)) + .85*sin(66.*cloth_point.y));
    vec2 cloth=cloth_point.xy+cloth_point.z*vec2(.64,.16);
    // Fibres run at a stable scale across cuffs, wide panels and lapels.
    vec2 fibre=fract(cloth*vec2(3.75,3.46));
    vec3 threads=texture(atlas,swatch*.5+.019+.457*fibre).rgb;
    c=mix(c,threads,.33);
    if(knit){
        float x=cloth_point.x*2120.;
        float row=cloth_point.y*101.;
        float rib=(.103*cos(x)+.044*sin(x*.5))*(1.-smoothstep(.75,2.75,fwidth(x)));
        c*=.93+rib+.093*cos(row)+.057*cos(row*3.);
    }
    float groove=abs(UV.x-.5);
    ALBEDO=c*gain*dye*mix(1.,.82,smoothstep(.471,.50,groove));
    SPECULAR=.12;
    ROUGHNESS=.83;
    RIM=0.13;
    RIM_TINT=.77;
    EMISSION=c*.035;
}
