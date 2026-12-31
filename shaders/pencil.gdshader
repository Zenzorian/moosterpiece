shader_type canvas_item;
render_mode unshaded, skip_vertex_transform;
// The sketch at noon. The first CONTOURS strokes look for an outline and go along it, the others hatch the shades.
// The hand opens them where it has been, see opened: outlines first, the darkest shades last.
#include "strokes.gdshaderinc"
const int CONTOURS=16000;
uniform sampler2D opened : filter_linear, repeat_disable, hint_default_white;
// How much of the sketch is seen through the paint.
uniform float through=1.;
varying float press;
varying float seed;
varying vec2 at;
varying float end;
void vertex(){
    int i=INSTANCE_ID;
    seed=chance(float(i));
    vec2 p=spread(i)*size;
    float unit=size.y/800.;
    float s=UV.x*2.-1.;
    // Far things are light.
    float near=smoothstep(0.,.35,textureLod(lines,p/size,3.).g);
    float when,wide,half_long;
    vec2 dir;
    if(i<CONTOURS){
        for(int k=0;k<6;k++){
            vec2 d=vec2(2.*unit,0.);
            vec2 up=vec2(textureLod(study,(p+d.xy)/size,0.).b-textureLod(study,(p-d.xy)/size,0.).b,textureLod(study,(p+d.yx)/size,0.).b-textureLod(study,(p-d.yx)/size,0.).b);
            p+=up/(length(up)+.02)*2.*unit;
        }
        float edge=textureLod(study,p/size,0.).b;
        press=smoothstep(.18,.85,edge)*mix(.4,1.,seed)*mix(.45,1.,near);
        half_long=mix(9.,mix(22.,46.,skill),pow(chance(float(i)+.31),2.))*unit;
        wide=mix(.9,2.3,edge*seed*near)*unit;
        when=.08+.42*chance(float(i)+.77);
        // The hand is not sure yet: lines beside the outline.
        p+=(vec2(chance(float(i)+.11),chance(float(i)+.53))-.5)*mix(8.,1.6,skill)*unit;
        dir=flow(p,vec2(1.,.2),vec2(1.,0.));
    }else{
        float dark=1.-dot(seen(p,2.5),vec3(.3,.59,.11));
        // The sky stays paper.
        dark=smoothstep(.42,.97,dark)*smoothstep(.0,.06,textureLod(lines,p/size,2.).g);
        float need=chance(float(i)+.23);
        press=smoothstep(need*.9,need*.9+.15,dark)*mix(.16,.80,dark*dark)*mix(.75,1.,near);
        half_long=mix(9.,26.,chance(float(i)+.31))*unit;
        wide=mix(1.2,2.4,seed)*unit;
        when=.35+.55*need;
        // One slant for the whole sheet, a second one across it in the darkest places.
        float slant=radians(mix(-54.,-36.,grain(p/90.)))+(need>.5&&seed>.45?1.05:0.);
        dir=vec2(cos(slant),sin(slant));
    }
    float open=textureLod(opened,p/size,0.).r;
    float drawn=smoothstep(when,when+.10,open);
    end=drawn*2.-1.;
    if(press<.02||drawn<=0.)half_long=0.;
    vec2 way=dir*(s<0.?-1.:1.);
    if(i<CONTOURS)for(int k=0;k<7;k++){
        way=normalize(mix(way,flow(p,way,way),.75));
        p+=way*abs(s)*half_long/7.;
    }else{
        p+=way*abs(s)*half_long;
        // The hand swings round the wrist.
        p+=vec2(-dir.y,dir.x)*(1.-s*s)*half_long*.09;
    }
    if(s<0.)way=-way;
    at=p;
    VERTEX=p+vec2(-way.y,way.x)*(UV.y-.5)*(half_long>0.?wide+1.:0.);
}
void fragment(){
    float s=UV.x*2.-1.;
    if(s>end)discard;
    // The lead lies on the hills of the paper only.
    float tooth=.55*grain(at*.9)+.45*grain(at*.43+7.);
    float strong=press*smoothstep(1.,.55,abs(s))*mix(.75,1.,grain(vec2(s*5.,seed*99.)));
    float a=smoothstep(.62,.12,abs(UV.y-.5))*strong*smoothstep(.18,.62,tooth+strong*.35);
    COLOR=vec4(.20,.19,.215,a*.86*through);
}
