shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "daylight.gdshaderinc"
// Distant trees from MooTest: painted leaf cards, or bark when cards is off.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform bool cards=true;
#include "land.gdshaderinc"
const vec3 SUN=vec3(1.75,1.62,1.365);
varying float sunlit;
varying vec3 tint;

void vertex(){
    vec3 base=MODEL_MATRIX[3].xyz;
    vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    sunlit=cloud_light(w.xz,TIME);
    float rank=fract(sin(dot(floor(base.xz*3.),vec2(21.41,27.13)))*1541.781);
    tint=mix(vec3(.82,.93,.98),vec3(1.1,1.02,.82),rank);
}

void fragment(){
    FOG=valley_air((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,length(VERTEX),TIME);
    vec4 t=texture(atlas,UV);
    // Vertex colour is stored halved.
    ALBEDO=t.rgb*COLOR.rgb*2.*tint;
    NORMAL=FRONT_FACING?NORMAL:-NORMAL;
    if(cards){
        float mip=textureQueryLod(atlas,UV).x;
        float edge=abs(dot(normalize(cross(dFdx(VERTEX),dFdy(VERTEX))),VIEW));
        // Hide cards seen edge-on and keep the crowns full in the distance.
        if(t.a*(1.+max(mip,0.)*.28)*smoothstep(.16,.46,edge)<.45){discard;}
    }
    float up=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y*.5+.5;
    EMISSION=ALBEDO*mix(vec3(.26,.34,.3),vec3(.45,.6,.85),up);
    EMISSION*=farm_fill;
}

void light(){
    float x=clamp((dot(NORMAL,LIGHT)+.3)/1.3,0.,1.);
    float l=mix(x,smoothstep(.12,.62,x),.6);
    float through=pow(max(dot(-VIEW,LIGHT),0.),3.)*.55;
    DIFFUSE_LIGHT+=(l*vec3(1.06,1.,.86)+through*vec3(.9,1.,.35))*ATTENUATION*sunlit*SUN*LIGHT_COLOR/PI;
}
