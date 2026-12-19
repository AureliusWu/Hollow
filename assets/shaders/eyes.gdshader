shader_type spatial;
render_mode cull_back, diffuse_burley;
varying vec3 rest;
void vertex() {rest = VERTEX;}
void fragment() {
    vec2 look = (rest.xy+vec2(0.,0.00049))/0.00656;
    float radius = length(look);
    float theta = atan(look.y,look.x);
    float rays = 0.13*sin(theta*37.0+radius*12.) + 0.13*cos(theta*59.-radius*11.);
    // Damp glints and darken the corners under the upper lid.
    float edge = smoothstep(.57, 1.91, abs(look.x));
    float lid = smoothstep(-.0048, .0011, -rest.y - edge*.0024);
    vec3 sclera = mix(vec3(.238,.148,.108), vec3(.281,.198,.149),lid)*mix(.47,1.,lid)*(1.-edge*.39);
    vec3 iris = mix(vec3(.021,.011,.007),vec3(.115,.052,.017),smoothstep(0.0,1.0,-look.y+.32))*(.80+rays);
    iris=mix(vec3(.005,.003,.004),iris,smoothstep(.36,.47,radius));
    iris*=mix(1.,.33,smoothstep(.80,.98,radius));
    vec3 base=mix(iris*(.74+.26*lid),sclera,smoothstep(.935,1.065,radius));
    float spot = 1.-smoothstep(.057,.184,distance(look,vec2(-.31,.267)));
    spot += (1.-smoothstep(.025,.101,distance(look,vec2(-.075,.36))))*.76;
    // Compatibility lights in sRGB space. Keep pupils distinct from the iris.
    if (OUTPUT_IS_SRGB) {
        base = pow(base,vec3(.52));
    }
    ALBEDO = base;
    ROUGHNESS=0.25;
    SPECULAR=0.22;
    EMISSION=base*.132+spot*vec3(.85,.72,.51);
}
