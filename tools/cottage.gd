extends "res://tools/vessels.gd"
# The inside of the house. All places are in metres of the farm, the floor of the rooms is at FLOOR.
# First it takes the old furniture out of the walls and cuts the windows open: only once, the cut meshes are left alone.
# Then it makes the rooms and what stands in them. Arguments: which of ROOMS to make, all without any.
# The light of the rooms is in shaders/room.gdshaderinc: it knows the partitions, the windows, the lamps and the large furniture.
const HOUSE=Vector3(7.5,0.,10.)
const FLOOR=.096
const TOP=3.28
const ROOMS={"rooms":"cottage_rooms","girl":"cottage_girl_room","kitchen":"cottage_kitchen","bath":"cottage_bathroom"}
const WALLS="cottage_·_timberwork"
const JOINERY="cottage_·_joinery"
# The windows that are open: the middle at the inner face of the wall and the way out. The one of the closed room stays shut.
const WINDOWS=[[Vector3(4.24,0,7.58),Vector3.FORWARD],[Vector3(7.5,0,7.58),Vector3.FORWARD],[Vector3(10.76,0,7.58),Vector3.FORWARD],
    [Vector3(12.42,0,8.85),Vector3.RIGHT],[Vector3(7.5,0,12.42),Vector3.BACK],[Vector3(4.24,0,12.42),Vector3.BACK]]
# The glass in them: half of the width, the bottom and the top.
const GLASS=[.61,1.08,2.50]
# The east window moved north by this much, out of the way of a partition.
const EAST=-1.15
const PLASTER=Color("e3d6bd")
const WHITE=Color("fffcf3")
const SAGE=Color("87a893")
const PINE=Color("c88b53")
const STRAW=Color("e6bd6a")
const LINEN=Color("fff1d2")
const INK=Color("415666")
const SEA=Color("5f93a8")
const LIGHT=Color("ffd59d")

func place(p,angle=0.):
    frame=Transform3D(Basis(U,angle),p)

# A box without the faces named in hide, x is the side of the smaller x, X of the larger. The grain runs along the longer edge.
func box(c,size,color,hide="",kind=1.):
    for axis in 3:for side in 2:
        if "xXyYzZ"[axis*2+side] in hide:continue
        var n=Vector3.ZERO
        n[axis]=side*2-1
        var i=(axis+1)%3
        var j=(axis+2)%3
        if size[i]<size[j]:
            i=j
            j=3-axis-i
        var u=Vector3.ZERO
        var v=Vector3.ZERO
        u[i]=size[i]*.5
        v[j]=size[j]*.5
        var m=c+n*size*.5
        plane(m-u-v,m+u-v,m+u+v,m-u+v,n,color*[.89,.78 if side==0 else 1.,.93][axis],kind)

# A smooth sheet over u and v from 0 to 1. The colour is one or a function of u and v, each cell is painted whole then.
func cloth(f,nu,nv,color,kind=0.,out=1.):
    var normal=func(u,v):
        var a=clampf(u,.002,.998)
        var b=clampf(v,.002,.998)
        return (f.call(a+.002,b)-f.call(a-.002,b)).cross(f.call(a,b+.002)-f.call(a,b-.002)).normalized()*out
    var whole=color is Color
    var first=vertices.size()
    for j in nv+1 if whole else nv:for i in nu+1 if whole else nu:
        if whole:
            var u=float(i)/nu
            var v=float(j)/nv
            vert(f.call(u,v),normal.call(u,v),color,kind,u,v)
            if i and j:
                var k=first+j*(nu+1)+i
                quad(k-nu-2,k-nu-1,k,k-1)
        else:
            var k=vertices.size()
            for e in [Vector2(i,j),Vector2(i+1,j),Vector2(i+1,j+1),Vector2(i,j+1)]:
                var p=e/Vector2(nu,nv)
                vert(f.call(p.x,p.y),normal.call(p.x,p.y),color.call(i,j),kind,p.x,p.y)
            quad(k,k+1,k+2,k+3)

# Rounded rings one over the other, a ring is [height, half width in x, half width in z, colour, shift in z]. Two at one height make a flat rim.
# Power 2 is an oval, more is a box with round corners.
func loft(rings,sides,power=2.,kind=4.):
    var at=func(r,t):
        var c=cos(t)
        var s=sin(t)
        return Vector3(signf(c)*pow(absf(c),2./power)*r[1],r[0],signf(s)*pow(absf(s),2./power)*r[2]+(r[4] if r.size()>4 else 0.))
    for k in rings.size()-1:
        var first=vertices.size()
        for i in sides+1:
            var t=TAU*(i+.5)/sides
            var a=at.call(rings[k],t)
            var b=at.call(rings[k+1],t)
            var wide=rings[k] if rings[k][1]>rings[k+1][1] else rings[k+1]
            var n=(b-a).cross(at.call(wide,t+.05)-at.call(wide,t-.05)).normalized()
            vert(a,n,rings[k][3],kind)
            vert(b,n,rings[k][3],kind)
            if i:quad(first+2*i-2,first+2*i,first+2*i+1,first+2*i-1)

# Turned round the vertical axis: [height, radius, colour]. Where the outline turns down it goes on inside of the thing.
func spun(steps,sides,kind=0.):
    var from=0
    var down=false
    for k in range(1,steps.size()+1):
        var rise=steps[k][0]-steps[k-1][0] if k<steps.size() else 0.
        if k<steps.size() and (rise==0. or (rise<0.)==down):continue
        if k-1>from:turned(steps.slice(from,k).map(func(s):return [0.,s[0],s[1],s[2],kind]),sides,1.,down)
        from=k-1
        down=rise<0.

func pipe(path,radius,color,sides=6,kind=4.):
    turned(path.map(func(p):return [p.x,p.y,radius,color,kind]),sides)

# The one of the parent does not stand upright.
func stud(at,out,wide,high,color,sides=6):
    if out!=U:
        super(at,out,wide,high,color,sides)
        return
    var was=frame
    frame=frame*Transform3D(Basis.IDENTITY,at)
    spun([[0.,wide,color],[high*.65,wide*.85,color],[high,0.,color]],sides,4.)
    frame=was

func knob(p,out,color=BRASS):
    stud(p,out,.017,.03,color,5)

# ---- The old meshes. A corner is [place, normal, colour, UV, UV2], three make a triangle.

func corners(mesh):
    var a=mesh.surface_get_arrays(0)
    var out=[]
    for i in a[Mesh.ARRAY_INDEX]:out.append([a[Mesh.ARRAY_VERTEX][i],a[Mesh.ARRAY_NORMAL][i],a[Mesh.ARRAY_COLOR][i],a[Mesh.ARRAY_TEX_UV][i],a[Mesh.ARRAY_TEX_UV2][i]])
    return out

# The parts that hang together: {box, kind, list of corners}.
func parts(list):
    var ids={}
    var up=[]
    var of=[]
    for c in list:
        var key=Vector3i((c[0]*2000.).round())
        if not ids.has(key):
            ids[key]=up.size()
            up.append(up.size())
        of.append(ids[key])
    var find=func(i):
        while up[i]!=i:
            up[i]=up[up[i]]
            i=up[i]
        return i
    for t in range(0,list.size(),3):for e in [1,2]:up[find.call(of[t+e])]=find.call(of[t])
    var out={}
    for i in list.size():
        var id=find.call(of[i])
        if not out.has(id):out[id]={"box":AABB(list[i][0],Vector3.ZERO),"kind":roundi(list[i][4].x),"list":[]}
        out[id].box=out[id].box.expand(list[i][0])
        out[id].list.append(list[i])
    return out.values()

# The corners of a polygon on one side of a plane across an axis.
func side_of(poly,axis,at,above):
    var out=[]
    for i in poly.size():
        var a=poly[i]
        var b=poly[(i+1)%poly.size()]
        var da=(a[0][axis]-at)*(1. if above else -1.)
        var db=(b[0][axis]-at)*(1. if above else -1.)
        if da>=0.:out.append(a)
        if da*db<0.:out.append(range(5).map(func(k):return lerp(a[k],b[k],da/(da-db))))
    return out if out.size()>2 else []

# Cuts a box out of the triangles.
func hole(list,cut):
    var out=[]
    for t in range(0,list.size(),3):
        var rest=list.slice(t,t+3)
        var size=AABB(rest[0][0],Vector3.ZERO).expand(rest[1][0]).expand(rest[2][0])
        if not size.grow(.0001).intersects(cut):
            out.append_array(rest)
            continue
        for axis in 3:for above in 2:
            if rest.is_empty():continue
            var at=cut.end[axis] if above else cut.position[axis]
            var off=side_of(rest,axis,at,above==1)
            for i in range(2,off.size()):out.append_array([off[0],off[i-1],off[i]])
            rest=side_of(rest,axis,at,above==0)
    return out

