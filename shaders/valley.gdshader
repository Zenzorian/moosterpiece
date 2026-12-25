shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D currents : repeat_enable, filter_linear_mipmap;
uniform float focus_distance = 56.;
uniform float falloff = 59.;
uniform float blur_radius = 1.2;
uniform float haze = .92;
uniform vec3 air_color=vec3(.163,.355,.674);
uniform float mist_amount=0.;
uniform float ground_fog = .1;
// Oil paint fades in from paint_start to paint_full metres.
uniform float paint_start = 7.;
uniform float paint_full = 37.;
uniform float paint_strength : hint_range(0.,1.) = .85;
uniform float brush = 1.35;

void vertex(){
    // Full viewport quad in Godot's reverse-Z clip space.
    POSITION = vec4(VERTEX.xy,1.,1.);
}

// The dabs are mixed in display-like values, because the scene itself is linear HDR.
vec3 pigment(vec2 uv,float lod){
    return sqrt(max(textureLod(scene_color,uv,lod).rgb,vec3(0.)));
}

float luma(vec2 uv,float lod){
    return dot(pigment(uv,lod),vec3(.3,.59,.11));
}

// MooTest's Kuwahara filter: the brush turns along the edges, so detail merges into directed dabs.
// It reads softened mips and turns by an even softer one: single bright pixels would make the dabs flicker.
vec3 oil(vec2 uv,float lod,float size,vec2 viewport){
    vec2 px = max(1.,viewport.y/1080.)/viewport;
    vec2 e = px*2.2;
    float broad = lod+1.5;
    vec2 g = vec2(luma(uv+vec2(e.x,0.),broad)-luma(uv-vec2(e.x,0.),broad),
        luma(uv+vec2(0.,e.y),broad)-luma(uv-vec2(0.,e.y),broad));
    vec2 along = normalize(vec2(-g.y,g.x)+vec2(.012,.007));
    vec2 a = along*size*1.35*px;
    vec2 b = vec2(-along.y,along.x)*size*.85*px;
    vec3 sum = vec3(0.);
    float total = 0.;
    // Four 3x3 quadrants share the centre and their axes. Read the 5x5
    // footprint once (25 taps), preserving the original means and variances.
    vec3 center=pigment(uv,lod);
    vec3 axis[4];
    vec3 squares[4];
    for(int i=0;i<4;i++){
        vec2 offset=i<2?a:b;
        if(i%2==1)offset=-offset;
        vec3 x=pigment(uv+offset,lod);
        vec3 y=pigment(uv+offset*2.,lod);
        axis[i]=x+y;
        squares[i]=x*x+y*y;
    }
    for(int q=0;q<4;q++){
        int x=q%2, y=2+q/2;
        vec2 sa=x==0?a:-a;
        vec2 sb=y==2?b:-b;
        vec3 m=center+axis[x]+axis[y];
        vec3 v=center*center+squares[x]+squares[y];
        for(int i=1;i<=2;i++){
            for(int j=1;j<=2;j++){
                vec3 c=pigment(uv+sa*float(i)+sb*float(j),lod);
                m+=c;
                v+=c*c;
            }
        }
        m /= 9.;
        v = abs(v/9.-m*m);
        float w = 1./(1.+pow(1400.*(v.r+v.g+v.b),3.));
        sum += m*w;
        total += w;
    }
    return sum/total;
}

void fragment(){
    float depth = textureLod(depth_map,SCREEN_UV,0.).x;
    vec4 view = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
    vec3 position = view.xyz/view.w;
    float d = length(position);
    // The sky has no finite depth. Preserve its brushwork and all near details: the mist starts at 45 m.
    if(depth<=0. || d<min(paint_start,45.)){discard;}
    vec3 world = (INV_VIEW_MATRIX*vec4(position,1.)).xyz;
    float far_blur = clamp((d-focus_distance)/falloff,0.,1.);
    float radius = blur_radius*far_blur*VIEWPORT_SIZE.y/900.;
    float lod = log2(1.+radius);
    // Logarithmic, or perspective squeezes the whole transition into a thin strip of ground.
    float reach = smoothstep(log(paint_start),log(paint_full),log(d));
    vec3 base = mix(pigment(SCREEN_UV,lod),oil(SCREEN_UV,max(lod,.7),brush,VIEWPORT_SIZE),paint_strength*reach);
    base *= base;
    // Aerial perspective over kilometres, as in MooTest, with a shallow bank of moving mist
    // in the middle distance. The peaks retain their silhouettes.
    float air = haze*pow(smoothstep(60.,5200.,d),.75);
    float drift = textureLod(currents,world.xz*.009+TIME*vec2(.0009,-.00037),2.).b;
    float hollow = 1.-smoothstep(-4.,9.,world.y+7.-14.*drift);
    float bank = ground_fog*hollow*smoothstep(45.,140.,d)*(1.-smoothstep(300.,900.,d))*(.41+1.12*drift);
    vec3 mist = mix(air_color,vec3(.55,.7,.8),bank);
    // A shallow veil beyond the work area, strongest over the west pasture.
    float low=1.-smoothstep(.12,1.95,world.y+(.5-drift)*1.9);
    float field=smoothstep(8.,29.,d)*(1.-smoothstep(45.,180.,d));
    float outside=smoothstep(13.,23.,max(-world.x,abs(world.z)*1.15));
    float veil=mist_amount*outside*field*low*(.45+.9*drift);
    base=mix(base,air_color*.78+vec3(.19,.15,.12),veil);
    ALBEDO = mix(base,mist,1.-(1.-air)*(1.-bank));
    ALPHA = 1.;
}
