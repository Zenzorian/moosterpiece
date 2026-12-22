shader_type sky;
render_mode disable_fog;
uniform sampler2D clouds : source_color, filter_linear, repeat_enable;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;

// The atlas holds three painted banks one above another: 30, 45 and 90 degrees of elevation.
// Each wraps in longitude and has its own wind speed. Zero is the farthest bank.
vec3 bank(vec3 sky_color, float u, float elevation, float layer, float bottom, float top, float opacity, float sun) {
    float row = bottom-elevation*8192./360.;
    if(row<top+1.){return sky_color;}
    vec4 cloud = textureLod(clouds, vec2(u+(1.+layer)*TIME/3600., row/3756.),0.);
    return mix(sky_color,cloud.rgb*(1.+.12*sun),cloud.a*opacity);
}

void sky(){
    vec3 ray = normalize(EYEDIR);
    float y = max(0.,ray.y);
    float sun = pow(max(0.,dot(ray,LIGHT0_DIRECTION)),8.);
    // Stereographic coordinates keep the high veil continuous over the zenith.
    vec2 p = ray.xz/(1.+y);
    vec3 texture_wash = textureLod(paper,p*2.1,1.).rgb-.5;
    float wisp = textureLod(paper,p*vec2(4.1,1.3)+vec2(TIME/3600.,.18*p.x),1.).b;
    vec3 sky_color = mix(vec3(.965,.887,.748),vec3(.32,.675,.896),smoothstep(-.09,.42,y));
    sky_color = mix(sky_color,vec3(.123,.332,.647),smoothstep(.24,1.,y));
    sky_color += texture_wash.r*.058 + sun*vec3(.19,.142,.087);
    sky_color += smoothstep(.54,.91,wisp+texture_wash.r*.19)*.035*smoothstep(.24,.78,y);
    sky_color = pow(max(vec3(0.),sky_color),vec3(2.2));
    float u = atan(ray.z,ray.x)/TAU+.19;
    float elevation = max(.05,degrees(asin(min(1.,y))));
    sky_color = bank(sky_color,u,elevation,0.,684.,0.,.86,sun);
    sky_color = bank(sky_color,u,elevation,1.,1708.,684.,.95,sun);
    sky_color = bank(sky_color,u,elevation,2.,3756.,1708.,1.,sun);
    COLOR = sky_color;
}