func store(list,file):
    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for c in list:
        st.set_normal(c[1].normalized())
        st.set_color(c[2])
        st.set_uv(c[3])
        st.set_uv2(c[4])
        st.add_vertex(c[0])
    st.index()
    print("%s: %d triangles"%[file,list.size()/3])
    return ResourceSaver.save(st.commit(),"res://meshes/%s.res"%file,ResourceSaver.FLAG_COMPRESS)

# The opening of a window seen from the middle of the house, through the whole wall.
func opening(window):
    var p=window[0]-HOUSE
    var along=window[1].cross(U).abs()
    var a=p-along*GLASS[0]-window[1]*.05
    var b=p+along*GLASS[0]+window[1]*.34
    a.y=GLASS[1]
    b.y=GLASS[2]
    return AABB(a,Vector3.ZERO).expand(b)

func cut():
    var wall=parts(corners(load("res://meshes/%s.res"%WALLS)))
    # The panes painted on the inside are there only before the first cut.
    if not wall.any(func(p):return p.kind==5):return OK
    var out=[]
    for p in wall:
        var c=p.box.get_center()
        var frame_or_pane=p.kind==5 or (absf(p.box.size.x-1.33)<.01 and absf(p.box.size.y-1.47)<.01)
        var sill=absf(p.box.size.x-1.5)<.01 and absf(c.y-.96)<.01
        if frame_or_pane or sill or (c.y>.1 and c.y<1.1 and absf(c.x)<4.7 and absf(c.z)<2.24):continue
        out.append_array(p.list)
    for w in WINDOWS:out=hole(out,opening(w))
    var err=store(out,WALLS)
    out=[]
    var panes=[]
    for p in parts(corners(load("res://meshes/%s.res"%JOINERY))):
        var c=p.box.get_center()
        if c.x>5.05 and c.y<3. and absf(c.z)<1.6:
            for i in p.list.size():p.list[i][0]+=Vector3(0,0,EAST)
            c.z+=EAST
        # The casing stands out over the ends of the bars, they were 2 mm apart and flickered.
        var deep=0 if absf(p.box.size.x-.14)<.002 else 2
        if absf(p.box.size.y-1.58)<.004 and absf(p.box.size[deep]-.14)<.002 and absf(p.box.size[2-deep]-.127)<.003:
            for i in p.list.size():if absf(p.list[i][0][deep]-c[deep]-signf(c[deep])*.07)<.003:p.list[i][0][deep]+=signf(c[deep])*.016
        var near=WINDOWS.filter(func(w):return absf((c+HOUSE-w[0]).dot(w[1])-.3)<.1 and absf((c+HOUSE-w[0]).dot(w[1].cross(U)))<.4)
        if near.is_empty() or c.y<1. or c.y>2.52:out.append_array(p.list)
        elif p.kind==5:
            # Only the outer face, and it is not seen from behind.
            for t in range(0,p.list.size(),3):
                var f=p.list.slice(t,t+3)
                if f[0][1].dot(near[0][1])<.9:continue
                if (f[1][0]-f[0][0]).cross(f[2][0]-f[0][0]).dot(near[0][1])>0.:f=[f[0],f[2],f[1]]
                panes.append_array(f)
        elif p.kind==1:out.append_array(hole(p.list,opening(near[0])))
        else:out.append_array(p.list)
    err=maxi(err,store(out,JOINERY))
    return maxi(err,store(panes,"cottage_panes"))

# Once: the straps of the shutters and the vents in the gables hung in the air, the front door stood in the rail of the porch
# and the jar of brushes over its crate.
func mend():
    var list=parts(corners(load("res://meshes/%s.res"%JOINERY)))
    var door=list.filter(func(p):return absf(p.box.position.z-.376)<.004 and absf(p.box.size.z-1.088)<.006 and p.box.end.y<2.2)
    if door.size()!=3:return OK
    var out=[]
    for p in list:
        var c=p.box.get_center()
        var shift=Vector3.ZERO
        var side=2 if absf(c.z)>2.8 else 0
        var strap=absf(p.box.size[2-side]-.466)<.004 and absf(p.box.size.y-.053)<.004
        var nail=p.list.size()==84 and absf(p.box.size.y-.032)<.003
        if (strap or nail) and absf(absf(c[side])-(2.83 if side else 5.33))<.02:shift[side]=-signf(c[side])*.014
        if c.y>3.7 and c.y<4.6 and absf(c.x)>5.15 and absf(c.x)<5.31:shift.x=-signf(c.x)*.034
        for k in p.list:
            if p in door:
                # Open at a right angle, along the rail: it stands on the boards of the porch and shuts under the head.
                var v=k[0]
                k[0]=Vector3(-4.855-v.z,.34+(v.y-.08)*.876,5.513+v.x)
                k[1]=Vector3(-k[1].z,k[1].y,k[1].x)
            k[0]+=shift
        out.append_array(p.list)
    var err=store(out,JOINERY)
    out=[]
    for p in parts(corners(load("res://meshes/brush_crock.res"))):
        if p.box.position.y>.44:for k in p.list:k[0].y-=.013
        out.append_array(p.list)
    err=maxi(err,store(out,"brush_crock"))
    # The shade of the lamp over the door ends at its stem.
    out=[]
    for p in parts(corners(load("res://meshes/barn_fittings.res"))):
        if absf(p.box.size.x-.532)<.004 and absf(p.box.size.y-.147)<.004:
            var c=p.box.get_center()
            for k in p.list:if k[0].y>p.box.end.y-.02:
                var a=Vector2(k[0].x-c.x,k[0].z-c.z).normalized()*.035
                k[0]=Vector3(c.x+a.x,k[0].y,c.z+a.y)
        out.append_array(p.list)
    return maxi(err,store(out,"barn_fittings"))

# Once, the same in the barn: the shades of the three lamps had a wide hole round the cable, the bulbs of the lamps outside hung under
# their stems, the rail over the west gate had nothing to hold it and the foot of the little tower showed under the ridge.
func mend_barn():
    var list=parts(corners(load("res://meshes/barn_·_timberwork.res")))
    var narrow=func(p,r):
        var c=p.box.get_center()
        for k in p.list:if k[0].y>p.box.end.y-.02:
            var a=Vector2(k[0].x-c.x,k[0].z-c.z).normalized()*r
            k[0]=Vector3(c.x+a.x,k[0].y,c.z+a.y)
    var collars=list.filter(func(p):return absf(p.box.size.x-.19)<.002 and absf(p.box.size.y-.035)<.002 and p.box.position.y>2.9)
    if collars.is_empty():return OK
    var out=[]
    for p in list:
        var c=p.box.get_center()
        if p in collars:for k in p.list:k[0]=Vector3(c.x+(k[0].x-c.x)*.4,k[0].y,c.z+(k[0].z-c.z)*.4)
        if absf(p.box.size.x-.562)<.004 and absf(p.box.size.y-.172)<.004:narrow.call(p,.03)
        if p.list.size()==432 and absf(p.box.size.x-.208)<.003:for k in p.list:k[0].y+=.02
        out.append_array(p.list)
        # A board under the white foot of the little tower, which came through the ridge.
        if absf(p.box.position.y-6.727)<.003 and absf(p.box.size.x-1.47)<.003:
            for k in p.list:out.append([Vector3(-.72,5.985,-.39)+(k[0]-p.box.position)/p.box.size*Vector3(1.44,.25,.78)]+k.slice(1))
    var err=store(out,"barn_·_timberwork")
    out=[]
    for p in parts(corners(load("res://meshes/barn_·_joinery.res"))):
        out.append_array(p.list)
        if absf(p.box.position.y-3.45)>.003 or absf(p.box.size.z-4.64)>.01:continue
        for z in [-2.1,-.75,.75,2.1]:
            var to=AABB(Vector3(-5.2,3.462,z-.03),Vector3(.15,.056,.06))
            for k in p.list:out.append([to.position+(k[0]-p.box.position)/p.box.size*to.size]+k.slice(1))
    err=maxi(err,store(out,"barn_·_joinery"))
    out=[]
    for p in parts(corners(load("res://meshes/barn_fittings.res"))):
        if p.list.size()==588 and absf(p.box.size.y-.222)<.003:for k in p.list:k[0].y+=.04
        out.append_array(p.list)
    return maxi(err,store(out,"barn_fittings"))

# ---- The rooms.

