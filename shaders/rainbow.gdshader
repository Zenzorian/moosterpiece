shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// Half a ring of colours in a quad as wide as two radii and a little more, see father.gd.
uniform float strength=1.;
void fragment(){
    vec2 p=vec2((UV.x-.5)*2.2,(1.-UV.y)*1.1);
    float r=length(p),u=(r-.9)/.1;
    vec3 c=clamp(vec3(abs(u*4.6-4.2)*-1.+1.6+smoothstep(.25,.0,u)*.35,1.35-abs(u*4.6-2.3),1.3-abs(u*4.6-.9)),0.,1.);
    float band=smoothstep(0.,.22,u)*smoothstep(1.,.78,u);
    // The sky inside the arch is a little brighter.
    float inner=.035*smoothstep(.9,.5,r)*0.+.05*step(r,.9)*smoothstep(.2,.9,r);
    ALBEDO=(c*band*.34+inner)*strength*smoothstep(.0,.16,p.y);
}
