extends "res://tools/yard.gd"
# The hand pump, the water trough and the milk tank of the yard, the pail and its bail, each in one piece: bands and rims grow out of
# the walls, pipes bend and end in flanges. Arguments: which of them to make, all without any.
const FILES={"pump":"hand_pump_and_stone_basin","trough":"water_trough","tank":"cooling_tank","pail":"wash_pail","bail":"pail_bail"}
const IRON=Color("3e8178")
const DARK=Color("37434a")
const GOLD=Color("f7ae49")
const WOOD=Color("955938")
const STEEL=Color("a8bdbc")
const COPPER=Color("c0703a")
const RED=Color("b44c36")
# Everything is put through this on its way into the mesh, so round things can be turned in the XY plane.
var frame=Transform3D.IDENTITY

func vert(p,n,c,kind=0.,s=0.,v=0.,wave=0.):
    super(frame*p,(frame.basis*n).normalized(),c,kind,s,v,wave)

# A frame at a point whose X axis goes out.
func toward(at,out,size=1.):
    return Transform3D(Basis(out,U,out.cross(U)).scaled(Vector3.ONE*size),at)

# A surface round a path in the XY plane. A step is [x, y, radius, color from here on, mode]; two steps at one place make a flat ring.
# Soft bends are shaded smooth, hollows are painted darker and edges lighter. An inner side looks at the path.
func turned(steps,sides,flat=1.,inner=false):
    var way=[]
    var out=[]
    for k in steps.size()-1:
        var d=Vector2(steps[k+1][0]-steps[k][0],steps[k+1][1]-steps[k][1])
        way.append(d.normalized() if d.length()>.0005 else null)
        out.append(Vector2(d.length(),steps[k][2]-steps[k+1][2]).normalized()*(-1. if inner else 1.))
    var tangent=[]
    for k in steps.size():
        var sum=Vector2.ZERO
        for side in [range(k-1,-1,-1),range(k,way.size())]:
            for i in side:if way[i]!=null:
                sum+=way[i]
                break
        tangent.append(Vector3(sum.x,sum.y,0.).normalized())
    var gone=0.
    for k in way.size():
        var color=steps[k][3]
        var mode=steps[k][4] if steps[k].size()>4 else 4.
        var first=vertices.size()
        var long=Vector2(steps[k+1][0]-steps[k][0],steps[k+1][1]-steps[k][1]).length()
        for e in 2:
            var at=steps[k+e]
            var n=out[k]
            var shade=1.
            var other=k-1+2*e
            if other>=0 and other<out.size():
                var turn=(out[other].cross(n))*(1. if e==0 else -1.)
                if out[other].dot(n)>.7:n=(n+out[other]).normalized()
                elif at[2]>.001:shade=.74 if turn<0. else 1.1
            for i in sides+1:
                var t=TAU*i/sides
                var round=Z*cos(t)*flat+tangent[k+e].cross(Z)*sin(t)
                var normal=(Z*cos(t)/flat+tangent[k+e].cross(Z)*sin(t)).normalized()
                vert(Vector3(at[0],at[1],0.)+round*at[2],(normal*n.x+tangent[k+e]*n.y).normalized(),Color(color*shade,1.),mode,(gone+long*e)*.65,t*.03)
        gone+=long
        for i in sides:
            if steps[k][2]>.001:face(first+i,first+i+1,first+sides+1+i)
            if steps[k+1][2]>.001:face(first+i+1,first+sides+2+i,first+sides+1+i)

# Front faces run clockwise.
func face(a,b,c):
    if (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a]).dot(normals[a]+normals[b]+normals[c])>0.:tri(a,c,b)
    else:tri(a,b,c)

