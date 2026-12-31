shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "daylight.gdshaderinc"
global uniform vec3 farm_evening;
#include "barn.gdshaderinc"
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
uniform sampler2D fur : filter_linear_mipmap, repeat_enable;
uniform vec3 patch;
uniform vec3 leather;
uniform int tag;
// A cow of one colour, no white on the coat.
uniform bool plain=false;
// Udder state: dirt 0..1, milk per quarter 0..1 and teat stretch in the order near-rear, near-front, far-rear, far-front,
// how far the wall of the near and of the far pair has cleared, and the tilt of the milk.
uniform float dirt=0.;
// Mud left round the udder and the second when the wet cloth last passed there, as in scripts/milking.gd.
uniform sampler2D grime : filter_linear, repeat_enable;
// Which way the cloth went there: round the udder and up.
uniform sampler2D strokes : filter_linear, repeat_enable;
uniform float now=100.;
uniform vec4 milk=vec4(1.);
uniform vec4 pull=vec4(0.);
// How far a hand has closed round each teat, and the height of its middle.
uniform vec4 clasp=vec4(0.);
uniform vec4 fist=vec4(0.);
uniform vec2 clear=vec2(0.);
uniform vec2 slosh=vec2(0.);
// Height of the ground under a lying cow, far below for one that stands.
uniform float bed=-100.;
varying vec4 rest;
varying vec3 eye;
varying float slack;
varying vec3 wp;
varying float stroke;
varying float wet;
// Seconds in which the washed skin dries.
const float DRY=16.;
const float MIDDLE=.5;
// Rest positions printed by Source/herd.py: the centre of the left eyeball and the left nostril.
const vec3 EYE=vec3(1.2631, 1.385, 0.1138);
const vec3 NOSTRIL=vec3(1.6314, 1.1577, 0.0581);
// The middle of a quarter of the udder, at rest. Weights 0..1 pick the front and the far one.
vec3 quarter(float front,float far){return vec3(mix(-.607,-.405,front),.580,mix(-.108,.108,far));}
// Per vertex: a value of the four quarters blended without seams.
float quarters(vec4 v,vec2 w){return mix(mix(v.x,v.y,w.x),mix(v.z,v.w,w.x),w.y);}
void vertex(){
    rest=CUSTOM0;
    slack=0.;
    vec3 p=rest.xyz*vec3(1.,1.,-1.);
    if(abs(rest.w-4.)<.4 && p.x<0.){
        vec2 teat=vec2(p.x<-.507?-.597:-.417,p.z<0.?-.106:.106),w=smoothstep(vec2(-.57,-.05),vec2(-.44,.05),p.xz);
        float stem=(1.-smoothstep(.026,.055,length(p.xz-teat)))*(1.-smoothstep(.45,.48,p.y)),tug=quarters(pull,w);
        // An empty quarter draws in towards its middle and takes the teat along.
        slack=1.-quarters(milk,w);
        vec3 at=vec3(mix(p.xz,teat,stem),max(p.y,.455)).xzy;
        float loose=(1.-smoothstep(.57,.72,p.y))*(1.-smoothstep(-.33,-.26,p.x)*smoothstep(.50,.62,p.y));
        VERTEX+=(quarter(w.x,w.y)-at)*vec3(1.,1.,-1.)*.15*slack*loose;
        // A pull stretches the teat and drags the bag above it a little.
        float shut=quarters(clasp,w),low=stem*clamp((.455-p.y)/.095,0.,1.);
        VERTEX.y-=.012*shut*low+tug*(.066*low+.018*loose*(1.-smoothstep(.45,.66,p.y)));
        // The hand shuts the teat off: thin in the fist, drawn out over it, fuller below it.
        float off=VERTEX.y-quarters(fist,w);
        float thin=max(.5*shut*(.3+.7*smoothstep(-.048,-.024,off))*(1.-smoothstep(.030,.046,off)),.3*tug*smoothstep(0.,.05,off));
        VERTEX.xz-=(p.xz-teat)*vec2(1.,-1.)*thin*stem;
    }
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    // Belly, udder and thighs flatten on the ground and spread, the bones of the legs and of the head do not.
    float soft=mix(.02,.14,max(smoothstep(.42,.6,p.y),1.-step(.4,abs(rest.w-4.)))*(1.-smoothstep(.55,.85,p.x))),high=wp.y-bed;
    if(high<soft){
        float up=soft*exp(high/soft-1.)-high;
        wp+=vec3(0.,up,0.)+(MODEL_NORMAL_MATRIX*NORMAL*vec3(1.,0.,1.))*up*.4;
        VERTEX=(inverse(MODEL_MATRIX)*vec4(wp,1.)).xyz;
    }
    eye=(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)*mat3(MODEL_MATRIX)/dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz)*vec3(1.,1.,-1.);
}
float blend(float a,float b,float k){
    float h=max(k-abs(a-b),0.)/k;
    return min(a,b)-h*h*k*.25;
}
// Distance to the hollow of a quarter: a cistern with a narrower roof that runs down into the canal of the teat.
float hollow(vec3 p,vec3 c,vec3 tip,float small){
    vec3 q=p-c,a=p-tip,b=c-vec3(0.,.075,0.)-tip;
    float d=blend(length(q+vec3(0.,.022,0.))-.082*small,length(q-vec3(0.,.056,0.))-.052*small,.07);
    return blend(d,length(a-b*clamp(dot(a,b)/dot(b,b),0.,1.))-.0075,.035);
}
// What a look from o along d meets behind the skin of the near or the far pair. Alpha is how much of it shows.
vec4 inside(vec3 o,vec3 d,int pair){
    float far=float(pair),t=0.,start=-1.,deep=1.;
    vec3 c,x;
    float full=1.;
    for(int i=0;i<30;i++){
        x=o+d*t;
        float front=step(-.506,x.x),left=front>.5?milk[pair*2+1]:milk[pair*2];
        vec3 mid=quarter(front,far)+vec3(0.,.012*(1.-left),0.);
        float gap=hollow(x,mid,vec3(mix(-.597,-.417,front),.384,mix(-.106,.106,far)),1.-.10*(1.-left));
        if(gap<deep){
            deep=gap;
            if(start<0.){c=mid;full=left;}
        }
        if(gap<0.&&start<0.)start=t;
        if(t>.40||start>=0.&&gap>.0)break;
        t+=max(abs(gap),.005);
    }
    float wall=exp(-(start<0.?.05:start)*mix(2.6,.9,far));
    // The wall itself: flesh round the hollow, seen as a pink band that fades into the skin.
    vec4 halo=vec4(.83,.47,.42,.78*wall*(1.-smoothstep(.004,.030,deep)));
    if(start<0.)return halo;
    // The height of the milk follows from its volume; the canal keeps the last drops.
    float level=mix(.384,c.y-.105+.232*(.46*sqrt(full)+.42*(1.-sqrt(1.-full))+.12*full),smoothstep(0.,.06,full));
    vec3 e=o+d*start;
    float over=e.y-level-dot(slosh,e.xz-c.xz),fall=d.y-dot(slosh,d.xz);
    vec3 top=e-d*over/fall-c;
    float lit=.5+.5*dot(normalize(e-c),normalize(vec3(.35,.8,-.45)));
    vec3 col=mix(vec3(.50,.22,.21),vec3(.69,.36,.32),lit);
    if(over<0.)col=vec3(.955,.915,.85)*mix(.84,1.,lit);
    else if(fall<0.&&length(top.xz)<.07&&top.y<.1)col=vec3(.95,.905,.84);
    col=mix(col,vec3(.98,.95,.90),1.-smoothstep(.0010,.0036,abs(over)));
    // The hollow shines through softly: no hard rim, less of it the thicker the wall in front.
    float seen=smoothstep(0.,-.013,deep);
    col=mix(col,halo.rgb,.5*(1.-smoothstep(.0,.010,-deep))*step(0.,over));
    return vec4(mix(halo.rgb,col,seen),mix(halo.a,wall*(over<0.?.96:.90),seen));
}
float line_dist(vec2 v,vec2 a,vec2 b){
    vec2 u=b-a;
    return length(v-a-u*clamp(dot(v-a,u)/dot(u,u),0.,1.));
}
float digit(vec2 p){
    if(tag==1)return min(line_dist(p,vec2(-.18,.21),vec2(.05,.38)),line_dist(p,vec2(.05,.38),vec2(.05,-.38)));
    int flags=tag==2?91:tag==3?79:tag==4?102:tag==5?109:tag==6?125:7;
    vec2 a=vec2(-.22,.38),b=vec2(.22,.38),c=vec2(.22,0.);
    float d=1.;
    if((flags&1)>0)d=min(d,line_dist(p,a,b));
    if((flags&2)>0)d=min(d,line_dist(p,b,c));
    if((flags&4)>0)d=min(d,line_dist(p,c,-a));
    if((flags&8)>0)d=min(d,line_dist(p,-a,-b));
    if((flags&16)>0)d=min(d,line_dist(p,-b,-c));
    if((flags&32)>0)d=min(d,line_dist(p,-c,a));
    if((flags&64)>0)d=min(d,line_dist(p,-c,c));
    return d;
}
float hash(vec3 p){
    p=fract(p*.3183+.1)*17.;
    return fract(p.x*p.y*p.z*(p.x+p.y+p.z));
}
float cloud(vec3 p){
    vec3 i=floor(p),f=smoothstep(0.,1.,fract(p));
    vec2 e=vec2(0.,1.);
    return mix(mix(mix(hash(i),hash(i+e.yxx),f.x),mix(hash(i+e.xyx),hash(i+e.yyx),f.x),f.y),
        mix(mix(hash(i+e.xxy),hash(i+e.yxy),f.x),mix(hash(i+e.xyy),hash(i+e.yyy),f.x),f.y),f.z);
}
float groove(float d,float w){return exp(-d*d/(w*w));}
// How wet the skin still is, 1..0. The seconds of the map are far apart, so they are blended only after they became wetness.
float moist(vec2 uv){
    ivec2 size=textureSize(grime,0);
    vec2 q=uv*vec2(size)-.5,f=fract(q);
    float sum=0.;
    for(int k=0;k<4;k++){
        ivec2 o=ivec2(k&1,k>>1),c=ivec2(floor(q))+o;
        c=ivec2((c.x+size.x)%size.x,clamp(c.y,0,size.y-1));
        vec2 part=mix(1.-f,f,vec2(o));
        sum+=part.x*part.y*clamp(1.-(now-texelFetch(grime,c,0).g)/DRY,0.,1.);
    }
    return sum;
}
// Distance to the seam between jittered cells, 0 on it.
float gap(vec2 g){
    vec2 cell=floor(g);
    float near=9.,next=9.;
    for(int i=0;i<9;i++){
        vec2 c=cell+vec2(float(i%3-1),float(i/3-1));
        float d=length(c+.15+.7*vec2(hash(vec3(c,1.7)),hash(vec3(c,8.3)))-g);
        next=min(next,max(d,near));
        near=min(near,d);
    }
    return next-near;
}
// Splashes in one size: a ball in some of the cells of space leaves a round spot where the skin cuts it. Alpha is the spot, the rest
// its chance and tone.
vec3 splash(vec3 p,float cell,float some){
    p=p/cell+.13*(cloud(p*90.)-.5);
    vec3 i=floor(p);
    float key=hash(i+.5),r=mix(.10,.30,hash(i+3.7));
    vec3 c=.5+.38*(vec3(hash(i+7.1),hash(i+11.9),hash(i+17.3))-.5);
    return vec3(step(1.-some,key)*(1.-smoothstep(.62,1.,length(fract(p)-c)/r)),r,hash(i+23.1));
}
// Dirt from the meadow: a coat of dust with drops and islands of mud on it. stuck says how much of it holds here, -..0..1.
// Returns the colour and how much it covers, adds the thickness to relief and the wet shine to gloss.
vec4 grubby(vec3 p,float stuck,float texel,inout float relief,inout float gloss){
    float near=1.-smoothstep(.0012,.0036,texel);
    // Turned and bent, or the noise would show its grid.
    p=mat3(vec3(.80,.36,-.48),vec3(-.52,.81,-.26),vec3(.30,.46,.84))*p;
    p+=.010*(vec3(cloud(p*31.),cloud(p*31.+9.),cloud(p*31.+17.))-.5);
    float wide=cloud(p*9.),tone=cloud(p*17.+31.),grit=cloud(p*310.)-.5;
    // Dust: ochre, grey and rusty by places, thin where the skin is smooth, in grains close by.
    vec3 dust=mix(vec3(.50,.39,.27),mix(vec3(.47,.43,.38),vec3(.47,.30,.20),smoothstep(.40,.60,tone)),smoothstep(.38,.62,wide));
    float thin=.62+.75*(cloud(p*24.+3.)-.42)+.45*(cloud(p*75.)-.5)+.65*grit*near;
    vec4 mud=vec4(dust*(1.+.30*grit*near),clamp(thin*(.36+.64*smoothstep(-.35,.15,stuck))*smoothstep(-.85,-.40,stuck),0.,.88));
    // Islands. Each has one of the colours and one of the surfaces: dry clay in cracks, crumbs or a wet smear.
    float shape=cloud(p*23.+7.)*.62+cloud(p*57.)*.26+cloud(p*140.)*.12;
    float high=shape-.665+.17*clamp(stuck,-.6,.55),land=smoothstep(0.,.018,high);
    if(land>0.){
        float sort=cloud(p*8.+19.),hue=cloud(p*13.+53.);
        float dry=smoothstep(.54,.60,sort),damp=1.-smoothstep(.40,.46,sort),crumbs=(1.-dry)*(1.-damp);
        vec3 earth=mix(mix(vec3(.30,.21,.135),vec3(.43,.27,.165),smoothstep(.36,.50,hue)),vec3(.33,.31,.165),smoothstep(.56,.66,hue));
        earth=mix(earth,mix(vec3(.57,.48,.36),vec3(.50,.45,.39),smoothstep(.4,.6,hue)),dry*.85);
        earth*=mix(1.,.72,damp);
        float crack=0.;
        if(dry*near>.01)crack=dry*near*(1.-smoothstep(.03,.14,gap(p.xy*120.+1.1*vec2(cloud(p*60.),cloud(p*60.+5.)))));
        float crumb=crumbs*(cloud(p*190.)-.5)*near;
        earth*=(1.+.10*(cloud(p*60.)-.5)+.8*crumb+.12*grit*near)*(1.-.5*crack);
        // A dark rim where it is thin and damp.
        earth*=1.-.22*(1.-smoothstep(.01,.05,high))*(1.-.6*dry);
        relief+=near*land*(.0011+.0035*smoothstep(0.,.10,high)+.0016*crumb-.0012*crack);
        mud=mix(mud,vec4(earth,mix(.86,.95,dry)),land);
        gloss=max(gloss,damp*land);
    }
    // Drops: big ones that ran down a little, and a spray of small ones.
    float some=smoothstep(-.55,.10,stuck);
    for(int k=0;k<2;k++){
        vec3 drop=splash(p*vec3(1.,k==0?.62:1.,1.)+float(k)*3.1,k==0?.026:.0125,(k==0?.85:.62)*some);
        vec3 c=mix(mix(vec3(.27,.185,.12),vec3(.44,.29,.18),smoothstep(.2,.6,drop.z)),vec3(.53,.45,.34),smoothstep(.68,.8,drop.z));
        relief+=near*drop.x*(k==0?.0012:.0005);
        mud=mix(mud,vec4(c,.90),drop.x*(k==0?1.:near*.9));
        gloss=max(gloss,drop.x*(1.-smoothstep(.3,.5,drop.z))*.8);
    }
    return mud;
}
// Shades of a coat of one colour, by the place at rest: pale under the belly, inside the legs and down them, grey over the hooves,
// richer along the back and the rump, dusky in the face and dark down the tail. w breaks the edges, own 0..1 differs by cow,
// fair 0..1 is how light the coat is: a black one gets only a brown glint.
vec3 shades(vec3 p,float w,float own,float fair,vec3 pale,float tail){
    float side=abs(p.z),y=p.y+w;
    vec3 c=patch*mix(vec3(1.),vec3(1.02,.92,.82),smoothstep(1.02,1.42,y-.25*smoothstep(-.35,-.75,p.x))*(1.-smoothstep(.75,1.05,p.x)));
    // The outer side of a leg keeps the colour of the coat further down than the belly, the groin and the brisket.
    float leg=smoothstep(.215,.265,side+.3*w)*max(1.-smoothstep(.12,.24,abs(p.x-.56)),smoothstep(-.40,-.56,p.x));
    float rise=.10*own+.15*exp(-pow((p.x+.36)/.16,2.))+.12*smoothstep(.55,.85,p.x);
    float under=(1.-smoothstep(.66,.98,y-rise))*(1.-leg);
    under=max(under,1.-smoothstep(.22,.78,y));
    under=max(under,.8*smoothstep(-.72,-.86,p.x)*(1.-smoothstep(.07,.16,side))*(1.-smoothstep(1.,1.28,y))*(1.-tail));
    // The model is painted darker towards the ground, the hair of the legs has to stay pale there.
    c=mix(c,pale*(1.+.28*(1.-smoothstep(.15,.65,p.y))),under*mix(.6,.95,fair)*(1.-smoothstep(1.,1.1,p.x)));
    c=mix(c,c*vec3(.60,.62,.68),(1.-smoothstep(.10,.19,p.y+.4*w))*mix(.3,.8,fair));
    // The bridge of the nose and the forehead, thinning out down the cheek.
    float down=1.54-.80*(p.x-1.2)-y;
    c=mix(c,patch*mix(vec3(1.32,1.22,1.05),vec3(.50,.53,.60),fair),smoothstep(1.13,1.30,p.x+w)*(1.-.65*smoothstep(.14,.38,down))*mix(.8,1.,own));
    return mix(c,mix(patch*.8,vec3(.23,.155,.125),fair),tail*.9*(1.-smoothstep(.62,1.02,y)));
}
void fragment(){
    FOG=valley_air((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,length(VERTEX),TIME);
    vec3 p=rest.xyz*vec3(1.,1.,-1.);
    float kind=rest.w,seed=float(tag-1);
    vec2 st=p.xy+vec2(.35,.77)*p.z;
    vec2 grain=vec2(p.x-.36*p.y+.39*p.z,p.y+.35*p.x+.58*p.z);
    float brush=texture(bristle,st*1.51+seed*.155).r-.5;
    float fine=texture(bristle,grain*4.8).r-.5;
    float hair=mix(texture(fur,vec2(p.y+.34*p.x,p.x+.7*p.z)*1.63).r,texture(fur,grain*1.57).r,smoothstep(.59,.94,p.y))-.5;
    vec3 col=COLOR.rgb;
    // Small forms the mesh is too coarse for, as a height in metres. They fade before they would shimmer.
    float relief=0.,texel=length(fwidth(VERTEX));
    float folds=1.-smoothstep(.002,.0055,texel),pores=1.-smoothstep(.0009,.0024,texel);
    vec3 m=vec3(p.xy,abs(p.z)),e=m-EYE;
    vec2 look=vec2(dot(e.xz,vec2(.907,-.42)),0.);
    look.y=e.y+.12*look.x;
    wet=0.;
    // Skin of the udder: the vertex colour turns from pink to the grey of the hide where the coat begins.
    bool udder=abs(kind-4.)<.4&&p.x<0.;
    // Its hair thins out over the hollows when the milk is to be seen.
    float edge_coat=udder?smoothstep(.83,.93,COLOR.g/COLOR.r+.08*hair):1.;
    float coat=edge_coat*(udder?1.-.9*max(clear.x,clear.y)*(1.-smoothstep(.085,.135,length(p.xy-vec2(p.x<-.506?-.607:-.405,.585)))):1.);
    // Of a cow of one colour: how light she is, her own share of everything, and the colour of the palest hair.
    float fair=smoothstep(.20,.50,dot(patch,vec3(.35,.5,.15))),own=fract(seed*.37+patch.r*7.);
    vec3 pale=mix(patch*vec3(1.2,1.1,.8)+vec3(.12,.07,.05),vec3(1.02,.90,.75),fair*.85);
    if(kind<.5||udder&&coat>0.){
        // Rounded patches with a few loose spots, white legs and belly, and a blaze down the face.
        // The tail stretches the pattern of its root, or it would come out striped.
        float tail=(1.-smoothstep(-.962,-.942,p.x))*(1.-smoothstep(.052,.060,m.z));
        vec3 at=mix(p,vec3(-.92,1.40+.22*(p.y-1.42),0.),tail);
        vec3 o=at+seed*vec3(7.3,3.1,5.7);
        float tone=cloud((plain?o:p)*4.)-.5;
        vec3 fleece=patch;
        if(plain)fleece=shades(p,.16*tone+.10*brush+.05*hair,own,fair,pale,tail);
        else{
            float field=.60*cloud(o*3.3)+.29*cloud(o*7.1)+.11*cloud(o*16.)-.52-.075*sin(seed*2.4+.6);
            field+=.36*(1.-smoothstep(.56,.86,at.y+.10*sin(seed*4.+at.x*5.)));
            field-=.17*smoothstep(.62,1.,p.x)*smoothstep(.85,1.1,p.y);
            field=min(field,max(.80-cloud(o*9.3+9.),field-.17));
            float blaze=mix(.066,.036,smoothstep(1.2,1.42,p.x))-abs(p.z+.012*sin(p.y*19.+seed*2.))+.05*(cloud(o*11.)-.5)+.017*sin(2.36*seed);
            blaze+=(tag==4||tag==6?.055:0.)+.12*smoothstep(1.45,1.54,p.x+.35*(1.13-p.y));
            field=mix(field,blaze*1.6,smoothstep(1.07,1.19,p.x));
            field=field*(1.+5.*tail)+fine*.018+hair*.03;
            fleece=mix(patch,vec3(.951,.93,.873),smoothstep(-.012,.012,field));
        }
        col*=fleece;
        col*=1.+.13*tone+brush*.19+fine*.10+hair*.33;
        // Ribs show faintly behind the shoulder.
        col*=1.+.05*sin(54.*(p.x+.25*(p.y-1.1)))*exp(-dot((p.xy-vec2(.02,1.1))*vec2(3.4,4.6),(p.xy-vec2(.02,1.1))*vec2(3.4,4.6)));
        if(p.x>1.12){
            // Eyelids: a dark bare edge, folds above the eye and a tear trough below.
            float lid=length(look/vec2(.0265,.0155));
            float upper=smoothstep(-.3,.7,look.y/.0155);
            relief+=.0016*folds*sin((lid-1.)*10.5)*smoothstep(1.35,1.8,lid)*(1.-smoothstep(2.5,3.5,lid))*mix(.45,1.,upper);
            if(plain)col*=mix(vec3(1.),pale/fleece,.48*(1.-smoothstep(1.9,4.2,lid+.8*hair)));
            col*=1.-.30*groove(lid-1.5,.8);
            col=mix(col,vec3(.17,.115,.105),.86*(1.-smoothstep(1.12,1.5,lid+.25*hair)));
            // The vein from the eye to the jaw and the edge of the cheek muscle.
            float vein=min(line_dist(m.xy,vec2(1.372,1.30),vec2(1.345,1.215)),line_dist(m.xy,vec2(1.345,1.215),vec2(1.300,1.115)));
            relief+=.0020*folds*groove(vein,.0052);
            // Creases behind the nostrils and at the corner of the mouth.
            float wing=length(m-NOSTRIL)+.012*cloud(p*34.),corner=length(m.xy-vec2(1.447,1.088))+.012*cloud(p*30.);
            float deep=folds*smoothstep(.25,.75,cloud(p*46.));
            relief+=.0011*deep*sin(wing*430.)*groove(wing-.072,.014)*smoothstep(.0,.03,NOSTRIL.x-m.x);
            relief+=.0013*deep*sin(corner*400.)*groove(corner-.036,.016)*(1.-smoothstep(1.440,1.462,m.x));
            // The bare nose: broad between the nostrils, narrow down to the lip, pink with freckles, slate on the darkest cows.
            float lip=1.092-.007*smoothstep(0.,.075,m.z);
            float edge=max(m.z-mix(.040,.077,smoothstep(1.098,1.150,p.y)),max(p.y-1.197+.12*m.z,max(lip-p.y,1.578-p.x)));
            edge+=.007*(cloud(p*52.)-.5)+.006*hair;
            float bare=1.-smoothstep(-.0035,.0035,edge);
            // A mealy ring round the nose.
            if(plain)col*=mix(vec3(1.),pale*vec3(1.02,1.07,1.13)/fleece,mix(.6,.95,fair)*(1.-smoothstep(.018,.080,edge+.06*brush+.03*hair)));
            float lips=(1.-smoothstep(.004,.009,abs(p.y-lip+.002)))*smoothstep(1.445,1.475,p.x);
            float freckle=smoothstep(.60,.68,cloud(p*58.+seed));
            vec3 skin=mix(vec3(.86,.635,.585),vec3(.33,.285,.295),tag==2||tag==7?1.-.3*freckle:.62*freckle);
            // Granules of the wet skin: the seams between jittered cells.
            float seam=0.;
            if(bare*pores>.01){
                seam=(1.-smoothstep(.04,.38,gap(vec2(p.y,p.z)*250.+1.3*vec2(cloud(p*70.),cloud(p*70.+5.)))))*pores;
            }
            relief-=.0007*seam*bare+.0030*folds*groove(p.z,.0034)*bare*(1.-smoothstep(1.140,1.168,p.y));
            // Thin hair lets the skin through round the nose and the lips.
            col=mix(col,col*vec3(1.,.83,.77),.55*(1.-smoothstep(0.,.030,edge)));
            col=mix(col,skin*COLOR.g*1.09*(1.+.16*(cloud(p*120.)-.5)-.15*seam),max(bare,.75*lips));
            col*=1.-.72*(1.-smoothstep(.0010,.0034,abs(p.y-lip)))*smoothstep(1.440,1.462,p.x);
            wet=bare;
            // Roots of the whiskers.
            vec3 root=p*88.;
            float dot_=step(.70,hash(floor(root)+.5))*(1.-smoothstep(.12,.26,length(fract(root)-.5)));
            dot_*=pores*(1.-bare)*smoothstep(1.475,1.50,p.x)*(1.-smoothstep(1.15,1.175,p.y));
            col*=1.-.42*dot_;
            relief+=.0007*dot_;
        }
    }else if(kind<1.5){col*=leather*(1.+fine*.47);}
    else if(kind>6.5&&kind<10.5){
        if(plain&&kind<7.5)col*=patch*mix(vec3(1.05),vec3(.86,.66,.56),fair);
        else if(plain&&kind>8.5&&kind<9.5)col*=mix(patch*.9,vec3(.24,.19,.21),fair);
        else if(kind>8.5){
            col*=patch*1.13;
            if(plain){
                // Ears: a dark rim and lighter hair in the hollow.
                float along=(m.z-.066)/.238;
                float rim=length(vec2((along-.48)/.53,(p.y-1.472-.010*sin(PI*along)+.022*along)/.075));
                col=mix(col,pale*.72,.45*(1.-smoothstep(.3,.8,COLOR.r))*(1.-smoothstep(.5,.8,rim)));
                col*=mix(vec3(1.),vec3(.48,.42,.42),smoothstep(.74,.96,rim+.3*hair)*smoothstep(.1,.4,along));
            }
        }
        else if(kind<7.5&&(tag==2||tag==5||tag==7))col*=mix(patch,vec3(.84,.79,.76),.19);
        col*=1.+hair*.43+brush*.26;
    }else{col*=1.+fine*.205+brush*.13;}
    float shine=0.,film=0.,streak=0.,gloss=0.;
    if(udder){
        // Fine creases that deepen as the quarter empties, short hairs higher up and a few veins.
        float crease=cloud(vec3(p.x*48.,p.y*13.,p.z*48.))+.3*cloud(p*vec3(120.,50.,120.));
        relief+=folds*(1.-coat)*(.0006+.0024*slack*(1.-smoothstep(.62,.72,p.y)))*crease;
        float vein=abs(cloud(p*vec3(13.,9.,13.)+4.)-.5)+.35*abs(cloud(p*31.)-.5);
        vec3 skin=COLOR.rgb*vec3(.985,.90,.875)*(1.+.10*(cloud(p*9.)-.5)+fine*.08+brush*.10+hair*.20*smoothstep(.47,.60,p.y));
        skin*=mix(vec3(1.),vec3(.90,.885,.95),(1.-smoothstep(.0,.055,vein))*smoothstep(.47,.54,p.y));
        skin=mix(skin,skin*vec3(1.02,.90,.88),slack);
        vec3 d=normalize(p-eye);
        float open=(1.-coat)*(1.-smoothstep(0.,.35,dirt));
        for(int pair=1;pair>=0;pair--)if(clear[pair]*open>.01){
            vec4 c=inside(p,d,pair);
            skin=mix(skin,c.rgb,c.a*clear[pair]*open);
            shine=max(shine,c.a*clear[pair]*open);
        }
        col=mix(skin,col,coat);
        float blot=texture(bristle,p.xz*1.7+p.y*vec2(.9,-.6)).b-.45;
        vec2 spot=vec2(atan(rest.z,rest.x+.507)/TAU+.5,clamp((p.y-.34)/.62,.01,.99));
        float soil=dirt*texture(grime,spot).r;
        // Above zero is what the player has to wash off: the same number as in scripts/milking.gd, change them together.
        float stuck=soil*.9-.55+(.55-p.y)*1.2+blot*2.5;
        float water=moist(spot);
        if(water>0.){
            // The brush marks of the painting, drawn out along the way of the cloth.
            vec2 way=texture(strokes,spot).rg*vec2(1./1.07,1./.62)*.009;
            float drawn=0.;
            for(int k=0;k<8;k++)drawn+=texture(bristle,(spot+way*(float(k)-3.5))*vec2(3.6,2.1)).r;
            streak=smoothstep(-.17,.20,drawn/8.-MIDDLE);
            // It dries in patches.
            film=smoothstep(0.,.35,water-.35*cloud(p*19.)*(1.-water))*(1.-edge_coat);
            col*=mix(vec3(1.),mix(vec3(.87,.80,.80),vec3(.92,.87,.87),streak),film);
            // The cloth smears the mud before it takes it off.
            col=mix(col,col*vec3(.88,.77,.66),.6*(1.-streak)*film*dirt*smoothstep(.6,1.,water));
        }
        if(soil>.001){
            float on=smoothstep(0.,.15,soil)*(1.-edge_coat),thick=0.;
            vec4 mud=grubby(p+seed*vec3(1.7,.9,2.3),stuck+fine*.3,texel,thick,gloss);
            relief+=thick*on;
            col=mix(col,mud.rgb*(1.+brush*.16),mud.a*on);
            gloss*=on;
        }
    }
    if(abs(kind-3.)<.4){
        // A brown iris with a level pupil, dark towards the rim, and a sliver of white in the corners.
        float r=length(look);
        float fibre=cloud(vec3(atan(look.y,look.x)*7.,r*160.,seed));
        col=mix(vec3(.062,.040,.034),vec3(.36,.205,.105)*(.72+.56*fibre),(1.-smoothstep(.0105,.0168,r))*(.55+.45*smoothstep(.013,-.012,look.y)));
        col=mix(col,vec3(.40,.31,.28),smoothstep(.0178,.0205,r)*smoothstep(.70,.95,abs(look.x)/r));
        col*=smoothstep(.0044,.0058,length(vec2(max(abs(look.x)-.0042,0.),look.y)))*.94+.06;
        // The upper lid shades the top of the ball.
        col*=1.-.55*smoothstep(.004,.015,look.y);
    }
    if(kind>10.5){
        if(digit((UV-.5)*vec2(1.64,1.))>.066)discard;
        col=vec3(.235,.121,.063);
    }
    vec3 du=dFdx(VERTEX),dv=dFdy(VERTEX),across=cross(dv,NORMAL);
    float area=dot(du,across);
    NORMAL=normalize(abs(area)*NORMAL-sign(area)*(dFdx(relief)*across+dFdy(relief)*cross(NORMAL,du)));
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
    float rim=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
    vec3 ambient=col*(vec3(.637,.648,.73)+.088*n.y);
    ambient+=1.5*(col+.02)*barn_lamp(wp,n);
    vec3 glow=vec3(.042,.032,.023)*rim;
    if(abs(kind-2.)<.4)glow+=vec3(.28,.21,.12)*(rim+.58*n.y);
    if(abs(kind-3.)<.4)glow+=vec3(.18,.24,.32)*(.55*rim+.38*smoothstep(.28,.53,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y));
    glow+=wet*vec3(.105,.115,.13)*(.5*rim+smoothstep(.15,.75,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y));
    if(film>0.){
        // Water on the udder mirrors the bright sky in streaks.
        float up=(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y;
        film*=1.-.7*shine;
        glow+=film*vec3(.15,.16,.172)*(smoothstep(-.15,.5,up+.22*(streak-.5))*(.6+.4*streak)+.8*rim);
        wet=film*(.45+.3*streak);
    }
    if(gloss>0.){
        wet=max(wet,.5*gloss);
        glow+=gloss*vec3(.075,.08,.09)*smoothstep(-.1,.7,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y);
    }
    if(abs(kind-4.)<.4)glow+=vec3(.14,.12,.11)*rim*.45;
    // Blood under thin skin keeps the udder warm in the shade.
    if(udder)glow+=(1.-coat)*vec3(.052,.016,0.)+shine*vec3(.055,.035,.018);
    if(abs(kind-6.)<.4)ambient=col;
    float range_m=length(wp-CAMERA_POSITION_WORLD);
    float haze=1.-exp(-max(0.,range_m-58.)*.0087);
    haze+=.086*smoothstep(14.,58.,range_m)*(1.-haze);
    vec3 air=vec3(.687,.798,.86);
    EMISSION=pow(max(vec3(.001),mix(ambient+glow,air,haze)),vec3(2.2));
    ALBEDO=max(vec3(0.),pow(max(vec3(.001),mix(col*vec3(1.16,1.061,1.026)+glow+.025,air,haze)),vec3(2.2))-EMISSION);
    stroke=.28*brush+.13*hair;
    EMISSION*=farm_fill;
    ALBEDO*=passing_cloud(wp.xz,TIME);
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.74+.32+stroke,0.,1.);
    l+=1.6*wet*pow(max(0.,dot(NORMAL,normalize(LIGHT+VIEW))),46.);
    DIFFUSE_LIGHT+=vec3((.47*l+.27*smoothstep(.08,.42,l)+.26*smoothstep(.45,.88,l))*ATTENUATION)*LIGHT_COLOR/PI;
}
