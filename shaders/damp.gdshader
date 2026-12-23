shader_type spatial;
render_mode depth_draw_never;
// Wet soil: it spreads from the spot where the water lands with a ragged edge, there it shines a little.
uniform vec3 spot;
uniform float wide=0.;
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex(){at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    float grain=texture(bristle,at.xz*.8).r-.5;
    float d=length(at.xz-spot.xz)+.3*grain*min(1.,wide*3.);
    ALBEDO=pow(COLOR.rgb,vec3(2.2))*(1.+.4*grain);
    EMISSION=ALBEDO*.4;
    ALPHA=.8*smoothstep(wide,wide-.12,d);
    ROUGHNESS=mix(.95,.25,smoothstep(.30,.10,d));
}
