#include "daylight.gdshaderinc"
#include "room.gdshaderinc"
global uniform vec3 farm_evening;
// The player's hands and boots, for skin.gdshader and skin_melt.gdshader: lit like meadow.gdshader, but the strokes stay on the model when it moves.
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
// Tint and shape of the skin, baked by Source/skin.py. The tint is stored at 0.8 of its value.
uniform sampler2D tint : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable, hint_normal;
uniform bool baked=false;
uniform float old=0.;
varying vec3 at;
varying vec3 wp;
varying vec3 wn;
varying vec3 wt;
varying vec3 wb;
varying float glaze;
// The wrist and the shin melt into the air. Source/hands.py: across the arm in its radii, and how solid it is there, 1..0.
varying flat vec3 eye;
vec3 limb(vec3 p){return baked?vec3(p.xy/vec2(.0227,.0184),(.082-p.z)/.056):vec3((p.xz-vec2(0.,.0013))/vec2(.0406,.0461),(.2115-p.y)/.0549);}
void vertex(){
    eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
    at=VERTEX;
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=MODEL_NORMAL_MATRIX*NORMAL;
    wt=mat3(MODEL_MATRIX)*TANGENT;
    wb=mat3(MODEL_MATRIX)*BINORMAL;
}
vec3 lin(vec3 c){return pow(max(c,vec3(0.)),vec3(2.2));}
void fragment(){
    vec3 here=limb(at);
#ifdef MELT
    if(IN_SHADOW_PASS||here.z>=1.)discard;
#ifdef DEPTH
    ALPHA=0.;
#else
    // Where the look leaves the arm again: what shows is as solid as the more solid end of that way, so the melting part
    // joins the rest without a seam and one never looks into the hollow model.
    vec3 way=limb(at+at-eye)-here;
    float a=dot(way.xy,way.xy),b=dot(here.xy,way.xy);
    float out_=(-b+sqrt(max(0.,b*b-a*(dot(here.xy,here.xy)-1.))))/max(a,.000001);
    ALPHA=smoothstep(0.,1.,max(here.z,here.z+way.z*max(out_,0.)));
#endif
#else
    if(here.z<1.)discard;
#endif
    vec3 n=normalize(wn),paint=COLOR.rgb;
    if(baked){
        vec3 t=texture(relief,UV).xyz*2.-1.;
        t.z=sqrt(max(0.,1.-dot(t.xy,t.xy)));
        n=normalize(n*t.z+(normalize(wt)*t.x+normalize(wb)*t.y)*1.25);
        paint*=texture(tint,UV).rgb/.8;
    }
    // What melts is lit as if it faced the player, the same for the skin and for the slices inside, so no cut shows.
    n=normalize(mix(n,normalize(CAMERA_POSITION_WORLD-wp),smoothstep(1.,.8,COLOR.a)));
    NORMAL=mat3(VIEW_MATRIX)*n;
    vec2 uv=vec2(at.x-.62*at.z,at.y-.72*at.z-.23*at.x);
    float brush=texture(bristle,uv*3.1).r-.5,fine=texture(bristle,uv*8.).r-.5;
    // Skin is smooth: only a hint of the strokes.
    if(baked){brush*=.4;fine*=.4;}
    paint*=1.+.22*brush+.12*fine;
    // The hand of the old painter: paler, creased, spotted, and with the paint of a long day on it.
    if(baked&&old>0.){
        float crease=smoothstep(.12,.42,abs(texture(bristle,vec2(at.x*5.,at.z*24.)).r-.5));
        float spots=smoothstep(.60,.70,texture(bristle,at.xz*13.+.3).g),dabs=smoothstep(.61,.64,texture(bristle,at.zx*6.+.7).r);
        paint=mix(paint,vec3(dot(paint,vec3(.33)))*vec3(1.08,1.,.93),.35*old);
        paint*=1.-old*(.30*crease+.22*spots);
        paint=mix(paint,at.x+at.z>.0?vec3(.20,.42,.58):vec3(.86,.68,.24),dabs*.8*old);
    }
    // Warmer in the shade than the farm around: blood shines through skin.
    vec3 ambient=paint*(vec3(.640,.605,.650)+n.y*vec3(.097,.094,.082));
    // The light scattered in the skin warms the edges.
    float rim=pow(1.-abs(dot(n,normalize(CAMERA_POSITION_WORLD-wp))),3.);
    ambient+=rim*vec3(.10,.055,.04);
    vec3 lit=paint*(1.064+.06*n.y)*vec3(1.025,.972,.843)+vec3(.044,.032,.02);
    // Fair skin must not burn out to white in the sun.
    if(baked)lit*=vec3(.95,.905,.93);
    ambient=mix(ambient,lit,.35*smoothstep(1.,.45,COLOR.a));
    EMISSION=lin(ambient);
    ALBEDO=max(vec3(0.),lin(lit)-EMISSION);
    glaze=brush*.2+fine*.08;
    EMISSION*=farm_fill;
    // The lamps of the house.
    if(farm_evening.y>0. && indoors(wp))EMISSION+=lin(paint)*room_lamp(wp,n,farm_evening.y);
    ALBEDO*=passing_cloud(wp.xz,TIME);
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.73+.29+glaze,0.,1.);
    float stroke=baked?smoothstep(0.,.9,l):.43*l+.28*smoothstep(.15,.29,l)+.29*smoothstep(.57,.76,l);
    DIFFUSE_LIGHT+=vec3(stroke*ATTENUATION)*LIGHT_COLOR/PI;
}