# A partition from a to b with a door between two distances from a, both on the ground plan.
func partition(a,b,door):
    var from=Vector3(a.x,0.,a.y)
    var along=Vector3(b.x-a.x,0.,b.y-a.y)
    var long=along.length()
    along/=long
    frame=Transform3D(Basis(along,U,along.cross(U)),from)
    var high=2.13
    var spans=[[0.,long]] if door==null else [[0.,door[0]],[door[1],long]]
    for s in spans:
        box(Vector3((s[0]+s[1])*.5,(FLOOR+TOP)*.5,0.),Vector3(s[1]-s[0],TOP-FLOOR,.12),PLASTER,"xXyY",6.)
        for side in [-1.,1.]:
            var from_x=s[0]+(.07 if s[0]>0. else .0)
            var to_x=s[1]-(.07 if s[1]<long else 0.)
            if to_x-from_x>.05:box(Vector3((from_x+to_x)*.5,.2,side*.072),Vector3(to_x-from_x,.19,.024),OAK,"xXy"+("Z" if side<0. else "z"))
    if door==null:return
    var middle=(door[0]+door[1])*.5
    var wide=door[1]-door[0]
    box(Vector3(middle,(high+TOP)*.5,0.),Vector3(wide,TOP-high,.12),PLASTER,"xXyY",6.)
    for side in [-1.,1.]:
        box(Vector3(middle+side*(wide*.5-.01),(FLOOR+high)*.5,0.),Vector3(.022,high-FLOOR,.125),OAK,"yY")
        for x in [door[0]-.03,door[1]+.03]:box(Vector3(x,(FLOOR+high)*.5,side*.073),Vector3(.08,high-FLOOR,.026),OAK,"yY"+("Z" if side<0. else "z"))
        box(Vector3(middle,high+.04,side*.076),Vector3(wide+.18,.1,.032),OAK,"Z" if side<0. else "z")
    box(Vector3(middle,high-.01,0.),Vector3(wide,.02,.125),OAK,"xXY")

# A leaf .8 m wide, the hinge at 0, it goes along x. Both sides have two panels, a side can be left plain.
func leaf_of(color,sides=[-1.,1.]):
    box(Vector3(.395,1.115,0.),Vector3(.79,2.,.036),color)
    for z in sides:
        for y in [[.55,.72],[1.51,.94]]:
            var c=Vector3(.395,y[0],z*.018)
            # A sunk panel: a darker slope all round, a flat middle.
            var a=[Vector3(-.27,-y[1]*.5,0.),Vector3(.27,-y[1]*.5,0.),Vector3(.27,y[1]*.5,0.),Vector3(-.27,y[1]*.5,0.)]
            for i in 4:
                var p=a[i]
                var q=a[(i+1)%4]
                var n=(Z*z-(p+q).normalized()*.8).normalized()
                plane(c+p+Z*z*.012,c+q+Z*z*.012,c+q*.86+Z*z*.003,c+p*.86+Z*z*.003,n,color*(.8 if i>1 else 1.1),1.)
            box(c+Z*z*.004,Vector3(.47,y[1]*.87,.008),color*1.04,"xXyY"+("Z" if z<0. else "z"))
        knob(Vector3(.73,1.05,z*.018),Z*z)

func rooms():
    place(Vector3.ZERO)
    partition(Vector2(6.55,7.57),Vector2(6.55,10.16),[1.53,2.35])
    partition(Vector2(6.49,10.10),Vector2(12.43,10.10),null)
    partition(Vector2(8.50,10.16),Vector2(8.50,12.43),[.08,.86])
    partition(Vector2(2.57,10.51),Vector2(5.21,10.51),[1.63,2.41])
    partition(Vector2(5.15,10.57),Vector2(5.15,12.43),null)
    # The open leaves lie against the wall, the third is shut.
    place(Vector3(6.44,0.,9.06),PI*.5)
    leaf_of(SAGE,[-1.])
    place(Vector3(5.045,0.,10.63),-PI*.5)
    leaf_of(SAGE,[1.])
    place(Vector3(8.49,0.,10.235),-PI*.5)
    leaf_of(SAGE,[1.])
    place(Vector3.ZERO)
    # The skirting of the end walls, the long ones have theirs.
    for s in [[2.58,7.58,8.98],[2.58,10.57,12.42],[12.42,7.58,10.04]]:
        box(Vector3(s[0]+(.031 if s[0]<5. else -.031),.2,(s[1]+s[2])*.5),Vector3(.062,.19,s[2]-s[1]),OAK,"yzZ"+("x" if s[0]<5. else "X"))
    entrance()
    # A lath in the corner of the bathroom hides the end of a rail of the fence.
    box(Vector3(2.60,(FLOOR+TOP)*.5,12.40),Vector3(.05,TOP-FLOOR,.05),PLASTER,"xyYZ",6.)
    for i in WINDOWS.size():window(WINDOWS[i],[LINEN,Color("e9d9c4"),Color("e9d9c4"),Color("e9d9c4"),LINEN,Color("bfd6d3")][i],[1.72,.97,.78,1.,.78,1.72][i])

# The porch lies 23 cm over the floor of the rooms: a step down behind the front door, and boards over the raw ends of the wall.
func entrance():
    box(Vector3(2.485,.17,9.65),Vector3(.02,.15,1.28),OAK,"xyYzZ")
    box(Vector3(2.645,(FLOOR+.185)*.5,9.65),Vector3(.29,.185-FLOOR,1.24),OAK,"xyY")
    box(Vector3(2.65,.2,9.65),Vector3(.32,.03,1.27),PINE,"xy")
    for s in [-1.,1.]:
        var hide="Z" if s>0. else "z"
        box(Vector3(2.545,(FLOOR+2.39)*.5,9.65+s*.63),Vector3(.13,2.39-FLOOR,.02),OAK,"xXyY"+hide)
        box(Vector3(2.594,1.33,9.65+s*.67),Vector3(.028,2.06,.1),OAK,"xyY")
        box(Vector3(2.616,(FLOOR+.31)*.5,9.65+s*.67),Vector3(.072,.31-FLOOR,.115),OAK,"xy")
    box(Vector3(2.611,.2,10.41),Vector3(.062,.19,.08),OAK,"xyzZ")
    box(Vector3(2.545,2.38,9.65),Vector3(.13,.02,1.28),OAK,"xXY")
    box(Vector3(2.597,2.41,9.65),Vector3(.034,.1,1.48),OAK,"x")

# The lining of the opening through the wall, the boards round it and the curtains.
func window(w,color,foot):
    frame=Transform3D(Basis(U.cross(w[1]),U,w[1]),w[0])
    var x=GLASS[0]
    var low=GLASS[1]
    var high=GLASS[2]
    # The lining meets the boards at their back edge, in one plane with them it flickers, and it ends behind the bars.
    var deep=.349
    for side in [-1.,1.]:
        plane(Vector3(side*x,low,.001),Vector3(side*x,high,.001),Vector3(side*x,high,deep),Vector3(side*x,low,deep),-X*side,WHITE,7.)
        box(Vector3(side*(x+.045),(low+high)*.5,-.014),Vector3(.09,high-low,.03),OAK,"yYZ")
    plane(Vector3(-x,low,.005),Vector3(x,low,.005),Vector3(x,low,deep),Vector3(-x,low,deep),U,WHITE,7.)
    plane(Vector3(-x,high,.001),Vector3(x,high,.001),Vector3(x,high,deep),Vector3(-x,high,deep),-U,WHITE*.85,7.)
    box(Vector3(0.,high+.045,-.016),Vector3(2.*x+.2,.09,.034),OAK,"Z")
    box(Vector3(0.,low-.02,-.055),Vector3(2.*x+.24,.04,.12),PINE,"Z")
    rod(Vector3(-.86,2.68,-.145),Vector3(.86,2.68,-.145),.011,.011,BRASS,5,4.,false)
    for side in [-1.,1.]:
        box(Vector3(side*.8,2.68,-.073),Vector3(.018,.018,.146),BRASS,"Zz",4.)
        stud(Vector3(side*.86,2.68,-.145),X*side,.02,.035,BRASS,5)
    # Gathered at the sides, in front of the sill and down to what stands there.
    for side in [-1.,1.]:
        cloth(func(u,v):
            var fold=.022*sin(u*TAU*3.)*(.55+.45*v)
            return Vector3(side*(.50+.03*v*v+u*(.35-.07*sin(v*PI))),lerpf(2.69,foot,v)+.012*sin(u*9.),-.145-fold),12,2,color,0.,side)

# ---- What stands in them. Places on the floor plan, the frame turns the thing.

func leg(x,z,high,wide,color,foot=0.):
    box(Vector3(x,high*.5+foot,z),Vector3(wide,high,wide),color,"yY")

