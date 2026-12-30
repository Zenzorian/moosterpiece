extends SceneTree
# The milk truck keeps the sizes of the drawing, up to 6000 triangles and the paint of the farm.
var failures=0
var points=PackedVector3Array()

func check(ok,what):
    if ok:return
    failures+=1
    printerr("FAIL  ",what)

# The drawing counts millimetres: s from the front bumper, w from the middle, h from the ground. The front looks to -Z.
func extent(axis,keep):
    var low=INF
    var high=-INF
    for p in points:
        var q=Vector3((p.z+2.95)*1000.,p.x*1000.,p.y*1000.)
        if not keep.call(q.x,q.y,q.z):continue
        low=minf(low,q[axis])
        high=maxf(high,q[axis])
    return Vector2(low,high)

func size(what,axis,want,keep,slack=6.):
    var e=extent(axis,keep)
    print("%-28s %5d  %5.0f"%[what,want,e.y-e.x])
    check(absf(e.y-e.x-want)<=slack,"%s: %.0f instead of %d mm"%[what,e.y-e.x,want])

func _initialize():
    var truck=load("res://meshes/milk_truck.glb").instantiate()
    var nodes=truck.find_children("*","MeshInstance3D",true,false)
    check(nodes.size()==1,"One mesh")
    var mesh=nodes[0].mesh
    check(mesh.get_surface_count()==1,"One material")
    check(mesh.surface_get_material(0)==load("res://shaders/brush.tres"),"The paint of the farm, it follows the time of day")
    var a=mesh.surface_get_arrays(0)
    points=a[Mesh.ARRAY_VERTEX]
    var n=a[Mesh.ARRAY_INDEX].size()/3
    print("Triangles: ",n,", vertices: ",points.size())
    check(n>=5000 and n<=6000,"%d triangles"%n)
    for v in a[Mesh.ARRAY_TEX_UV2]:if v.y>.001 or not v.x in [0.,4.,7.]:
        check(false,"A vertex sways in the wind or has a strange kind of paint: %s"%v)
        break
    # The colours come through as they are painted: the body, the tank, the cream and the tyres, not one white coat.
    var coats={}
    for c in a[Mesh.ARRAY_COLOR]:coats[c.to_html(false).left(1)+c.to_html(false)[4]]=true
    check(coats.size()>30,"The paint is lost, %d shades"%coats.size())
    var all=func(_s,_w,_h):return true
    print("%-28s %5s  %5s"%["mm","plan","model"])
    size("Length",0,5900,all)
    size("Width with the mirrors",1,2360,all)
    size("Width of the front fenders",1,2100,func(s,_w,h):return s<1300 and h>800)
    size("Width of the rear fenders",1,2100,func(s,_w,h):return s>4200 and h>1000)
    size("Height of the roof",2,2250,func(s,_w,_h):return s<2500)
    size("Height of the hatch",2,2300,all)
    size("Height of the tank",2,1120,func(s,w,h):return s>2780 and s<2800 and h>990)
    size("Width of the tank",1,1660,func(s,_w,h):return s>2780 and s<2800 and h>1300)
    size("Length of the tank",0,3100,func(s,w,h):return s>2570 and absf(w)<450 and h>1300 and h<2100)
    size("Hatch",1,520,func(s,_w,h):return s>3700 and s<4400 and h>2190,14.)
    # The wheels, found by their treads.
    var tread=func(s,_w,h):return h<120.
    var front=extent(0,func(s,w,h):return tread.call(s,w,h) and s<2000)
    var back=extent(0,func(s,w,h):return tread.call(s,w,h) and s>3500)
    var base=(back.x+back.y-front.x-front.y)*.5
    print("%-28s %5d  %5.0f"%["Wheelbase",3900,base])
    check(absf(base-3900.)<3.,"The wheelbase")
    for e in [["Front track",1660,func(s):return s<2000],["Rear track",1550,func(s):return s>3500]]:
        var w=extent(1,func(s,w,h):return w>0. and h<60. and e[2].call(s))
        print("%-28s %5d  %5.0f"%[e[0],e[1],w.x+w.y])
        check(absf(w.x+w.y-e[1])<3.,e[0])
    size("Wheel",2,940,func(s,w,h):return s>820 and s<880 and w>720 and w<945 and h<945)
    truck.free()
    print("Failures: ",failures)
    quit(mini(failures,1))
