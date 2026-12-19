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
    float coarse=texture(base_map,uv*.83).r;
    float grain=texture(base_map,uv*5.2).r;
    float pits=texture(base_map,uv*12.3).r;
    float oxidation=clamp((.28-coarse)*2.1+.34*grain+.62*near_edge-.55*pits,0.,1.)*wear;
    float chips=smoothstep(.56,.73,oxidation);
    vec3 copper=mix(vec3(.113,.034,.014),vec3(.76,.422,.13),smoothstep(.14,.73,grain));
    vec3 paint=tone*(.55+.67*coarse+.32*grain);
    ALBEDO=mix(paint,copper,chips)+.02*near_edge;
    METALLIC=.24+.43*chips;
    ROUGHNESS=clamp(.31+.19*coarse+.25*grain+.28*oxidation,.28,.92);
    SPECULAR=.47;
}
