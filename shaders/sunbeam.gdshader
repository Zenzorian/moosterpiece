shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 sun;
uniform float strength;
varying vec3 wp;
void vertex(){
    // Extrude the window towards the floor. Narrow the ends inside the barn.
    vec3 axis=normalize(cross(sun,normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz))+vec3(.0001));
    axis.z=0.;
    VERTEX=axis*vec3(1.34,.66,0.)*(UV.x-.5)-sun*(UV.y*2.74/max(sun.y,.35));
    wp=MODEL_MATRIX[3].xyz+VERTEX;
}
void fragment(){
    float edge=smoothstep(0.,.29,min(UV.x,1.-UV.x));
    float streak=.76+.24*sin(UV.x*18.);
    float ends=smoothstep(0.,.02,UV.y)*(1.-smoothstep(.42,1.,UV.y));
    float wall=smoothstep(0.,.47,5.-abs(wp.x-7.5));
    ALBEDO=vec3(1.,.83,.52);
    ALPHA=strength*edge*ends*wall*streak*smoothstep(.4,1.6,distance(wp,CAMERA_POSITION_WORLD))*(1.-smoothstep(14.,20.,distance(wp,CAMERA_POSITION_WORLD)));
}
