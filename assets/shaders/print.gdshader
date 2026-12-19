shader_type canvas_item;
render_mode unshaded;
uniform float error = 0.0;
uniform bool reversed = false;
uniform float emergence = 0.0;
uniform bool negative = false;
void fragment(){
    vec2 p = vec2(reversed ? 1.0-UV.x : UV.x, UV.y);
    vec3 image = texture(TEXTURE, p).rgb;
    float lum = dot(image,vec3(0.25,0.63,0.12));
    vec3 silver = mix(vec3(0.108,0.028,0.019),vec3(1.0,0.61,0.246),1.0-lum);
    vec3 tint = mix(vec3(0.99,0.897,0.727),vec3(0.028,0.013,0.011),0.5+0.49*sign(error));
    vec3 developed = mix(image,tint,min(0.91,abs(error)*0.215));
    float density = mix(0.86,1.0,lum);
    vec3 paper = vec3(0.928,0.827,0.675);
    vec3 ink = mix(paper,developed,smoothstep(0.0,density,emergence));
    COLOR = vec4(negative ? silver : ink,1.0);
}