# The sitter looks along -Z.
func chair(color,cushion=null):
    for x in [-.18,.18]:
        leg(x,-.17,.43,.036,color)
        plank(Vector3(x,0.,.17),Vector3(x,.92,.235),.036,.036,color,Z)
    box(Vector3(0.,.445,-.005),Vector3(.42,.032,.41),color*1.06)
    for y in [.62,.83]:box(Vector3(0.,y,.166+y*.068),Vector3(.33,.075 if y<.7 else .1,.02),color*1.03,"xX")
    for z in [-.17,.18]:box(Vector3(0.,.2,z),Vector3(.33,.03,.022),color,"xXy")
    if cushion!=null:pad(Vector3(0.,.455,-.01),Vector3(.38,.045,.36),cushion)

# A soft flat thing: a pillow or a cushion, full in the middle and thin at the seam. The lower half is not seen.
func pad(at,size,color,n=5):
    cloth(func(u,v):
        var a=u*2.-1.
        var b=v*2.-1.
        var full=pow(maxf(0.,(1.-pow(absf(a),3.5))*(1.-pow(absf(b),3.5))),.45)
        return at+Vector3(a*size.x*.5*(1.-.05*b*b),size.y*(.12+.88*full),-b*size.z*.5*(1.-.05*a*a)),n,n,color)

func book(at,size,color,angle=0.):
    var was=frame
    frame=frame*Transform3D(Basis(U,angle),at)
    box(Vector3(0.,size.y*.5,0.),size,color,"y",0.)
    box(Vector3(.004,size.y*.5,0.),Vector3(size.x,size.y*.68,size.z*.96),LINEN,"xyY",0.)
    frame=was

func mug(at,color,angle=0.,high=.085):
    var was=frame
    frame=frame*Transform3D(Basis(U,angle),at)
    spun([[0.,.034,color],[high,.039,color],[high,.033,color*.62],[high*.75,0.,color*.55]],7)
    pipe([Vector2(.036,high*.8),Vector2(.062,high*.7),Vector2(.060,high*.36),Vector2(.034,high*.22)],.006,color,4,0.)
    frame=was

func girl():
    # The bed, the head at the east wall. The mother sewed the quilt.
    place(Vector3(11.35,FLOOR,9.565))
    for end in [[1.0,.84],[-1.0,.62]]:
        for z in [-.44,.44]:
            box(Vector3(end[0],end[1]*.5,z),Vector3(.06,end[1],.06),OAK,"yY")
            stud(Vector3(end[0],end[1],z),U,.042,.05,OAK,6)
        box(Vector3(end[0],end[1]-.17,0.),Vector3(.034,.26,.82),PINE,"zZ")
    for z in [-.44,.44]:box(Vector3(0.,.27,z),Vector3(1.94,.13,.034),OAK,"xX")
    box(Vector3(0.,.38,0.),Vector3(1.93,.15,.84),LINEN,"y",0.)
    pad(Vector3(.70,.45,0.),Vector3(.44,.15,.70),WHITE,7)
    var patches=[Color("3e8178"),Color("ffe7b9"),Color("c96744"),Color("7fa9a4"),Color("e6bd6a"),Color("5f7f9a")]
    cloth(func(u,v):
        # Over the edge on both sides, a little higher where the bed is made in a hurry.
        var z=(v*2.-1.)*.63
        var over=maxf(0.,absf(z)-.43)
        var y=.472+.014*sin(u*9.+z*4.)*(1.-smoothstep(.3,.43,absf(z)))-over*1.18+.01*sin(u*31.)*minf(1.,over*8.)
        return Vector3(-.94+u*1.42,y,signf(z)*minf(absf(z),.43+over*.13)),9,8,
        func(i,j):return patches[(i*2+j*3+i*j)%6]*(.94+.06*((i+j)%3)),0.,-1.)
    # The desk under the north window: the letters are read here, by the lamp.
    place(Vector3(7.60,FLOOR,7.935))
    box(Vector3(0.,.755,0.),Vector3(1.5,.035,.65),PINE)
    for x in [-.69,.69]:for z in [-.27,.27]:leg(x,z,.74,.055,OAK)
    box(Vector3(0.,.68,.265),Vector3(1.32,.11,.025),PINE*.93,"xXY")
    box(Vector3(0.,.68,-.265),Vector3(1.32,.11,.025),OAK,"xXYz")
    for x in [-.69,.69]:box(Vector3(x,.68,0.),Vector3(.025,.11,.5),PINE*.9,"zZY")
    for x in [-.33,.33]:
        box(Vector3(x,.68,.281),Vector3(.56,.085,.012),PINE*1.06,"z")
        knob(Vector3(x,.68,.287),Z)
    # The sheet lies ready before the chair.
    for s in [[Vector3(.02,.774,.08),.05,WHITE],[Vector3(.33,.7735,-.04),-.35,LINEN]]:
        var was=frame
        frame=frame*Transform3D(Basis(U,s[1]),s[0])
        plane(Vector3(-.105,0,-.148),Vector3(.105,0,-.148),Vector3(.105,0,.148),Vector3(-.105,0,.148),U,s[2],0.)
        frame=was
    lamp(Vector3(-.56,.7725,-.01))
    book(Vector3(.56,.7725,-.14),Vector3(.24,.035,.17),RED,.12)
    book(Vector3(.56,.8075,-.14),Vector3(.21,.028,.15),INK,-.1)
    mug(Vector3(.33,.7725,-.18),SEA)
    for i in 4:
        var tip=Vector3(.33,.7725,-.18)+Vector3((i%2-.5)*.045,.19+.012*i,(i/2-.5)*.04)
        plank(Vector3(.33,.79,-.18),tip,.007,.007,[BRASS,CLAY,OAK,TEAL][i])
    place(Vector3(7.60,FLOOR,8.42),.16)
    chair(PINE,RED)
    # The wardrobe, a straw hat and an old suitcase on it.
    place(Vector3(9.175,FLOOR,7.875))
    box(Vector3(0.,1.02,0.),Vector3(1.2,1.88,.52),PINE,"yz")
    box(Vector3(0.,.05,0.),Vector3(1.24,.1,.545),OAK,"yz")
    box(Vector3(0.,1.98,.01),Vector3(1.3,.06,.57),OAK,"z")
    for x in [-.295,.295]:
        box(Vector3(x,1.02,.266),Vector3(.565,1.78,.016),PINE*1.08,"z")
        for y in [[.58,.68],[1.45,.80]]:box(Vector3(x,y[0],.277),Vector3(.37,y[1],.008),SAGE,"z")
        knob(Vector3(x-signf(x)*.235,1.02,.274),Z)
    box(Vector3(-.26,2.10,0.),Vector3(.58,.18,.36),Color("a2623c"),"y",0.)
    for x in [-.42,-.10]:box(Vector3(x,2.10,0.),Vector3(.035,.188,.368),BARK,"y",0.)
    place(Vector3(9.55,FLOOR+2.01,7.90))
    spun([[0.,.205,STRAW],[.012,.20,STRAW],[.018,.105,RED],[.045,.10,STRAW],[.095,.085,STRAW],[.112,.05,STRAW],[.114,0.,STRAW]],12)
    # A shelf over the left end of the desk: books, shells and a bottle from the father's ports.
    place(Vector3(6.61,0.,8.26))
    for y in [1.48,1.86]:
        box(Vector3(.095,y,0.),Vector3(.19,.026,.92),PINE,"x")
        for z in [-.38,.38]:plank(Vector3(.01,y-.13,z),Vector3(.15,y-.013,z),.02,.024,OAK,Z)
    var spines=[RED,INK,STRAW,TEAL,LINEN,CLAY,SEA,Color("7d5a72")]
    for i in 11:
        var row=0 if i<7 else 1
        var h=.17+.045*sin(i*2.3)
        var z=(-.41+i*.047) if row==0 else (.18+(i-7)*.05)
        box(Vector3(.092,1.493+.38*row+h*.5,z),Vector3(.13,h,.040),spines[(i*3)%8],"xy",0.)
    # A conch: a cone with a wide lip, a round shell and a bottle.
    frame=Transform3D(Basis(Vector3(.3,.2,1.).normalized(),-1.1).scaled(Vector3.ONE),Vector3(6.70,1.535,8.49))
    spun([[-.075,0.,LINEN],[-.03,.03,Color("e8a98a")],[.0,.046,LINEN],[.02,.040,Color("e8a98a")],[.045,.022,LINEN],[.08,0.,CLAY]],7)
    place(Vector3(6.70,0.,0.))
    oval(Vector3(0.,1.515,8.62),Vector3(.034,.022,.04),Color("f3cfb4"),7,4)
    oval(Vector3(.01,1.895,7.97),Vector3(.045,.026,.036),Color("d9b48e"),7,4)
    place(Vector3(6.70,1.873,8.11))
    spun([[0.,.036,SEA],[.10,.038,SEA],[.135,.015,SEA],[.175,.014,SEA],[.176,.011,OAK],[.195,.011,OAK],[.196,0.,OAK]],7,4.)
    # The bedside stand: a candle and a book, face down.
    place(Vector3(10.05,FLOOR,9.81))
    box(Vector3(0.,.49,0.),Vector3(.38,.028,.36),PINE)
    for x in [-.15,.15]:for z in [-.14,.14]:leg(x,z,.476,.034,OAK)
    box(Vector3(0.,.40,0.),Vector3(.30,.13,.28),PINE*.95,"yY")
    knob(Vector3(-.15,.40,0.),-X)
    book(Vector3(.03,.504,.05),Vector3(.2,.026,.14),SEA,.5)
    frame=frame*Transform3D(Basis.IDENTITY,Vector3(-.09,.504,-.09))
    spun([[0.,.05,BRASS],[.012,.05,BRASS],[.014,.018,LINEN],[.09,.017,LINEN],[.092,0.,LINEN]],8)
    # The rug by the bed, woven in stripes.
    place(Vector3(9.35,FLOOR,8.95))
    var stripes=[RED,LINEN,RED,TEAL,LINEN,TEAL,LINEN,RED,LINEN,RED]
    cloth(func(u,v):return Vector3((u-.5)*1.65,.006+.004*sin(u*23.),(v-.5)*.85),10,1,func(i,_j):return stripes[i],0.,-1.)
    frame=Transform3D.IDENTITY

