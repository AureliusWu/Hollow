shader_type spatial;
render_mode unshaded, cull_back;
// Two planes behind one rain-soaked sash. The curtain and the back wall
// shift by different amounts with the viewer, including the mirrored view.
uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_disable;
uniform float seed = 0.;
uniform bool lit = false;
uniform bool night = false;

float grain(vec2 q) {
    vec3 a = fract(q.xyx * vec3(.1053,.1131,.0919));
    a += dot(a, a.zxy + 27.2);
    return fract((a.x+a.z)*a.y);
}
void fragment(){
    vec3 view = normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
    vec3 n = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
    vec3 right = normalize(cross(vec3(0,1,0),n));
    float facing = clamp(dot(n,view),0.,1.);
    vec2 angle = vec2(-dot(view,right),view.y)/max(.24,facing);
    vec2 cloth = UV + angle*.057;
    vec2 room = UV + angle*.217;
    float x = cloth.x + .12*seed;
    float drape = .28+.06*cos(4.*seed)+.13*sin(4.7*cloth.y+2.);
    float mask = 1.-smoothstep(drape-.03,drape+.025,min(cloth.x,1.-cloth.x));
    float pleat = .59+.21*cos(54.*x+1.17*sin(7.2*cloth.y+seed))+.09*sin(117.*x);
    float hem = smoothstep(.032,.064,abs(cloth.y-.755));
    vec3 cloth_light = vec3(.775,.355,.137)*pleat*(.64+.36*hem);
    float bulb = length((room-vec2(.58+.23*sin(seed),.325))*vec2(1.,.85));
    vec3 lamp = vec3(.60,.267,.079)*(.52+.48*room.y);
    lamp += vec3(.99,.72,.35)*exp(-7.1*bulb);
    float lower = smoothstep(.65,.7,room.y);
    lamp *= 1.-lower*(.52+.29*smoothstep(.75,.78,room.y));
    float top = smoothstep(.016,.28,room.y);
    lamp *= .42+.58*top;
    vec3 warm = mix(lamp,cloth_light,mask);
    vec3 unlit = mix(vec3(.014,.023,.025),vec3(.038,.052,.057)*pleat,mask);
    vec3 interior = lit ? warm : unlit;
    vec2 reflected = vec2(.5,.42)+vec2(angle.x,-angle.y)*vec2(.21,.34)+.19*(UV-.5);
    reflected.x=abs(fract(reflected.x*.5)*2.-1.);
    vec3 landscape = textureLod(sky,clamp(reflected,vec2(.02),vec2(.98)),2.5).rgb;
    vec3 cool = night ? vec3(.024,.075,.12) : vec3(.19,.31,.35);
    vec3 pigment = mix(interior,landscape*cool+vec3(.008,.023,.026),.15+.54*pow(1.-facing,2.));
    vec2 beads=UV*vec2(40.,35.)+seed;
    float weight=grain(floor(beads));
    vec2 drop=fract(beads)-.2-.54*vec2(weight,grain(floor(beads)+4.));
    float fade=1.-smoothstep(.18,1.0,fwidth(beads.x)+fwidth(beads.y));
    pigment+=vec3(.24,.28,.25)*fade*step(.57,weight)*(1.-smoothstep(.01,.14,length(drop*vec2(1.,.72))));
    float frame = min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
    vec3 tone=pigment*(.59+.41*smoothstep(0.,.17,frame));
    ALBEDO = OUTPUT_IS_SRGB ? pow(tone,vec3(.49)) : tone;
}
