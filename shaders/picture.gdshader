shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// A painting on a wall of the house in the light of its room, or the sheet of the girl in the yard: the same sums as in meadow.gdshaderinc
// without its strokes, it has its own.
#include "daylight.gdshaderinc"
#include "room.gdshaderinc"
global uniform vec3 farm_evening;
// The board under the sheet, the pencil and the brush have colours instead of a picture.
uniform sampler2D picture : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform vec3 tint=vec3(1.);
// How much of the lamp gets here: right beside it white paper would lose its colours.
uniform float glare=1.;
// Thin paper shows the lamp behind it.
uniform bool thin=false;
// Paper that gives: from this height on along Y it is bent towards +Z, in radians a metre. on() in scripts/letter.gd has the same sums.
uniform vec2 curl=vec2(0.);
varying vec3 wp;
varying vec3 wn;
vec3 lin(vec3 c){return pow(max(c,vec3(0.)),vec3(2.2));}
void vertex(){
    if(abs(curl.y)>.001){
        float a=(VERTEX.y-curl.x)*curl.y,s=sin(a),c=cos(a);
        VERTEX.yz=vec2(curl.x+s/curl.y-VERTEX.z*s,(1.-c)/curl.y+VERTEX.z*c);
        NORMAL.yz=vec2(NORMAL.y*c-NORMAL.z*s,NORMAL.y*s+NORMAL.z*c);
    }
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 paint=texture(picture,UV).rgb*tint*COLOR.rgb,n=normalize(wn);
    bool inside=indoors(wp);
    vec3 ambient=lin(paint*(inside?room_day(wp,n):vec3(.52,.593,.701)+n.y*vec3(.097,.094,.082)));
    ALBEDO=max(vec3(0.),lin(paint*(1.064+.06*n.y)*vec3(1.025,.972,.843)+vec3(.044,.032,.02))-ambient);
    EMISSION=ambient*farm_fill;
    if(inside){
        vec3 lamp=room_lamp(wp,n,farm_evening.y);
        if(thin)lamp=max(lamp,room_lamp(wp,-n,farm_evening.y)*.85);
        EMISSION+=lin(paint)*lamp*glare;
    }
    else ALBEDO*=passing_cloud(wp.xz,TIME);
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.73+.29,0.,1.)*smoothstep(0.,.12,dot(NORMAL,LIGHT));
    DIFFUSE_LIGHT+=vec3(l*ATTENUATION)*LIGHT_COLOR/PI;
}
