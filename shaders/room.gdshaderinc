// The light in the house: the sky in the windows by day, the lamps in the evening. The partitions are those of tools/cottage.gd.
// No light passes from room to room: each knows only its own windows and its own lamp.
// A window: x, z, and the way it looks into the room.
const vec4 WINDOWS[6]={vec4(7.5,7.58,0.,1.),vec4(10.76,7.58,0.,1.),vec4(12.42,8.85,-1.,0.),vec4(4.24,7.58,0.,1.),vec4(7.5,12.42,0.,-1.),vec4(4.24,12.42,0.,-1.)};
// What stands on the floor, x and z of its corners: it keeps the light from the boards around it.
const vec4 THINGS[14]={vec4(6.85,7.6,8.35,8.27),vec4(7.38,8.12,7.82,8.56),vec4(8.55,7.6,9.8,8.15),vec4(10.3,9.1,12.4,10.04),vec4(9.86,9.62,10.24,10.),
    vec4(2.58,7.6,5.4,8.2),vec4(5.5,7.6,6.45,8.02),vec4(5.21,10.85,6.05,12.1),vec4(7.72,11.2,8.44,11.95),vec4(6.2,12.02,7.6,12.42),vec4(7.76,12.02,8.42,12.4),
    vec4(2.6,10.72,3.34,12.36),vec4(4.36,11.78,4.74,12.4),vec4(3.5,10.57,3.94,10.94)};
bool indoors(vec3 p){
    return abs(p.x-7.5)<4.935 && abs(p.z-10.)<2.435 && p.y<3.4;
}
// 0 the girl's, 1 the kitchen, 2 the bathroom.
int room_of(vec3 p){
    if(p.x>6.55 && p.z<10.1)return 0;
    return p.x<5.15 && p.z>10.51?2:1;
}
float within(vec2 p,vec4 box){
    vec2 d=min(p-box.xy,box.zw-p);
    return min(d.x,d.y);
}
// The light of the day, 1 is the shadow of the yard.
vec3 room_day(vec3 p,vec3 n){
    int room=room_of(p);
    ivec2 own=room==0?ivec2(0,3):room==1?ivec2(3,5):ivec2(5,6);
    float sky=0.;
    for(int i=own.x;i<own.y;i++){
        vec4 w=WINDOWS[i];
        vec3 way=vec3(w.x,1.79,w.y)-p;
        // The two halves of the kitchen do not see each other's windows round the corner.
        float seen=room==1?smoothstep(-2.2,-.2,i==3?10.45-p.z:p.z-10.16):1.;
        float far=dot(way,way);
        way/=sqrt(far);
        sky+=seen*clamp(dot(n,way)*.62+.38,0.,1.)*clamp(-dot(way.xz,w.zw)*.75+.25,0.,1.)/(.55+.36*far);
    }
    // The open door.
    if(room==1){
        vec3 way=vec3(2.58,1.2,9.65)-p;
        float far=dot(way,way);
        sky+=clamp(dot(n,way/sqrt(far))*.62+.38,0.,1.)/(.8+.5*far);
    }
    if(room==2)sky*=.8;
    float edge=room==0?within(p.xz,vec4(6.61,7.58,12.42,10.04)):room==2?within(p.xz,vec4(2.58,10.57,5.09,12.42)):
        max(within(p.xz,vec4(2.58,7.58,6.49,10.45)),within(p.xz,vec4(5.21,10.16,8.44,12.42)));
    // Gradually, or a round thing gets a patch with a sharp edge.
    float corner=mix(min(p.y-.1,3.28-p.y),edge,smoothstep(.45,.95,abs(n.y)));
    float hollow=1.-.3*exp(-max(corner,0.)*4.5);
    if(n.y>.7 && p.y<.13){
        float under=0.;
        for(int i=0;i<14;i++)under=max(under,1.-smoothstep(-.16,.17,-within(p.xz,THINGS[i])));
        hollow*=1.-.42*under;
    }
    // The boards of the floor send warm light back up.
    vec3 bounce=mix(vec3(.60,.575,.56),vec3(.66,.58,.47),clamp(.5-.5*n.y,0.,1.));
    return (bounce+vec3(.52,.56,.60)*min(sky,1.1))*hollow;
}
// The lamps of the evening, linear.
vec3 room_lamp(vec3 p,vec3 n,float on){
    int room=room_of(p);
    vec4 lamp=room==0?vec4(7.04,1.33,7.925,1.15):room==1?vec4(6.1,2.02,11.3,1.5):vec4(3.72,2.12,10.75,.7);
    vec3 way=lamp.xyz-p;
    float far=dot(way,way);
    float l=clamp(dot(n,way/sqrt(far))*.72+.28,0.,1.)/(.32+.42*far);
    // The shade of the lamp on the desk lets the light through.
    if(room==0)l=max(l,1.3*smoothstep(.07,.04,far));
    return vec3(1.,.55,.2)*min(l*lamp.w,1.5)*on;
}
