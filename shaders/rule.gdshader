shader_type canvas_item;
// A pencil line between the rows of a sheet: the stroke, its waves and its grain are those of the frame in paper.gdshader.
uniform vec2 size=vec2(860.,8.);
uniform float seed=0.;
const vec3 PENCIL=vec3(.271,.18,.141);
// Of whole numbers and in whole numbers: a rounded sine gave the two sides of a cell different values, and the line had a step there.
float h(float n){uint k=uint(int(n))*1597334677u;k=(k^(k>>15u))*3812015801u;return float((k^(k>>16u))>>8u)/16777216.;}
float n(float t){float i=floor(t),f=fract(t);return mix(h(i),h(i+1.),f*f*(3.-2.*f));}
void fragment(){
    vec2 p=UV*size;
    float off=p.y-size.y*.5-(n(p.x/34.+seed)-.5)*2.-(n(p.x/5.+seed+400.)-.5)*.4;
    // The pencil is set down and lifted at the very ends.
    float ends=smoothstep(0.,5.,min(p.x,size.x-p.x));
    float line=smoothstep(.4,-.4,abs(off)-1.8*(.35+.4*n(p.x*.05+seed))*ends);
    COLOR=vec4(PENCIL,COLOR.a*line*.9*(.85+.15*h(floor(p.x*1.5)+floor(off*2.)*7.)));
}
