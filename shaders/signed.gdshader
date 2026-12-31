shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The pictures in the rooms of the finale, see rooms.gd. On the signed one lit goes from 0, as it was on the whole screen, to 1, in the
// light there. The others have the baked light of their place in the corners, half of it, see Source/shapes.py.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float lit=1.;
uniform bool baked=true;
uniform vec3 around=vec3(.5);
void fragment(){
    vec3 c=texture(picture,UV).rgb;
    vec3 light=baked?pow(COLOR.rgb,vec3(2.2))*2.:around;
    ALBEDO=c*lit;
    EMISSION=c*mix(vec3(1.),light,lit);
}
void light(){
    DIFFUSE_LIGHT+=vec3(clamp(dot(NORMAL,LIGHT),0.,1.)*ATTENUATION)*LIGHT_COLOR/PI;
}
