shader_type canvas_item;
// Button torn from the upgrade sheet's paper: shadow, layers at the lower edge, grain, pencil frame and hatching.
// All noise runs in pixels, so a long label never stretches the edge.
uniform vec2 size=vec2(160.,58.);
uniform float margin=20.;
// Button.DrawMode: 0 normal, 1 pressed, 2 hover, 3 disabled, 4 hover and pressed.
uniform int mode=0;
const vec3 PENCIL=vec3(.271,.18,.141);
const vec3 GREY=vec3(.29);
const float HATCH=.3;

float h(float n){return fract(sin(n*127.1+11.7)*43758.5453);}
float n(float t){float i=floor(t),f=fract(t);return mix(h(i),h(i+1.),f*f*(3.-2.*f));}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);float k=i.x+i.y*157.;return mix(mix(h(k),h(k+1.),f.x),mix(h(k+157.),h(k+158.),f.x),f.y);}
float torn(float t,float s){return (n(t/19.+s)-.5)*4.6+(n(t/5.5+s+400.)-.5)*2.2;}
// Pixels inside the torn sheet; s moves the noise.
float sheet(vec2 p,float s){return min(min(p.y-torn(p.x,s),size.y-p.y-torn(p.x,s+70.)),min(p.x-torn(p.y,s+140.),size.x-p.x-torn(p.y,s+210.)));}
float wobble(float t,float s){return 7.+(n(t/34.+s)-.5)*2.+(n(t/5.+s+400.)-.5)*.4;}
float cover(float d){return smoothstep(-.5,.5,d);}
float tooth(vec2 p){return n2(vec2(p.x+p.y*.2,p.y)/4.)*1.1+n2(p/1.75+37.)*.55;}
void over(inout vec4 c,vec3 ink,float a){float o=a+c.a*(1.-a);c.rgb=mix(c.rgb*c.a,ink,a)/max(o,.0001);c.a=o;}

varying float opacity;
void vertex(){opacity=COLOR.a;}

void fragment(){
    bool pressed=mode==1||mode==4,hover=mode==2,off=mode==3;
    float lift=pressed?2.5:hover?-2.:0.;
    vec2 p=UV*(size+2.*margin)-margin-vec2(0.,lift);
    // Shadow.
    float blur=pressed||off?2.:hover?10.:6.;
    vec2 q=abs(p-vec2(0.,pressed||off?.8:hover?6.:3.)-size*.5)-size*.5;
    float away=length(max(q,0.))+min(max(q.x,q.y),0.);
    vec4 c=vec4(.118,.055,.016,(off?.25:.5)*(1.-smoothstep(-blur,blur,away)));
    // Thickness of the sheet.
    float thick=pressed?.35:off?.25:1.;
    over(c,vec3(.725,.663,.533),cover(sheet(p-vec2(0.,4.4*thick),93.6)));
    over(c,vec3(.851,.8,.682),cover(sheet(p-vec2(0.,3.2*thick),93.4)));
    over(c,vec3(.776,.718,.576),cover(sheet(p-vec2(0.,2.1*thick),93.1)));
    over(c,vec3(.925,.886,.792),cover(sheet(p-vec2(0.,1.1*thick),93.05)));
    float top=cover(sheet(p,93.));
    over(c,pressed?vec3(.953,.918,.847):hover?vec3(1.,.98,.941):off?vec3(.937,.906,.839):vec3(.984,.961,.918),top);
    float bump=(tooth(p-.5)-tooth(p+.5))*.133;
    over(c,bump>0.?vec3(.353,.259,.141):vec3(1.,1.,.98),min(abs(bump),.18)*top);
    // Pencil frame: distance to the nearest side and the way along it.
    vec4 side=vec4(p.y-wobble(p.x,3.),size.x-p.x-wobble(p.y,73.),size.y-p.y-wobble(p.x,143.),p.x-wobble(p.y,213.));
    float inner=min(min(side.x,side.y),min(side.z,side.w));
    float along=inner==side.x||inner==side.z?p.x:p.y;
    if(pressed||hover){
        // Strokes lean right; each one checks its neighbours because it wanders out of its lane.
        float lane=pressed?3.4:4.4,x=p.x-(size.y-4.-p.y)*.8,hatch=0.;
        for(float i=-1.;i<2.;i++){
            float k=floor(x/lane)+i;
            float mid=(k+.5)*lane+(h(k)-.5)*3.+(n(p.y*.05+k*7.)-.5)*1.6;
            float r=2.3*(.35+.4*n(p.y*.06+k*7.))*.8;
            hatch=max(hatch,smoothstep(.4,-.4,abs(x-mid)*.78-r));
        }
        // One opacity for the whole layer: strokes that cross do not add up.
        over(c,GREY,hatch*HATCH*(.85+.15*h(floor(p.x*2.)+floor(p.y*2.)*311.))*cover(inner));
    }
    float line=smoothstep(.4,-.4,abs(inner)-1.8*(.35+.4*n(along*.05+4.)));
    if(off)line*=1.-smoothstep(7.5,8.5,mod(along,13.));
    over(c,off?vec3(.545,.478,.4):PENCIL,line*(off?.6:.9)*(.85+.15*h(floor(along*1.5)+floor(inner*2.)*7.)));
    COLOR=vec4(c.rgb,c.a*opacity);
}