# A flat plate with this outline in the XY plane, between two depths.
func plate(outline,near,far,color):
    for z in [near,far]:
        var first=vertices.size()
        for p in outline:vert(Vector3(p.x,p.y,z),Z*signf(z-(near+far)*.5),color,4.)
        for i in range(2,outline.size()):face(first,first+i-1,first+i)
    var middle=Vector2.ZERO
    for p in outline:middle+=p/outline.size()
    for i in outline.size():
        var a=outline[i]
        var b=outline[(i+1)%outline.size()]
        var n=(b-a).orthogonal().normalized()
        n*=signf(n.dot((a+b)*.5-middle))
        var first=vertices.size()
        for p in [Vector3(a.x,a.y,near),Vector3(b.x,b.y,near),Vector3(b.x,b.y,far),Vector3(a.x,a.y,far)]:vert(p,Vector3(n.x,n.y,0.),color*1.06,4.)
        face(first,first+1,first+2)
        face(first,first+2,first+3)

func up(list):return list.map(func(s):return [0.,s[0],s[1],s[2]])

func stud(at,out,wide,high,color,sides=6):
    var was=frame
    frame=frame*toward(at,out)
    turned([[0.,0.,wide,color],[high*.65,0.,wide*.85,color],[high,0.,0.,color]],sides)
    frame=was

func pump():
    # From the flange to the dome over the piston.
    turned(up([[0.,.229,DARK],[.062,.229,DARK],[.084,.212,DARK],[.088,.176,IRON],
        [.118,.158,IRON],[.170,.137,IRON],[.246,.124,GOLD],[.254,.139,GOLD],[.282,.139,GOLD],[.290,.121,IRON],
        [.36,.119,IRON],[.80,.108,IRON],[.862,.107,GOLD],[.869,.121,GOLD],[.891,.121,GOLD],[.898,.107,IRON],
        [1.09,.105,IRON],[1.155,.123,IRON],[1.205,.143,GOLD],[1.212,.157,GOLD],[1.240,.157,GOLD],[1.248,.145,IRON],
        [1.285,.134,IRON],[1.322,.103,IRON],[1.343,.056,DARK],[1.345,.040,DARK],[1.378,.037,DARK],[1.388,.012,DARK]]),16)
    for i in 6:
        var at=radial((i+.5)*TAU/6.)*.195
        rod(at+U*.075,at+U*.103,.016,.014,GOLD,5,4.)
    # The spout grows out of the column.
    turned([[.085,.985,.088,IRON],[.118,.984,.074,IRON],[.150,.982,.058,GOLD],[.156,.982,.066,GOLD],[.176,.981,.066,GOLD],[.182,.980,.051,GOLD],
        [.335,.970,.046,GOLD],[.400,.957,.045,GOLD],[.441,.925,.044,GOLD],[.455,.882,.044,DARK],[.456,.878,.055,DARK],[.458,.856,.055,DARK],[.458,.856,.043,DARK*.45],[.458,.856,0.,DARK*.45]],10)
    # The piston rod hangs on the short end of the lever, the lever turns in a fork on the head.
    turned([[0.,1.38,.012,DARK],[0.,1.474,.012,DARK]],6)
    turned([[.030,1.474,0.,DARK],[.022,1.474,.022,DARK],[-.158,1.476,.029,DARK],[-.30,1.497,.022,DARK],[-.44,1.545,.019,DARK],[-.548,1.596,.018,GOLD],
        [-.552,1.598,.024,GOLD],[-.576,1.609,.025,WOOD,1.],[-.64,1.639,.032,WOOD,1.],[-.70,1.667,.027,WOOD,1.],[-.735,1.683,.034,WOOD,1.],[-.758,1.694,.024,WOOD,1.],[-.765,1.697,0.,WOOD,1.]],8,.72)
    for side in [-1.,1.]:
        plate([Vector2(-.095,1.155),Vector2(-.132,1.155),Vector2(-.180,1.205),Vector2(-.188,1.480),Vector2(-.158,1.510),Vector2(-.128,1.480),Vector2(-.095,1.300)],side*.024,side*.038,DARK)
    rod(Vector3(-.156,1.477,-.052),Vector3(-.156,1.477,.052),.017,.017,GOLD,8,4.)

