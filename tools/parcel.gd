extends "res://tools/yard.gd"
# Native site furniture, wheel tracks, footpaths and short meadow grass. Metres in X/Z.
const GROUND="res://meshes/pastures_and_bridle_paths.res"
const ORCHARD=-14.86
var status=OK
var posts={}
var ground_points
var tracks=[]
var lanes=[]
func write(resource,path):
    var err=ResourceSaver.save(resource,path,ResourceSaver.FLAG_COMPRESS)
    if err!=OK:
        status=err
        printerr(path," ",error_string(err))

# Two signed distances in metres, independent of terrain tessellation.
# R is a walking trail, G the road so both wheel marks follow its bends.
const PX=12.
const EXTENT=112.
const CENTER=int(PX*EXTENT)
var field=Image.create(CENTER*2,CENTER*2,false,Image.FORMAT_RG8)
func line(points,width,list):
    var path=PackedVector2Array()
    for p in points:path.append(Vector2(p[0],p[1]))
    # Round each corner with a quadratic tangent to both straight stretches.
    var prev=path[0]
    for i in range(1,path.size()-1):
        var p=path[i]
        var r=minf(p.distance_to(path[i-1]),p.distance_to(path[i+1]))*.48
        var a=p.move_toward(path[i-1],r)
        var b=p.move_toward(path[i+1],r)
        list.append([prev,a,width])
        prev=a
        var steps=ceili(4.*sqrt(r))
        for j in range(1,steps+1):
            var t=float(j)/steps
            var q=a.lerp(p,t).lerp(p.lerp(b,t),t)
            list.append([prev,q,width])
            prev=q
    list.append([prev,path[-1],width])

func network():
    line([[-108,8],[-85,2],[-68,-12],[-49,-9],[-36,-6.2],[-17.5,-6.2],[-12,-5.92],[2.5,-5.75]],.96,tracks)
    line([[12,-5.75],[12.65,-5.75],[13.77,-6.09],[14.65,-7.05],[15,-8.25],[15,-12.34],[14.67,-13.59],[13.72,-14.55],[12.48,ORCHARD],[-11.5,ORCHARD],[-16,-14.85],[-20,-14.6],[-24,-14.9],[-27,-13.6],[-30,-10.7],[-31,-6.2]],1.03,tracks)
    line([[-10.4,-4.28],[-7.7,-4.1],[.74,-4.33],[1.3,-1.09]],.71,tracks)
    line([[15.1,-3.12],[14.67,-6.26]],.71,tracks)
    line([[-5.89,-3.95],[-5.6,-1.48],[-6.21,1.06],[-6.02,4.83],[-6.77,5.84],[-8.5,7.35],[-11.72,8.38],[-14.69,10.72],[-16.09,11.12]],.61,tracks)
    line([[-5.68,-1.27],[-3.02,-.88],[-1.17,-1.05],[1.41,-1.24]],.51,tracks)
    line([[-6.77,5.84],[-6.94,7.54],[-6.48,9.21],[-6.66,11.48]],.62,tracks)
    line([[-6.68,11.48],[-5.3,11.27],[-4.95,9.9],[-4.22,8.31],[-3.9,7.06]],.57,tracks)
    line([[-6.92,5.81],[-5.32,5.75],[-4.59,4.59],[-3.33,4.79],[-1.12,4.47]],.61,tracks)
    line([[-1.04,4.52],[-2.85,6.07],[-3.9,7.06],[-3.33,8.11],[-1.26,9.51],[.78,9.66]],.53,tracks)
    line([[.39,9.65],[-.97,9.7],[-.46,7.48],[.12,5.59],[1.76,4.72],[6.65,4.39],[10.18,4.7],[12.69,4.03],[14.85,1.1],[15.09,-3.35]],.61,tracks)
    var stones=[]
    for i in 15:
        var z=-1.18+i*.414
        stones.append([-.66+.42*cos((z+7.5)*.56)-maxf(0.,z-3.45)*.53,z])
    line(stones,.57,tracks)
    line([[-108,25],[-83,8],[-69,23],[-49,18],[-40,8.9],[-34,8.56],[-30,10.69],[-26,13.77],[-20,15.84],[-12,16.32],[14,16.32],[16.54,16.07],[18.88,14.91],[20.55,12.77],[21.31,10.1],[21.31,-9.2],[21.62,-13.42],[22.56,-20.03],[22.19,-25.4],[19.69,-30.3],[9.,-38.],[6.,-45.],[18.,-53.],[31.,-59.],[34.,-68.],[21.,-79.],[-8.,-89.],[-18.,-108.]],2.31,lanes)

