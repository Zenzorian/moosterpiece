shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
uniform sampler2D fur : filter_linear_mipmap, repeat_enable;
uniform vec3 patch;
uniform vec3 leather;
uniform int tag;
// Udder state of the hand-milked cow: dirt 0..1, milk per quarter 0..1, translucency and teat stretch.
uniform float dirt=0.;
uniform vec4 milk=vec4(1.);
uniform float sheer=0.;
uniform vec4 pull=vec4(0.);
varying vec4 rest;
varying vec3 wp;
varying float stroke;
void vertex(){
    rest=CUSTOM0;
    vec3 p=rest.xyz*vec3(1.,1.,-1.);
    if(abs(rest.w-4.)<.4 && p.x<0. && p.y<.51){
        vec2 teat=vec2(p.x<-.507?-.597:-.417,p.z<0.?-.105:.105);
        float k=pull[(p.z<0.?0:2)+(p.x>-.507?1:0)];
        VERTEX.y-=k*.06*(1.-smoothstep(.04,.065,length(p.xz-teat)))*clamp((.505-p.y)/.146,0.,1.);
    }
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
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
void fragment(){
    vec3 p=rest.xyz*vec3(1.,1.,-1.);
    float kind=rest.w,seed=float(tag-1);
    vec2 st=p.xy+vec2(.35,.77)*p.z;
    vec2 grain=vec2(p.x-.36*p.y+.39*p.z,p.y+.35*p.x+.58*p.z);
    float brush=texture(bristle,st*1.51+seed*.155).r-.5;
    float fine=texture(bristle,grain*4.8).r-.5;
    float hair=mix(texture(fur,vec2(p.y+.34*p.x,p.x+.7*p.z)*1.63).r,texture(fur,grain*1.57).r,smoothstep(.59,.94,p.y))-.5;
    vec3 col=COLOR.rgb;
    if(kind<.5){
        vec2 q=p.xy;
        float variant=seed*2.136+p.z*1.84;
        q.x+=.072*sin(variant*2.3)+.033*sin(18.*p.y+variant*2.);
        q.y+=.066*sin(variant*2.+8.*p.x)+.034*cos(15.*p.x-variant);
        float field=length((q-vec2(-.622,1.2))*vec2(1.,.77))-.38-.085*sin(variant);
        field=min(field,length((q-vec2(.404,1.38))*vec2(1.,.84))-.373-.116*cos(variant*1.5));
        field=min(field,length(q-vec2(-.054+.142*sin(variant),.92))-.134-.064*cos(variant));
        float mantle=sin(seed*4.23);
        field+=.156*mantle;
        field=min(field,length((q-vec2(-.23+.19*mantle,1.49))*vec2(1.,.87))-.17+.16*cos(seed*3.07));
        field=min(field,.777-q.x+.068*mantle);
        field=max(field,.61-p.y+.055*sin(variant));
        float blaze=.068+.026*sin(17.*p.y+seed)+.016*sin(3.*variant)-abs(p.z+.013*sin(p.y*20.+seed));
        blaze+=.033*sin(2.36*seed)+.04*mantle+.018*p.z;
        if(tag==4||tag==6)blaze+=.076*smoothstep(1.305,1.493,p.x);
        field=mix(field,blaze,smoothstep(1.05,1.21,p.x));
        field+=brush*mix(.265,.087,smoothstep(.98,1.23,p.x))+fine*.057+hair*.033;
        col*=mix(patch,vec3(.951,.93,.873),smoothstep(-.012,.012,field));
        col*=1.+brush*.38+fine*.13+hair*.473;
    }else if(kind<1.5){col*=leather*(1.+fine*.47);}
    else if(kind>6.5&&kind<10.5){
        if(kind>8.5)col*=patch*1.13;
        else if(kind<7.5&&(tag==2||tag==5||tag==7))col*=mix(patch,vec3(.84,.79,.76),.19);
        col*=1.+hair*.43+brush*.26;
    }else{col*=1.+fine*.205+brush*.13;}
    if(abs(kind-4.)<.4 && p.x<0.){
        // Blend the four quarter levels so the milk line has no seams between quarters.
        float wx=smoothstep(-.6,-.42,p.x);
        float level=mix(.36,.82,mix(mix(milk.x,milk.y,wx),mix(milk.z,milk.w,wx),smoothstep(-.04,.04,p.z)));
        float fill=1.-smoothstep(level-.012,level+.012,p.y);
        col=mix(col,col*1.08+.05,sheer*.35);
        col=mix(col,vec3(.99,.98,.95),sheer*.5*fill);
        col*=1.-sheer*.25*(1.-smoothstep(0.,.008,abs(p.y-level)));
        float blot=texture(bristle,p.xz*1.7+p.y*vec2(.9,-.6)).b-.45;
        float mud=smoothstep(-.05,.05,dirt*.9-.55+(.55-p.y)*1.2+blot*2.5+fine*.4);
        col=mix(col,vec3(.42,.31,.2)*(1.+fine*.5),mud*.8*smoothstep(0.,.15,dirt));
    }
    if(abs(kind-4.)<.4 && p.x>1.409){
        // Mottled wet nose, with darker pigment on the black and white cows.
        float pebble=texture(bristle,(p.zy+vec2(.61,-.32)*p.x)*9.3).g-.5;
        float pigment=smoothstep(-.12,.19,brush+fine*.41+.12*cos(seed*3.1+p.z*17.));
        vec3 tint=(tag==2 || tag==7 || tag==5)?vec3(.37,.46,.56):vec3(.82,.714,.762);
        col*=mix(vec3(1.),tint,.31+.67*pigment)*(1.+pebble*.29);
    }
    if(abs(kind-3.)<.4 && col.r<.21)col*=vec3(.79,.69,.65);
    if(kind>10.5){
        if(digit((UV-.5)*vec2(1.64,1.))>.066)discard;
        col=vec3(.235,.121,.063);
    }
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
    float rim=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
    vec3 ambient=col*(vec3(.637,.648,.73)+.088*n.y);
    vec3 glow=vec3(.042,.032,.023)*rim;
    if(abs(kind-2.)<.4)glow+=vec3(.28,.21,.12)*(rim+.58*n.y);
    if(abs(kind-3.)<.4)glow+=vec3(.18,.24,.32)*(.55*rim+.38*smoothstep(.28,.53,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y));
    if(abs(kind-4.)<.4)glow+=vec3(.14,.12,.11)*rim*.45;
    if(abs(kind-6.)<.4)ambient=col;
    float range_m=length(wp-CAMERA_POSITION_WORLD);
    float haze=1.-exp(-max(0.,range_m-58.)*.0087);
    haze+=.086*smoothstep(14.,58.,range_m)*(1.-haze);
    vec3 air=vec3(.687,.798,.86);
    EMISSION=pow(max(vec3(.001),mix(ambient+glow,air,haze)),vec3(2.2));
    ALBEDO=max(vec3(0.),pow(max(vec3(.001),mix(col*vec3(1.16,1.061,1.026)+glow+.025,air,haze)),vec3(2.2))-EMISSION);
    stroke=.28*brush+.13*hair;
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.74+.32+stroke,0.,1.);
    DIFFUSE_LIGHT+=vec3((.47*l+.27*smoothstep(.15,.29,l)+.26*smoothstep(.58,.78,l))*ATTENUATION);
}
