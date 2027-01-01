// Linear skylight in the shadow paint. One broad, gently moving penumbra
// passes over ground, leaves, buildings and animals in the same world space.
global uniform vec3 farm_fill;
global uniform float farm_cloud;
float passing_cloud(vec2 p,float seconds){
    float front=dot(p,vec2(.052,-.029))-seconds*.053;
    float bend=clamp(dot(p,vec2(.024,.039)),-1.,1.);
    return 1.-farm_cloud*smoothstep(.36,.94,sin(front+.42*bend*bend));
}
// The haze and the mist of valley.gdshader for the low quality, which has no pass over the whole frame: every shader that is seen
// far away gives this to FOG, on the high quality nothing: a FOG left unwritten is black. Change the two together.
global uniform sampler2D farm_currents : filter_linear_mipmap, repeat_enable;
// The colour of the air, w its haze.
global uniform vec4 farm_air;
// x the mist over the pastures, y 1 on the low quality, .5 on the medium one: a thin lawn, but the air is a pass.
global uniform vec2 farm_mist;
vec4 valley_air(vec3 p,float d,float seconds){
    if(farm_mist.y<.75)return vec4(0.);
    float air=farm_air.w*pow(smoothstep(60.,5200.,d),.75);
    float drift=textureLod(farm_currents,p.xz*.009+seconds*vec2(.0009,-.00037),2.).b;
    float hollow=1.-smoothstep(-4.,9.,p.y+7.-14.*drift);
    float bank=.1*hollow*smoothstep(45.,140.,d)*(1.-smoothstep(300.,900.,d))*(.41+1.12*drift);
    float low=1.-smoothstep(.12,1.95,p.y+(.5-drift)*1.9);
    float field=smoothstep(8.,29.,d)*(1.-smoothstep(45.,180.,d));
    float outside=smoothstep(13.,23.,max(-p.x,abs(p.z)*1.15));
    float veil=farm_mist.x*outside*field*low*(.45+.9*drift);
    float far=1.-(1.-air)*(1.-bank);
    float all=1.-(1.-veil)*(1.-far);
    vec3 near=farm_air.rgb*.78+vec3(.19,.15,.12);
    return vec4((near*veil*(1.-far)+mix(farm_air.rgb,vec3(.55,.7,.8),bank)*far)/max(all,.0001),all);
}
