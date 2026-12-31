shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A drop of the warm rain, a short stroke along its way that turns to the eye, or the splash it leaves. scripts/rain.gd has the places.
#include "daylight.gdshaderinc"
uniform bool splash;
varying float fade;

void vertex(){
    vec3 at=MODEL_MATRIX[3].xyz;
    // The drop has gone into the ground a little before it stopped.
    if(splash)at.y+=.07;
    float size=length(MODEL_MATRIX[0].xyz);
    vec3 view=CAMERA_POSITION_WORLD-at;
    float d=length(view);
    vec3 up=splash?INV_VIEW_MATRIX[1].xyz:normalize(vec3(-.06,1.,-.03));
    vec3 side=normalize(cross(up,view));
    // Never thinner than a pixel or so, or it flickers: far away it gets fainter instead.
    float wide=splash?size*(1.+2.*INSTANCE_CUSTOM.y):.005+.0012*d;
    float tall=splash?size*(.5+sin(INSTANCE_CUSTOM.y*PI)):size;
    VERTEX=(inverse(MODEL_MATRIX)*vec4(at+side*VERTEX.x*wide+up*(VERTEX.y+(splash?.5:0.))*tall,1.)).xyz;
    fade=smoothstep(.5,1.4,d)*(1.-smoothstep(8.,12.,d)*.8)*(splash?1.-INSTANCE_CUSTOM.y:1.);
}
void fragment(){
    vec2 co=UV*2.-1.;
    // The splash is a small crown: two strokes that lean apart.
    float a=splash?(1.-smoothstep(.0,.22,abs(abs(co.x)-.25-.45*(1.-UV.y))))*(1.-abs(co.y)):(1.-co.x*co.x)*(1.-smoothstep(.5,1.,abs(co.y)));
    ALBEDO=vec3(.86,.93,.97)*mix(vec3(1.),farm_fill,.5);
    ALPHA=a*fade*(splash?.8:.5);
}
