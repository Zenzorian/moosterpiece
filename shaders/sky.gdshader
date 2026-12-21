shader_type sky;
render_mode disable_fog;
uniform sampler2D clouds : filter_linear, repeat_enable;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;

// The atlas stores two lighting terms premultiplied by coverage. Each row
// wraps in longitude and has its own wind speed. Zero is the farthest bank.
vec3 bank(vec3 sky_color, vec2 uv, float layer, float opacity, float sun, float tooth) {
    float offset = (1.+layer)*TIME/3600.;
    vec3 field = textureLod(clouds, vec2(uv.x+offset,(uv.y+layer)/3.),0.).rgb;
    vec2 light = field.rg/max(.005,field.b);
    float shade = clamp(light.r*.87+.19*light.g+tooth*.135,0.,1.);
    vec3 cloud = mix(vec3(.41,.501,.684),vec3(.824,.84,.905),smoothstep(.0,.46,shade));
    cloud = mix(cloud,vec3(1.021,.951,.821),smoothstep(.34,.81,shade));
    cloud += vec3(.13,.104,.061)*sun*(light.g+shade*.53);
    return mix(sky_color,cloud,field.b*opacity);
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
    vec2 uv = vec2(atan(ray.z,ray.x)/TAU+.19,clamp(1.-asin(min(1.,y))*2./PI,.001,.999));
    sky_color = bank(sky_color,uv,0.,.54,sun,texture_wash.r);
    sky_color = bank(sky_color,uv,1.,.86,sun,texture_wash.r);
    sky_color = bank(sky_color,uv,2.,.988,sun,texture_wash.r);
    COLOR = pow(max(vec3(0.),sky_color),vec3(2.2));
}
