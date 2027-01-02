extends SceneTree
# The earth heaped round the foot of every fence post: meshes/post_mounds.res, the node Valley/Post mounds. The posts are those of parcel.scn.
# Afterwards pack.gd on this file. Blue in the colour is what shaders/soil.gdshader paints as the earth of the paths, without it there is grass.
const FENCES={"Paddock rails":0.,"Orchard windbreak":.39}
const SIDES=14
# From the post outwards: how far, how high, how much of it is earth. The last ring is in the ground.
const LINE=[[.05,.064,1.],[.085,.060,1.],[.113,.042,1.],[.137,.015,1.],[.16,.004,.35],[.185,-.02,0.]]
var points=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var index=PackedInt32Array()

# A post is where the corners of its foot are, the only thing in a fence below the ground.
func feet(fence,ground):
    var found=[]
    for v in fence.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
        var p=fence.transform*v
        if p.y>ground-.1:continue
        var near=found.filter(func(f):return f.position.distance_to(Vector2(p.x,p.z))<.4 or f.has_point(Vector2(p.x,p.z)))
        if near:found[found.find(near[0])]=near[0].expand(Vector2(p.x,p.z))
        else:found.append(Rect2(p.x,p.z,0.,0.))
    return found.map(func(f):return Vector3(f.get_center().x,ground,f.get_center().y))

func heap(at,dice):
    var first=points.size()
    var big=dice.randf_range(.82,1.15)
    var turn=dice.randf()*TAU
    var waves=range(3).map(func(k):return [k+2,dice.randf()*TAU,.10/(k+1.)])
    var place=func(k,i):
        var a=turn+TAU*i/SIDES
        var wide=waves.reduce(func(s,w):return s+w[2]*sin(a*w[0]+w[1]),1.)
        return at+Vector3(cos(a),0.,sin(a))*LINE[k][0]*(1. if k==0 else big*wide)+Vector3.UP*(LINE[k][1]*(big*lerpf(1.,wide,.8) if k<4 else 1.))
    for k in LINE.size():for i in SIDES:
        points.append(place.call(k,i))
        var along=place.call(k,i+1)-place.call(k,i-1)
        var out=place.call(mini(k+1,LINE.size()-1),i)-place.call(maxi(k-1,0),i)
        normals.append(along.cross(out).normalized())
        colors.append(Color(0.,0.,LINE[k][2]))
    for k in LINE.size()-1:for i in SIDES:
        var a=first+k*SIDES+i
        var b=first+k*SIDES+(i+1)%SIDES
        for n in [a,b,a+SIDES,b,b+SIDES,a+SIDES]:index.append(n)

func _initialize():
    var parcel=load("res://parcel.scn").instantiate()
    var dice=RandomNumberGenerator.new()
    dice.seed=311
    var count=0
    for n in FENCES:for p in feet(parcel.get_node(n),FENCES[n]):
        heap(p,dice)
        count+=1
    parcel.free()
    var a=[]
    a.resize(Mesh.ARRAY_MAX)
    a[Mesh.ARRAY_VERTEX]=points
    a[Mesh.ARRAY_NORMAL]=normals
    a[Mesh.ARRAY_COLOR]=colors
    a[Mesh.ARRAY_INDEX]=index
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    var up=Array(normals).map(func(v):return v.y).min()
    var status=ResourceSaver.save(mesh,"res://meshes/post_mounds.res",ResourceSaver.FLAG_COMPRESS)
    print("Mounds: %d, %d triangles, steepest %.2f, %s"%[count,index.size()/3,up,error_string(status)])
    quit(status)