func bake_paths():
    for channel in 2:
        for seg in [tracks,lanes][channel]:
            var a=seg[0]
            var b=seg[1]
            var reach=Vector2.ONE*(seg[2]+.63)
            var lo=((a.min(b)-reach)*PX).floor()
            var hi=((a.max(b)+reach)*PX).ceil()
            for row in range(int(lo.y),int(hi.y)+1):
                for col in range(int(lo.x),int(hi.x)+1):
                    var p=Vector2(col,row)/PX
                    var d=seg[2]-p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
                    if d<=-.6:continue
                    var c=field.get_pixel(CENTER+col,CENTER+row)
                    c[channel]=maxf(c[channel],(d+.6)/3.)
                    field.set_pixel(CENTER+col,CENTER+row,c)
    field.generate_mipmaps()
    write(ImageTexture.create_from_image(field),"res://meshes/trails.res")

func clear_ground(x,z):
    var sample=field.get_pixel(CENTER+roundi(x*PX),CENTER+roundi(z*PX))
    return .6-3.*maxf(sample.r,sample.g)

func covered(x,z):
    return (x>2.37 and x<12.65 and ((z> -9.1 and z< -2.37) or (z>7.38 and z<12.59))) or (x>1.83 and x<12.58 and z>5.35 and z<7.36) or (x>-.36 and x<2.58 and z>7.44 and z<12.55) or (x> -17.16 and x< -14.27 and z>9.99 and z<12.24) or (x> -10.28 and x<.42 and z> -6.78 and z< -4.15) or (x> -7.08 and x< -4.29 and z>11.12 and z<11.91)
func terrain():
    # Heights and masks belong to tools/relief.gd.
    ground_points=load(GROUND).surface_get_arrays(0)[0]

# Bake the footprints of low geometry once. Use the placed meshes, including the
# individual paving stones, instead of cutting rectangular holes in the lawn.
const DENSITY=24.
var obstacles=Image.create(1024,1024,false,Image.FORMAT_R8)
func plot_cell(x,z):
    return Vector2i(roundi(512.+x*DENSITY),roundi(512.+z*DENSITY))

func mark_footprints():
    var farm=load("res://farm.tscn").instantiate()
    var low=["Barn","Cottage","Platform","Details","Courtyard","Parcel","Garden","Valley"]
    for parent in low:
        var group=farm.get_node(parent)
        for obj in group.get_children():
            if not obj is MeshInstance3D or not obj.mesh:continue
            if parent=="Valley" and obj.name!="Field entrance":continue
            if obj.name in ["Sun border","Meadow pockets","Climbing roses","Barn hollyhocks","Woodland border","Loose oat stems"]:continue
            if parent=="Garden" and not "border" in obj.name:continue
            var data=obj.mesh.surface_get_arrays(0)
            var points=group.transform*obj.transform*data[0]
            var ids=data[Mesh.ARRAY_INDEX]
            for i in range(0,ids.size(),3):
                var a=points[ids[i]]
                var b=points[ids[i+1]]
                var c=points[ids[i+2]]
                var lo=a.min(b).min(c)
                var hi=a.max(b).max(c)
                if lo.y>.46 or hi.y<-.03:continue
                var start_cell=plot_cell(lo.x,lo.z)
                var size=plot_cell(hi.x,hi.z)-start_cell+Vector2i.ONE
                obstacles.fill_rect(Rect2i(start_cell,size).grow(3),Color.WHITE)
    farm.free()

func obstructed(x,z,spread):
    var cell=plot_cell(x,z)
    for a in [-spread,0,spread]:
        for b in [-spread,0,spread]:
            if obstacles.get_pixel(cell.x+a,cell.y+b).r>.5:return true
    return false

# The lawn: low blades everywhere, medium ones in drifts between them. Heights and widths in metres.
const LOW=Vector2(.04,.085)
const MEDIUM=Vector2(.11,.19)
const WIDTHS=[.01,.019,.032]
# One triangle each. UV.x is half of the width with the sign of the side: the low quality makes the blades wider.
func blade(a,d,height,lean,color):
    var half=WIDTHS.pick_random()*.5
    var w=d*half
    var side=d.cross(U)*height*lean
    # Nearly the light of the ground: a blade turned from the sun must not read as a dark stroke.
    var norm=(U+d*.3).normalized()
    var i=vertices.size()
    vert(a-w,norm,color*.8,2,-half)
    vert(a+w,norm,color*.86,2,half)
    vert(a+U*height+side,norm,color*1.13,2,0.,0.,height*.33)
    tri(i,i+1,i+2)
