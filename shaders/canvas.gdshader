shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
uniform bool finish=false;
uniform float toning : hint_range(0.,1.) = .86;
uniform float surface : hint_range(0.,1.) = .64;
uniform float detail : hint_range(0.,1.) = .33;
uniform float vignette : hint_range(0.,.3) = .102;
// Time of day tint, set by game.gd.
uniform vec3 grade = vec3(1.);
const vec3 LUMA=vec3(.24,.66,.10);

vec3 palette(vec3 c){
    float y=dot(c,LUMA);
    float warm=smoothstep(.44,.94,y);
    float shade=1.-smoothstep(.10,.63,y);
    float chroma=max(c.r,max(c.g,c.b))-min(c.r,min(c.g,c.b));
    // A gentle S curve and separate cool and warm washes. Preserve neutral near-whites.
    vec3 mid=c+(c-.45)*c*(1.-c)*.43;
    mid=mix(vec3(dot(mid,LUMA)),mid,1.028-.104*smoothstep(.23,.68,chroma));
    vec3 lifted=mid*vec3(.943,1.012,1.09)+vec3(.036,.045,.077);
    mid=mix(mid,lifted,shade*.82);
    float foliage=smoothstep(.01,.17,c.g-c.b)*smoothstep(-.09,.105,c.g-c.r);
    mid+=foliage*vec3(-.026,-.013,.031);
    if(finish)mid=mix(mid,vec3(dot(mid,LUMA)),.085*foliage);
    mid+=vec3(.043,.014,-.033)*warm*(1.-.52*warm);
    mid+=vec3(.014,.006,-.004)*smoothstep(.22,.56,y);
    // Round the shoulder of the curve instead of flattening the cloud tops.
    vec3 above=max(vec3(0.),mid-.827);
    mid=min(mid,vec3(.827))+.187*(1.-exp(-above*8.));
    return mix(c,mid,toning);
}

void fragment(){
    vec2 p=SCREEN_UV;
    vec2 px=SCREEN_PIXEL_SIZE;
    float size=clamp(1./(900.*px.y),.86,1.75);
    vec3 canvas=texture(paper,FRAGCOORD.xy*.00154/size).rgb-.5;
    vec2 uv=p+surface*canvas.rg*px*size*1.36;
    vec3 c=texture(screen,uv).rgb;
    // Restrained local contrast gives wood and fur definition without outlining the sky.
    vec2 u=vec2(.98,.54)*px*size;
    vec2 v=vec2(-.59,1.12)*px*size;
    vec3 a=texture(screen,uv+u).rgb;
    vec3 b=texture(screen,uv-u).rgb;
    vec3 e=texture(screen,uv+v).rgb;
    vec3 f=texture(screen,uv-v).rgb;
    float edge=abs(dot(a-b,LUMA))+abs(dot(e-f,LUMA));
    float local=dot(c-.25*(a+b+e+f),LUMA);
    // Suppress isolated high-contrast needles, retain broad borders and paint marks.
    float spike=abs(local)/(edge+.046);
    float isolated=smoothstep(.32,.86,spike)*smoothstep(.036,.19,abs(local));
    c=mix(c,.25*(a+b+e+f),.29*isolated);
    c+=detail*clamp(local,-.061,.061)*(1.-smoothstep(.18,.56,edge))*(1.-isolated);
    c=palette(clamp(c,0.,1.))*grade;
    float y=dot(c,LUMA);
    vec2 r=(p-.5)*vec2(1.95,1.72);
    float corners=smoothstep(.15,1.83,dot(r,r));
    c*=1.-vignette*corners*(1.-.39*smoothstep(.6,.97,y));
    // Fixed paper tooth, also at rest. UI is drawn afterwards.
    float tooth=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))-.5;
    float fibre=.076*canvas.r+.014*canvas.g+.013*tooth;
    if(finish)fibre*=.78-.48*smoothstep(.65,.99,y);
    c+=surface*fibre*(.64+1.48*y*(1.-y));
    COLOR=vec4(clamp(c,0.,1.),1.);
}
