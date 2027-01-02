extends SceneTree
# The mug on the bench, meshes/mug.res, one smooth shape: scripts/picnic.gd puts it where the one of tools/yard.gd stood. The origin is under
# the middle of the bottom, the handle points along -X.
const CREAM=Color("ffe7b9")
const SEA=Color("386e85")
const COFFEE=Color("714131")
const SIDES=40
# The middle of the rim and how thick it is.
const LIP=Vector2(.0515,.1155)
const ROLL=.0042
# The handle: its middle, how far it goes out and up, its thickness, and where it ends within the wall.
const EAR=Vector3(-.046,.062,0.)
const REACH=Vector2(.045,.034)
const THICK=Vector2(.0075,.0058)
var all=[PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]

# A net of points, rows by columns, each [place, normal, colour].
func net(rows):
    var wide=rows[0].size()
    var first=all[0].size()
    for r in rows:for p in r:for k in 3:all[k].append(p[k])
    for r in rows.size()-1:for c in wide-1:
        var i=first+r*wide+c
        for n in [i,i+1,i+wide,i+1,i+wide+1,i+wide]:all[3].append(n)

# A line turned round the axis: points (radius, height) from below on the outside, over the rim and down inside.
func turned(line,color,smooth=true):
    var rows=[]
    for i in line.size():
        var d=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]) if smooth else line[1]-line[0]
        var n=Vector2(d.y,-d.x).normalized()
        var row=[]
        for k in SIDES+1:
            var e=Vector3(cos(TAU*k/SIDES),0.,sin(TAU*k/SIDES))
            row.append([e*line[i].x+Vector3.UP*line[i].y,e*n.x+Vector3.UP*n.y,color.call(line[i].y)])
        rows.append(row)
    net(rows)

func _init():
    var wall=func(y):return CREAM*lerpf(.84,1.,smoothstep(0.,.05,y))
    turned([Vector2(0.,0.),Vector2(.0445,0.)],func(_y):return CREAM*.7,false)
    turned([Vector2(.0445,0.),Vector2(.0463,.0008),Vector2(.0472,.003),Vector2(.0488,.04),Vector2(.0505,.08),Vector2(.0515,.113)],wall)
    turned(range(13).map(func(i):return LIP+Vector2.from_angle(-PI*.5+PI*1.3*i/12.)*ROLL),func(_y):return SEA)
    turned([Vector2(.0482,.1135),Vector2(.0476,.104)],func(_y):return CREAM*.8)
    turned([Vector2(.0478,.1045),Vector2(0.,.1045)],func(_y):return COFFEE,false)
    var rows=[]
    for i in 25:
        var t=lerpf(-.5,.5,i/24.)*PI*1.08
        # Out to the side and round, flatter than a circle where the fingers go through.
        var mid=EAR+Vector3(-REACH.x*cos(t),REACH.y*sin(t),0.)
        var out=Vector3(-REACH.y*cos(t),REACH.x*sin(t),0.).normalized()
        var row=[]
        for k in 13:
            var a=-TAU*k/12.
            row.append([mid+out*cos(a)*THICK.y+Vector3.BACK*sin(a)*THICK.x,(out*cos(a)/THICK.y+Vector3.BACK*sin(a)/THICK.x).normalized(),CREAM*lerpf(.86,1.,.5+.5*sin(t))])
        rows.append(row)
    net(rows)
    for i in all[2].size():all[2][i].a=1.
    var a=[]
    a.resize(Mesh.ARRAY_MAX)
    a[Mesh.ARRAY_VERTEX]=all[0]
    a[Mesh.ARRAY_NORMAL]=all[1]
    a[Mesh.ARRAY_COLOR]=all[2]
    a[Mesh.ARRAY_INDEX]=all[3]
    var flat=PackedVector2Array()
    flat.resize(all[0].size())
    a[Mesh.ARRAY_TEX_UV2]=flat
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    # Front faces go clockwise: every one has to look the way of its normals.
    var wrong=0
    for t in range(0,all[3].size(),3):
        var p=[0,1,2].map(func(k):return all[0][all[3][t+k]])
        var n=(p[2]-p[0]).cross(p[1]-p[0])
        if n.length()>1e-9 and n.dot(all[1][all[3][t]])<0.:wrong+=1
    print("mug: ",all[3].size()/3," triangles, turned inside out: ",wrong)
    quit(ResourceSaver.save(mesh,"res://meshes/mug.res",ResourceSaver.FLAG_COMPRESS) if wrong==0 else 1)