func lawn():
    start("Verge")
    for k in 40600:
        var x=r(-17.86,17.86)
        var z=r(-9.27,12.85)
        if covered(x,z):continue
        var clear=clear_ground(x,z)
        # The blades thin out towards the trodden earth.
        if clear<.016+r(0.,.17) or obstructed(x,z,1):continue
        var shade=noise.get_noise_2d(x*.51,z*.64)
        var tint=Color("679133").lerp(Color("c5c849"),.57+shade*.55)
        var p=Vector3(x,-.017,z)
        for i in 10:
            var color=tint.lerp(Color("5c8c33"),.3)*r(.9,1.1)
            blade(p+radial(r(0.,TAU))*r(.01,.14),radial(i*2.4+x),r(LOW.x,LOW.y)*smoothstep(-.12,.14,clear)+.017,r(.2,.8),color)
        # Only the low ones close to stones, posts and the trodden earth.
        var tall=smoothstep(.05,.4,clear)
        if tall<.3 or obstructed(x,z,4):continue
        for i in roundi(3.4+shade*3.):
            blade(p+radial(r(0.,TAU))*r(.01,.1),radial(i*2.4+x+1.),r(MEDIUM.x,MEDIUM.y)*(.92+.45*shade)*tall,r(.25,.75),tint*r(.84,1.1))
    finish(false)
    plots(item.mesh)

# The lawn in squares: the renderer skips the ones behind the camera. No lighter versions, they show up close.
# Every second blade is in a square of its own, "Spare": daylight.gd hides them on the low quality.
const PLOT=6.
func plots(mesh):
    var a=mesh.surface_get_arrays(0)
    var v=a[Mesh.ARRAY_VERTEX]
    var ix=a[Mesh.ARRAY_INDEX]
    var cells={}
    for i in range(0,ix.size(),3):
        var p=v[ix[i]]
        cells.get_or_add("%s %d %d"%[["Plot","Spare"][i/3%2],floori(p.x/PLOT),floori(p.z/PLOT)],[]).append_array(ix.slice(i,i+3))
    var whole=yard
    yard=Node3D.new()
    yard.name="Wind in the grass"
    for c in cells:
        start(c)
        var map={}
        for i in cells[c]:
            if not map.has(i):
                map[i]=vertices.size()
                var st=a[Mesh.ARRAY_TEX_UV][i]
                var tag=a[Mesh.ARRAY_TEX_UV2][i]
                vert(v[i],a[Mesh.ARRAY_NORMAL][i],a[Mesh.ARRAY_COLOR][i],tag.x,st.x,st.y,tag.y)
            indices.append(map[i])
        finish(false)
        item.material_override=load("res://shaders/lawn.tres")
    var packed=PackedScene.new()
    var code=packed.pack(yard)
    if code==OK:write(packed,"res://meshes/wind_in_the_grass.res")
    else:status=code
    yard.free()
    yard=whole

func near_grass():
    mark_footprints()
    lawn()
    start("Clover")
    for i in 1300:
        var x=r(-17.42,17.42)
        var z=r(-8.89,12.48)
        if covered(x,z) or clear_ground(x,z)<.34 or noise.get_noise_2d(x*.76,z*.77)<.16:continue
        if obstructed(x,z,5):continue
        var c=[CREAM,Color("ffc52e"),Color("f36d52"),Color("aaa0fb")].pick_random()
        for j in 3:
            var p=Vector3(x,0,z)+radial(j*2.4)*r(.026,.151)
            var tip=p+U*r(.13,.31)+X*r(-.045,.045)
            rod(p,tip,.004,.002,FOLIAGE,3,0.,false)
            flower(tip,U+radial(j)*.55,r(.028,.06),c,6)
    finish(false)
    write(item.mesh,"res://meshes/buttercups_and_chicory.res")
    start("Track gravel")
    for k in 5400:
        var x=r(-22.,22.4)
        var z=r(-15.9,17.)
        if covered(x,z) or absf(clear_ground(x,z))>.45:continue
        if absf(x)<=18. and z>=-9.3 and z<=12.9 and obstructed(x,z,0):continue
        var pos=Vector3(x,ground_points[roundi(214.-z*6)*429+roundi(214.+x*6)].y,z)
        oval(pos,Vector3(.054,.023,.037)*r(.45,1.32),Color("b09269")*r(.77,1.24),6,3,.2)
    finish(false)
    write(item.mesh,"res://meshes/pebbles.res")

func fence(a,b,collide=true):
    var steps=ceili(a.distance_to(b)/2.32)
    var dir=a.direction_to(b)
    var side=dir.cross(U)
    for j in steps+1:
        var p=a.lerp(b,float(j)/steps)
        var top=p+U*r(1.25,1.401)
        if not posts.has(p):
            posts[p]=true
            plank(p-U*.164,top,.145,.156,OAK*r(.87,1.21))
            plank(top-U*.041,top+U*.018,.174,.179,CEDAR)
            for h in [.475,.96]:
                for sign_dir in [-1,1]:
                    oval(p+U*h+side*.08*sign_dir,Vector3.ONE*.016,TIN,5,3)
        if j==steps:break
        var q=a.lerp(b,float(j+1)/steps)
        for h in [.475,.96]:
            plank(p+U*h,q+U*h,.084,.129,CEDAR*r(.84,1.14))
    if collide:solid((a+b)*.5+U*.59,Vector3(.144,1.28,a.distance_to(b)),Basis.looking_at(dir,U))
