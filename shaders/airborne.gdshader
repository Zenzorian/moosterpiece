shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// GPU particle age drives a short bright middle and fully transparent endpoints.
uniform int kind;
uniform float amount;
// Metres at which the node is switched off: it is gone a little before.
uniform float reach=100.;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying float phase;
varying float fade;
varying float age;

void vertex(){
    age=INSTANCE_CUSTOM.y;
    phase=float(INSTANCE_ID)*2.397;
    vec3 at=MODEL_MATRIX[3].xyz;
    vec2 p=VERTEX.xy*length(MODEL_MATRIX[0].xyz);
    float beat=sin(phase+TIME*1.67);
    if(kind==0){
        at.x+=age*age*.98;
        at.z-=age*.65;
        p*=.48+age*2.2;
    }else{
        at+=vec3(.21*beat,.107*cos(phase*2.1+TIME),.16*sin(phase+TIME*.8));
    }
    fade=amount*smoothstep(.0,.16,age)*(1.-smoothstep(.52,1.,age))*smoothstep(.3,1.,distance(at,CAMERA_POSITION_WORLD));
    if(kind==3){
        float turn=phase+sin(TIME*2.4+phase)*2.1;
        p=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*p;
        at.x+=.43*cos(phase+TIME*2.3);
        fade*=smoothstep(.06,.34,at.y);
    }
    if(kind==2)fade*=smoothstep(-.7,.93,beat);
    fade*=1.-smoothstep(.7,.95,distance(NODE_POSITION_WORLD,CAMERA_POSITION_WORLD)/reach);
    VERTEX=(inverse(MODEL_MATRIX)*vec4(at+INV_VIEW_MATRIX[0].xyz*p.x+INV_VIEW_MATRIX[1].xyz*p.y,1.)).xyz;
}
void fragment(){
    vec2 co=UV*2.-1.;
    float r=length(co);
    float a=1.-smoothstep(.04,.97,r);
    vec3 color=vec3(1.35,1.08,.66);
    if(kind==0){
        float dab=texture(grain,UV*.19+phase*.3).r-.5;
        a=(1.-smoothstep(.03,.98,r+dab*.74))*.36;
        color=vec3(.74,.70,.72)+dab*.24;
    }
    if(kind==2){
        color=vec3(2.1,1.82,.39);
        a=.29*a+.7*(1.-smoothstep(.07,.28,r));
    }
    if(kind==3){
        a=1.-smoothstep(.34,.48,abs(co.x)+.45*co.y*co.y);
        color=mix(vec3(.31,.42,.053),vec3(.68,.41,.052),fract(phase));
    }
    if(kind==4){
        a+=.65*(1.-smoothstep(.04,.17,abs(co.x)))*step(.0,co.y);
        color=vec3(.97,.93,.77);
    }
    ALBEDO=color;
    ALPHA=a*fade;
}
