shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "daylight.gdshaderinc"
// The player's hands and boots: lit like meadow.gdshader, but the strokes stay on the model when it moves.
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
// Tint and shape of the skin, baked by Source/skin.py. The tint is stored at 0.8 of its value.
uniform sampler2D tint : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable, hint_normal;
uniform bool baked=false;
varying vec3 at;
varying vec3 wp;
varying vec3 wn;
varying vec3 wt;
varying vec3 wb;
varying float glaze;
void vertex(){
    at=VERTEX;
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=MODEL_NORMAL_MATRIX*NORMAL;
    wt=mat3(MODEL_MATRIX)*TANGENT;
    wb=mat3(MODEL_MATRIX)*BINORMAL;
}
vec3 lin(vec3 c){return pow(max(c,vec3(0.)),vec3(2.2));}
void fragment(){
    // COLOR.a falls to zero towards the wrist and the shin. TAA shifts the picture by a part of a pixel, another one
    // every frame: the same number shifts the grain, so the frames add up to a smooth fade.
    float seed=PROJECTION_MATRIX[2].x*VIEWPORT_SIZE.x;
    float grain=IN_SHADOW_PASS?.98:fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715)))+seed);
    if(COLOR.a<max(grain,.004))discard;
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
    ALBEDO*=passing_cloud(wp.xz,TIME);
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.73+.29+glaze,0.,1.);
    float stroke=baked?smoothstep(0.,.9,l):.43*l+.28*smoothstep(.15,.29,l)+.29*smoothstep(.57,.76,l);
    DIFFUSE_LIGHT+=vec3(stroke*ATTENUATION)*LIGHT_COLOR/PI;
}
