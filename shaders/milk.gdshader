shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// Milk in the pail: rings run out from where the streams fall, froth gathers in rafts of bubbles.
// Hits hold the place in pail space and the strength 0..1.
uniform vec3 hit0=vec3(0.);
uniform vec3 hit1=vec3(0.);
uniform float froth=0.;
const float WALL=.17;
varying vec2 at;
void vertex(){at=VERTEX.xz;}
float hash(vec2 p){
    p=fract(p*vec2(.1031,.1130)+.17)*19.3;
    return fract(p.x*p.y*(p.x+p.y));
}
float cloud(vec2 p){
    vec2 i=floor(p),f=smoothstep(0.,1.,fract(p));
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float rings(vec3 hit){
    float d=length(at-hit.xy);
    return hit.z*sin(d*330.-TIME*34.)*exp(-d*26.)+hit.z*1.6*exp(-d*d*9000.);
}
// Bubbles: the rim of each jittered cell is light, the middle a shade darker.
float bubbles(vec2 p){
    vec2 cell=floor(p);
    float near=9.,next=9.;
    for(int i=0;i<9;i++){
        vec2 c=cell+vec2(float(i%3-1),float(i/3-1));
        float d=length(c+.15+.7*vec2(hash(c),hash(c+37.))-p);
        next=min(next,max(d,near));
        near=min(near,d);
    }
    return smoothstep(.02,.30,next-near);
}
void fragment(){
    float edge=length(at)/WALL,wave=rings(hit0)+rings(hit1);
    // Rafts drift to the wall and round the streams.
    float raft=cloud(at*34.+TIME*.05)+.5*cloud(at*80.)+.55*smoothstep(.55,1.,edge)+.4*(hit0.z*exp(-length(at-hit0.xy)*30.)+hit1.z*exp(-length(at-hit1.xy)*30.));
    float foam=smoothstep(0.,.18,raft-1.75+1.15*froth);
    vec3 col=vec3(.985,.955,.895)*(1.-.10*smoothstep(.75,1.,edge))+vec3(.055,.06,.07)*wave;
    col=mix(col,mix(vec3(1.,.985,.95),vec3(.90,.875,.83),max(bubbles(at*105.),.7*bubbles(at*260.+7.))*.7),foam);
    vec3 lit=pow(clamp(col,0.,1.),vec3(2.2));
    EMISSION=lit*vec3(.80,.77,.72);
    ALBEDO=lit*.30;
    ROUGHNESS=1.;
}