# A lamp with a shade, its light is in room.gdshaderinc.
func lamp(at):
    var was=frame
    frame=frame*Transform3D(Basis.IDENTITY,at)
    spun([[0.,.085,TEAL],[.018,.085,TEAL],[.034,.03,BRASS],[.09,.045,TEAL],[.16,.055,TEAL],[.21,.026,BRASS],[.33,.012,BRASS],[.33,0.,BRASS]],10,4.)
    spun([[.335,.02,LIGHT],[.375,.032,LIGHT],[.42,.02,LIGHT],[.43,0.,LIGHT]],7,5.)
    spun([[.315,.165,STRAW],[.325,.165,STRAW],[.48,.085,STRAW],[.485,.07,STRAW]],12)
    frame=was

func kitchen():
    # The stove by the wall, under the chimney of the roof. It is fired from the west.
    place(Vector3(8.08,FLOOR,11.575))
    box(Vector3(0.,.04,0.),Vector3(.76,.08,.79),DARK,"yX")
    box(Vector3(0.,.45,0.),Vector3(.70,.74,.75),LINEN,"yYX",6.)
    box(Vector3(-.01,.84,0.),Vector3(.76,.045,.80),DARK,"X",4.)
    for d in [[.17,.52,.30,.36],[-.19,.62,.26,.18],[-.19,.32,.26,.24]]:
        box(Vector3(-.355,d[1],d[0]),Vector3(.02,d[3],d[2]),DARK,"X",4.)
        handle(Vector3(-.366,d[1]+d[3]*.28,d[0]),d[2]*.3)
    # The fire behind the bars.
    for i in 3:box(Vector3(-.366,.585+.032*i,-.19),Vector3(.006,.014,.17),LIGHT,"X",5.)
    for z in [-.19,.19]:ring_plate(Vector3(-.10,.863,z))
    flue(Vector3(.22,0.,0.))
    kettle(Vector3(-.10,.872,.19))
    saucepan(Vector3(-.10,.872,-.19))
    # The firewood beside it.
    place(Vector3(8.09,FLOOR,12.21))
    for x in [-.31,.31]:box(Vector3(x,.17,0.),Vector3(.03,.34,.36),OAK,"yz")
    for i in 7:
        var at=Vector3([-.20,0.,.20,-.103,.106,-.228,.005][i],[.07,.075,.07,.171,.165,.194,.249][i],0.)
        log_of(at,[.075,.08,.07,.075,.07,.062,.07][i],i)
    # The counter along the north wall, a white sink under the window.
    place(Vector3(0.,FLOOR,7.89))
    for s in [[2.60,3.90],[4.58,5.40]]:
        var c=(s[0]+s[1])*.5
        var wide=s[1]-s[0]
        box(Vector3(c,.44,0.),Vector3(wide,.76,.56),SAGE,"yYz")
        box(Vector3(c,.845,.01),Vector3(wide+.02,.045,.62),PINE,"z")
    box(Vector3(4.0,.03,.0),Vector3(2.8,.06,.50),OAK,"xXyYz")
    for d in [[2.93,.56],[3.55,.60],[4.99,.72]]:
        box(Vector3(d[0],.36,.286),Vector3(d[1],.52,.014),SAGE*1.07,"z")
        box(Vector3(d[0],.725,.286),Vector3(d[1],.14,.014),SAGE*1.07,"z")
        knob(Vector3(d[0]+d[1]*.38,.54,.292),Z)
        knob(Vector3(d[0],.725,.292),Z)
    # The sink and the curtain below it.
    var sink=Vector3(4.24,.75,.01)
    box(sink,Vector3(.68,.23,.62),WHITE,"xXYz",4.)
    var a=[Vector2(-.34,-.31),Vector2(.34,-.31),Vector2(.34,.31),Vector2(-.34,.31)]
    for i in 4:
        var p=Vector3(a[i].x,.115,a[i].y)
        var q=Vector3(a[(i+1)%4].x,.115,a[(i+1)%4].y)
        var k=Vector3(.87,1.,.84)
        plane(sink+p,sink+q,sink+q*k,sink+p*k,U,WHITE,4.)
        plane(sink+p*k,sink+q*k,sink+Vector3(q.x*.78,-.08,q.z*.74),sink+Vector3(p.x*.78,-.08,p.z*.74),(-(p+q)*Vector3(1,0,1)).normalized(),Color("d8dcd4"),4.)
    box(sink+Vector3(0.,-.08,0.),Vector3(.53,.002,.46),Color("c9cfc9"),"xXyzZ",4.)
    cloth(func(u,v):return Vector3(3.92+u*.64,.63-v*.54,.265+.014*sin(u*TAU*5.)*(.4+.6*v)),16,1,Color("c96744"),0.,-1.)
    var was=frame
    frame=frame*Transform3D(Basis(U,-PI*.5),sink+Vector3(0.,.115,-.29))
    pipe([Vector2(0.,0.),Vector2(0.,.20),Vector2(.03,.26),Vector2(.10,.27),Vector2(.15,.24),Vector2(.155,.20)],.013,BRASS,7)
    frame=was
    for x in [-.07,.07]:stud((sink+Vector3(x,.115,-.29)),U,.022,.055,BRASS,6)
    # A loaf on the board, a towel over the edge, a jug with flowers in the light.
    box(Vector3(3.05,.878,.02),Vector3(.42,.022,.24),OAK,"y")
    oval(Vector3(3.02,.935,.02),Vector3(.13,.055,.075),Color("c98a45"),8,4)
    cloth(func(u,v):return Vector3(4.80+u*.26,.872 if v<.4 else .872-(v-.4)*.55,.10+v*.55 if v<.4 else .327+.006*sin(u*9.)),4,5,func(i,j):return RED if j in [1,4] else LINEN,0.,-1.)
    place(Vector3(5.16,FLOOR+.8675,7.76))
    spun([[0.,.05,SEA],[.05,.066,SEA],[.11,.055,SEA],[.16,.036,LINEN],[.185,.044,LINEN],[.185,.036,INK],[.15,0.,INK]],10,4.)
    posy_of(Vector3(0.,.17,0.))
    # The cupboard with the plates.
    place(Vector3(5.97,FLOOR,7.80))
    box(Vector3(0.,.45,0.),Vector3(.94,.86,.42),PINE,"yYz")
    box(Vector3(0.,.03,0.),Vector3(.96,.06,.44),OAK,"yz")
    box(Vector3(0.,.895,.005),Vector3(1.0,.035,.46),OAK,"z")
    for x in [-.23,.23]:
        box(Vector3(x,.46,.216),Vector3(.43,.72,.014),PINE*1.08,"z")
        box(Vector3(x,.46,.225),Vector3(.27,.54,.006),SAGE,"z")
        knob(Vector3(x-signf(x)*.175,.50,.223),Z)
    for x in [-.455,.455]:box(Vector3(x,1.44,-.09),Vector3(.03,1.08,.24),PINE,"yYz")
    box(Vector3(0.,1.44,-.20),Vector3(.90,1.08,.02),PINE*.86,"xXyYz")
    for y in [1.27,1.62]:box(Vector3(0.,y,-.09),Vector3(.88,.024,.24),PINE,"xXz")
    box(Vector3(0.,1.985,-.075),Vector3(1.02,.06,.31),OAK,"z")
    for i in 6:
        # The plates lean on the back wall.
        var x=-.29+.29*(i%3)
        plate_of(Vector3(x,(1.392 if i<3 else 1.742),-.145),.115,[SEA,LINEN,CLAY][(i+int(i>2))%3])
    for i in 4:mug(Vector3(-.33+.21*i,.9125,-.06),[LINEN,RED,SEA,STRAW][i],.7)
    # The table: three chairs, but one of them is hers and one cup is out.
    place(Vector3(5.63,FLOOR,11.475))
    box(Vector3(0.,.745,0.),Vector3(.76,.036,1.24),PINE)
    box(Vector3(0.,.68,0.),Vector3(.62,.09,1.08),OAK,"yY")
    for x in [-.30,.30]:for z in [-.53,.53]:leg(x,z,.73,.06,OAK)
    spun([[.763,.05,CLAY],[.775,.06,CLAY],[.83,.13,CLAY],[.84,.125,CLAY],[.79,.05,CLAY*.7],[.785,0.,CLAY*.7]],10)
    for p in [Vector3(.045,.84,.02),Vector3(-.05,.838,.03),Vector3(0.,.845,-.05)]:oval(p,Vector3(.041,.038,.041),Color("ce3920") if p.x<.02 else Color("eda02f"),6,4)
    mug(Vector3(.20,.763,-.32),LINEN,2.)
    for c in [[Vector3(6.16,FLOOR,11.16),PI*.5+.22,STRAW],[Vector3(6.02,FLOOR,11.80),PI*.5,null],[Vector3(5.63,FLOOR,10.86),PI,null]]:
        place(c[0],c[1])
        chair(OAK,c[2])
    # The lamp over it.
    place(Vector3(6.10,0.,11.30))
    pipe([Vector2(0.,3.285),Vector2(0.,2.26)],.006,DARK,4)
    spun([[2.0,.20,SAGE],[2.012,.20,SAGE],[2.13,.12,SAGE],[2.21,.045,SAGE],[2.27,.03,BRASS],[2.28,0.,BRASS]],11,4.)
    spun([[1.985,0.,LIGHT],[2.0,.03,LIGHT],[2.04,.045,LIGHT],[2.09,.02,LIGHT]],7,5.)
    # The mother's place under the south window: the basket with her knitting, the shawl.
    place(Vector3(6.90,FLOOR,12.21))
    box(Vector3(0.,.415,0.),Vector3(1.38,.035,.38),PINE,"Z")
    for x in [-.62,.62]:box(Vector3(x,.20,0.),Vector3(.035,.40,.34),OAK,"yYZ")
    box(Vector3(0.,.30,0.),Vector3(1.22,.08,.025),OAK,"xXY")
    place(Vector3(7.28,FLOOR+.4325,12.20))
    spun([[0.,.11,CEDAR],[.05,.135,CEDAR],[.06,.142,STRAW],[.09,.15,STRAW],[.10,.150,CEDAR],[.15,.158,CEDAR],[.165,.165,STRAW],[.175,.150,STRAW],[.12,0.,BARK]],9)
    for b in [[Vector3(-.06,.17,.03),RED],[Vector3(.065,.165,.05),SEA],[Vector3(.01,.175,-.065),LINEN]]:oval(b[0],Vector3.ONE*.062,b[1],6,4)
    for s in [[-.10,.10],[.02,.14]]:plank(Vector3(s[0],.15,-.02),Vector3(s[0]+s[1],.36,.05),.008,.008,PINE*1.2)
    cloth(func(u,v):return Vector3(-.13+u*.2,.195-.15*v*v,-.05-.13*v),3,3,RED,0.,1.)
    place(Vector3(6.62,FLOOR+.4325,12.20))
    box(Vector3(0.,.035,0.),Vector3(.36,.07,.28),Color("7fa9a4"),"y",0.)
    box(Vector3(.01,.088,.01),Vector3(.33,.036,.25),Color("93bdb6"),"y",0.)
    # By the door: the father's oilskin, the sou'wester and the boots.
    place(Vector3(2.58,0.,8.60),PI*.5)
    box(Vector3(.03,1.80,.012),Vector3(.72,.09,.024),PINE,"z")
    for x in [-.12,.10,.33]:stud(Vector3(x,1.80,.024),Z,.014,.07,BRASS,5)
    place(Vector3(2.616,.012,8.72),PI*.5)
    oilskin(Color("e2a52f"))
    # The hat hangs on its peg flat to the wall, the crown to the room, and leans on its lower brim.
    frame=Transform3D(Basis(Z,-PI*.5-.09),Vector3(2.624,1.755,8.27))
    var skin=Color("e2a52f")
    var from=vertices.size()
    spun([[-.006,.176,skin*.85],[0.,.178,skin],[.010,.150,skin],[.022,.108,skin],[.030,.103,skin*.72],[.044,.102,skin*.72],[.048,.103,skin],[.085,.094,skin],[.118,.066,skin],[.134,.030,skin],[.137,0.,skin]],12)
    # Sewn of six wedges.
    shaded(from,func(_u,v):return .80 if roundi(v/.03/TAU*12.)%2==0 else 1.04)
    stud(Vector3(0.,.134,0.),U,.012,.010,Color("7b4a32"),6)
    for z in [8.52,8.70]:
        place(Vector3(2.75,FLOOR,z))
        spun([[0.,.05,DARK],[.02,.055,INK],[.20,.052,INK],[.31,.066,LINEN],[.34,.064,LINEN],[.34,.052,DARK],[.25,0.,DARK]],6)
        oval(Vector3(.075,.045,0.),Vector3(.10,.05,.05),INK,6,3)
    # The clock on the wall of the bathroom.
    frame=Transform3D(Basis(X,-PI*.5),Vector3(3.35,1.92,10.45))
    spun([[0.,.15,OAK],[.035,.15,OAK],[.045,.135,OAK],[.045,.125,WHITE],[.036,.120,WHITE],[.036,0.,WHITE]],10)
    plank(Vector3(0.,.040,0.),Vector3(.055,.040,.035),.012,.003,DARK)
    plank(Vector3(0.,.041,0.),Vector3(-.01,.041,.095),.008,.003,DARK)
    frame=Transform3D.IDENTITY

