shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D currents : repeat_enable, filter_linear_mipmap;
uniform float focus_distance = 56.;
uniform float falloff = 59.;
uniform float blur_radius = 1.2;
uniform float haze = .92;
uniform float ground_fog = .1;

void vertex(){
    // Full viewport quad in Godot's reverse-Z clip space.
    POSITION = vec4(VERTEX.xy,1.,1.);
}

void fragment(){
    float depth = textureLod(depth_map,SCREEN_UV,0.).x;
    vec4 view = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
    vec3 position = view.xyz/view.w;
    float d = length(position);
    // The sky has no finite depth. Preserve its brushwork and all near details.
    if(depth<=0. || d<22.){discard;}
    vec3 world = (INV_VIEW_MATRIX*vec4(position,1.)).xyz;
    float far_blur = clamp((d-focus_distance)/falloff,0.,1.);
    float radius = blur_radius*far_blur*VIEWPORT_SIZE.y/900.;
    float lod = log2(1.+radius);
    vec3 base = textureLod(scene_color,SCREEN_UV,lod).rgb;
    // Aerial perspective over kilometres, as in MooTest, with a shallow bank of moving mist
    // in the middle distance. The peaks retain their silhouettes.
    float air = haze*pow(smoothstep(60.,5200.,d),.75);
    float drift = textureLod(currents,world.xz*.009+TIME*vec2(.0009,-.00037),2.).b;
    float hollow = 1.-smoothstep(-4.,9.,world.y+7.-14.*drift);
    float bank = ground_fog*hollow*smoothstep(45.,140.,d)*(1.-smoothstep(300.,900.,d))*(.41+1.12*drift);
    vec3 mist = mix(vec3(.163,.355,.674),vec3(.55,.7,.8),bank);
    ALBEDO = mix(base,mist,1.-(1.-air)*(1.-bank));
    ALPHA = 1.;
}
