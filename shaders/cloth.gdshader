shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "daylight.gdshaderinc"
// The wash cloth under the hand. Its middle is the palm, +Z runs to the wrist, +Y away from the udder.
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
// Heights of the skin under the cloth in metres, sampled by scripts/hands.gd, and how closely the cloth lies on it.
uniform sampler2D form : filter_linear, repeat_disable;
uniform float hug=0.;
// The edges trail behind the motion of the hand.
uniform vec2 trail=vec2(0.);
uniform float wet=0.;
uniform float stain=0.;
// Rolled up and wrung between two hands, along Z.
uniform float twist=0.;
const vec2 SIZE=vec2(.20,.23);
varying float fold;
vec3 shape(vec2 uv){
    vec2 q=uv-.5,p=q*SIZE;
    // Four taps half a cell apart make the coarse heights smooth.
    float h=0.,r=length(p);
    for(int i=0;i<4;i++)h+=.25*texture(form,(uv*8.+.5+vec2(float(i&1),float(i>>1))-.5)/9.).r;
    float limp=.012-5.2*r*r+.012*sin(atan(p.y,p.x)*5.)*smoothstep(.04,.11,r);
    float pleat=sin(q.x*19.+2.2*sin(q.y*7.+1.))*.6+sin(q.y*23.+q.x*9.)*.4;
    float loose=smoothstep(.030,.10,r);
    vec3 open=vec3(p.x*mix(.70,1.,hug)-trail.x*loose,mix(limp,h,hug)+.0035+.0035*pleat*loose+.002*(1.-loose),p.y*mix(.70,1.,hug)-trail.y*loose);
    float turn=uv.x*11.+q.y*26.,thick=(.011+.007*uv.x)*(1.+.16*sin(turn*2.));
    return mix(open,vec3(cos(turn)*thick,sin(turn)*thick,p.y),twist);
}
void vertex(){
    vec3 a=shape(UV),b=shape(UV+vec2(.012,0.)),c=shape(UV+vec2(0.,.012));
    VERTEX=a;
    NORMAL=normalize(cross(c-a,b-a));
    // The heights are coarse: in depth the cloth wins over skin that would poke through.
    vec4 v=MODELVIEW_MATRIX*vec4(a,1.),near=PROJECTION_MATRIX*vec4(v.xyz*(1.-.011/length(v.xyz)),1.);
    POSITION=PROJECTION_MATRIX*v;
    POSITION.z=near.z/near.w*POSITION.w;
    fold=.5+.5*sin((UV.x-.5)*19.+2.2*sin((UV.y-.5)*7.+1.));
}
void fragment(){
    if(!FRONT_FACING)NORMAL=-NORMAL;
    vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
    float brush=texture(bristle,UV*.7).r-.5,fine=texture(bristle,UV*2.6+.3).r-.5;
    float edge=.5-abs(UV.x-.5);
    // Red stripes along two sides, as on the rim of the pail.
    float red=max(smoothstep(.006,.010,abs(edge-.085))<.5?1.:0.,1.-smoothstep(.020,.024,abs(edge-.150)));
    vec3 col=mix(vec3(1.,.941,.784),vec3(.706,.267,.216),red);
    col*=1.+.05*sin(UV.x*560.)*sin(UV.y*640.)+.16*brush+.10*fine-.16*(1.-fold);
    float mud=stain*smoothstep(.35,.75,.55+brush+.6*fine);
    col=mix(col,vec3(.50,.385,.27),.62*mud);
    col*=mix(vec3(1.),vec3(.76,.755,.77),wet);
    float rim=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
    vec3 ambient=col*(vec3(.60,.625,.71)+.088*n.y)+vec3(.05,.045,.04)*rim;
    EMISSION=pow(max(vec3(.001),ambient),vec3(2.2));
    ALBEDO=max(vec3(0.),pow(col*vec3(1.16,1.061,1.026)+.02,vec3(2.2))-EMISSION);
    EMISSION*=farm_fill;
    ALBEDO*=passing_cloud(MODEL_MATRIX[3].xz,TIME);
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.74+.32,0.,1.);
    l+=.5*wet*pow(max(0.,dot(NORMAL,normalize(LIGHT+VIEW))),24.);
    DIFFUSE_LIGHT+=vec3((.47*l+.27*smoothstep(.08,.42,l)+.26*smoothstep(.45,.88,l))*ATTENUATION)*LIGHT_COLOR/PI;
}
