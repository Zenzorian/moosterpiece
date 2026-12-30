// The three lamps over the aisle of the barn in the evening, on the walls, the rails and the cows. Needs farm_evening.
vec3 barn_lamp(vec3 p,vec3 n){
    if(farm_evening.y<=0. || abs(p.x-7.5)>4.95 || abs(p.z+5.75)>3.2 || p.y>4.6)return vec3(0.);
    vec3 way=vec3(7.5,2.6,-5.75)-p;
    way.x+=2.32*clamp(round(-way.x/2.32),-1.,1.);
    float d=length(way);
    return vec3(1.,.62,.27)*farm_evening.y*(.35+.65*max(0.,dot(n,way/d)*.7+.3))*(1.-.45*max(0.,n.y))/(.75+.16*d*d);
}
