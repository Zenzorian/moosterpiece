shader_type canvas_item;
// What is in a pail of scripts/gauge.gd: it lies over the painted empty one, between the cut walls. The measures and the units are
// those of Source/upgrade_sheet/pails.js.
// 0 water, 1 milk, 2 feed of this colour, with apples in it or straws.
uniform int kind=0;
uniform vec4 crop : source_color=vec4(.82,.74,.38,1.);
uniform bool apples=false;
// How full it is and how dirty the water is, 0..1.
uniform float level=0.;
uniform float dirt=0.;
// The strokes of the things on the farm, art/Gouache.png.
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
const float FLOOR=.085;
// Five short waves: where they begin and how long they are. They belong to the pail, the level opens them.
const vec3 WAVES[5]={vec3(-22.,-6.,18.),vec3(4.,2.,20.),vec3(-18.,11.,16.),vec3(2.,19.,17.),vec3(-14.,27.,20.)};
// Where the straws of the feed lie and how they are turned.
const vec3 STRAWS[14]={vec3(-15.,-13.,.5),vec3(3.,-15.,-.35),vec3(17.,-10.,.8),vec3(-5.,-6.,-.7),vec3(-20.,-2.,-.2),vec3(10.,-1.,.25),vec3(21.,4.,-.9),vec3(-9.,5.,.9),vec3(1.,11.,-.15),vec3(-18.,13.,.45),vec3(15.,15.,-.5),vec3(-5.,20.,.2),vec3(7.,26.,.7),vec3(-14.,27.,-.6)};
const vec3 CLEAN=vec3(.31,.69,.91);
const vec3 CLOUDY=vec3(.561,.627,.541);
const vec3 MUD=vec3(.49,.314,.2);

// Half the width between the walls.
float inner(float y){return 22.+10.5*(38.-y)/64.;}

// How much lighter or darker the paint is here, mixed as in meadow.gdshaderinc. The strokes go along the way.
float stroke(vec2 p,vec2 way){
    vec2 q=vec2(dot(p,way),way.x*p.y-way.y*p.x)*vec2(.0018,.006)+way;
    return .54*(texture(bristle,q).r-.5)+.15*(texture(bristle,q*3.).r-.5)+.34*(texture(bristle,q*.3).r-.5);
}

// The feed lies in a heap, its edge is as rough as straw.
vec3 heap(vec2 p,float top,float soft,out float room){
    float u=p.x/inner(top);
    float deep=p.y-top+5.*(1.-u*u)+.9*sin(p.x*.9)+.6*sin(p.x*2.1+1.);
    vec3 light=mix(crop.rgb,vec3(1.,.97,.85),.45),dark=mix(crop.rgb,vec3(.25,.17,.08),.4);
    vec3 body=mix(mix(crop.rgb,light,.35),mix(crop.rgb,dark,.5),clamp((p.y+18.)/50.,0.,1.));
    float s=stroke(p,vec2(.9,.44))*5.3;
    body=mix(body,s>0.?light:dark,clamp(abs(s),0.,.8));
    for(int i=0;i<14;i++){
        vec2 way=vec2(cos(STRAWS[i].z),sin(STRAWS[i].z)),q=p-STRAWS[i].xy;
        if(apples){
            if(i%2==1)continue;
            float r=length(q)/4.6;
            body=mix(body,mix(vec3(.84,.33,.2),vec3(.62,.17,.12),clamp(.5+.13*(q.x+q.y),0.,1.)),smoothstep(1.+soft*.1,1.-soft*.1,r));
            body=mix(body,vec3(.227,.165,.133),.8*smoothstep(.13+soft*.1,.13-soft*.1,abs(r-.95)));
        }else body=mix(body,i%2==1?dark:light,.85*smoothstep(.8+soft*.5,.8-soft*.5,length(q-way*clamp(dot(q,way),-5.5,5.5))));
    }
    room=smoothstep(-soft,soft,deep);
    return mix(body,vec3(.227,.165,.133),.85*smoothstep(1.3+soft*.5,1.3-soft*.5,deep));
}

varying float opacity;
void vertex(){opacity=COLOR.a;}

void fragment(){
    vec2 p=(UV*vec2(145.,182.)-vec2(72.5,115.))/1.55;
    vec4 c=texture(TEXTURE,UV);
    bool milk=kind==1;
    vec3 ink=milk?vec3(.984,.949,.863):dirt<.5?mix(CLEAN,CLOUDY,dirt*2.):mix(CLOUDY,MUD,dirt*2.-1.);
    vec3 light=mix(ink,vec3(1.),milk?.8:.55);
    vec3 dark=milk?mix(ink,vec3(.788,.647,.4),.4):mix(ink,vec3(.114,.184,.227),.3);
    float t=mix(FLOOR+.03,.88,level),top=38.-64.*t;
    // The surface is an ellipse as wide as the pail there.
    vec2 r=vec2(inner(top),3.5+3.*t),q=(p-vec2(0.,top))/r;
    float k=max(length(q),.001),d=(k-1.)*k/length(q/r);
    float soft=fwidth(p.y);
    vec3 body=mix(mix(ink,vec3(1.),.12),mix(ink,dark,.6),clamp((p.y+18.)/50.,0.,1.));
    if(p.y>top+r.y*.4)for(int i=0;i<5;i++){
        vec3 w=WAVES[i];
        float u=(p.x-w.x)/w.z,away=abs(p.y-w.y-1.1*sin(u*6.+float(i)));
        float thick=.8*smoothstep(0.,.35,u)*smoothstep(1.,.65,u);
        body=mix(body,i%2==1?dark:light,.75*smoothstep(thick+soft*.5,thick-soft*.5,away)*step(0.,u)*step(u,1.));
    }
    vec3 fluid=mix(light,body,smoothstep(-soft,soft,d));
    fluid=mix(fluid,mix(dark,vec3(.227,.165,.133),.25),.9*smoothstep(.65+soft*.5,.65-soft*.5,abs(d)));
    // The liquid has level strokes of its own colours, the pail slanting ones: steel with level strokes looks like water.
    float s=stroke(p,vec2(.998,.06))*(milk?7.5:5.3);
    fluid=mix(fluid,s>0.?light:dark*.9,clamp(abs(s),0.,1.));
    // Under the edge of the surface, over the floor and between the walls.
    float room=max(smoothstep(soft,-soft,d),step(top,p.y));
    if(kind==2)fluid=heap(p,top,soft,room);
    c.rgb*=1.+1.7*stroke(p,vec2(.57,-.82));
    room*=smoothstep(-soft,soft,inner(p.y)-1.-abs(p.x))*smoothstep(-soft,soft,38.-64.*FLOOR-1.-p.y)*smoothstep(0.,.03,level);
    COLOR=vec4(mix(c.rgb,fluid,room),max(c.a,room)*opacity);
}
