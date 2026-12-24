shader_type canvas_item;
// A key in pencil: its body, the smaller top and strokes on the slope between them. The mouse has one of its buttons shaded in red.
// The noise is that of paper.gdshader, all sizes are in pixels of the drawing.
uniform vec2 size=vec2(28.);
// 0 a key, a mouse with 1 the left, 2 the right, 3 the middle button shaded, above that none.
uniform int mouse=0;
uniform float seed=0.;
const vec3 PENCIL=vec3(.271,.18,.141);
const vec3 RED=vec3(.72,.2,.14);

float h(float n){return fract(sin(n*127.1+11.7)*43758.5453);}
float n(float t){float i=floor(t),f=fract(t);return mix(h(i),h(i+1.),f*f*(3.-2.*f));}
void over(inout vec4 c,vec3 ink,float a){float o=a+c.a*(1.-a);c.rgb=mix(c.rgb*c.a,ink,a)/max(o,.0001);c.a=o;}
float cover(float d){return smoothstep(.5,-.5,d);}
// Distance to a round box from a to b, its side wanders like a line drawn by hand.
float box(vec2 p,vec2 a,vec2 b,float r,float s){
    vec2 q=abs(p-(a+b)*.5)-(b-a)*.5+r;
    float turn=atan(p.y-(a.y+b.y)*.5,p.x-(a.x+b.x)*.5)*4.;
    return length(max(q,0.))+min(max(q.x,q.y),0.)-r+(n(turn+s+seed*13.+40.)-.5)*.8;
}
float stroke(float d,float w,vec2 p){return smoothstep(.45,-.45,abs(d)-w*(.38+.3*n((p.x+p.y*1.3)*.09+seed)));}
float hatch(vec2 p,float lane){
    float x=p.x-(size.y-p.y)*.7,all=0.;
    for(float i=-1.;i<2.;i++){
        float k=floor(x/lane)+i,mid=(k+.5)*lane+(h(k+seed)-.5)*1.2;
        all=max(all,smoothstep(.45,-.45,abs(x-mid)*.8-.62-.3*n(p.y*.2+k*7.)));
    }
    return all;
}

void fragment(){
    vec2 p=UV*size;
    vec4 c=vec4(PENCIL,0.);
    float body=box(p,vec2(1.2),size-1.2,mouse>0?size.x*.5-1.2:5.5,0.);
    if(mouse>0){
        vec2 mid=size*vec2(.5,.42);
        float wheel=box(p,vec2(mid.x-3.,3.8),vec2(mid.x+3.,mid.y-1.6),3.,20.);
        float button=mouse==3?wheel:max(max(body+1.4,p.y-mid.y),mouse==2?mid.x-p.x:p.x-mid.x);
        if(mouse<4)over(c,RED,max(hatch(p,2.6),mouse==3?.7:.35)*.85*cover(button));
        float line=min(abs(p.y-mid.y-(n(p.x*.2)-.5)*.8),p.y<mid.y?abs(p.x-mid.x-(n(p.y*.2+9.)-.5)*.8):1e3);
        over(c,PENCIL,smoothstep(1.1,.3,line)*.85*cover(body+.6)*(mouse==3?1.-cover(wheel):1.));
        if(mouse==3)over(c,PENCIL,stroke(wheel,1.3,p)*.9);
    }else{
        float top=box(p,vec2(4.2,3.2),size-vec2(4.2,7.),3.5,70.);
        over(c,PENCIL,hatch(p,3.1)*.38*cover(body)*(1.-cover(top)));
        over(c,PENCIL,stroke(top,1.3,p)*.8);
    }
    over(c,PENCIL,stroke(body,1.8,p)*.95);
    COLOR=c;
}
