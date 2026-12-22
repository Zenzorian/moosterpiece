// Painted land from MooTest: brush strokes that keep their size on screen, meadow colours,
// far flower fields, woods, crags and snow. Texture colours are linear here.
uniform sampler2D strokes : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

float blob(vec2 uv){return textureLod(strokes,uv,0.).b;}

// Slow light and shade from the clouds over the far land. The farm itself stays in the sun.
float cloud_light(vec2 xz,float t){
    float shade=mix(.55,1.,smoothstep(.33,.52,blob(xz/620.+vec2(t*.0011,t*.0004))));
    return mix(1.,shade,smoothstep(45.,130.,length(xz)));
}

vec3 strokes_lod(sampler2D tex,vec2 uv,float level,vec2 dx,vec2 dy){
    float l=floor(level);
    float a=exp2(-l), b=a*.5;
    return mix(textureGrad(tex,uv*a,dx*a,dy*a).rgb,textureGrad(tex,uv*b+.37,dx*b,dy*b).rgb,smoothstep(.2,.8,level-l));
}

// The same for the stroke noise: a sampler with other hints cannot share the function above.
vec3 noise_lod(vec2 uv,float level,vec2 dx,vec2 dy){
    float l=floor(level);
    float a=exp2(-l), b=a*.5;
    return mix(textureGrad(strokes,uv*a,dx*a,dy*a).rgb,textureGrad(strokes,uv*b+.37,dx*b,dy*b).rgb,smoothstep(.2,.8,level-l));
}

// Flowers grow in drifts of one kind: daisy, poppy, lupine, cornflower, buttercup, pink.
vec3 flower(vec2 xz,vec2 jitter){
    const vec3 c[6]={vec3(.88,.87,.80),vec3(.80,.07,.02),vec3(.27,.13,.60),vec3(.10,.19,.78),vec3(.95,.60,.03),vec3(.85,.20,.46)};
    vec2 v=vec2(blob(xz/71.),blob(xz/83.+vec2(.37,.71)))-.5+(jitter-.5)*.16;
    return c[int(floor(fract(atan(v.y,v.x)/TAU+1.)*6.))%6];
}

// mask: r woods, g blooming fields, b bare floor under the buildings. track: metres inside a trail and the road.
vec3 land(vec3 p,float up,vec4 mask,vec2 track,float dist){
    vec2 xz=p.xz;
    vec2 dx=dFdx(xz), dy=dFdy(xz);
    float lv=max(log2(dist/16.),0.);
    vec3 st=noise_lod(xz*.11,lv,dx*.11,dy*.11);
    float a=blob(xz/190.), b=blob(xz/67.+.31);
    vec3 tint=mix(vec3(.80,.94,.94),vec3(1.26,1.05,.72),smoothstep(.25,.85,a*.6+b*.4))*mix(.88,1.12,b);
    vec3 c=strokes_lod(grass_tex,xz*.19,lv,dx*.19,dy*.19)*tint;
    c*=mix(.72,1.,smoothstep(6.,45.,dist));
    // The scene light bleaches the green towards yellow. Bring it back to MooTest's tone.
    c*=vec3(.76,.83,.90);
    // Dabs of one main colour per field, a second one mixed in.
    float away=length(xz);
    float far=smoothstep(26.,70.,dist)*(1.-smoothstep(1300.,2400.,dist));
    if(far>0.){
        float bloom=mask.g*smoothstep(155.,220.,away);
        vec3 fc=bloom>.02?flower(xz/11.,vec2(.5)+(st.r>.78?1.2:0.)):flower(xz,st.rg);
        float cover=mix(.15,.46,bloom);
        float dab=smoothstep(.78-cover*.55,.86-cover*.5,st.g);
        c=mix(c,mix(c*1.3,fc*.8,.62)*(.75+.5*st.r),dab*far*smoothstep(.04,.2,cover));
    }
    float high=smoothstep(60.,150.,p.y)*(1.-smoothstep(330.,470.,p.y+(st.b-.5)*160.));
    float woods=max(mask.r*smoothstep(155.,300.,away)*smoothstep(120.,420.,dist),high*smoothstep(.36,.52,blob(xz/1300.)+(st.r-.5)*.3));
    if(woods>.01){
        vec3 wood=strokes_lod(forest_tex,xz*.02,max(log2(dist/260.),0.),dx*.02,dy*.02);
        c=mix(c,wood*mix(vec3(.72,.88,.92),vec3(1.,.98,.82),blob(xz/800.)),woods);
    }
    if(p.y>100.){
        float slope=1.-up;
        float crag=smoothstep(.2,.36,slope+(st.g-.5)*.18)*smoothstep(110.,260.,p.y);
        crag=max(crag,smoothstep(360.,540.,p.y+(st.r-.5)*170.));
        vec3 rock=strokes_lod(rock_tex,xz*.012+p.y*vec2(.006,.01),max(log2(dist/420.),0.),dx*.012,dy*.012);
        c=mix(c,rock*vec3(.60,.68,.86),crag);
        float snow=smoothstep(590.,700.,p.y+(st.g-.5)*220.)*(1.-smoothstep(.3,.52,slope));
        c=mix(c,vec3(.80,.86,.95),snow);
    }
    // Trodden earth along the farm's own trails, darker in the wheel ruts.
    float d=max(mask.b,smoothstep(-.2,.16,max(track.r,track.g)+(st.g-.5)*.62));
    if(d>.01){
        vec3 dirt=strokes_lod(dirt_tex,xz*.33,lv,dx*.33,dy*.33)*mix(vec3(.92,.88,.86),vec3(1.08,1.,.90),st.b)*.68;
        dirt*=1.-.3*(1.-smoothstep(.03,.27,abs(track.g-1.44+(st.r-.5)*.1)));
        c=mix(c,dirt,d);
    }
    return c*(1.+(st.r-.5)*.22);
}