func boundary():
    start("Paddock rails")
    fence(Vector3(-17.5,0,-9),Vector3(2.5,0,-9))
    fence(Vector3(-17.5,0,-9),Vector3(-17.5,0,-7.12))
    fence(Vector3(-17.5,0,-5.28),Vector3(-17.5,0,12.5))
    fence(Vector3(-17.5,0,12.5),Vector3(2.5,0,12.5))
    fence(Vector3(12.5,0,12.5),Vector3(17.5,0,12.5))
    fence(Vector3(17.5,0,12.5),Vector3(17.5,0,-9))
    fence(Vector3(12.5,0,-9),Vector3(13.55,0,-9))
    fence(Vector3(16.45,0,-9),Vector3(17.5,0,-9))
    finish()
    # Let the cattle through the north opening. The only gate on the west approach is the farm gate.
    start("Orchard gateway",Vector3(15,0,-9))
    for x in [13.55,16.45]:
        var p=Vector3(x,0,-9)
        plank(p,p+U*2.79,.187,.187,OAK)
        plank(p+U*2.76,p+U*2.85,.237,.247,CEDAR)
        var dx=X*.408*signf(15.-x)
        plank(p+U*2.15,p+U*2.65+dx,.123,.111,CEDAR)
    plank(Vector3(13.26,2.68,-9),Vector3(16.74,2.68,-9),.16,.18,CEDAR)
    finish()
    start("Orchard windbreak")
    fence(Vector3(-12.7,.39,-23.93),Vector3(12.7,.39,-23.93))
    finish()
func exit_doors():
    var p=Vector3(12.664,0,-5.75)
    # Each leaf is a mesh of its own: evening.gd shuts them.
    var cream=Color("f7e0b7")
    var red=Color("a63822")
    for side in [-1,1]:
        var q=p+Z*side*1.827
        var s=side*Z
        start("East door "+("north" if side<0 else "south"),q)
        for j in 10:
            var a=q+s*(j-4.5)*.122
            plank(a+U*.069,a+U*3.04,.086,.119,red*r(.78,1.18))
        for edge in [-1,1]:
            var a=q+X*.075+s*.591*edge
            plank(a+U*.052,a+U*3.04,.074,.099,cream)
            for y in [.178,2.941]:
                oval(a+U*y+X*.044,Vector3.ONE*.021,TIN)
            plank(a+U*.26,q+X*.075-s*.588*edge+U*2.83,.106,.062,cream,X)
        for h in [.124,2.969]:
            plank(q+X*.078-s*.6+U*h,q+X*.078+s*.6+U*h,.077,.127,cream)
        for t in [-.43,.43]:
            var b=q+s*t+U*3.148
            rod(b,b+X*.16,.084,.086,TIN,12,4.)
            plank(b+X*.117,b+X*.117-U*.321,.027,.055,TIN)
        var grip=q+X*.126-s*.427+U*1.19
        cable([grip-X*.095,grip,grip+U*.251,grip+U*.251-X*.095],.019,TIN)
        finish()
    start("East sliding doors",p)
    for side in [-1,1]:
        var edge=p-X*.14+Z*side*1.218
        plank(edge,edge+U*3.13,.33,.145,cream)
    plank(p+U*3.11-Z*2.73,p+U*3.11+Z*2.73,.13,.156,TIN)
    plank(p+U*3.296-Z*2.813,p+U*3.296+Z*2.813,.319,.128,cream)
    var lamp=p+U*3.57
    cable([lamp-X*.267,lamp+X*.32,lamp+X*.32-U*.186],.027,TIN)
    var point=lamp+X*.32-U*.183
    rod(point-U*.104,point,.192,.068,TEAL,16,4.)
    oval(point-U*.144,Vector3(.086,.105,.086),Color("ffe399"),12,8,0.,5.)
    solid(p-X*.158+U*3.526,Vector3(.34,1.,2.39))
    finish()
func _initialize():
    noise.seed=277
    noise.frequency=1.
    seed(544)
    network()
    bake_paths()
    terrain()
    near_grass()
    yard.free()
    yard=Node3D.new()
    yard.name="Parcel"
    boundary()
    exit_doors()
    var packed=PackedScene.new()
    var code=packed.pack(yard)
    if code==OK:write(packed,"res://parcel.scn")
    else:status=code
    print("Extended farm ",error_string(status)," ",tris)
    yard.free()
    quit(status)
