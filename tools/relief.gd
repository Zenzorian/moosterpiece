extends "res://tools/parcel.gd"
# Lay the gentle land of MooTest around the farm's own yard. Run with --headless -s res://tools/relief.gd,
# then rebuild landscape.scn with tools/alpine.gd. Source/AlpineHeight.exr holds the old heights on the
# ground grid, Source/MooTestHeight.exr is MooTest's map: 512 x 512 m, one pixel per metre.
const RIM=163.
var moo:Image
var bumps=FastNoiseLite.new()

# Everything within 28 m keeps its height, buildings and orchard stand there. The farm's steep hills
# beyond are cut down to a low swell and give way to MooTest by 48 m, whose far land continues the ground.
func share(r):
    return smoothstep(28.,48.,r)
func swell(y):
    return y if y<.6 else .6+.6*(1.-exp((.6-y)/.6))
# Low mounds, up to half a metre, keep the field from lying flat.
func mound(x,z,r):
    return .5*smoothstep(-.1,.45,bumps.get_noise_2d(x,z))*smoothstep(28.,42.,r)*(1.-smoothstep(80.,120.,r))

# The ground under the boots. The player turns back STRAY metres behind the fence, tests/check.gd walks 12.5 m behind it.
func near_fence(faces):
    var plot=load("res://scripts/player.gd").YARD.grow(14.)
    var out=PackedVector3Array()
    for i in range(0,faces.size(),3):
        var a=Vector2(faces[i].x,faces[i].z)
        if Rect2(a,Vector2.ZERO).expand(Vector2(faces[i+1].x,faces[i+1].z)).expand(Vector2(faces[i+2].x,faces[i+2].z)).intersects(plot):
            out.append_array(faces.slice(i,i+3))
    return out

func moo_height(x,z):
    var u=clampf(x+255.5,0.,510.99)
    var v=clampf(z+255.5,0.,510.99)
    var i=int(u)
    var j=int(v)
    var a=lerpf(moo.get_pixel(i,j).r,moo.get_pixel(i+1,j).r,u-i)
    var b=lerpf(moo.get_pixel(i,j+1).r,moo.get_pixel(i+1,j+1).r,u-i)
    return lerpf(a,b,v-j)

func _initialize():
    bumps.seed=17
    bumps.frequency=.035
    moo=Image.load_from_file(ProjectSettings.globalize_path("res://Source/MooTestHeight.exr"))
    var old=Image.load_from_file(ProjectSettings.globalize_path("res://Source/AlpineHeight.exr"))
    var ar=load(GROUND).surface_get_arrays(0)
    var v:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
    var side=old.get_width()
    var tints=PackedColorArray()
    tints.resize(v.size())
    for k in v.size():
        var p=v[k]
        var away=Vector2(p.x,p.z).length()
        p.y=lerpf(swell(old.get_pixel(k%side,k/side).r),moo_height(p.x,p.z),share(away))+mound(p.x,p.z,away)
        v[k]=p
        # Blue marks the bare floor under the buildings, see shaders/land.gdshaderinc.
        tints[k]=Color(0.,0.,1. if covered(p.x,p.z) else 0.)
    var norms=PackedVector3Array()
    norms.resize(v.size())
    for k in v.size():
        var c=k%side
        var r=k/side
        var across=v[r*side+mini(c+1,side-1)]-v[r*side+maxi(c-1,0)]
        var along=v[mini(r+1,side-1)*side+c]-v[maxi(r-1,0)*side+c]
        var norm=across.cross(along).normalized()
        norms[k]=norm if norm.y>0. else -norm
    # The round far land takes over beyond the rim, so drop the corners of the square.
    var kept=PackedInt32Array()
    var idx=ar[Mesh.ARRAY_INDEX]
    for i in range(0,idx.size(),3):
        var a=v[idx[i]]
        if Vector2(a.x,a.z).length()<RIM:for j in 3:kept.append(idx[i+j])
    ar[Mesh.ARRAY_VERTEX]=v
    ar[Mesh.ARRAY_NORMAL]=norms
    ar[Mesh.ARRAY_COLOR]=tints
    ar[Mesh.ARRAY_INDEX]=kept
    var m=ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
    write(m,GROUND)
    var shape=load("res://meshes/soil.res")
    shape.set_faces(near_fence(m.get_faces()))
    write(shape,"res://meshes/soil.res")
    var low=INF
    for k in kept:low=minf(low,v[k].y)
    print("RELIEF ",error_string(status)," triangles ",kept.size()/3," lowest ",low)
    yard.free()
    quit(status)
