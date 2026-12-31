// The strokes of a pencil and of a brush are strips of a MultiMesh, their number alone tells where they lie and in which order.
uniform sampler2D frame : filter_linear_mipmap, repeat_disable;
uniform sampler2D study : filter_linear, repeat_disable;
uniform sampler2D lines : filter_linear_mipmap, repeat_disable;
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
// The picture in pixels. All lengths of the strokes are for a height of 800.
uniform vec2 size=vec2(1200.,800.);
// 0 the first picture she makes, 1 the last.
uniform float skill : hint_range(0.,1.)=1.;
float chance(float n){return fract(sin(mod(n,8191.)*12.9898+4.1)*43758.5453);}
// Evenly spread places without a pattern.
vec2 spread(int i){return fract(.5+float(i+1)*vec2(.7548776662,.5698402910));}
float grain(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f*=f*(3.-2.*f);
    vec4 h=fract(sin(mod(vec4(0.,1.,57.,58.)+i.x+i.y*57.,6151.)*1.337)*43758.5);
    return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
// Along the forms where there are any, otherwise the way it is used to.
vec2 flow(vec2 p,vec2 last,vec2 habit){
    vec2 two=textureLod(study,p/size,0.).rg*2.-1.;
    two+=vec2(habit.x*habit.x-habit.y*habit.y,2.*habit.x*habit.y)*.35*(1.-smoothstep(.1,.6,length(two)));
    float angle=.5*atan(two.y,two.x);
    vec2 way=vec2(cos(angle),sin(angle));
    return dot(way,last)<0.?-way:way;
}
vec3 seen(vec2 p,float lod){return textureLod(frame,p/size,lod).rgb;}
