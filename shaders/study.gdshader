shader_type canvas_item;
render_mode unshaded, blend_disabled;
// What the hand of the painter follows, once for a picture. Red and green: the way of a stroke along the forms as the cosine and the sine of
// its double angle, the longer the surer. Blue: how much there is to outline.
uniform sampler2D frame : filter_linear_mipmap, repeat_disable;
uniform sampler2D lines : filter_linear_mipmap, repeat_disable;
vec3 seen(vec2 uv,float lod){return textureLod(frame,uv,lod).rgb;}
// The squares of the slopes round a place: x, y and both. Reach is in pixels.
vec3 slopes(vec2 uv,vec2 px,float reach,float lod){
    vec3 all=vec3(0.);
    vec2 u=vec2(px.x,0.)*reach,v=vec2(0.,px.y)*reach;
    for(int y=-3;y<=3;y++)for(int x=-3;x<=3;x++){
        vec2 at=uv+vec2(float(x),float(y))*px*reach;
        vec3 a=seen(at+u,lod)-seen(at-u,lod),b=seen(at+v,lod)-seen(at-v,lod);
        float c=3.*(textureLod(lines,at+u,lod).r-textureLod(lines,at-u,lod).r);
        float d=3.*(textureLod(lines,at+v,lod).r-textureLod(lines,at-v,lod).r);
        all+=vec3(dot(a,a)+c*c,dot(b,b)+d*d,dot(a,b)+c*d)*exp(-float(x*x+y*y)*.2);
    }
    return all;
}
void fragment(){
    vec2 px=1./vec2(textureSize(frame,0));
    // Close by for the small things, from farther where nothing is close by.
    vec3 all=slopes(UV,px,1.,0.)+.12*slopes(UV,px,4.,2.);
    vec2 way=vec2(all.y-all.x,-2.*all.z)/(all.x+all.y+.003);
    float sure=length(way);
    vec2 u=vec2(px.x,0.),v=vec2(0.,px.y);
    float edge=length(vec2(length(seen(UV+u,.5)-seen(UV-u,.5)),length(seen(UV+v,.5)-seen(UV-v,.5))));
    float line=textureLod(lines,UV,.7).r;
    // The outline of a thing counts for more than the edge of a spot on it.
    COLOR=vec4(way*.5+.5,smoothstep(.35,.8,sure)*clamp(line*1.15+.62*smoothstep(.10,.55,edge),0.,1.),1.);
}