func handle(at,half):
    box(at+Vector3(-.018,0.,0.),Vector3(.014,.016,half*2.),BRASS,"X",4.)

func ring_plate(at):
    var was=frame
    frame=frame*Transform3D(Basis.IDENTITY,at)
    spun([[0.,.135,INK],[.006,.128,INK],[.006,0.,INK]],8,4.)
    frame=was

func flue(at):
    var was=frame
    frame=frame*Transform3D(Basis.IDENTITY,at)
    spun([[.86,.095,DARK],[.885,.09,DARK],[.89,.066,DARK],[1.72,.066,DARK],[1.72,.076,DARK],[1.76,.076,DARK],[1.76,.066,DARK],[3.12,.066,DARK],[3.12,.11,DARK],[3.17,.11,DARK]],7,4.)
    frame=was

func kettle(at):
    var was=frame
    frame=frame*Transform3D(Basis(U,2.3),at)
    spun([[0.,.10,RED],[.02,.115,RED],[.09,.105,RED],[.135,.065,RED],[.142,.055,DARK],[.155,.03,RED],[.165,.012,DARK],[.18,.014,DARK],[.185,0.,DARK]],9,4.)
    turned([[.09,.06,.024,RED],[.15,.11,.016,RED],[.175,.135,.013,RED]],6)
    pipe([Vector2(-.085,.115),Vector2(-.08,.20),Vector2(0.,.235),Vector2(.08,.20),Vector2(.085,.115)],.008,DARK,5)
    frame=was

func saucepan(at):
    var was=frame
    frame=frame*Transform3D(Basis(U,2.7),at)
    spun([[0.,.10,COPPER],[.10,.105,COPPER],[.105,.11,COPPER],[.105,.098,COPPER],[.03,.09,DARK],[.03,0.,DARK]],9,4.)
    box(Vector3(.19,.085,0.),Vector3(.18,.014,.022),DARK,"x",4.)
    frame=was