# A board of the rim from one outer corner to the next, cut at 45 degrees at both ends.
func mitred(a,b,wide,low,high,color):
    var along=(b-a).normalized()
    var inward=U.cross(along)
    var c=b+(inward-along)*wide
    var d=a+(inward+along)*wide
    for side in [[low,-U,.78],[high,U,1.]]:
        var first=vertices.size()
        for p in [a,b,c,d]:vert(p+U*side[0],side[1],color*side[2],1.,(p-a).dot(along)*.61+a.x,(p-a).dot(inward)*1.9)
        face(first,first+1,first+2)
        face(first,first+2,first+3)
    for e in [[a,b,-inward],[d,c,inward]]:
        var first=vertices.size()
        for p in [e[0]+U*low,e[1]+U*low,e[1]+U*high,e[0]+U*high]:vert(p,e[2],color*.91,1.,(p-a).dot(along)*.61+a.x,p.y*1.9)
        face(first,first+1,first+2)
        face(first,first+2,first+3)

# 1.4 by .6 metres, the water stands at .353. No two faces share a plane, or they would flicker.
func trough():
    var teal=Color("38756d")
    plank(Vector3(-.69,.097,0.),Vector3(.69,.097,0.),.58,.19,Color("885133"))
    for side in [-1.,1.]:
        # The boards of the long walls run through, those of the short walls stand between them.
        for y in [.2465,.374]:
            plank(Vector3(-.70,y,side*.26),Vector3(.70,y,side*.26),.08,.123,teal)
            plank(Vector3(side*.655,y,-.225),Vector3(side*.655,y,.225),.074,.123,teal*.97)
        plank(Vector3(-.685,.31,side*.26),Vector3(.685,.31,side*.26),.066,.02,Color("203f43"))
        plank(Vector3(side*.655,.31,-.225),Vector3(side*.655,.31,.225),.058,.02,Color("203f43"))
        for x in [-.51,.51]:
            plank(Vector3(x,.002,side*.302),Vector3(x,.434,side*.302),.05,.018,Color("899a9a"),Z,4.)
            for y in [.10,.247,.374]:stud(Vector3(x,y,side*.310),Z*side,.018,.014,DARK)
    var rim=[Vector3(-.722,0.,-.322),Vector3(-.722,0.,.322),Vector3(.722,0.,.322),Vector3(.722,0.,-.322)]
    for i in 4:mitred(rim[i],rim[(i+1)%4],.118,.434,.462,Color("6eaba0")*[.97,1.,.96,1.01][i])
    plane(Vector3(-.63,.353,-.23),Vector3(-.63,.353,.23),Vector3(.63,.353,.23),Vector3(.63,.353,-.23),U,Color("55a2bc"))
    # Glints: thin strokes with pointed ends.
    seed(31)
    for i in 13:
        var p=Vector3(r(-.52,.52),.3545,r(-.17,.17))
        var long=X*r(.018,.05)
        var first=vertices.size()
        for q in [p-long,p+Z*.0028,p+long,p-Z*.0028]:vert(q,U,Color("8cc6d2"))
        face(first,first+1,first+2)
        face(first,first+2,first+3)

# A ring round the Y axis.
func ring(wide,thick,color,steps,sides):
    var first=vertices.size()
    for i in steps+1:
        for k in sides+1:
            var n=radial(TAU*i/steps)*cos(TAU*k/sides)+U*sin(TAU*k/sides)
            vert(radial(TAU*i/steps)*wide+n*thick,n,color*(1.+.08*n.y),4.)
            if i and k:
                var a=first+i*(sides+1)+k
                face(a-sides-2,a-sides-1,a)
                face(a-sides-2,a,a-1)

