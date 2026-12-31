shader_type spatial;
render_mode specular_disabled;
// The last picture in the rooms of the finale, see rooms.gd: lit goes from 0, as it was on the whole screen, to 1, in the light there.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float lit=0.;
void fragment(){
    vec3 c=texture(picture,UV).rgb;
    ALBEDO=c*lit;
    EMISSION=c*mix(1.,.3,lit);
    ROUGHNESS=.9;
}
