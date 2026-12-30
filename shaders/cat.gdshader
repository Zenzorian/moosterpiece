shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "daylight.gdshaderinc"
// The painted coat from Source/cat_coat.py, alpha is the hair alone, .5 on the average.
uniform sampler2D coat : filter_linear_mipmap_anisotropic, repeat_disable;
// The locks of her detailed model; he has none, his stays flat.
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 iris=vec3(.83,.86,.62);
uniform vec3 iris_rim=vec3(.60,.67,.40);
// 0 a slit in the sun, 1 round in the dark.
uniform float pupil : hint_range(0.,1.)=.12;
varying vec3 wp;
varying float stroke;
varying float wet;
// The sun stays out from between the legs: on the folds there it would light single triangles.
varying float open;
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    open=1.-COLOR.g;
}
void fragment(){
    FOG=valley_air((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,length(VERTEX),TIME);
    // Tufts are seen from both sides with the normal of the skin under them; only the inside of ears and mouth turns it.
    // Where the skin is folded over, its back would be a dark slit: it takes the light of the skin around it.
    if(dot(NORMAL,VIEW)<(FRONT_FACING?-.35:0.)){NORMAL=-NORMAL;}
    if(COLOR.r<.5){
        vec2 lock=texture(relief,UV).xy*2.-1.;
        NORMAL=normalize(TANGENT*lock.x+BINORMAL*lock.y+NORMAL*sqrt(max(0.,1.-dot(lock,lock))));
    }
    float rim=1.-clamp(dot(VIEW,NORMAL),0.,1.);
    vec3 up=mat3(INV_VIEW_MATRIX)*NORMAL,col,glow;
    if(COLOR.r>.5){
        // e is 1 at the edge of the ball, between the lids it goes to about .85 across and .55 up.
        vec2 e=(UV-.5)*vec2(2.,-2.);
        float r=length(e),a=atan(e.y,e.x);
        float fibre=.5+.25*sin(a*23.+sin(a*7.)*2.)+.25*sin(a*41.+r*9.);
        col=mix(iris,iris_rim,smoothstep(.16,.62,r))*(.86+.24*fibre*smoothstep(.12,.45,r));
        col=mix(col,vec3(.13,.13,.11),smoothstep(.60,.84,r));
        float wide=mix(.095,.46,pupil),high=mix(.50,.48,pupil);
        // A slit with pointed ends: two arcs that meet.
        float slit=abs(e.x)-wide*(1.-pow(min(abs(e.y)/high,1.),mix(2.4,2.,pupil)));
        slit=abs(e.y)>high?abs(e.y)-high:slit;
        col*=smoothstep(-.012,.028,slit)*.95+.05;
        // The upper lid shades the ball, the sky shines in the shade, and there is one bright spark.
        float lid=smoothstep(-.12,.42,e.y);
        col=mix(col,col*vec3(.26,.30,.36)+vec3(.07,.10,.14)*exp(-pow(length((e-vec2(-.05,.26))*vec2(1.5,4.5)),2.)),lid);
        col=mix(col,vec3(.96,.97,.97),1.-smoothstep(.060,.088,length((e-vec2(-.17,.20))*vec2(1.,.85))));
        col=mix(col,vec3(.80,.86,.88),.55*(1.-smoothstep(.02,.045,length(e-vec2(.16,-.20)))));
        glow=vec3(.08,.11,.14)*(.5*rim*rim);
        wet=1.;
        stroke=0.;
    }else{
        vec4 t=texture(coat,UV);
        float hair=t.a-.5;
        col=t.rgb*(1.+.20*COLOR.b);
        // Short dense hair stands up at the edge and catches the light with its tips.
        glow=vec3(.115,.12,.13)*pow(rim,2.4)*(1.+2.2*hair)*(.65+.35*up.y);
        wet=0.;
        stroke=.55*hair;
    }
    vec3 ambient=col*(vec3(.637,.648,.73)+.088*up.y)+glow;
    float range_m=length(wp-CAMERA_POSITION_WORLD);
    float haze=.086*smoothstep(14.,58.,range_m);
    vec3 air=vec3(.687,.798,.86);
    EMISSION=pow(max(vec3(.001),mix(ambient,air,haze)),vec3(2.2));
    ALBEDO=max(vec3(0.),pow(max(vec3(.001),mix(col*vec3(1.16,1.061,1.026)+glow+.025,air,haze)),vec3(2.2))-EMISSION);
    EMISSION*=farm_fill;
    ALBEDO*=passing_cloud(wp.xz,TIME);
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.74+.32+stroke,0.,1.);
    l+=1.4*wet*pow(max(0.,dot(NORMAL,normalize(LIGHT+VIEW))),60.);
    DIFFUSE_LIGHT+=vec3((.47*l+.27*smoothstep(.08,.42,l)+.26*smoothstep(.45,.88,l))*ATTENUATION*open)*LIGHT_COLOR/PI;
}
