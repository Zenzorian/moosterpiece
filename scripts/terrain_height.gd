extends RefCounted
# Shared by vegetation placement and animated hooves.
static func coord(x):
    var a=absf(x)
    # Invert the quadratic spacing of the ground outside the farm.
    var i=a*6. if a<22.5 else 135.+(sqrt(.1296+.0729*(a-22.5))-.36)/.03645
    return clampf(214.+signf(x)*i,0,427.99)
static func height(terrain:PackedVector3Array,x:float,z:float) -> float:
    var a=coord(x)
    var b=coord(-z)
    var k=int(b)*429+int(a)
    # Use the same diagonal as the actual terrain index buffer, including on steep slopes.
    var u=clampf(inverse_lerp(terrain[k].x,terrain[k+1].x,x),0.,1.)
    var v=clampf(inverse_lerp(terrain[k].z,terrain[k+429].z,z),0.,1.)
    var hi=terrain[k+430].y
    var lo=terrain[k].y
    if v>u:return lo*(1.-v)+terrain[k+429].y*(v-u)+hi*u
    return lo*(1.-u)+terrain[k+1].y*(u-v)+hi*v
