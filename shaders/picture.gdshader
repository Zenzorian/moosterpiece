shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// A painting on a wall of the house, in the light of its room: the same sums as in meadow.gdshaderinc without its strokes, it has its own.
#include "daylight.gdshaderinc"
#include "room.gdshaderinc"
global uniform vec3 farm_evening;
uniform sampler2D picture : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp;
varying vec3 wn;
vec3 lin(vec3 c){return pow(max(c,vec3(0.)),vec3(2.2));}
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 paint=texture(picture,UV).rgb,n=normalize(wn);
    vec3 ambient=lin(paint*room_day(wp,n));
    ALBEDO=max(vec3(0.),lin(paint*(1.064+.06*n.y)*vec3(1.025,.972,.843)+vec3(.044,.032,.02))-ambient);
    EMISSION=ambient*farm_fill+lin(paint)*room_lamp(wp,n,farm_evening.y);
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.73+.29,0.,1.)*smoothstep(0.,.12,dot(NORMAL,LIGHT));
    DIFFUSE_LIGHT+=vec3(l*ATTENUATION)*LIGHT_COLOR/PI;
}