func log_of(at,radius,i):
    var was=frame
    frame=frame*Transform3D(Basis(Z,i*1.3),at)
    var ring=[]
    for k in 6:ring.append(Vector3(cos(k*TAU/6.),sin(k*TAU/6.),0.)*radius)
    for k in 6:
        var p=ring[k]
        var q=ring[(k+1)%6]
        plane(p-Z*.15,p+Z*.15,q+Z*.15,q-Z*.15,(p+q).normalized(),BARK*[1.,1.15,.9][k%3],1.)
    var first=vertices.size()
    for p in ring:vert(p-Z*.15,-Z,STRAW*[.9,1.,.95][i%3],1.,p.x*3.,p.y*3.)
    for k in range(2,6):tri(first,first+k-1,first+k)
    frame=was

# A plate on its edge, its face to +Z.
func plate_of(at,radius,color):
    var was=frame
    frame=frame*Transform3D(Basis(X,PI*.5-.16),at)
    spun([[.022,radius,color],[.026,radius*.97,color],[.012,radius*.62,WHITE],[.010,0.,WHITE]],10,4.)
    frame=was

func posy_of(at):
    seed(5)
    for i in 5:
        var tip=at+radial(i*2.4)*(.03+.018*i)+U*(.17-.015*i)
        rod(at,tip,.004,.003,Color("739636"),3,0.,false)
        flower(tip,(tip-at).normalized(),.036,[Color("fffbe8"),Color("6f8fd0"),Color("ffcb46")][i%3],6)

# The coat hangs on a peg, the back to the wall. Rows from the neck to the hem: height, half of the width, depth,
# how much lower the sides are and how much lower the front is.
const COAT=[[1.755,.070,.090,0.,.055],[1.735,.130,.115,.035,.045],[1.700,.180,.140,.085,.035],[1.560,.186,.158,.035,0.],[1.360,.174,.163,0.,0.],[1.140,.182,.170,0.,0.],[.920,.212,.183,0.,0.],[.700,.244,.198,0.,0.]]
# The cape over the shoulders and the tops of the sleeves, the same columns.
const CAPE=[[1.760,.074,.094,0.,.055],[1.742,.140,.124,.030,.046],[1.716,.214,.154,.060,.042],[1.650,.272,.172,.075,.024],[1.565,.302,.184,.060,.012]]
# A sleeve from the shoulder under the cape over the elbow to the cuff: the middle and the radius.
const SLEEVE=[[Vector3(.150,1.625,.078),.036],[Vector3(.212,1.560,.080),.054],[Vector3(.246,1.410,.088),.060],[Vector3(.250,1.265,.102),.057],[Vector3(.256,1.130,.132),.056],[Vector3(.272,1.000,.164),.060]]

# A sheet over rows of points with a colour for each point. Rows close together make a step or a seam in it, so nothing lies loose on the cloth.
func web(rows,tint):
    var first=vertices.size()
    var n=rows[0].size()
    for j in rows.size():for i in n:
        var across=rows[j][mini(i+1,n-1)]-rows[j][maxi(i-1,0)]
        var down=rows[mini(j+1,rows.size()-1)][i]-rows[maxi(j-1,0)][i]
        vert(rows[j][i],down.cross(across).normalized(),Color(tint.call(j,i),1.),0.,float(i)/(n-1),float(j)/(rows.size()-1))
        if i and j:
            var k=first+j*n+i
            quad(k-n-1,k-n,k,k-1)

func along(table,v,k):
    var at=clampf(v,0.,1.)*(table.size()-1)
    var i=mini(int(at),table.size()-2)
    return cubic_interpolate(table[i][k],table[i+1][k],table[maxi(i-1,0)][k],table[mini(i+2,table.size()-1)][k],at-i) if table[0][k] is float else \
        table[i][k].cubic_interpolate(table[i+1][k],table[maxi(i-1,0)][k],table[mini(i+2,table.size()-1)][k],at-i)

# The point of a ring, t goes round it from the middle of the front.
func round_at(ring,t,power,out=0.,fold=0.):
    var x=signf(sin(t))*pow(absf(sin(t)),power)
    var front=.5+.5*cos(t)
    return Vector3(x*(ring[1]*(1.+fold)+out),ring[0]-ring[3]*pow(absf(x),1.5)-ring[4]*front*front,.012+front*(ring[2]*(1.+fold)+out))

func folds(t,v):
    return smoothstep(.3,1.,v)*(.65*cos(t*5.+.8)+.35*cos(t*3.-1.1))

func on_coat(t,v,out=0.):
    var p=round_at(range(5).map(func(k):return along(COAT,v,k)),t,.8,out,folds(t,v)*.085)
    return p+Vector3(.01*sin(v*4.),.008*sin(t*3.+1.),0.)*smoothstep(.3,1.,v)

func on_cape(t,w,out=0.):
    var k=mini(int(w),CAPE.size()-2)
    # The front edges run along the strip, they do not part.
    var turn=wrapf(t,-PI,PI)
    if absf(turn)<.4:t=signf(turn)*lerpf(.4,lerpf(.14,.066,w*.25),(.4-absf(turn))/.26)
    # Wide at the back, over the back of the sleeves.
    var power=lerpf(.72,.28,smoothstep(0.,.6,-cos(t)))
    var p=round_at(CAPE[k],t,power).lerp(round_at(CAPE[k+1],t,power),w-k)
    return p+Vector3(sin(t),1.2,cos(t)).normalized()*out

# Darkens what was made since that vertex: the light of a room is too soft to show folds.
func shaded(from,tone):
    for k in range(from,colors.size()):colors[k]=Color(colors[k]*tone.call(uv[k].x,uv[k].y),1.)

func oilskin(skin):
    var trim=Color("7b4a32")
    # The coat with the raised strip over the opening. Its back is never seen.
    var half=[.128,.150,.40,.65,.95,1.25,1.571,1.9,2.3]
    var ts=half.map(func(t):return -t)
    ts.reverse()
    ts+=half
    var vs=[0.,.143,.286,.36,.43,.5,.57,.64,.72,.79,.86,.93,1.]
    web(vs.map(func(v):return ts.map(func(t):return on_coat(t,v if absf(t)<.2 else maxf(v,.2),.016 if absf(t)<.14 else 0.))),func(j,i):
        var t=ts[i]
        var c=skin*(1.+.42*folds(t,vs[j]))*(1.-.22*pow(absf(sin(t)),6.)*(1.-vs[j]*.6))
        if absf(t)<.14:return c*1.02
        return c*(.70 if absf(t)<.2 else 1.)*(.66 if j<4 else .84 if j==4 else 1.))
    # The cape: a seam over the shoulders, a seam along the edge, the edge itself.
    half=[.140,.40,.65,.95,1.25,1.545,1.571,1.597,1.9,2.3,2.8]
    var cs=half+half.map(func(t):return TAU-t)
    cs.sort()
    var ws=[0.,1.,2.,3.,3.74,3.80,3.86,4.]
    var rows=ws.map(func(w):return cs.map(func(t):return on_cape(t,w)))
    rows.append(cs.map(func(t):return on_cape(t,3.98,-.007)))
    web(rows,func(j,i):
        var seam=.72 if absf(absf(sin(cs[i]))-1.)<.0001 or j==5 else 1.
        return skin*1.06*seam*(.60 if j==8 else 1.-.16*exp(-j*1.2))*(1.+.07*cos(cs[i]*9.)*minf(j,4.)*.25))
    # Inside of the neck: the lining and the label at the back.
    var neck=cs+[cs[0]]
    web([neck.map(func(t):return on_cape(t,0.)),neck.map(func(_t):return Vector3(0.,1.67,.045))],func(_j,_i):return trim*.42)
    box(Vector3(0.,1.738,.026),Vector3(.026,.018,.004),LINEN,"z",0.)
    # The collar stands round the neck, folds over and lies on the cape, in front with two points.
    var low=cs.map(func(t):return lerpf(1.30,2.75,pow(.5+.5*cos(t),5.)))
    rows=[cs.map(func(t):return on_cape(t,0.)),
        cs.map(func(t):return on_cape(t,0.)+Vector3(sin(t)*.002,.040-.016*pow(.5+.5*cos(t),3.),cos(t)*.002)),
        cs.map(func(t):return on_cape(t,0.)+Vector3(sin(t)*.016,.038-.016*pow(.5+.5*cos(t),3.),cos(t)*.016)),
        cs.map(func(t):return on_cape(t,1.,.014))]
    for share in [.5,.9,1.]:rows.append(range(cs.size()).map(func(i):return on_cape(cs[i],lerpf(1.,low[i],share),.011)))
    rows.append(range(cs.size()).map(func(i):return on_cape(cs[i],low[i]-.02,.005)))
    web(rows,func(j,_i):return trim*[.62,.95,1.25,1.08,1.,.82,1.05,.55][j])
    # The loop goes round the peg.
    for x in [-.019,.019]:plank(Vector3(x,1.735,.032),Vector3(x*.8,1.806,.024),.010,.004,trim,Z,0.)
    plank(Vector3(-.020,1.808,.024),Vector3(.020,1.808,.024),.010,.004,trim,Z,0.)
    # The clasps on the strip.
    for v in [.30,.45,.60,.75]:
        var p=on_coat(0.,v,.016)+Z*.003
        box(p,Vector3(.052,.016,.008),trim,"z",0.)
        box(p+Vector3(.016,0.,.004),Vector3(.014,.022,.010),BRASS,"z",4.)
    for side in [-1.,1.]:
        # A pocket and its flap over it, on the columns of the coat.
        for part in [[[.72,.724,.79,.856,.86],.007,.95],[[.695,.699,.72,.741,.745],.013,1.06]]:
            var ps=[.40,.42,.65,.93,.95].map(func(t):return side*t)
            ps.sort()
            web(part[0].map(func(v):return ps.map(func(t):return on_coat(t,v,0. if absf(t)==.40 or absf(t)==.95 or v==part[0][0] or v==part[0][4] else part[1]))),func(j,i):
                return skin*part[2]*(1.+.12*folds(ps[i],part[0][j]))*(.62 if i in [0,4] or j in [0,4] else 1.))
        # The sleeve, its rings stand across it. The cuff is a step in the same cloth.
        var steps=[[0.,0.],[.2,0.],[.36,0.],[.48,0.],[.55,0.],[.61,0.],[.67,0.],[.78,0.],[.885,0.],[.89,.006],[1.,.007],[1.,-.004],[.93,-.02]]
        var rings=steps.map(func(step):
            var v=step[0]
            var c=along(SLEEVE,v,0)
            var f=(along(SLEEVE,minf(v+.02,1.),0)-along(SLEEVE,maxf(v-.02,0.),0)).normalized()
            var a=f.cross(Z).normalized()
            var b=a.cross(f)
            # Creases in the bend of the elbow.
            var r=along(SLEEVE,v,1)*(1.+.07*sin(v*34.)*exp(-pow((v-.6)*6.,2.)))+step[1]
            # The seam of the ring is at the back.
            return range(9).map(func(i):
                var q=c+a*side*sin(i*TAU/8.)*r*.80-b*cos(i*TAU/8.)*r
                return Vector3(q.x*side,q.y,q.z)))
        web(rings,func(j,i):
            var v=steps[j][0]
            return skin*(.30 if j>10 else .74 if j==9 else 1.)*(1.-.16*maxf(0.,side*sin(i*TAU/8.)))*(1.+.16*sin(v*34.)*exp(-pow((v-.6)*5.,2.)))*(.72 if j<2 else .86 if j==2 else 1.))

