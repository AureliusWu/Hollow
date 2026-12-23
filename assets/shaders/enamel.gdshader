shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform vec3 tone: source_color;
uniform sampler2D base_map: source_color,filter_linear_mipmap, repeat_enable;
uniform vec3 half_size;
uniform float wear = 1.0;
varying vec3 local;
varying vec3 object_normal;
void vertex(){
    local=VERTEX;
    object_normal=NORMAL;
}
void fragment(){
    vec3 r=abs(object_normal);
    vec2 uv=local.xy*r.z+local.yz*r.x+local.xz*r.y;
    vec3 left = abs(abs(local)-half_size)+r;
    float margin=min(left.x,min(left.y,left.z));
    float near_edge=1.-smoothstep(.001,.025,margin);
    // This local sampling remains anchored to a moving lever or gauge case.
    // The original switchboard tint and all real geometry/markings remain.
    vec3 swatch=texture(base_map,uv*2.35).rgb;
    float grain=dot(swatch,vec3(.2126,.7152,.0722));
    float chip=near_edge*smoothstep(.095,.24,.84-grain)*wear;
    vec3 paint=tone*mix(vec3(.37),swatch,.88)*1.13;
    vec3 bare_steel=vec3(.19,.16,.13);
    ALBEDO=mix(paint,bare_steel,chip*.73);
    METALLIC=.67*chip;
    ROUGHNESS=clamp(.54+.12*(.72-grain)+.10*chip,.43,.72);
    SPECULAR=.37;
}
