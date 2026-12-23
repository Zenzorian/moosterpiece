shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
// One painted dab of an effect, see scripts/effects.gd: a drop, a puff of dust or a ring on water.
uniform int shape=0;
uniform vec2 grow=vec2(1.);
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
varying float age;
varying float seed;
varying float near;
void vertex(){
    seed=fract(float(INSTANCE_ID)*.618);
    // Some are gone earlier.
    age=min(1.,INSTANCE_CUSTOM.y*(1.+.45*seed));
    vec3 at=MODEL_MATRIX[3].xyz;
    // Nothing fills the view right before the eyes.
    near=smoothstep(.25,.6,distance(at,CAMERA_POSITION_WORLD));
    vec2 p=vec2(UV.x-.5,.5-UV.y)*length(MODEL_MATRIX[1].xyz)*mix(grow.x,grow.y,1.-(1.-age)*(1.-age));
    if(shape==2){
        VERTEX=at+vec3(p.x,0.,p.y);
    }else{
        vec3 look=normalize(CAMERA_POSITION_WORLD-at);
        // A drop is drawn out along its way.
        vec3 up=shape==0?normalize(MODEL_MATRIX[1].xyz):vec3(0.,1.,0.);
        vec3 right=normalize(cross(up,look)+vec3(1e-4,0.,0.));
        VERTEX=at+right*p.x+cross(look,right)*p.y;
    }
}
void fragment(){
    vec2 p=vec2(UV.x-.5,.5-UV.y)*2.;
    float d=length(p),a,light=1.;
    float dab=texture(bristle,UV*.23+vec2(seed,seed*7.3)).r-.5;
    if(shape==0){
        a=.8*smoothstep(1.,.7,length(vec2(p.x*2.1,p.y)));
        light=.9+.2*smoothstep(.5,-.4,p.x*2.+p.y);
    }else if(shape==1){
        a=.5*smoothstep(0.,.75,1.-d+dab*.9-age*.5);
        light=1.+.25*dab;
    }else{
        a=smoothstep(.10,.01,abs(d-.86+.1*dab))*(1.-age);
    }
    ALBEDO=pow(clamp(COLOR.rgb*light,0.,1.),vec3(2.2));
    ALPHA=a*COLOR.a*near*smoothstep(1.,.78,age);
}
