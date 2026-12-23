shader_type spatial;
render_mode cull_back, depth_draw_never, world_vertex_coords;
// What runs out of a pail or a cloth, see pour() in scripts/game.gd. A row of the mesh is a time of the fall, so whatever is on the
// water falls with it. It leaves the rim as a wide thin sheet, draws together to a rope and tears into drops. Instance 0 is the body,
// the others are thin strands beside it.
uniform vec3 from;
uniform vec3 to;
// Seconds of the fall, and seconds since it began and since it was stopped. After that it runs dry for EBB seconds, as in game.gd.
uniform float fall=.4;
uniform vec2 since;
uniform float wide=.1;
// The more alpha, the thicker the liquid.
uniform vec4 tint : source_color=vec4(1.);
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
const float EBB=.35;
varying float left;
varying float seed;
varying float flood;
float wave(float x){return (sin(x)+sin(x*1.71+1.3)+sin(x*.53+4.1))*.4;}
vec3 skin(float t,float turn,float k){
    // When this water left the rim.
    float born=since.x-t*fall;
    float much=smoothstep(-.02,.12,born)*(1.-smoothstep(0.,EBB,since.y-t*fall));
    vec3 way=to-from;
    vec3 along=normalize(vec3(way.x,2.*way.y*t,way.z));
    vec3 across=normalize(cross(vec3(way.x,0.,way.z)+vec3(1e-4,0.,0.),vec3(0.,1.,0.)));
    vec3 thick=cross(across,along);
    vec3 p=vec3(from.x+way.x*t,from.y+way.y*t*t,from.z+way.z*t);
    float a,b;
    if(k<.5){
        float rope=smoothstep(0.,.5,t);
        // The rope is now flat, now round.
        float flat_=.35*sin(t*11.+.6*wave(born*5.))*rope;
        a=wide*mix(.5,.115,rope)*(1.+flat_);
        b=wide*mix(.05,.10,rope)*(1.-flat_);
        float lumps=1.+mix(.10,.55,t*t)*wave(born*48.);
        a*=lumps;
        b*=lumps;
        p+=(across*wave(born*13.)+thick*wave(born*11.+2.))*wide*.16*t;
    }else{
        // Strands run down from the ends of the sheet and soon are rows of drops.
        float lane=(k-2.5)*.29;
        float torn=smoothstep(.12,.5,t+.12*wave(k*5.));
        a=b=wide*mix(.055,.075,t)*mix(1.,max(0.,wave(born*(52.+7.*k)+k*9.)*1.5+.1),torn);
        p+=across*wide*(lane*(1.-.45*smoothstep(0.,.5,t))+t*.5*wave(born*9.+k*4.));
        p+=normalize(vec3(way.x,0.,way.z)+vec3(1e-4,0.,0.))*wide*t*(.35*wave(born*8.+k*6.)-.1);
    }
    much=sqrt(max(much,0.));
    return p+(across*cos(turn)*a+thick*sin(turn)*b)*much;
}
void vertex(){
    // It comes from inside, over the rim.
    float k=float(INSTANCE_ID),t=mix(-.12,1.,UV.y),turn=UV.x*TAU;
    vec3 p=skin(t,turn,k);
    vec3 n=cross(skin(t+.012,turn,k)-p,skin(t,turn+.05,k)-p);
    VERTEX=p;
    NORMAL=dot(n,n)>1e-16?normalize(n):vec3(0.,1.,0.);
    left=since.x-t*fall;
    seed=k*.37;
    flood=t;
}
void fragment(){
    float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    float stroke=texture(bristle,vec2(UV.x*.5+seed,left*1.3)).r-.5;
    ALBEDO=clamp(tint.rgb*(1.+mix(.9,.3,tint.a)*stroke+mix(.35,-.12,tint.a)*rim*rim),0.,1.);
    // Clear water shows at its edges.
    ALPHA=clamp(mix(tint.a,1.,.75*rim*rim)+.2*stroke*(1.-tint.a),0.,1.)*smoothstep(1.,.93,flood);
    ROUGHNESS=mix(.08,.35,tint.a);
    SPECULAR=.6;
    // Light goes through it, so its shadow side is not dark.
    EMISSION=ALBEDO*mix(.30,.62,tint.a);
    ALBEDO*=.5;
}
