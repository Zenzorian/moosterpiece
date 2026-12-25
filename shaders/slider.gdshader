shader_type canvas_item;
// A slider in pencil: a long round box, shaded in red up to the head, and the head itself. The noise and the strokes are those of
// paper.gdshader and key.gdshader, all sizes are in pixels.
uniform vec2 size=vec2(420.,54.);
// The middle of the head, and 1 when it is in the focus or under the mouse.
uniform float head=17.;
uniform float hot=0.;
uniform float seed=0.;
const vec3 PENCIL=vec3(.271,.18,.141);
const vec3 RED=vec3(.72,.2,.14);
const vec3 PAPER=vec3(1.,.985,.95);
const float HALF=11.;
const float ROUND=16.;

// Of whole numbers and in whole numbers: a rounded sine gave the two sides of a cell different values, and the line had a step there.
float h(float n){uint k=uint(int(n))*1597334677u;k=(k^(k>>15u))*3812015801u;return float((k^(k>>16u))>>8u)/16777216.;}
float n(float t){float i=floor(t),f=fract(t);return mix(h(i),h(i+1.),f*f*(3.-2.*f));}
void over(inout vec4 c,vec3 ink,float a){float o=a+c.a*(1.-a);c.rgb=mix(c.rgb*c.a,ink,a)/max(o,.0001);c.a=o;}
float cover(float d){return smoothstep(.5,-.5,d);}
float stroke(float d,float w,float along){return smoothstep(.45,-.45,abs(d)-w*(.35+.4*n(along*.06+seed)))*(.85+.15*h(floor(along*1.5)+floor(d*2.)*7.));}
// Strokes that lean right, each a little out of its lane and pressed harder here and there.
float hatch(vec2 p,float lane,float wide){
    float x=p.x-(size.y-p.y)*.7,all=0.;
    for(float i=-1.;i<2.;i++){
        float k=floor(x/lane)+i,mid=(k+.5)*lane+(h(k+seed)-.5)*lane*.45+(n(p.y*.12+k*7.)-.5)*1.2;
        all=max(all,smoothstep(.5,-.5,abs(x-mid)*.82-wide*(.6+.5*n(p.y*.15+k*5.)))*(.75+.25*h(k*3.+seed)));
    }
    return all;
}

void fragment(){
    vec2 p=UV*size;
    vec4 c=vec4(PENCIL,0.);
    float mid=size.y*.5;
    // Each long side wanders by itself.
    float side=p.y<mid?0.:70.;
    float wave=(n(p.x/34.+seed+side)-.5)*2.4+(n(p.x/6.+seed+side+400.)-.5)*.6;
    vec2 q=abs(p-size*.5)-vec2(size.x*.5-2.,HALF+wave)+HALF;
    float bar=length(max(q,0.))+min(max(q.x,q.y),0.)-HALF;
    over(c,PAPER,.75*cover(bar));
    // The shading ends unevenly, under the head.
    float done=cover(p.x-head)*cover(bar+2.2+n(p.x*.3+seed));
    over(c,RED,.22*done);
    over(c,RED,.88*hatch(p,4.3,1.75)*done);
    over(c,PENCIL,.3*hatch(p,9.,.5)*cover(head-p.x)*cover(bar+2.5));
    over(c,PENCIL,.9*stroke(bar,1.8,p.x));
    vec2 d=p-vec2(head,mid);
    float turn=atan(d.y,d.x);
    float knob=length(d)-ROUND+1.6+(n(turn*2.+seed+20.)-.5)*1.4;
    vec3 ink=mix(PENCIL,RED,hot);
    over(c,PAPER,cover(knob));
    // The shaded side of the head.
    over(c,ink,.5*hatch(p,3.3,.75)*cover(knob+1.)*smoothstep(-2.,5.,d.x*.45+d.y));
    over(c,ink,.95*stroke(knob,2.3,turn*ROUND+60.));
    COLOR=vec4(c.rgb,c.a*COLOR.a);
}
