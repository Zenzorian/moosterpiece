shader_type canvas_item;
// A key in pencil: its body, the smaller top and strokes on the slope between them. The mouse has one of its buttons shaded in red.
// The noise is that of paper.gdshader, all sizes are in pixels of the drawing. For scripts/lesson.gd it is bigger, the button goes down
// and there is an arrow.
uniform vec2 size=vec2(28.);
// 0 a key, a mouse with 1 the left, 2 the right, 3 the middle button shaded, 4 and 5 those at its side, above that none. -1 is an
// arrow down, -2 a bar, -3 a ring round a key, -4 an arrow with a head at both ends.
uniform int mouse=0;
// How far the key or the button is down, how much of the arrow is drawn and of the bar shaded.
uniform float press=0.;
// Pixels of the screen for one of the drawing. A big one keeps the thin lines of the pencil, its button is pale until it is pressed.
uniform float zoom=1.;
uniform float seed=0.;
// The paper left round an arrow that is cut out and hangs in the world, see scripts/guide.gd.
uniform float rim=0.;
const vec3 PENCIL=vec3(.271,.18,.141);
const vec3 RED=vec3(.72,.2,.14);
const vec3 PAPER=vec3(.995,.98,.945);

float h(float n){return fract(sin(n*127.1+11.7)*43758.5453);}
float n(float t){float i=floor(t),f=fract(t);return mix(h(i),h(i+1.),f*f*(3.-2.*f));}
void over(inout vec4 c,vec3 ink,float a){float o=a+c.a*(1.-a);c.rgb=mix(c.rgb*c.a,ink,a)/max(o,.0001);c.a=o;}
float thin(){return zoom>1.?1.6/zoom:1.;}
float cover(float d){return smoothstep(.5,-.5,d*zoom);}
// Distance to a round box from a to b, its side wanders like a line drawn by hand.
float box(vec2 p,vec2 a,vec2 b,float r,float s){
    vec2 q=abs(p-(a+b)*.5)-(b-a)*.5+r;
    float turn=atan(p.y-(a.y+b.y)*.5,p.x-(a.x+b.x)*.5)*4.;
    return length(max(q,0.))+min(max(q.x,q.y),0.)-r+(n(turn+s+seed*13.+40.)-.5)*.8;
}
float stroke(float d,float w,vec2 p){return smoothstep(.45,-.45,(abs(d)-w*thin()*(.38+.3*n((p.x+p.y*1.3)*.09+seed)))*zoom);}
float hatch(vec2 p,float lane){
    float x=p.x-(size.y-p.y)*.7,all=0.;
    for(float i=-1.;i<2.;i++){
        float k=floor(x/lane)+i,mid=(k+.5)*lane+(h(k+seed)-.5)*1.2;
        all=max(all,smoothstep(.45,-.45,(abs(x-mid)*.8-(.62+.3*n(p.y*.2+k*7.))/(zoom>1.?2.2:1.))*zoom));
    }
    return all;
}

void fragment(){
    vec2 p=UV*size;
    vec4 c=vec4(PENCIL,0.);
    vec2 mid=size*vec2(.5,.42);
    bool big=zoom>1.;
    // The pressed button sinks at its front end.
    if(p.y<mid.y&&(mouse==1&&p.x<mid.x||mouse==2&&p.x>mid.x))p.y-=press*2.2*(1.-p.y/mid.y);
    float body=box(p,vec2(1.2),size-1.2,mouse==0?5.5:min(size.x,size.y)*.5-1.2,0.);
    if(mouse==-1||mouse==-4){
        // The shaft gets wider towards the head, between two heads it is even.
        p.y-=rim;
        float end=mix(9.,size.y-1.-2.*rim,press),t=end-p.y,x=abs(p.x-mid.x+(n(p.y*.12)-.5)*1.2);
        if(mouse==-4)t=min(t,p.y-1.);
        body=min(max(x-1.1-(mouse==-4?.6:.9*p.y/end)-(n(p.y*.5+step(mid.x,p.x)*50.)-.5)*.4,max(1.-p.y,8.-t)),max((x-t*.6)*.86,t-9.-(n(p.x*.4)-.5)));
        if(rim>0.){
            float edge=body-rim*(.8+.3*n((p.x+p.y)*.9));
            over(c,PENCIL,.3*smoothstep(.7,-.3,edge));
            over(c,PAPER,cover(edge));
        }
        over(c,RED,max(hatch(p,2.6),.78)*.85*cover(body));
    }else if(mouse==-3){
        float r=size.x<size.y?size.x*.5-1.2:11.;
        body=max(box(p,vec2(1.2),size-1.2,r,0.),-box(p,vec2(5.4),size-5.4,r-4.2,30.));
        over(c,RED,max(hatch(p,2.6),.78)*cover(body));
    }else if(mouse==-2){
        // Each long side wanders by itself.
        body=length(max(abs(p-size*.5)-vec2((size.x-size.y)*.5,0.),0.))-size.y*.5+1.2+(n(p.x*.3+step(size.y*.5,p.y)*60.)-.5)*.5;
        over(c,RED,max(hatch(p,2.6),.78)*.85*cover(max(body+.6,p.x-size.x*press-(n(p.y)-.5))));
    }else if(mouse>0){
        // The big mouse is a cut-out: it covers what it goes over.
        if(big)over(c,PAPER,cover(body));
        float wheel=box(p,vec2(mid.x-3.,3.8),vec2(mid.x+3.,mid.y-1.6),3.,20.);
        // The wanderings of so small a box would show on it.
        if(big)wheel=length(vec2(UV.x*size.x-mid.x,max(abs(UV.y*size.y-7.2)-1.9,0.)))-1.5;
        float button=mouse==3?wheel:max(max(body+1.4,p.y-mid.y),mouse==2?mid.x-p.x:p.x-mid.x);
        if(big&&mouse>3)button=max(max(body+.6,p.x-4.5),abs(p.y-size.y*.56)-4.5);
        float ink=max(hatch(p,2.6),mix(mouse==3?.7:.35,1.2,press));
        if(big)ink=max(hatch(p,2.6)*.3,press*(.8+.2*hatch(p,2.6)))*(mouse==3?1.:1.-cover(wheel));
        if(mouse<4||big&&mouse<6)over(c,RED,ink*.85*cover(button));
        float line=min(abs(p.y-mid.y-(n(p.x*.2)-.5)*.8),p.y<mid.y?abs(p.x-mid.x-(n(p.y*.2+9.)-.5)*.8):1e3);
        over(c,PENCIL,smoothstep(.4,-.4,(line-.7*thin())*zoom)*.85*cover(body+.6)*(mouse==3||big?1.-cover(wheel):1.));
        if(mouse==3||big)over(c,PENCIL,stroke(wheel,1.3,p)*.9);
        if(big&&mouse>3&&mouse<6)over(c,PENCIL,stroke(button,1.3,p)*.9*cover(body));
        // The shaded side.
        if(big)over(c,PENCIL,.42*hatch(p,2.1)*cover(body+1.)*smoothstep(2.,8.,p.x*.55+p.y-size.y*.95));
    }else{
        float top=box(p,vec2(4.2,3.2+press*2.6),size-vec2(4.2,7.-press*2.6),3.5,70.);
        over(c,PENCIL,hatch(p,3.1)*.38*cover(body)*(1.-cover(top)));
        over(c,RED,.6*press*cover(top));
        over(c,PENCIL,stroke(top,1.3,p)*.8);
    }
    if(mouse!=-3)over(c,PENCIL,stroke(body,1.8,p)*.95);
    COLOR=vec4(c.rgb,c.a*COLOR.a);
}
