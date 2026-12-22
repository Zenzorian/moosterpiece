shader_type spatial;
render_mode unshaded;
// Far lake from MooTest. The strokes lie across the view from the farm.
uniform sampler2D strokes : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(.16,.42,.62);
uniform vec3 light_blue : source_color = vec3(.62,.82,.92);
varying vec3 wp;
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec2 uv=vec2(dot(wp.xz,vec2(.36,-.93)),dot(wp.xz,vec2(.93,.36)));
    float a=texture(strokes,uv*vec2(.012,.045)+vec2(TIME*.0016,0.)).r;
    float b=texture(strokes,uv*vec2(.021,.09)-vec2(TIME*.0024,0.)).r;
    float f=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
    ALBEDO=mix(deep,light_blue,clamp(f*.55+(a-.5)*.9,0.,1.))+smoothstep(.72,.82,b)*.3;
}