# The round badge lies on the curved wall. A step is [radius, height over the wall, color from here on].
func badge(turn,high,wall,steps,sides):
    var at=func(e,rad,h):
        var out=radial(turn+cos(e)*rad/wall)
        return [out*(wall+h)+U*(high+sin(e)*rad),out,(out.cross(U)*-cos(e)+U*sin(e)).normalized()]
    for k in steps.size()-1:
        var first=vertices.size()
        var a=steps[k]
        var b=steps[k+1]
        for i in sides+1:
            for s in [a,b]:
                var p=at.call(TAU*i/sides,s[0],s[1])
                vert(p[0],p[1]*(a[0]-b[0])+p[2]*(b[1]-a[1]),a[2],4.)
        for i in sides:
            face(first+i*2,first+i*2+1,first+i*2+2)
            if b[0]>0.:face(first+i*2+1,first+i*2+3,first+i*2+2)
    for i in 13:
        # A petal is folded along its middle.
        var e=i*TAU/13.
        var points=[at.call(e,.055,.021),at.call(e,.215,.021),at.call(e-.24,.125,.017),at.call(e+.24,.125,.017)]
        for s in 2:
            var first=vertices.size()
            var across=(points[2+s][0]-points[3-s][0]).normalized()
            for p in [points[0],points[1],points[2+s]]:vert(p[0],p[1]+across*.35,CREAM*(1. if s else .93),4.)
            face(first,first+1,first+2)

# A milk can of .84 m with its two handles.
func can():
    turned(up([[0.,.190,STEEL],[.012,.200,IRON],[.018,.211,IRON],[.066,.211,IRON],[.074,.203,STEEL],[.20,.203,STEEL],[.42,.203,STEEL],[.448,.202,DARK],[.453,.209,DARK],[.471,.209,DARK],
        [.476,.200,STEEL],[.515,.186,STEEL],[.555,.160,STEEL],[.585,.145,STEEL],[.655,.143,STEEL],[.672,.150,IRON],[.678,.168,IRON],[.700,.168,IRON],[.706,.158,STEEL],
        [.735,.140,STEEL],[.765,.095,STEEL],[.780,.036,DARK],[.812,.030,WOOD],[.814,.058,WOOD],[.832,.058,WOOD],[.838,.050,WOOD],[.838,0.,WOOD]]),20)
    for side in 2:
        frame=frame*Transform3D(Basis(U,PI*side),Vector3.ZERO)
        turned([[.176,.500,.016,DARK],[.206,.520,.014,DARK],[.226,.556,.014,DARK],[.222,.600,.014,DARK],[.192,.628,.014,DARK],[.138,.636,.016,DARK]],7)

