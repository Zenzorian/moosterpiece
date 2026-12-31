shader_type canvas_item;
render_mode unshaded, skip_vertex_transform;
// The painting of the evening, strip by strip over the sketch: broad strokes first, small ones last and only where there is something small.
// With skill she covers the whole sheet, keeps to the forms, mixes richer and dares to lay the paint on thick.
#include "strokes.gdshaderinc"
// Where the strokes of each size begin, and half of their width and length.
const int FROM[5]={0,700,3700,12700,40700};
const float WIDE[4]={36.,17.,7.5,3.};
const float LONG[4]={120.,60.,32.,17.};
// The paints of her father in the order of his letters: blue, yellow, red, white. Without them she has earth colours, green and black.
uniform int paints=4;
uniform vec3 paper=vec3(.957,.925,.859);
uniform sampler2D opened : filter_linear, repeat_disable, hint_default_white;
varying flat vec4 tint;
varying flat vec3 own;
float luma(vec3 c){return dot(c,vec3(.3,.59,.11));}
// What comes out of the tubes she owns.
vec3 mixed(vec3 c){
    float low=min(c.r,min(c.g,c.b));
    float blue=max(0.,c.b-max(c.r,c.g)),yellow=max(0.,min(c.r,c.g)-c.b),red=max(0.,c.r-max(c.g,c.b));
    if(paints<1)c=mix(c,vec3(luma(c)),smoothstep(0.,.12,c.b-c.r)*.85);
    if(paints<2)c+=vec3(-.12,-.26,.34)*yellow;
    if(paints<3)c+=vec3(-.46,.08,.02)*red;
    return c;
}
void vertex(){
    int i=INSTANCE_ID,layer=0;
    while(layer<3&&i>=FROM[layer+1])layer++;
    float seed=chance(float(i)),unit=size.y/800.;
    vec2 p=spread(i-FROM[layer])*size;
    float wide=WIDE[layer]*mix(.7,1.25,chance(float(i)+.41))*unit,half_long=LONG[layer]*mix(.6,1.2,chance(float(i)+.31))*unit;
    float lod=float(4-layer);
    vec3 c=seen(p,lod);
    vec2 far=textureLod(lines,p/size,3.).rg;
    // The first pictures leave out much: the far things, the rims of the sheet.
    float cover=layer==0?1.4*smoothstep(.2,.65,skill):layer==1?mix(.6,1.4,smoothstep(0.,.65,skill)):layer==2?smoothstep(.1,.7,skill)*1.4:smoothstep(.4,1.,skill)*1.4;
    cover*=mix(1.,smoothstep(.0,.25,far.g+.04),(1.-smoothstep(.2,.6,skill))*.7);
    vec2 rim=min(p,size-p)/unit;
    float gap=min(rim.x,rim.y)-mix(70.,-60.,smoothstep(0.,.6,skill))*(.4+.8*grain(p/unit/70.));
    // Something smaller than this stroke is here.
    float small=length(seen(p,max(0.,lod-1.5))-seen(p,lod+1.5));
    if(layer==3)cover*=smoothstep(.05,.16,small+.5*textureLod(study,p/size,0.).b);
    bool lies=seed<cover&&gap>0.;
    // Without blue the sky stays paper.
    if(paints<1&&c.b>c.r+.08&&c.b>c.g)lies=false;
    float light=luma(c);
    // A beginner fills the outlines with one pale colour, later come the warm lights and the cool shades.
    vec3 flat_=c*(floor(light*4.+.5)/4.+.08)/max(light,.05);
    c=mix(flat_,c,smoothstep(0.,.5,skill));
    c=mixed(c);
    c=mix(vec3(luma(c)),c,mix(.95,1.08,skill));
    c+=(light-.45)*vec3(.07,.02,-.09)*skill;
    c+=(vec3(chance(float(i)+.13),chance(float(i)+.57),chance(float(i)+.83))-.5)*mix(.03,.11,skill);
    c=mix(paper,c,mix(.74,1.,smoothstep(0.,.4,skill)));
    // Water in the paint, and without white the lights are bare paper.
    float thick=mix(.38,.97,smoothstep(0.,.85,skill));
    if(paints<4){
        thick*=1.-.75*smoothstep(.72,.95,light);
        c=min(c,paper);
    }
    if(layer==0)thick*=mix(.7,1.,skill);
    vec2 habit=vec2(1.,mix(-.35,.25,grain(p/unit/160.)));
    if(far.g>.5&&layer>0)habit=vec2(.35,1.);
    vec2 way=flow(p,vec2(1.,.1),normalize(habit));
    float s=UV.x*2.-1.;
    if(s<0.)way=-way;
    p+=(vec2(chance(float(i)+.11),chance(float(i)+.53))-.5)*mix(12.,.5*WIDE[layer],smoothstep(0.,.6,skill))*unit;
    float open=textureLod(opened,p/size,0.).r;
    float drawn=smoothstep(0.,.07,open-.93*(float(layer)+seed)/4.);
    if(!lies||drawn<=0.){wide=0.;half_long=0.;}
    vec3 here=seen(p,lod);
    float stop=mix(.24,.14,skill);
    for(int k=0;k<7;k++){
        vec2 next=p+way*abs(s)*half_long/7.;
        if(distance(seen(next,max(0.,lod-1.)),here)>stop)break;
        p=next;
        way=normalize(mix(way,flow(p,way,way),.7));
    }
    if(s<0.)way=-way;
    VERTEX=p+vec2(-way.y,way.x)*(UV.y*2.-1.)*wide;
    tint=vec4(clamp(c,0.,1.),thick);
    own=vec3(seed*37.,half_long/max(wide,.01),drawn*2.-1.);
}
void fragment(){
    float s=UV.x*2.-1.,v=UV.y*2.-1.;
    vec2 st=vec2(s*own.y*.05,v*.05)+vec2(own.x,own.x*1.7);
    vec4 hair=texture(bristle,st);
    float streak=texture(bristle,st*vec2(1.6,2.7)+.37).g;
    float h=mix(hair.r,streak,.5);
    // Round at the start, dry and torn at the end.
    float ends=max(0.,1.-(1.-abs(s))*own.y);
    float body=1.-length(vec2(ends,v))+(h-.5)*mix(.5,1.5,smoothstep(.0,1.,s));
    float a=smoothstep(.02,mix(.35,.16,skill),body);
    if(s>own.z)a=0.;
    // Wet paint is darker at its edge, thick paint has furrows that catch the light.
    vec3 c=tint.rgb*(1.-.16*(1.-skill)*smoothstep(.45,.05,body));
    c*=1.+(h-.5)*mix(.18,.78,skill);
    // A ridge along the side of the light, a furrow on the other.
    c*=1.+.11*skill*smoothstep(.45,.95,abs(v))*(v<0.?1.:-1.);
    COLOR=vec4(c,a*tint.a);
}
