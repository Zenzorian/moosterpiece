// Everything painted on the farm except the cows. The shaders that include it set what they need:
// plant - see meadow.gdshader; LEAVES - cards cut out by the alpha of their picture; MODE - the kind of paint, if all vertices share it.
// ROOM - it is in the house, see room.gdshaderinc. RIDE - it drives, see truck.gd. BLOOM - its flowers open, see tools/blooms.gd.
// A shader that may discard runs in full in the depth pass as well, so what has no cards must not define LEAVES.
#include "daylight.gdshaderinc"
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
uniform sampler2D leaf : filter_linear_mipmap, repeat_disable;
#include "land.gdshaderinc"
uniform sampler2D bark : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bark_strength : hint_range(0.,1.) = 0.;
uniform sampler2D ground_shade : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2D trails : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
varying vec3 wp;
varying vec3 wn;
#ifdef ROOM
#include "room.gdshaderinc"
varying float housed;
#endif

// x time, y porch and barn lights, z dew, w enabled (including unlit windows).
global uniform vec3 farm_evening;
#include "barn.gdshaderinc"
varying float glaze;
#ifdef RIDE
// The strokes keep to the place on the model, roll is how far the wheels have turned.
varying vec3 own;
uniform float roll=0.;
#endif
#ifdef BLOOM
// How far the bed is in bloom, 0..1, see soak() in game.gd.
instance uniform float bloom=1.;
#endif
void vertex(){
#ifdef RIDE
    own=VERTEX;
    vec2 axle=vec2(.47,VERTEX.z<0.?-2.1:1.8),spoke=VERTEX.yz-axle;
    if(length(spoke)<.5 && abs(VERTEX.x)>.35){
        mat2 turned=mat2(vec2(cos(roll),-sin(roll)),vec2(sin(roll),cos(roll)));
        VERTEX.yz=axle+turned*spoke;
        NORMAL.yz=turned*NORMAL.yz;
    }
#endif
#ifdef BLOOM
    // The middle of the flower and the share of the bloom that opens it, zero for all that is no flower. Before that it is a green bud,
    // and in full bloom it is a third wider than on the first day.
    if(CUSTOM0.w>.001){
        float open=smoothstep(CUSTOM0.w-.05,CUSTOM0.w,bloom);
        VERTEX=mix(CUSTOM0.xyz,VERTEX,mix(.36,.88+.42*bloom,open));
        COLOR.rgb=mix(COLOR.rgb*vec3(.36,.52,.18)+vec3(.06,.12,.02),COLOR.rgb,open);
    }
#endif
#ifdef LAWN
    // The low and the medium quality have half of the blades, so they are wider. The normal of a blade leans along its width.
    if(farm_mist.y>.25)VERTEX+=vec3(normalize(NORMAL.xz),0.).xzy*UV.x*.5;
#endif
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    float wave=UV2.y;
    // A compressed zero is not quite zero.
    if((plant>0 && plant<4) || wave>.001){
        vec3 base=MODEL_MATRIX[3].xyz;
        float front=dot(wp.xz,vec2(.735,-.337))-TIME*1.91;
        // A gust strengthens the wind alone: the far plants shrink by the same delta.
        float gust=1.+.48*smoothstep(.86,.998,sin(front*.078-TIME*.14));
        float swell=(.63+.37*sin(front*.38+sin(.46*TIME)))*gust;
        float flutter=sin(front+sin(TIME*1.3+wp.z))+.32*cos(front*2.74-wp.z);
        vec3 delta=vec3(0.);
        if(plant==1 || plant==3){
            if(plant==3)base=vec3(-3.99,0.,2.67);
            // Distance from the middle of the yard, not from the camera: the crowns must not change as the player walks.
            float d=length(base.xz);
            float h=max(0.,wp.y-base.y);
            float angle=dot(base.xz,vec2(.412,-.231))-TIME*1.29;
            float sway=sin(angle)+.36*sin(angle*1.83);
            float bend=h*smoothstep(.36,3.9,h)*gust;
            delta=vec3(.023*sway,-.0017*abs(sway),.012*sin(angle+.75))*bend;
            // Coherent branch motion includes stems and fruit. Only the leaves flutter.
            delta+=vec3(.034,.009,-.021)*smoothstep(1.22,3.06,h)*sin(front*.69+wp.y*.63);
            float lod=1.-smoothstep(18.,75.,d);
            delta+=vec3(.76,.24,-.38)*wave*flutter*swell*lod;
            if(plant==1 && abs(UV2.x-3.)<.4){
                // Individual leaf sprays settle into the underlying crown with distance.
                float retreat=smoothstep(18.,65.,d);
                delta-=wn*(.091*length(MODEL_MATRIX[0].xyz)*retreat);
            }
        } else {
            if(plant==2){
                // Flat flowers pick their cell of the atlas, zero for the others.
                UV+=INSTANCE_CUSTOM.xy;
                float rank=fract(sin(dot(base.xz,vec2(21.41,27.13)))*1541.781);
                // The flat flowers are cheap and carry the colour of the meadow, so they stay longer than the grass.
#ifdef LEAVES
                float end=47.+41.*rank;
#else
                float end=30.+28.*rank;
#endif
                float loss=smoothstep(end-21.,end,distance(CAMERA_POSITION_WORLD,base));
                delta=(base-wp)*loss;
                wave=max(.0,VERTEX.y)*.175*(1.-loss);
            }
            delta+=vec3(1.,-.18*abs(flutter),-.42)*flutter*wave*swell;
        }
        VERTEX+=inverse(mat3(MODEL_MATRIX))*delta;
    }
}
vec3 lin(vec3 c){return pow(max(c,vec3(0.)),vec3(2.2));}
void fragment(){
    vec3 n=normalize(wn);
    NORMAL=mat3(VIEW_MATRIX)*n;
    float d=length(CAMERA_POSITION_WORLD-wp);
    FOG=valley_air(wp,d,TIME);
#ifdef RIDE
    vec2 uv=vec2(own.x-.62*own.z,own.y-.72*own.z-.23*own.x);
#else
    vec2 uv=vec2(wp.x-.62*wp.z,wp.y-.72*wp.z-.23*wp.x);
#endif
#ifdef MODE
    float mode=MODE;
#else
    float mode=UV2.x;
#endif
    float brush=texture(bristle,uv*.54).r-.5;
    float broad=texture(bristle,uv*.11).r-.5;
    float fine=texture(bristle,uv*2.1).r-.5;
    vec3 paint=COLOR.rgb;
    float sunlit=1.;
    if(plant==4){
        vec2 track=texture(trails,(wp.xz*12.+1344.5)/2688.).rg*3.-.6;
        // MooTest paints for a stronger sun: bring its albedo to this scene's light.
        paint=pow(land(wp,n.y,COLOR,track,d)*1.75,vec3(1./2.2));
        float contact=texture(ground_shade,(wp.xz*7.+768.5)/1536.).r;
        paint*=vec3(1.)-vec3(.59,.493,.29)*contact;
        sunlit=cloud_light(wp.xz,TIME);
    }
#ifdef LEAVES
    if(abs(mode-8.)<.4){
        // Flat flowers of the far meadow. The mip term keeps them full in the distance.
        vec4 card=texture(leaf,UV);
        if(card.a*(1.+max(textureQueryLod(leaf,UV).x,0.)*.28)<.42){discard;}
        paint*=card.rgb;
    }
    if(abs(mode-3.)<.4){
        vec4 sprig=texture(leaf,UV);
        if(sprig.a<.46){discard;}
        paint*=.63+sprig.r*.48;
    }
#endif
    if(abs(mode-1.)<.4||abs(mode-6.)<.4){
        brush=(texture(bristle,UV).g-.5)*1.25+.26*brush;
    }
    if(bark_strength>0. && abs(mode-1.)<.4){
        // The local UVs are bound to the wood before wind deformation.
        vec2 st=vec2(UV.y,UV.x*1.86)+fract(MODEL_MATRIX[3].xz*vec2(.718,.318));
        vec4 grooves=texture(bark,st);
        vec4 scales=texture(bark,st*vec2(2.,2.42)+vec2(.237,.54));
        float relief=(grooves.r-.5)*.87+(scales.r-.5)*.33;
        float amount=bark_strength*(1.-smoothstep(9.,24.,d)*.75);
        vec3 amber=mix(vec3(.237,.12,.097),vec3(.739,.465,.282),smoothstep(-.39,.371,relief));
        amber+=vec3(.086,.057,.033)*grooves.g;
        float moss=(.19+.74*(1.-smoothstep(.0,1.36,wp.y)))*grooves.a;
        amber=mix(amber,vec3(.555,.596,.31)*(.74+.53*scales.r),moss);
        paint=mix(paint,amber*(.81+.42*COLOR.r),amount);
        // Derive the tangent frame from the cylindrical mapping, including tilted limbs.
        vec3 dx=dFdx(wp), dy=dFdy(wp);
        vec2 ds=dFdx(st), dt=dFdy(st);
        float orientation=sign(ds.x*dt.y-ds.y*dt.x);
        vec3 u=normalize((dx*dt.y-dy*ds.y)*orientation);
        vec3 v=normalize((dy*ds.x-dx*dt.x)*orientation);
        vec2 slope=(grooves.gb-.5)*1.43+(scales.gb-.5)*.43;
        n=normalize(n+amount*(slope.x*u+slope.y*v));
        NORMAL=mat3(VIEW_MATRIX)*n;
        brush=.39*brush+.46*relief;
    }
    float stroke=.54*brush+.15*fine+.34*broad;
    if(abs(mode-6.)<.4)stroke*=.41;
    if(mode>6.5)stroke*=.58;
    if(plant==4)stroke*=.3;
    float rim=pow(1.-clamp(dot(n,normalize(CAMERA_POSITION_WORLD-wp)),0.,1.),4.);
    paint*=1.+stroke;
    vec3 shade=vec3(.52,.593,.701)+n.y*vec3(.097,.094,.082);
    if(abs(mode-6.)<.4)shade+=vec3(.12,.11,.08);
#ifdef ROOM
    // Mode 7 is the lining of the windows, it goes through the whole wall.
    bool inside=indoors(wp)||abs(mode-7.)<.4;
    housed=float(inside);
    if(inside)shade=room_day(wp,n);
#endif
    float lightpool=smoothstep(.33,.61,texture(bristle,wp.xz*.038+vec2(TIME*.0018,0.)).b);
    float green=step(paint.r*.94,paint.g)*step(paint.b*1.22,paint.g);
    paint*=mix(1.,.84+.19*lightpool,green);
    vec3 ambient=paint*shade;
    if(abs(mode-4.)<.4)ambient+=rim*vec3(.16,.14,.08)+.073*n.y;
    if(abs(mode-5.)<.4)ambient=COLOR.rgb*1.23;
    vec3 q=wp-vec3(7.5,2.72,-5.75);
    q.x-=2.32*clamp(round(q.x/2.32),-1.,1.);
    float lamp=.12+2.1*farm_evening.y;
    float pool=max(0.,1.-dot(q.xz,q.xz)*.128);
    ambient+=(paint+.18)*vec3(.375,.21,.073)*pool*pool*clamp(-q.y*2.,0.,1.)*lamp;
    ambient+=(paint+.03)*barn_lamp(wp,n);
    // The porch and barn entrance have a soft wash on the timber and ground.
    if(plant==0 && farm_evening.y>0.){
        vec3 delta=wp-(wp.z>0.?vec3(1.56,1.68,9.65):vec3(2.1,2.34,-5.75));
        delta.y*=.69;
        float spot=max(0.,1.-dot(delta,delta)*.236);
        ambient+=vec3(.58,.32,.095)*spot*spot*farm_evening.y;
    }
    vec3 lit=paint*(1.064+.06*n.y)*vec3(1.025,.972,.843)+vec3(.044,.032,.02);
    if(abs(mode-5.)<.4)lit=ambient;
    // Project soft gaps in the apple canopy along the sun direction.
    if(wp.y<2.7 && abs(wp.x+2.55)<4. && abs(wp.z-1.5)<4.){
        vec2 canopy=wp.xz+vec2(-.63,.48)*(3.55-wp.y);
        float under_tree=1.-smoothstep(1.22,2.68,distance(canopy,vec2(-4.,2.67)));
        vec2 flicker=.013*vec2(sin(TIME*.93+wp.x),cos(TIME*1.38+wp.z));
        float flecks=texture(bristle,canopy*.28+flicker).b;
        float glow=smoothstep(.54,.816,flecks+.16*brush);
        ambient=mix(ambient,lit*vec3(1.08,1.015,.92),glow*under_tree*.72);
    }
    EMISSION=lin(ambient);
    ALBEDO=max(vec3(0.),lin(lit)-EMISSION)*sunlit;
    glaze=brush*.36+fine*.12;
    EMISSION*=farm_fill;
    if(plant==0 && abs(mode-5.)<.4){
        // Separate panes and bulbs are already tagged in the baked meshes.
        if(wp.z>6. && wp.x>3.){
            float center=clamp(round((wp.x-7.5)/3.26),-1.,1.);
            float pane=wp.x-(7.5+3.26*center);
            if(wp.x>12.)pane=wp.z-8.85;
            float open_at=.88+.032*(1.+center);
            float on=smoothstep(open_at,open_at+.036,farm_evening.x);
            float edge=abs(pane)+.045*sin(TIME*1.1+wp.y*2.1+center);
            float cloth=smoothstep(.31,.35,edge+.10*abs(wp.y-1.58));
            float fold=.5+.5*cos(edge*45.);
            vec3 glass=vec3(.105,.225,.273)+.055*(wp.y-1.);
            vec3 room=vec3(1.94,1.02,.34)*(.80+.24*(wp.y-1.3));
            EMISSION=mix(glass*farm_fill,room,on)*mix(1.,.47+.31*fold,cloth);
        }else{
            EMISSION=mix(vec3(.39,.34,.23)*farm_fill,vec3(3.6,1.95,.54),farm_evening.y);
        }
    }
#ifdef ROOM
    // The bulbs of the house, and what they light.
    if(inside)EMISSION=abs(mode-5.)<.4?mix(lin(paint)*farm_fill*.6,vec3(3.,1.75,.62),farm_evening.y):EMISSION+lin(paint)*room_lamp(wp,n,farm_evening.y);
#endif
    // Mode 2 is the lawn of the yard.
    if(farm_evening.z>0. && (plant==2 || abs(mode-2.)<.4)){
        // A drop in one cell of thirty. It does not depend on the camera, and one smaller than a pixel fades instead of flickering.
        vec2 cell=uv*17.;
        float key=fract(52.982*fract(dot(floor(cell),vec2(.06711,.00584))));
        float grain=length(fwidth(cell));
        float dew=smoothstep(.16+grain,.16-grain,length(fract(cell)-.5))*step(.967,key)*(1.-smoothstep(.09,.3,grain));
        EMISSION+=vec3(.42,.49,.57)*dew*farm_evening.z*(1.-smoothstep(2.,6.,d));
    }
    ALBEDO*=passing_cloud(wp.xz,TIME);
#ifdef PANE
    // Close by the glass is clear, from afar it is painted: glowing in the evening.
    ALPHA=mix(.07,.96,smoothstep(5.,15.,length(wp-CAMERA_POSITION_WORLD)));
#endif
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.73+.29+glaze,0.,1.);
#ifdef ROOM
    // In a room the sun reaches only what faces it: soft shadows let some of it through the walls.
    l*=mix(1.,smoothstep(0.,.12,dot(NORMAL,LIGHT)),housed);
#endif
    float stroke=.43*l+.28*smoothstep(.15,.29,l)+.29*smoothstep(.57,.76,l);
    DIFFUSE_LIGHT+=vec3(stroke*ATTENUATION)*LIGHT_COLOR/PI;
}
