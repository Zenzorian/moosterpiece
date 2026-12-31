shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The rooms of the finale and who is in them, from Source/rooms.py: the same gouache as in meadow.gdshaderinc, but the light of the windows
// and what the walls give back is baked into the corners. UV and UV2.x are its colour, linear, UV2.y is how the strokes lie: 1, 2, 3 along
// x, y, z, 4 metal, 5 a lamp. The sun and the lamps of the room come on top with their shadows.
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
// For a thing without baked light.
uniform vec3 around=vec3(0.);
uniform float strength=1.;
varying vec3 own;
varying vec3 facing;
varying flat float kind;
varying float glaze;
vec3 lin(vec3 c){return pow(max(c,vec3(0.)),vec3(2.2));}
void vertex(){
    own=VERTEX;
    facing=NORMAL;
    kind=UV2.y;
}
void fragment(){
    vec3 p=own;
    // Flat on what they lie on, whichever way it looks.
    vec3 a=abs(facing);
    vec2 uv=a.y>max(a.x,a.z)?p.xz:a.x>a.z?p.zy:p.xy;
    uv+=vec2(.31*p.y,.17*(p.x+p.z));
    // Wood: long strokes along the board.
    if(kind>.5 && kind<3.5){
        float along=kind<1.5?p.x:kind<2.5?p.y:p.z;
        vec2 across=kind<1.5?p.yz:kind<2.5?p.xz:p.xy;
        uv=vec2(along*.22,(across.x+across.y)*1.5);
    }
    float brush=texture(bristle,uv*.9).r-.5;
    float broad=texture(bristle,uv*.23+.37).r-.5;
    float fine=texture(bristle,uv*3.1).r-.5;
    float stroke=(.30*brush+.12*fine+.15*broad)*strength;
    if(kind>3.5)stroke*=.45;
    // Plaster and cloth are calmer than wood.
    if(kind<.5)stroke*=.6;
    vec3 paint=COLOR.rgb*(1.+stroke);
    vec3 light=max(vec3(UV,UV2.x),vec3(0.))+around;
    // What is in the shade goes to violet, what is in the light to yellow, as on the farm.
    float bright=dot(light,vec3(.3,.6,.1));
    light*=mix(vec3(.93,.96,1.12),vec3(1.03,1.,.94),smoothstep(.05,.6,bright));
    light*=1.+.16*brush*(1.-smoothstep(.2,1.,bright));
    ALBEDO=lin(paint);
    EMISSION=ALBEDO*light;
    if(kind>4.5)EMISSION=lin(COLOR.rgb)*1.5;
    ROUGHNESS=1.;
    // A rim of light on metal and glaze.
    if(kind>3.5 && kind<4.5){
        float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
        EMISSION+=light*(.10*rim+.16*smoothstep(.55,.62,NORMAL.y+.3*brush)*COLOR.rgb);
    }
    glaze=brush*.30+fine*.10;
}
void light(){
    float l=clamp(dot(NORMAL,LIGHT)*.9+.06+glaze*.6,0.,1.)*smoothstep(0.,.12,dot(NORMAL,LIGHT));
    float stroke=.55*l+.22*smoothstep(.15,.29,l)+.23*smoothstep(.57,.76,l);
    DIFFUSE_LIGHT+=vec3(stroke*ATTENUATION)*LIGHT_COLOR/PI;
}
