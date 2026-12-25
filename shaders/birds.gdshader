shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
global uniform vec3 farm_fill;
void vertex(){
    // Three gliding swallows. UV stores the bird index and distance to the wing root.
    float time=TIME+UV.x*.28;
    float flap=smoothstep(.1,.54,sin(time*2.6));
    VERTEX.y+=UV.y*(.074+.15*flap*sin(time*28.));
    VERTEX.y+=.41*sin(time*1.58+UV.x);
    VERTEX.x+=.68*cos(time*.96+UV.x);
}
void fragment(){
    ALBEDO=vec3(.078,.095,.133)*farm_fill;
}
