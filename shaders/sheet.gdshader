shader_type canvas_item;
// The upgrade sheet: four pictures of the same plant and the map that says to which cell a pixel belongs. Source/upgrade_sheet/render.py paints them.
uniform sampler2D bought:filter_linear_mipmap;
uniform sampler2D open:filter_linear_mipmap;
uniform sampler2D dear:filter_linear_mipmap;
uniform sampler2D closed:filter_linear_mipmap;
uniform sampler2D cells:filter_nearest;
// The same map, smooth: its green says when the change gets to a pixel.
uniform sampler2D arrival:filter_linear;
// The states of the cells before and after a change, 0 is the root, and how far the change has come.
uniform int before[48];
uniform int state[48];
uniform float bloom[48];

vec3 pick(int s,vec3 a,vec3 b,vec3 c,vec3 d){return s==0?a:s==1?b:s==2?c:d;}

void fragment(){
    int id=int(texture(cells,UV).r*255.+.5);
    vec3 a=texture(bought,UV).rgb,b=texture(open,UV).rgb,c=texture(dear,UV).rgb,d=texture(closed,UV).rgb;
    float at=texture(arrival,UV).g;
    COLOR=vec4(mix(pick(before[id],a,b,c,d),pick(state[id],a,b,c,d),smoothstep(at,at+.12,bloom[id]*1.12)),1.);
}
