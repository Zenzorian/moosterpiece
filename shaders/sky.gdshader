shader_type sky;
render_mode disable_fog;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
void sky(){
    vec3 ray=normalize(EYEDIR);
    float y=asin(clamp(ray.y,0.,1.));
    vec2 uv=vec2(atan(ray.z,ray.x)/TAU+.19+TIME*.00017,clamp(.971-y*.79,.003,.996));
    vec3 c=textureLod(clouds,uv,0.).rgb;
    c=mix(c,vec3(.116,.325,.61),smoothstep(1.,1.43,y));
    c+=vec3(1.,.72,.38)*pow(max(0.,dot(ray,normalize(vec3(-.64,1.,.47)))),8.)*.22;
    COLOR=pow(c,vec3(2.2));
}
