shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 deep : source_color = vec3(0.035, 0.095, 0.114);
uniform vec3 sky : source_color = vec3(0.276, 0.444, 0.494);
uniform float speed = 1.0;
uniform vec2 mooring = vec2(0.746, -13.36);
uniform vec2 axis = vec2(0.9624, -0.27155);
varying vec3 world;

float hash21(vec2 p){
    vec3 k=fract(p.xyx * vec3(.1031,.1030,.0973));
    k+=dot(k,k.yzx+33.33);
    return fract((k.x+k.y)*k.z);
}
float noise(vec2 p) {
    vec2 a = floor(p);
    vec2 uv = fract(p);
    uv=uv*uv*(3.-2.*uv);
    return mix(mix(hash21(a),hash21(a+vec2(1.,0.)),uv.x),
               mix(hash21(a+vec2(0.,1.)),hash21(a+1.),uv.x),uv.y);
}
vec2 boat_space(vec2 p){
    return vec2(dot(p,axis),dot(p,vec2(-axis.y,axis.x)));
}
void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    VERTEX.y += sin(world.x*1.5 + TIME*speed)*.021 + cos(world.z*4.6 - TIME*speed)*.013;
}
void fragment() {
    vec2 p=world.xz;
    float t=TIME*speed;
    float swell=noise(p*vec2(.83,2.56)+vec2(t*.12,-.24*t));
    float chop=noise(p*vec2(2.41,10.68)+vec2(-.3*t,swell*2.+t*.5));
    float ripple=noise(p*vec2(6.31,36.)+vec2(.51*t+chop*1.5,swell*3.+t));
    float threads=noise(p*vec2(13.,77.)+vec2(.55*t,ripple*2.2-swell+t*1.2));
    float chopmix=chop*.39+swell*.21+ripple*.24+threads*.16;
    float rough=chopmix-.5;
    float streak=smoothstep(.515,.81,chopmix);
    vec3 col=mix(deep,sky,clamp(.34+rough*1.7+abs(p.y+6.)*.009,0.,1.));
    // Approximate the reflection of the lamp row in the local frame of the
    // launch. The reflected path slides with the viewer, including when still.
    vec2 local=boat_space(p-mooring);
    vec2 source=boat_space(CAMERA_POSITION_WORLD.xz-mooring);
    float q=clamp((local.y-.88)/max(.2,source.y-local.y),0.,3.4);
    float height=q*(CAMERA_POSITION_WORLD.y-world.y);
    float x=local.x+q*(local.x-source.x)+(swell-.5)*.49+(chop-.5)*1.42+rough*2.;
    float band=1.-smoothstep(1.37,2.35,abs(x+.616));
    float ends=exp(-3.36*abs(abs(x)-3.07));
    float contact=length(vec2(max(0.,abs(local.x)-3.53),max(0.,abs(local.y)-.65)));
    float ambient=(1.-smoothstep(.12,1.66,contact));
    col*=1.-.72*ambient;
    float silhouette=(1.-smoothstep(3.7,4.45,abs(x)))*(1.-smoothstep(.22,1.89,height+rough*.62));
    float near_side=smoothstep(.75,1.54,local.y);
    col*=1.-.47*silhouette*near_side;
    float reflected=exp(-1.52*abs(height-2.06+rough*3.5));
    float lamp=(band*.66+ends*.92)*(.063+streak*.83)*(.054+reflected)*near_side;
    float bank=pow(abs(cos(p.x*.886+rough*2.34)),9.)*streak*.185*smoothstep(13.,27.,-p.y);
    col+=vec3(1.,.498,.133)*(lamp+bank);
    col+=vec3(.07,.131,.142)*smoothstep(.64,.91,chopmix);
    ALBEDO=col;
}
