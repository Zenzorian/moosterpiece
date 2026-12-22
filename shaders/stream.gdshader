shader_type spatial;
render_mode unshaded, shadows_disabled;
// A squirt of milk: a thread that swells and thins as it runs and falls into drops lower down.
varying float fallen;
float hash(float x){return fract(sin(x*91.7)*437.6);}
float swell(float x){return mix(hash(floor(x)),hash(floor(x)+1.),smoothstep(0.,1.,fract(x)));}
void vertex(){
    fallen=(.5-VERTEX.y)*length(MODEL_MATRIX[1].xyz);
    float run=fallen-TIME*2.9;
    VERTEX.xz*=mix(.8+.5*swell(run*70.),1.9*smoothstep(.25,.75,swell(run*55.)),smoothstep(.05,.22,fallen));
    VERTEX.x+=.0016*sin(run*31.)*smoothstep(.02,.2,fallen);
}
void fragment(){
    ALBEDO=pow(mix(vec3(.80,.77,.74),vec3(.985,.96,.91),smoothstep(-.2,.7,NORMAL.y+.5*NORMAL.x+.3)),vec3(2.2));
}