func tank():
    # One turned shell from the bottom to the lid. The bands stand out of it.
    turned(up([[.200,0.,DARK],[.215,.70,DARK],[.250,.872,TEAL],[.256,.904,TEAL],[.396,.904,GOLD],[.402,.912,GOLD],[.414,.912,GOLD],[.420,.886,STEEL],
        [.50,.884,STEEL],[1.24,.884,STEEL],[1.292,.886,GOLD],[1.298,.910,GOLD],[1.310,.910,GOLD],[1.316,.902,TEAL],[1.372,.902,TEAL],[1.378,.886,STEEL],
        [1.39,.886,STEEL],[1.464,.886,STEEL],[1.476,.886,TEAL],[1.482,.904,TEAL],[1.588,.904,TEAL],[1.596,.888,STEEL],[1.624,.876,STEEL],[1.665,.832,STEEL],[1.735,.680,STEEL],[1.800,.500,STEEL],[1.832,.392,STEEL],
        [1.838,.372,TEAL],[1.890,.372,DARK],[1.892,.392,DARK],[1.908,.392,TEAL],[1.912,.388,TEAL],[1.932,.350,TEAL],[1.944,.18,TEAL],[1.946,0.,TEAL]]),40)
    for i in 20:
        var out=radial((i+.5)*TAU/20.)
        stud(out*.903+U*.326,out,.018,.015,GOLD,5)
        stud(out*.903+U*1.535,out,.018,.015,GOLD,5)
    # The handle of the lid.
    turned([[-.13,1.935,.013,DARK],[-.12,1.975,.013,DARK],[-.085,1.995,.013,DARK],[.085,1.995,.013,DARK],[.12,1.975,.013,DARK],[.13,1.935,.013,DARK]],7)
    for a in 4:
        frame=Transform3D(Basis.IDENTITY,radial((a+.5)*TAU/4.)*.76)
        turned(up([[0.,.085,DARK],[.022,.085,DARK],[.030,.058,DARK],[.30,.050,DARK]]),8)
    frame=Transform3D.IDENTITY
    badge(-.841,1.046,.884,[[.268,-.004,BRASS],[.262,.020,BRASS],[.243,.020,BRASS],[.239,.011,TEAL],[.074,.013,BRASS],[.066,.034,BRASS],[.030,.041,BRASS],[0.,.042,BRASS]],32)
    # The tap: a flange on the wall, the valve with its wheel, the spout.
    frame=toward(Vector3.ZERO,-Z)
    turned([[.872,.55,.088,DARK],[.904,.55,.088,DARK],[.905,.55,.054,DARK],[1.055,.55,.054,GOLD],[1.058,.55,.070,GOLD],[1.078,.55,.078,GOLD],[1.128,.55,.078,GOLD],[1.146,.55,.066,GOLD],[1.150,.55,.050,GOLD],
        [1.182,.546,.050,GOLD],[1.212,.530,.050,GOLD],[1.232,.502,.050,GOLD],[1.238,.468,.050,GOLD],[1.238,.440,.050,DARK],[1.238,.436,.060,DARK],[1.238,.416,.060,DARK],[1.238,.416,.047,DARK*.45],[1.238,.416,0.,DARK*.45]],12)
    frame=toward(-Z*1.103,X)
    turned(up([[.60,.044,GOLD],[.636,.040,GOLD],[.642,.018,GOLD],[.690,.018,GOLD],[.690,.034,RED],[.712,.030,RED],[.716,0.,RED]]),8)
    frame=toward(-Z*1.103+U*.700,X)
    ring(.123,.0125,RED,20,7)
    for a in 2:
        frame=toward(-Z*1.103+U*.700,radial(PI*(.25+.5*a)))
        turned([[-.122,0.,.009,RED],[.122,0.,.009,RED]],6)
    # The funnel for the milk of the hand pail, HOPPER in scripts/machines.gd, and its pipe into the tank.
    var hopper=Vector3(.49,1.08,-1.06)
    frame=toward(hopper,-hopper.slide(U).normalized())
    turned([[.296,-.32,.086,COPPER],[.272,-.32,.086,COPPER],[.271,-.32,.047,COPPER],[.085,-.32,.045,COPPER],[.040,-.312,.045,COPPER],[.010,-.286,.045,COPPER],[0.,-.250,.045,COPPER],[0.,-.196,.045,BRASS],
        [0.,-.194,.058,BRASS],[0.,-.166,.058,BRASS],[0.,-.164,.050,STEEL],[0.,-.012,.166,TEAL],[0.,-.010,.176,TEAL],[0.,.004,.183,TEAL],[0.,.012,.176,TEAL],[0.,.014,.160,TEAL]],20)
    turned([[0.,.014,.160,STEEL],[0.,-.160,.044,DARK],[0.,-.160,0.,DARK]],20,1.,true)
    # A glass shows how full it is.
    frame=toward(Vector3.ZERO,-X)
    for y in [.66,1.20]:turned([[.876,y,.040,DARK],[.896,y,.040,DARK],[.897,y,.018,BRASS],[.946,y,.018,BRASS]],8)
    turned([[.946,.625,0.,BRASS],[.946,.625,.026,BRASS],[.946,.690,.026,BRASS],[.946,.690,.020,CREAM],[.946,.95,.020,Color("86aeb4")],[.946,1.170,.020,BRASS],[.946,1.170,.026,BRASS],[.946,1.235,.026,BRASS],[.946,1.235,0.,BRASS]],10)
    for place in [[Vector3(1.19,0.,-.38),1.,.6],[Vector3(1.46,0.,-.97),.85,-.5]]:
        frame=toward(place[0],radial(place[2]),place[1])
        can()
    frame=Transform3D.IDENTITY

