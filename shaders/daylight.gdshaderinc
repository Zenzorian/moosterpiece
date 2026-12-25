// Linear skylight in the shadow paint. One broad, gently moving penumbra
// passes over ground, leaves, buildings and animals in the same world space.
global uniform vec3 farm_fill;
global uniform float farm_cloud;
float passing_cloud(vec2 p,float seconds){
    float front=dot(p,vec2(.052,-.029))-seconds*.053;
    float bend=clamp(dot(p,vec2(.024,.039)),-1.,1.);
    return 1.-farm_cloud*smoothstep(.36,.94,sin(front+.42*bend*bend));
}