func bath():
    # The tub along the west wall.
    place(Vector3(2.96,FLOOR,11.54))
    var enamel=Color("f6f4ea")
    loft([[.10,.24,.62,SEA],[.30,.32,.75,SEA],[.52,.335,.785,SEA],[.55,.35,.80,WHITE],[.575,.35,.80,WHITE],[.575,.30,.75,enamel],[.50,.285,.73,enamel],[.22,.22,.60,Color("dfe3dc")],[.20,0.,0.,Color("dfe3dc")]],16,3.)
    for x in [-.2,.2]:for z in [-.55,.55]:box(Vector3(x,.06,z),Vector3(.05,.12,.05),BRASS,"yY",4.)
    var was=frame
    frame=frame*Transform3D(Basis(U,PI*.5),Vector3(0.,.575,.775))
    pipe([Vector2(0.,-.05),Vector2(0.,.13),Vector2(.05,.17),Vector2(.12,.15),Vector2(.13,.11)],.014,BRASS,7)
    frame=was
    for x in [-.08,.08]:stud(Vector3(x,.575,.775),U,.022,.06,BRASS,6)
    # A towel over its side.
    cloth(func(u,v):
        var s=v*2.-1.
        return Vector3(.325+.045*signf(s)*minf(1.,absf(s)*5.),.592-maxf(0.,absf(s)-.15)*(.42 if s>0. else .22),-.42+u*.36+.01*sin(v*7.)),4,8,func(_i,j):return CLAY if j in [1,6] else LINEN,0.,1.)
    # The basin on its foot, a shelf over it: a cup with a brush and the soap.
    place(Vector3(3.72,FLOOR,10.76))
    spun([[0.,.13,WHITE],[.03,.12,WHITE],[.06,.075,WHITE],[.62,.065,WHITE]],10,4.)
    loft([[.60,.10,.09,WHITE],[.70,.20,.16,WHITE],[.80,.24,.19,WHITE],[.82,.24,.19,WHITE],[.82,.20,.145,enamel,.015],[.72,.13,.09,Color("dfe3dc"),.015],[.71,0.,0.,Color("dfe3dc"),.015]],14,2.8)
    frame=Transform3D(Basis(U,-PI*.5),Vector3(3.72,FLOOR+.82,10.605))
    pipe([Vector2(0.,0.),Vector2(0.,.10),Vector2(.03,.13),Vector2(.09,.12),Vector2(.10,.09)],.011,BRASS,6)
    place(Vector3(3.72,1.42,10.57))
    box(Vector3(0.,0.,.07),Vector3(.50,.022,.14),PINE,"z")
    for x in [-.19,.19]:plank(Vector3(x,-.12,.01),Vector3(x,-.012,.11),.02,.02,OAK)
    mug(Vector3(-.13,.011,.07),SEA,2.2)
    plank(Vector3(-.13,.03,.07),Vector3(-.105,.20,.05),.011,.008,RED)
    box(Vector3(.10,.026,.07),Vector3(.085,.03,.055),Color("e9c7a8"),"y",0.)
    # The toilet by the south wall, the cistern under the sill.
    place(Vector3(4.55,FLOOR,12.42),PI)
    box(Vector3(0.,.60,.10),Vector3(.40,.33,.17),WHITE,"yz",4.)
    box(Vector3(0.,.78,.10),Vector3(.43,.035,.20),WHITE,"z",4.)
    stud(Vector3(0.,.7975,.10),U,.022,.025,BRASS,6)
    loft([[0.,.12,.16,WHITE,.36],[.05,.11,.15,WHITE,.36],[.20,.10,.14,WHITE,.35],[.36,.18,.235,WHITE,.40],[.40,.185,.24,WHITE,.40]],12,2.3)
    box(Vector3(0.,.32,.15),Vector3(.20,.24,.18),WHITE,"yYzZ",4.)
    loft([[.40,.195,.25,PINE,.40],[.425,.195,.25,PINE,.40],[.432,.17,.22,PINE*1.05,.40],[.432,0.,0.,PINE*1.05,.40]],12,2.3,1.)
    # A towel on the wall and a mat.
    place(Vector3(5.09,0.,11.72),-PI*.5)
    rod(Vector3(-.24,1.30,.06),Vector3(.24,1.30,.06),.009,.009,BRASS,5,4.,false)
    for x in [-.23,.23]:box(Vector3(x,1.30,.03),Vector3(.02,.03,.06),BRASS,"z",4.)
    cloth(func(u,v):return Vector3(-.17+u*.34,1.309-v*.52,.0695+.010*sin(u*TAU*2.)*v),7,5,func(_i,j):return SEA if j in [3] else LINEN,0.,-1.)
    place(Vector3(3.72,FLOOR,11.35))
    cloth(func(u,v):return Vector3((u-.5)*.74,.005+.003*sin(u*17.),(v-.5)*.48),6,4,func(i,j):return LINEN if i in [0,5] or j in [0,3] else SEA,0.,-1.)
    # The lamp over the shelf.
    place(Vector3(3.72,2.12,10.57))
    box(Vector3(0.,.05,.035),Vector3(.03,.03,.07),BRASS,"z",4.)
    globe(Vector3(0.,.03,.10))
    frame=Transform3D.IDENTITY

func globe(at):
    oval(at,Vector3.ONE*.055,LIGHT,8,5,0.,5.)

func _initialize():
    var status=maxi(maxi(cut(),mend()),mend_barn())
    var args=OS.get_cmdline_user_args()
    for what in ROOMS:
        if args and not args.has(what):continue
        tris=0
        start(what,HOUSE)
        frame=Transform3D.IDENTITY
        call(what)
        finish()
        print("%s: %d triangles, %s"%[ROOMS[what],tris,item.mesh.get_aabb()])
        status=maxi(status,ResourceSaver.save(item.mesh,"res://meshes/%s.res"%ROOMS[what],ResourceSaver.FLAG_COMPRESS))
    yard.free()
    quit(status)
