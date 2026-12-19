shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D portrait : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D profile_view : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool keeper;
varying vec3 local_position;

void vertex(){
    local_position = VERTEX;
}
void fragment(){
    vec3 p=local_position;
    float eye=keeper?.110:.124;
    float base=keeper?.114:.132;
    vec2 side=vec2(.068+(base-p.z)*(keeper?4.68:3.74),(keeper?.427:.401)+(eye-p.y)*(keeper?3.18:2.99));
    // Separate profile projection for the temple, ear, jaw and neck. Do not let
    // the eye printed on the profile appear a second time on the temple.
    side.x=side.x<.313?.313+(.313-side.x)*.48:side.x;
    side=clamp(side,vec2(.24,.06),vec2(.87,.928));
    vec3 side_pigment=texture(profile_view,side).rgb;
    float center=smoothstep(.05,.117,p.z)*(1.-smoothstep(.046,.071,abs(p.x)));
    float throat=1.-smoothstep(.000,.036,p.y);
    vec2 neck_uv = vec2(.50+p.x*1.7+p.z*.42,.852-p.y*1.2-p.z*.24);
    vec3 neck=texture(portrait,clamp(neck_uv,vec2(.35,.817),vec2(.65,.932))).rgb;
    vec3 field = mix(side_pigment,neck,max(throat,1.-smoothstep(-.008,.018,p.y))*mix(.96,1.,center));
    float nape=(1.-smoothstep(-.036,-.009,p.z))*(1.-smoothstep(.042,.087,p.y));
    field=mix(field,neck*.86,nape);
    vec3 diffuse=mix(field,texture(portrait,UV).rgb,clamp(UV2.x,0.0,1.0));
    float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    ALBEDO = diffuse * vec3(.87,1.02,1.15) * UV2.y * mix(.88,1.,smoothstep(-.025,.023,p.y));
    ROUGHNESS = .74;
    SPECULAR = .16;
    EMISSION = diffuse * (.046+.02*edge) * UV2.y;
}