# The pail of 12 litres: one wall from the bottom over the rolled rim and down inside, the ears stand in it. scripts/game.gd knows
# the height of the rim, the radius inside and the place of the ears.
func pail():
    turned(up([[0.,0.,DARK],[0.,.150,DARK],[.004,.154,DARK],[.020,.156,DARK],[.024,.1530,IRON],[.068,.1582,IRON],[.071,.1625,IRON],[.083,.1640,IRON],[.087,.1605,IRON],
        [.101,.1620,CREAM],[.107,.1627,IRON],[.308,.1862,DARK],[.316,.1872,IRON],[.322,.1880,CREAM],[.325,.1930,CREAM],[.331,.1955,CREAM],[.340,.1955,CREAM],[.346,.1925,CREAM],[.3475,.187,CREAM]]),32)
    var inside=Color("27514c")
    turned(up([[.3475,.187,CREAM],[.345,.182,CREAM],[.336,.1805,inside],[.030,.1425,inside],[.021,.138,DARK],[.021,0.,DARK]]),32,1.,true)
    for side in 2:
        frame=Transform3D(Basis(U,PI*side),U*.29)
        turned([[.1795,0.,.028,DARK],[.192,0.,.028,DARK],[.1945,0.,.0255,DARK],[.1945,0.,.0085,BRASS],[.2105,0.,.0085,BRASS],[.2105,0.,.0145,BRASS],[.2145,0.,.0145,BRASS],[.2175,0.,.011,BRASS],[.2175,0.,0.,BRASS]],14)
    frame=Transform3D.IDENTITY

# The bail stands upright on the bolts of the ears, which are at 0. Its eyes lie between the ears and the heads of the bolts.
func bail():
    var half=[[.2035,.010],[.2035,.034],[.2015,.066],[.188,.102],[.165,.135],[.135,.165],[.107,.187],[.086,.2015]]
    var steps=half.map(func(p):return [-p[0],p[1],.0055,DARK])
    steps+=[[-.069,.206,.0055,BRASS],[-.069,.206,.0225,BRASS],[-.057,.206,.0225,BRASS],[-.057,.206,.0190,WOOD],[-.03,.206,.0208,WOOD],[.03,.206,.0208,WOOD],
        [.057,.206,.0190,BRASS],[.057,.206,.0225,BRASS],[.069,.206,.0225,BRASS],[.069,.206,.0055,DARK]]
    half.reverse()
    turned(steps+half.map(func(p):return [p[0],p[1],.0055,DARK]),10)
    for side in 2:
        frame=Transform3D(Basis(U,PI*side),Vector3.ZERO)
        turned([[.1970,0.,.0090,DARK],[.1970,0.,.0175,DARK],[.1985,0.,.0190,DARK],[.2085,0.,.0190,DARK],[.2100,0.,.0175,DARK],[.2100,0.,.0090,DARK]],14)
    frame=Transform3D.IDENTITY

func _initialize():
    var status=OK
    var args=OS.get_cmdline_user_args()
    for what in FILES:
        if args and not args.has(what):continue
        tris=0
        start(what)
        call(what)
        finish()
        print("%s: %d triangles, %s"%[what,tris,item.mesh.get_aabb()])
        var err=ResourceSaver.save(item.mesh,"res://meshes/%s.res"%FILES[what],ResourceSaver.FLAG_COMPRESS)
        if err!=OK:status=err
    yard.free()
    quit(status)
