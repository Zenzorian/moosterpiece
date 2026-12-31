shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
// The window of the attic in the rain: streaks that fall behind it, drops that stand on the glass and those that run down. UV in metres.
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
    float a=.05;
    // The rain itself, slanted, three layers of it.
    for(int i=0;i<3;i++){
        float k=1.+float(i)*.7;
        vec2 p=vec2(UV.x+UV.y*.16,UV.y)*vec2(26.,2.2)*k;
        p.y+=TIME*(5.5+float(i));
        vec2 c=floor(p);
        p.y+=hash(vec2(c.x,float(i)))*7.;
        c=floor(p);
        vec2 f=fract(p);
        float on=step(.62,hash(c+float(i)*17.));
        a+=on*.30*smoothstep(.5,.0,abs(f.x-.5)*2.6)*smoothstep(0.,.5,f.y)*smoothstep(1.,.6,f.y);
    }
    // Drops run down in their lanes, slowly and by fits, a wet trace behind them.
    vec2 q=vec2(UV.x*9.,UV.y*1.1);
    float lane=floor(q.x),own=hash(vec2(lane,3.));
    float t=TIME*(.10+.12*own)+own*9.;
    float at=fract(t+.06*sin(t*21.));
    float y=1.75*(1.-at)-.05;
    float x=(fract(q.x)-.5-.16*sin(UV.y*11.+own*6.))*.111;
    float drop=smoothstep(.013,.008,length(vec2(x,(UV.y-y)*.62)));
    float trace=smoothstep(.006,.002,abs(x))*smoothstep(y,y+.02,UV.y)*smoothstep(y+.55,y,UV.y);
    // Those that stand.
    vec2 g=UV*17.,h=floor(g);
    vec2 o=vec2(hash(h),hash(h+5.))*.6+.2;
    float still=.6*smoothstep(.17,.11,length((fract(g)-o)*vec2(1.,.8))/(.45+hash(h+9.)))*step(.72,hash(h+2.));
    ALBEDO=mix(vec3(.62,.72,.86),vec3(.93,.96,1.),clamp(drop+still*.7,0.,1.));
    ALPHA=clamp(a+drop*.85+trace*.30+still*.42,0.,.92);
}
