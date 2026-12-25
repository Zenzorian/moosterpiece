shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "daylight.gdshaderinc"
void vertex(){
    // Every bird of the wedge flaps and sways on its own. UV.y is the distance to the wing root.
    float own=float(INSTANCE_ID)*1.7;
    float flap=smoothstep(-.5,.3,sin(TIME*.9+own));
    VERTEX.y+=UV.y*(.05+.26*flap*sin(TIME*11.+own));
    VERTEX.y+=.16*sin(TIME*1.1+own);
    VERTEX.x+=.12*cos(TIME*.7+own);
}
void fragment(){
    FOG=valley_air((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,length(VERTEX),TIME);
    ALBEDO=vec3(.078,.095,.133)*farm_fill;
}
