shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Over the whole frame of the camera of picture.gd: where one thing ends before another, for the lines of the pencil.
// Red is the strength of the outline, green how near the thing is.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
void vertex(){
    POSITION=vec4(VERTEX.xy,1.,1.);
}
// One over the distance: on a flat face it changes evenly over the frame, so only edges and corners bend it.
float near(vec2 uv,mat4 back){
    vec4 v=back*vec4(uv*2.-1.,texture(depth_map,uv).r,1.);
    return -v.w/v.z;
}
void fragment(){
    vec2 px=1./VIEWPORT_SIZE;
    float c=near(SCREEN_UV,INV_PROJECTION_MATRIX);
    float line=0.;
    for(int i=0;i<4;i++){
        vec2 d=vec2[](vec2(1.,0.),vec2(0.,1.),vec2(.7,.7),vec2(.7,-.7))[i]*px*1.5;
        line=max(line,abs(near(SCREEN_UV+d,INV_PROJECTION_MATRIX)+near(SCREEN_UV-d,INV_PROJECTION_MATRIX)-2.*c));
    }
    ALBEDO=pow(vec3(smoothstep(.008,.075,line/(c+.004)),1.-exp(-c*9.),0.),vec3(2.2));
}
