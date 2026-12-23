extends SceneTree
# Art pass for the farmyard. All measurements in metres, +Z faces the road.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const BARK=Color("714131")
const CEDAR=Color("bc7545")
const OAK=Color("865034")
const CREAM=Color("ffe7b9")
const TIN=Color("364454")
const BRASS=Color("dd983e")
const TEAL=Color("32867e")
const FOLIAGE=Color("577d36")
const CLAY=Color("c96744")
const TREE=Vector3(-3.99,0,2.67)
const PUMP=Vector3(-6.7,0,11.5)
const PORCH=Vector3(0,0,9.65)
var yard=Node3D.new()
var mat=load("res://shaders/brush.tres")
var item
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var uv=PackedVector2Array()
var extra=PackedVector2Array()
var indices=PackedInt32Array()
var tris=0
var origin=Vector3.ZERO
var noise=FastNoiseLite.new()

func start(label,p=Vector3.ZERO):
    origin=p
    item=MeshInstance3D.new()
    item.position=p
    item.name=label
    yard.add_child(item,true)
    item.owner=yard
func solid(p,size,rot=Basis.IDENTITY):
    var body=item.get_node_or_null("Body")
    if not body:
        body=StaticBody3D.new()
        body.name="Body"
        item.add_child(body)
        body.owner=yard
    var box=CollisionShape3D.new()
    box.name="Collision"
    body.add_child(box,true)
    box.owner=yard
    box.shape=BoxShape3D.new()
    box.shape.size=size
    box.transform=Transform3D(rot,p-origin)
func finish(shadows=true):
    var ar=[]
    ar.resize(Mesh.ARRAY_MAX)
    ar[Mesh.ARRAY_VERTEX]=vertices
    ar[Mesh.ARRAY_NORMAL]=normals
    ar[Mesh.ARRAY_COLOR]=colors
    ar[Mesh.ARRAY_TEX_UV]=uv
    ar[Mesh.ARRAY_TEX_UV2]=extra
    ar[Mesh.ARRAY_INDEX]=indices
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
    item.mesh=mesh
    item.material_override=load("res://shaders/apple.tres") if item.name in ["September apple","Apple canopy"] else mat
    item.cast_shadow=1 if shadows else 0
    tris+=indices.size()/3
    vertices=PackedVector3Array()
    normals=PackedVector3Array()
    colors=PackedColorArray()
    uv=PackedVector2Array()
    extra=PackedVector2Array()
    indices=PackedInt32Array()
func vert(p,n,c,kind=0.,s=0.,v=0.,wave=0.):
    vertices.append(p-origin)
    normals.append(n)
    colors.append(c)
    uv.append(Vector2(s,v))
    extra.append(Vector2(kind,wave))
func tri(a,b,c):
    indices.append(a)
    indices.append(b)
    indices.append(c)
func quad(a,b,c,d):
    tri(a,b,c)
    tri(a,c,d)
func plane(a,b,c,d,n,tint,mode=0.,wave=0.):
    var i=vertices.size()
    var w=1. if mode==3. else a.distance_to(b)*.61
    var h=1. if mode==3. else a.distance_to(d)*1.9
    var t=0. if mode==3. else fposmod(a.x+a.y+a.z,1.)
    vert(a,n,tint,mode,t,0.,wave)
    vert(b,n,tint,mode,t+w,0.,wave)
    vert(c,n,tint,mode,t+w,h,wave)
    vert(d,n,tint,mode,t,h,wave)
    quad(i,i+1,i+2,i+3)
func plank(a,b,wide,thick,c,top=U,kind=1.):
    var f=(b-a).normalized()
    if abs(f.dot(top))>.985:top=Z
    var s=f.cross(top).normalized()
    var n=s.cross(f)
    var w=s*wide*.5
    var h=n*thick*.5
    plane(a-w+h,b-w+h,b+w+h,a+w+h,n,c,kind)
    plane(a-w-h,b-w-h,b+w-h,a+w-h,-n,c*.78,kind)
    plane(a-w-h,b-w-h,b-w+h,a-w+h,-s,c*.91,kind)
    plane(a+w-h,b+w-h,b+w+h,a+w+h,s,c*.91,kind)
    plane(a-w-h,a+w-h,a+w+h,a-w+h,-f,c*.82,kind)
    plane(b-w-h,b+w-h,b+w+h,b-w+h,f,c*.82,kind)
func radial(t):
    return Vector3(cos(t),0,sin(t))
func r(a,b):
    return randf_range(a,b)
func rod(a,b,ra,rb,c,steps=9,mode=0.,caps=true):
    var dir=(b-a).normalized()
    var vx=dir.cross(Z if abs(dir.y)>.95 else U).normalized()
    var vy=dir.cross(vx)
    var base=vertices.size()
    for i in steps+1:
        var t=i*TAU/steps
        var e=vx*cos(t)+vy*sin(t)
        var n=(e+dir*((ra-rb)/maxf(.001,a.distance_to(b)))).normalized()
        vert(a+ra*e,n,c*.9,mode,0,t*ra)
        vert(b+rb*e,n,c,mode,a.distance_to(b)*.65,t*ra)
        var j=base+2*i
        if i:quad(j-2,j,j+1,j-1)
    if caps:
        for k in 2:
            var idx=vertices.size()
            for i in steps:
                vert(vertices[base+i*2+k]+origin,dir if k else -dir,c if k else c*.8,mode)
                if i>=2:tri(idx,idx+i-1,idx+i)
func cable(path,radius,c,sides=7):
    for k in range(1,path.size()):
        rod(path[k-1],path[k],radius,radius,c,sides,0.,false)
func hoop(p,a,b,thick,c,count=22):
    var pts=[]
    for i in count+1:
        var t=i*TAU/count
        pts.append(p+a*cos(t)+b*sin(t))
    cable(pts,thick,c,6)
func oval(p,size,c,steps=9,rows=6,rough=0.,kind=0.):
    var i=vertices.size()
    for k in rows+1:
        var t=PI*(float(k)/rows-.5)
        for j in steps:
            var e=radial(j*TAU/steps+k*.18)*cos(t)+U*sin(t)
            var swell=1.+rough*noise.get_noise_3dv(p*7.+e*2.5)
            var n=(e/size).normalized()
            vert(p+size*e*swell,n,c*(.864+.164*e.y),kind)
            if k:
                var a=i+k*steps+j
                var b=i+k*steps+(j+1)%steps
                strip(a,b,steps,k,rows)
# One band of a round shape. The rows at the poles need a single triangle per side.
func strip(a,b,row,k,rows):
    if k<rows:tri(a-row,b,a)
    if k>1:tri(a-row,b-row,b)
func leaf(a,b,w,c,face=U,flutter=.005):
    var dir=(b-a).normalized()
    if abs(dir.dot(face))>.997:face=X
    var s=dir.cross(face).normalized()
    var n=s.cross(dir)
    var p=a.lerp(b,.46)+n*w*.29
    var i=vertices.size()
    vert(a,n,c*.62)
    vert(p-s*w,(n-s*.37).normalized(),c*.91,2,0,0,flutter)
    vert(p+n*w*.21,n,c*1.15,2,0,0,flutter)
    vert(p+s*w,(n+s*.38).normalized(),c*.85,2,0,0,flutter)
    vert(b,n,c,2,0,0,flutter*1.35)
    tri(i,i+1,i+2)
    tri(i,i+2,i+3)
    tri(i+2,i+1,i+4)
    tri(i+2,i+4,i+3)
func flower(p,n,size,c,petals=7,middle=Color("efa42a"),layers=1):
    n=n.normalized()
    var u=n.cross(X if abs(n.y)>.95 else U).normalized()
    var v=u.cross(n)
    for k in layers:
        for j in petals:
            var t=j*TAU/petals+.29*k
            var dir=u*cos(t)+v*sin(t)
            var w=(u*sin(t)-v*cos(t))*size*(2.53/petals)
            var tip=p+dir*size*r(.87,1.08)*(1.-k*.23)+n*size*(.24+.21*k)
            var mid=p.lerp(tip,.69)-n*size*.09
            plane(p,mid-w,tip,mid+w,(n-dir*.23).normalized(),c*r(.9,1.18),2.,.004)
    # A heart a centimetre wide needs eight faces, not fifty.
    var fine=size>.05
    oval(p+n*size*.215,Vector3.ONE*size*(.287 if petals<12 else .43),middle,6 if fine else 4,3 if fine else 2)
func apple(p,size):
    var tint=[Color("ce3920"),Color("f16522"),Color("dc3523"),Color("eda02f")].pick_random()
    # Paint each lobe from a shaded calyx to a gold blush at the shoulders.
    var base=vertices.size()
    var sun=radial(p.x*3.1+p.z)
    for j in 9:
        var angle=PI*j/8.
        var h=-cos(angle)
        for k in 12:
            var t=TAU*k/12.
            var dir=radial(t)
            var width=sin(angle)*(.957+.096*h+.039*sin(t*5.))
            var v=h*.974-.257*pow(maxf(0.,h),15.)+.103*pow(maxf(0.,-h),13.)
            var n=(dir*(sin(angle)+.19)+U*(h-.99*pow(maxf(0.,h),16.))).normalized()
            var c=tint.lerp(Color("ffb838"),pow(maxf(0.,dir.dot(sun)),3.)*.54+.095*sin(t*8.+angle))
            vert(p+(dir*width+U*v)*size,n,c*(.94+.2*h))
            if j:
                var a=base+12*j+k
                var b=base+12*j+(k+1)%12
                strip(a,b,12,j,8)
    var stem=p+(U*1.35+sun*.153)*size
    rod(p+U*size*.68,stem,.004,.002,BARK,4,0.,false)
    leaf(stem-U*.012,stem+radial(r(0,TAU))*size*1.35,size*.36,Color("81a036"))
# Parallel-transport the section along a cubic centre line. Keep a separate UV seam
# and use neighbouring sections for continuous normals even across the bends.
func branch(path,widths):
    var main=widths[0]>.35
    var sides=36 if main else 16 if widths[0]>.09 else 8
    var spacing=.055 if main else .11 if widths[0]>.09 else .17
    var points=[]
    var radii=[]
    for i in range(path.size()-1):
        var count=maxi(3,ceili(path[i].distance_to(path[i+1])/spacing))
        var pre=maxi(0,i-1)
        var post=mini(path.size()-1,i+2)
        for j in count:
            var t=float(j)/count
            points.append(path[i].cubic_interpolate(path[i+1],path[pre],path[post],t))
            radii.append(cubic_interpolate(widths[i],widths[i+1],widths[pre],widths[post],t))
    points.append(path.back())
    radii.append(widths.back())
    var v=Z if absf((points[1]-points[0]).normalized().z)<.88 else X
    var rings=[]
    var lengths=[0.]
    var offset=path[-1].x*.315+path[-1].z*.72
    for k in points.size():
        if k:lengths.append(lengths.back()+points[k].distance_to(points[k-1]))
        var tangent=(points[mini(k+1,points.size()-1)]-points[maxi(0,k-1)]).normalized()
        var u=tangent.cross(v).normalized()
        v=u.cross(tangent)
        var s=lengths[k]
        var ring=PackedVector3Array()
        for j in sides:
            var a=TAU*j/sides+.076*sin(s*3.+offset)
            var direction=u*cos(a)+v*sin(a)
            var flare=pow(.5+.5*cos(9.*a+.76*sin(a*3.)),3.)*exp(-s*3.5)
            var rib=.048*cos(a*6.+s*1.81)+.028*sin(a*11.-s*2.6)
            var undulation=.041*noise.get_noise_3dv(points[k]*3.3+direction*2.7)
            var swell=0.
            if main:
                # A healed pruning wound and a second smaller knot on the road side.
                for wound in [Vector3(3.82,1.22,.094),Vector3(1.05,.834,.061)]:
                    var arc=wrapf(a-wound.x,-PI,PI)*radii[k]
                    var h=(s-wound.y)*.716
                    var dist=Vector2(arc,h).length()/wound.z
                    swell+=.026*exp(-13.*pow(dist-.86,2.))-.021*exp(-dist*dist*4.)
                rib+=.016*sin(19.*a+s*4.3)
            var width=radii[k]*(1.+rib+undulation+flare*.27)+swell
            ring.append(points[k]+direction*width)
        rings.append(ring)
    var start_index=vertices.size()
    for k in points.size():
        for j in sides+1:
            var l=j%sides
            var pos=rings[k][l]
            var axial=rings[mini(k+1,points.size()-1)][l]-rings[maxi(0,k-1)][l]
            var around=rings[k][(l+1)%sides]-rings[k][(l+sides-1)%sides]
            var normal=axial.cross(around).normalized()
            if normal.dot(pos-points[k])<0:normal=-normal
            var tint=Color("835035")*(.91+.06*cos(l*TAU/sides*7.+lengths[k]*2.)+.094*noise.get_noise_3dv(pos*4.))
            vert(pos,normal,tint,1.,lengths[k]*.4+offset,float(j)/sides)
            if j and k:
                var i=start_index+k*(sides+1)+j
                quad(i-sides-2,i-1,i,i-sides-1)
func crown(center,size,tint):
    oval(center,Vector3(.754,.521,.751)*size,tint*.92,12,8,.47)
    for i in 174:
        var a=i*2.39996
        var h=r(-.92,1.)
        var n=radial(a)*sqrt(1.-h*h)+U*h
        var p=center+n*Vector3(.97,.68,.97)*size*r(.71,1.09)
        var u=radial(a+PI*.5)*r(.13,.32)*size
        var v=(n+U*.252).normalized().cross(u)*r(.94,1.19)
        var c=tint.lerp(Color("c8d853"),clampf(.25+n.y*.58,0.,.86))*r(.84,1.11)
        plane(p-u-v,p+u-v,p+u+v,p-u+v,(n+U*.54).normalized(),c,3.,r(.014,.052))
        if i%3==0:
            var d=(n-U*.38).normalized()
            for j in 3:
                leaf(p,p+d*r(.084,.193)+radial(j*2.4)*.104,r(.034,.059),c,U,.019)
func fruiting_tip(base,tip):
    var direction=(tip-base).normalized()
    var q=base.lerp(tip,.524)+U*.055
    rod(base,q,.018,.011,BARK,5,0.,false)
    rod(q,tip,.011,.004,OAK,4,0.,false)
    for j in 6:
        var a=q.lerp(tip,j/5.)
        var d=radial(j*2.43+tip.y)*r(.08,.225)+U*r(-.126,.082)
        var b=a+d+direction*.047
        var colour=Color("4e832e").lerp(Color("aed34a"),r(.05,.96))
        leaf(a,b,r(.035,.059),colour,U,.021)
        rod(a,a.lerp(b,.7)+U*.021,.003,.0008,colour*1.23,3,0.,false)

func old_tree():
    start("September apple",TREE)
    var fork=TREE+Vector3(-.22,1.53,-.062)
    branch([TREE-U*.08,TREE+U*.17,TREE+Vector3(.072,.61,0),TREE+Vector3(-.071,1.11,.05),fork,TREE+Vector3(-.03,1.92,-.08),TREE+Vector3(.02,2.74,-.21),TREE+Vector3(.51,3.77,-.31)],[.455,.287,.224,.223,.242,.178,.106,.063])
    solid(TREE+U*.84,Vector3(.42,1.68,.41))
    for j in 9:
        var d=radial(j*2.395)
        var knee=TREE+d*.194+U*(.281+.121*cos(j*4.))
        branch([TREE+U*.51,knee,TREE+d*.352+U*.073,TREE+d*r(.54,.83)-U*.038],[.108,.115,.086,.025])
    var clusters=[]
    seed(1598)
    for k in 8:
        var d=radial(k*2.4+.28)
        var s=d.cross(U)
        var top=fork+U*r(1.51,2.39)+d*r(1.32,2.21)+s*r(-.32,.32)
        var joint=fork+U*r(.35,.87)+d*r(.48,.76)
        var bend=joint.lerp(top,.61)-U*.153+s*.244
        var collar=fork.lerp(TREE+Vector3(-.03,1.92,-.08),k*.111)
        var elbow=collar.lerp(joint,.49)-U*.042
        branch([collar,elbow,joint,bend,top],[.153,.128,.106,.061,.021])
        var tip=top+s*r(.66,1.32)-d*.25+U*r(-.19,.36)
        branch([joint.lerp(bend,.68),tip.lerp(bend,.49)+U*.1,tip],[.063,.041,.012])
        clusters.append([top,r(.779,1.11)])
        clusters.append([tip,r(.59,.87)])
        for t in 5:
            var point=tip if t%2 else top
            var base=point.lerp(bend,r(.127,.33))
            var aim=point+radial(t*2.4)*r(.256,.612)-U*r(.318,.641)
            fruiting_tip(base,aim)
            fruiting_tip(aim.lerp(base,.41),aim+s*r(-.39,.39)+d*.193)
        for l in 3:
            var low=top+radial(l*2.2)*.61-U*r(.607,.917)
            if low.y>2.04:
                var twig=low.lerp(top,.194)+U*.048
                rod(twig,top,.01,.018,BARK,6)
                rod(low,twig,.004,.009,BARK,6)
                for j in 7:
                    leaf(twig,twig+radial(2.4*j)*.181+U*.051*sin(j),.054,Color("799837"))
                for f in 5:
                    leaf(low+U*.077,low+radial(f*2.4)*r(.126,.219)+U*r(0,.13),.047,Color("70942f"))
                apple(low,r(.064,.083))
                fruiting_tip(twig,twig+s*.177+d*.22-U*.074)
    finish()
    start("Apple canopy",TREE+3*U)
    for k in 6:
        clusters.append([TREE+U*r(4.04,4.92)+radial(k*2.4)*r(.39,1.26),r(.91,1.27)])
    for cluster in clusters:
        crown(cluster[0],cluster[1],[Color("628435"),Color("688b2c"),Color("507e38"),Color("597f2c")].pick_random())
    finish()

func basket(p,scale_factor=1.,fruit=true):
    var s=scale_factor
    rod(p,p+U*.225*s,.152*s,.208*s,Color("ab6732"),21)
    for j in 11:
        var v=j*.021*s
        hoop(p+v*U,X*(.151*s+v*.25),Z*(.151*s+v*.25),s*.0115,Color("dda254")*r(.88,1.1),22)
    for j in 19:
        var d=radial(j*TAU/19)
        rod(p+d*.149*s,p+(d*.207+U*.232)*s,.012*s,.012*s,CEDAR,6)
    var path=[]
    for i in 19:
        var t=PI*i/18.
        path.append(p+(X*.201*cos(t)+U*(.206+.28*sin(t)))*s)
    cable(path,s*.016,Color("a46335"))
    if fruit:
        for j in 9:
            apple(p+(U*(.225+r(-.01,.033))+radial(j*2.4)*.139)*s,.057*s)
        apple(p+U*.306*s,.074*s)

func bench():
    var p=TREE+Vector3(-.164,0,.696)
    start("Reading bench",p)
    for side in [-1,1]:
        var q=p+X*.634*side
        plank(q+Z*.204-U*.026,q+Z*.163+U*.616,.07,.073,TEAL)
        plank(q-Z*.159-U*.02,q-Z*.277+U*.91,.076,.076,TEAL)
        for y in [.371,.617]:
            plank(q-Z*(.26 if y>.5 else .204)+U*y,q+Z*.242+U*y,.082,.059,TEAL*1.14)
        plank(q+U*.401,q-X*side*.254+U*.148,.03,.047,TEAL,Z)
    plank(p-X*.683+U*.148,p+X*.683+U*.148,.055,.089,TEAL)
    for k in 7:
        var mid=p+U*.428+Z*(k*.106-.149) if k<4 else p+Vector3(0,.55+(k-4)*.132,-.17-(k-4)*.018)
        plank(mid-X*.816,mid+X*.816,.098 if k<4 else .121,.045,Color("df9854")*r(.9,1.05) if k<4 else TEAL*r(1.13,1.32),U if k<4 else Z+U*.132)
        for side in [-1,1]:
            oval(mid+X*side*.634+(.022*U if k<4 else .022*Z),.009*Vector3.ONE,BRASS,6,4)
    solid(p+U*.3,Vector3(1.51,.59,.47))
    var book=p+.485*X+U*.46
    var dir=radial(-.31)
    for y in [0,.044]:
        plank(book+U*y-dir*.126,book+U*y+dir*.126,.18,.012,Color("a63320"))
    plank(book+U*.021-dir*.12,book+U*.021+dir*.12,.168,.037,CREAM)
    plank(book+U*.051-dir*.095,book+U*.051+dir*.09,.006,.002,BRASS)
    var cup=p+Vector3(.275,.451,.083)
    rod(cup,cup+U*.116,.047,.053,CREAM,14)
    hoop(cup+U*.061-X*.058,X*.037,U*.039,.009,CREAM)
    hoop(cup+U*.117,X*.052,Z*.052,.006,Color("386e85"))
    rod(cup+U*.116,cup+U*.118,.046,.046,BARK,14)
    finish()
    start("Windfalls",p)
    basket(p+Vector3(-.403,.459,.059),.74)
    for a in [Vector3(.83,.057,.06),Vector3(.9,.049,.217),Vector3(-.63,.065,-.44),Vector3(.61,.068,-1.1),Vector3(-1.11,.058,.071)]:
        apple(p+a,.063)
    finish()

func rosette(p,h,tint):
    for i in 11:
        var d=radial(i*2.4)
        leaf(p,p+(d*r(.55,1.18)+U*r(.4,1.38))*h,h*r(.113,.232),tint*r(.74,1.25),U,.009)
func posy(p,h,c,amount):
    rosette(p,h*.61,Color("588430"))
    for i in amount:
        var tip=p+h*(U*r(.68,1.43)+radial(i*2.4)*r(.12,.64))
        rod(p,tip,.006,.003,Color("739636"),4,0.,false)
        flower(tip,(tip-p).normalized(),r(.036,.058),c,7)
# The numbers of one sunflower. There are as many as the first simple flowers took, so the rest of the yard stays where it is.
var luck=[]
func pick(i,a,b):
    return lerpf(a,b,luck[i%luck.size()])
# A tall plant gives way to the wind as a whole.
func sway(p):
    return .007*p.y*p.y
# A bent sheet out of rows of points, shaded smooth, with its light side to face. Rows may end in one point.
func sheet(rows,tints,face,flutter=0.,mode=2.):
    var n=rows[0].size()
    for i in rows.size():
        for j in n:
            var along=rows[mini(i+1,rows.size()-1)][j]-rows[maxi(i-1,0)][j]
            var row=rows[i] if rows[i][0]!=rows[i][n-1] else rows[i-1 if i else 1]
            var normal=along.cross(row[mini(j+1,n-1)]-row[maxi(j-1,0)]).normalized()
            vert(rows[i][j],normal if normal.dot(face)>0. else -normal,tints[i][j],mode,0.,0.,sway(rows[i][j])+flutter*i/(rows.size()-1))
            var k=vertices.size()-1
            if i and j and rows[i-1][j]!=rows[i-1][j-1]:tri(k-n-1,k-n,k)
            if i and j and rows[i][j]!=rows[i][j-1]:tri(k-n-1,k,k-1)
# A round stalk along a path.
func stalk(path,radii,c,sides=7):
    var side=X
    var base=vertices.size()
    for k in path.size():
        var dir=(path[mini(k+1,path.size()-1)]-path[maxi(0,k-1)]).normalized()
        side=(side-dir*side.dot(dir)).normalized()
        for j in sides:
            var n=side.rotated(dir,j*TAU/sides)
            vert(path[k]+n*radii[k],n,c*(.8+.3*k/path.size()),0.,0.,0.,sway(path[k]))
            var i=base+k*sides
            if k:quad(i+j-sides,i+(j+1)%sides-sides,i+(j+1)%sides,i+j)
# A surface turned round the axis n through p. A ring is [height, radius, color].
func dish(p,n,u,rings,sides):
    var v=n.cross(u)
    var base=vertices.size()
    for k in rings.size():
        var slope=Vector2(rings[mini(k+1,rings.size()-1)][0]-rings[maxi(0,k-1)][0],rings[mini(k+1,rings.size()-1)][1]-rings[maxi(0,k-1)][1])
        for j in sides:
            var d=u*cos(j*TAU/sides)+v*sin(j*TAU/sides)
            var at=p+n*rings[k][0]+d*rings[k][1]
            vert(at,(d*slope.x-n*slope.y).normalized(),rings[k][2],0.,0.,0.,sway(at))
            var i=base+k*sides
            # Only the last ring may be a point, the first one is open.
            if k:strip(i+j,i+(j+1)%sides,sides,k+1,rings.size() if rings.back()[1]==0. else rings.size()+1)
# A broad leaf with a heart shaped foot on its own stalk.
func broadleaf(q,d,long,rise,c,i):
    var s=d.cross(U)
    var foot=q+d*(.03+long*.22)+U*(.02+long*.16)
    stalk([q,q.lerp(foot,.5)+U*.012,foot],[.006,.0045,.0035],c*1.25,4)
    var rows=[]
    var tints=[]
    var rib=[]
    for k in 6:
        var t=[0.,.10,.32,.6,.84,1.][k]
        var w=[.10,.37,.46,.33,.14,0.][k]*long
        var mid=foot+d*long*t+U*long*(rise*t-.62*t*t)
        var row=[]
        var tint=[]
        for x in [-1.,-.5,0.,.5,1.]:
            var ripple=.035*long*x*x*sin(k*2.3+x*1.7+i) if k<5 else 0.
            row.append(mid+s*w*x-d*long*[.02,.11,.05,0.,0.,0.][k]*absf(x)+U*(w*(.42*absf(x)-.46*x*x)+ripple))
            tint.append(c*(1.16-.30*absf(x))*(.80+.28*t)*(1.05 if k%2 else .95))
        rows.append(row)
        tints.append(tint)
        rib.append([mid+U*.004-s*long*.016*(1.-t*.8),mid+U*.004+s*long*.016*(1.-t*.8)])
    sheet(rows,tints,U,.010)
    sheet(rib,rib.map(func(_a):return [Color("b9c877"),Color("a4b967")]),U,.010)
# The head: a domed disc with its seeds in spirals, two rows of ray petals, and green bracts on the back.
func sunhead(p,n,size):
    var u=n.cross(U).normalized()
    var v=n.cross(u)
    var hill=func(q):return size*(.045+.17*sqrt(maxf(0.,1.-q*q))-.09*exp(-q*q*9.))
    var rings=[]
    for q in [1.,.93,.78,.56,.3,0.]:rings.append([hill.call(q),q*size*.45,Color("33180f").lerp(Color("7d6a2c"),smoothstep(.62,.05,q))])
    dish(p,n,u,rings,18)
    for i in 78:
        var q=sqrt((i+.6)/78.)*.96
        var d=u*cos(i*2.39996)+v*sin(i*2.39996)
        var at=p+d*q*size*.45+n*hill.call(q)
        var up=(n+d*q*.8).normalized()
        var side=up.cross(d).normalized()
        var c=Color("d98a24") if q>.80 else Color("6b3a1b").lerp(Color("b5a548"),smoothstep(.5,.18,q))
        var k=vertices.size()
        var wide=size*.030*(.7+.5*q)
        for e in 3:
            var out=d.rotated(up,e*TAU/3.) if absf(d.dot(up))<.2 else (side.rotated(up,e*TAU/3.))
            vert(at+out*wide-up*size*.006,(out+up*.4).normalized(),c*.62,0.,0.,0.,sway(at))
        vert(at+up*size*(.040+.018*q),up,c*1.12,0.,0.,0.,sway(at))
        for e in 3:tri(k+e,k+(e+1)%3,k+3)
    for layer in 2:
        var count=17 if layer else 16
        for j in count:
            var m=33+layer*36+j*2
            var angle=(j+.5*layer+pick(m,-.16,.16))*TAU/count
            var d=u*cos(angle)+v*sin(angle)
            var s=n.cross(d)
            var long=size*(pick(m+1,.60,.74)+.06*layer)
            var curl=pick(m+7,-.22,.30)
            var turn=pick(m+13,-.25,.25)
            var rows=[]
            var tints=[]
            var gold=pick(m+5,.93,1.07)*(1.-.13*layer)
            for k in 4:
                var t=[0.,.32,.7,1.][k]
                var w=size*.118*[.5,1.,.80,0.][k]
                var mid=p+d*(size*.40+long*t)+n*size*(.05-.055*layer+.20*t-(.20+curl)*t*t)
                var over=(s+n*turn*t).normalized()
                rows.append([mid-over*w+n*w*.38,mid,mid+over*w+n*w*.38])
                var c=[Color("f39315"),Color("ffb820"),Color("ffc82e"),Color("ffd850")][k]*gold
                tints.append([c,c*.93,c*.98])
            # Mode 6 is lighter in the shade, as petals let the light through.
            sheet(rows,tints,n,.004,6.)
    dish(p,n,u,[[-size*.30,size*.05,Color("6f8c3a")],[-size*.19,size*.24,Color("67853a")],[-size*.08,size*.41,Color("5b7a34")],[size*.02,size*.46,Color("4b6a2c")]],12)
    for j in 15:
        var angle=(j+pick(j,-.2,.2))*TAU/15
        var d=u*cos(angle)+v*sin(angle)
        var s=n.cross(d)*size
        var foot=p+d*size*.36-n*size*.10
        var long=size*pick(j+20,.34,.48)
        var back=pick(j+50,.02,.22)
        var c=Color("6d8f39")*pick(j+70,.88,1.15)
        sheet([[foot-s*.075,foot-n*size*.02,foot+s*.075],[foot+d*long*.5-s*.07,foot+d*long*.5-n*size*.03,foot+d*long*.5+s*.07],
            [foot+d*long-n*long*back,foot+d*long-n*long*back,foot+d*long-n*long*back]],[[c*.8,c*.8,c*.8],[c,c*.9,c],[c*1.2,c*1.2,c*1.2]],-n,.003)
func sunflowers(p,count):
    for j in count:
        luck=range(107).map(func(_i):return r(0.,1.))
        var base=p+radial(2.4*j)*pick(0,.08,.46)
        var ahead=radial(pick(1,-2.96,.22))
        var tip=base+U*pick(2,.96,1.86)+ahead*.16
        var n=(ahead+U*pick(33,-.26,.41)).normalized()
        var size=pick(34,.13,.196)
        # The stem goes up and bends over behind the head.
        var end=tip-n*size*.24
        var bow=radial(pick(40,0.,TAU))*.05
        var path=[]
        var radii=[]
        for k in 10:
            var t=[0.,.18,.36,.52,.66,.77,.86,.93,.97,1.][k]
            path.append(base.bezier_interpolate(base.lerp(tip,.42)-ahead*.05+bow,end-n*.17-U*.03,end,t))
            radii.append(lerpf(.017,.011,t)+.007*smoothstep(.93,1.,t))
        stalk(path,radii,Color("718f3c"),8)
        for i in 8:
            var h=.14+i*.078
            var q=base.bezier_interpolate(base.lerp(tip,.42)-ahead*.05+bow,end-n*.17-U*.03,end,h)
            broadleaf(q,radial(i*2.4+pick(3+i*3,-.3,.3)),lerpf(.29,.10,h)*pick(4+i*3,.82,1.18),pick(5+i*3,.18,.62),FOLIAGE*pick(5+i*3,1.0,1.28),i)
        sunhead(tip,n,size)
    for i in 6:
        rosette(p+radial(i)*r(.17,.49),r(.21,.47),Color("729232"))

func garden():
    start("Woodland border",TREE)
    for i in 40:
        var p=TREE+radial(i*2.4)*r(.29,1.04)
        if p.z>TREE.z+.32: continue
        if i%3==0:
            oval(p,Vector3(.214,.176,.201)*r(.68,1.32),Color("908473"),7,4,.24)
        elif i%3==0:
            posy(p,r(.18,.38),[Color("9e8aee"),CREAM,Color("f4905c")].pick_random(),6)
        else:rosette(p,r(.16,.407),FOLIAGE)
    finish()
    start("Sun border",PUMP)
    for p in [Vector3(-13.38,0,11.37),Vector3(-3.71,0,11.51),Vector3(-16.21,0,3.42),Vector3(-16.24,0,-1.87),Vector3(-.06,0,11.37)]:
        var first=vertices.size()
        sunflowers(p,5)
        for j in 7:
            posy(p+radial(j)*.518,r(.24,.55),[CREAM,Color("ba87d8"),Color("ef6753")].pick_random(),4)
        # The narrow planting gap between the trough and the rear wheel.
        if p.x> -4. and p.x< -3.:
            for i in range(first,vertices.size()):
                var offset=vertices[i]+origin-p
                vertices[i]=p-origin+offset*Vector3(.538,1.,.81)
                normals[i]=(normals[i]/Vector3(.538,1.,.81)).normalized()
    finish()

func flag(p,w,l,a,high):
    var dx=radial(a)*w
    var dz=radial(a+1.5708)*l
    var pts=[]
    var c=[Color("c89970"),Color("d9b189"),Color("afa093"),Color("dfbd92"),Color("b29177"),Color("afa096")].pick_random()
    var center=p+U*high
    for j in 8:
        var t=TAU*(j+r(-.185,.185))/8.
        var v=dx*clampf(cos(t)*1.24,-1.,1.)+dz*clampf(sin(t)*1.24,-1.,1.)
        pts.append(center+v*r(.73,1.05)-U*r(.001,.008))
    for j in 8:
        var v=pts[j]
        var b=pts[(j+1)%8]
        var n=((b+v)*.5-center).normalized()
        var i=vertices.size()
        vert(center,U,c*1.024)
        vert(v,U,c)
        vert(b,U,c)
        tri(i,i+1,i+2)
        var step=n*minf(w*.12,.019)-U*.016
        plane(v,b,b+step,v+step,(n+U).normalized(),c*.92)
        plane(v+step,b+step,b+step-U*.09,v+step-U*.09,n,c*.63)

func paths():
    start("Stepping stones",PORCH)
    for i in 12:
        var z=4.571-i*.484
        var x=-.66+.42*cos((z+7.5)*.56)-maxf(0.,z-3.45)*.53
        var p=Vector3(x,0,z)
        var side=1 if i%2 else -1
        flag(p+X*side*.064,r(.246,.333),r(.172,.234),r(-.26,.25),r(.021,.038))
        if i%3!=1:
            flag(p-X*side*.391+Z*.058,r(.101,.146),r(.107,.182),r(-.4,.5),.023)
    for j in 8:
        var x=-1.68-j*.515
        var z=4.65+.33*sin((x-1.5)*.72)
        flag(Vector3(x,0,z+r(-.076,.076)),.229,r(.22,.332),r(-.19,.22),r(.024,.039))
    for j in 3:
        var rad=.289+.223*j
        var n=8+j*6
        for i in n:
            if j==2 and randf()<.314:continue
            var a=TAU*(i+j*.27)/n
            flag(PUMP+radial(a)*rad,r(.084,.116),r(.081,.113),a,r(.014,.033))
    for i in 138:
        var z=r(-.85,4.39)
        var x=-.66+.42*cos((z+7.5)*.56)-maxf(0.,z-3.45)*.53
        if i%2:x=-5.73+.49*sin((z+7.5)*.54)
        var p=Vector3(x+(1 if randf()>.5 else -1)*r(.42,.67),0,z)
        if i%6:flag(p,r(.012,.063),r(.016,.046),r(0,PI),r(.006,.021))
        else:rosette(p,r(.046,.116),Color("8caa36"))
    for i in 10:
        var z=5.064+i*.49
        var x=lerpf(-1.04,-.97,(z-5.064)/4.41)+.428*sin((z-5.)*.7)
        flag(Vector3(x,0,z),r(.217,.312),.203,r(-.26,.26),r(.022,.034))
    finish(false)

func rambler(path,density):
    cable(path,.014,Color("624831"),6)
    for i in range(1,path.size()):
        var p=path[i]
        for j in density:
            var t=j*2.4+i
            var a=p.lerp(path[i-1],randf())
            var d=Vector3(r(-.8,.08),cos(t),sin(t))
            var b=a+d*r(.083,.228)
            rod(a,b,.005,.003,FOLIAGE,4,0.,false)
            for k in 4:
                var f=j+k*2.4
                var tip=b+Vector3(r(-.08,.012),cos(f),sin(f))*r(.078,.164)
                leaf(b,tip,r(.026,.057),[Color("669735"),Color("8aa436"),Color("385e33"),Color("52843c")].pick_random(),-X+U*r(.14,.81))
            if randf()<.28:
                var n=Vector3(-1,r(-.62,.61),r(-.81,.81)).normalized()
                var c=[Color("fb6b65"),Color("ed4956"),Color("ff947a"),Color("fff0ba")].pick_random()
                flower(b+n*.033,n,r(.063,.098),c,8,c*.834,3)

func pot(p,h):
    rod(p,p+h*U,.436*h,.634*h,CLAY,15)
    rod(p+.79*h*U,p+h*U,.668*h,.682*h,CLAY*1.19,15)
    rod(p+.99*h*U,p+1.01*h*U,.59*h,.601*h,Color("553633"),15)
    hoop(p+U*.732*h,X*.593*h,Z*.593*h,h*.029,CREAM,16)

func porch():
    start("Climbing roses",PORCH)
    for sign_z in [-1,1]:
        var base=PORCH+X*.468+Z*.843*sign_z
        var path=[]
        for i in 17:
            path.append(base+Vector3(.067*cos(i*1.36),.078+.168*i,.066*sin(i*1.36)+sign_z*.047))
        for i in range(1,7):
            path.append(base+Vector3(-.143,2.811+.059*cos(i*1.02),-.128*i*sign_z))
        rambler(path,3 if sign_z==1 else 2)
        var other=base+Z*sign_z*.25
        rosette(other,.32,Color("59702c"))
        pot(other,.39)
        posy(other+U*.39,.293,Color("fea454"),12)
        var basket_base=base+X*1.02+U*1.925+Z*sign_z*.121
        pot(basket_base,.27)
        for k in 3:
            var d=radial(k*TAU/3.)
            rod(basket_base+d*.18+U*.248,basket_base+.813*U,.008,.008,OAK,5)
            posy(basket_base+d*.079+U*.252,.212,[Color("c175de"),Color("f75e6e"),CREAM][k],6)
            var start_point=basket_base+U*.296+d*.167
            for j in 11:
                var end_point=start_point+Vector3(.031*cos(j),-.052,.026*sin(j*1.18))
                rod(start_point,end_point,.004,.004,FOLIAGE,4,0.,false)
                leaf(end_point,end_point+radial(j*2.39)*.109-U*.057,.039,Color("8db23a"))
                start_point=end_point
    finish()
    var p=PORCH+X*1.646+U*.349
    start("Woven welcome mat",p)
    plank(p-Z*.54,p+Z*.54,.646,.016,Color("296b64"))
    for side in [-1,1]:
        for t in [.401,.439,.502]:
            var q=p+Z*t*side+U*.009
            plank(q-X*.319,q+X*.319,.018,.003,CREAM)
        for i in 25:
            var a=p+Z*.536*side+X*(i*.026-.312)
            rod(a,a+Z*side*r(.034,.069),.005,.004,CREAM,4,0.,false)
    for j in 9:
        var a=p+U*.009+radial(j*TAU/9.)*.045
        leaf(a,p+U*.011+radial(j*TAU/9.)*.212,.037,Color("eaa951"),U,0.)
    finish(false)

func mudguard(center,front,mint):
    # Looking from the yard toward +Z, +X points left. Positive angles turn clockwise.
    var angle=(.47 if front else .799)+deg_to_rad(34. if front else -34.)
    # Rolled shoulders outside a 336 mm tyre. Keep the entire profile clear of the rubber.
    var profile=[Vector2(-.036,.345),Vector2(-.034,.356),Vector2(-.023,.363),Vector2(0.,.366),
        Vector2(.023,.363),Vector2(.034,.356),Vector2(.036,.345),Vector2(.032,.345),
        Vector2(.029,.353),Vector2(.019,.358),Vector2(0.,.36),Vector2(-.019,.358),
        Vector2(-.029,.353),Vector2(-.032,.345)]
    var last=[]
    for i in 43:
        var t=angle+2.352*i/42.
        var out=X*cos(t)+U*sin(t)
        var row=[]
        for point in profile:row.append(center+out*point.y+Z*point.x)
        if i>0:
            for j in row.size():
                var k=(j+1)%row.size()
                var n=(row[j]-last[j]).cross(last[k]-last[j]).normalized()
                var color=mint if j<6 else mint*.71
                plane(last[j],row[j],row[k],last[k],n,color,4.)
        if i==0 or i==42:
            var end=(U*cos(t)-X*sin(t))*(1. if i else -1.)
            for j in 6:
                plane(row[j],row[j+1],row[12-j],row[13-j],end,mint*.85,4.)
        last=row
    # A stay runs from each end of the axle to the trailing lip.
    var stay=angle+(2.247 if front else .105)
    var tip=center+(X*cos(stay)+U*sin(stay))*.352
    for side in [-1,1]:
        var mount=tip+Z*side*.035
        rod(center+Z*side*.065,mount,.0045,.004,TIN,7,4.)
        oval(mount,Vector3.ONE*.009,BRASS,7,4,0.,4.)

# Sweep a single connected set of rings along a cubic curve. Transport the
# ring orientation between samples so the tube never twists or breaks at a bend.
func frame_tube(a,b,c,d,radius,color,segments=30):
    var axis=Z if absf(a.direction_to(b).dot(Z))<.94 else U
    const SIDES=14
    for i in segments+1:
        var t=float(i)/segments
        var center=a.bezier_interpolate(b,c,d,t)
        var tangent=a.bezier_derivative(b,c,d,t).normalized()
        axis=axis.slide(tangent).normalized()
        var across=tangent.cross(axis)
        var offset=vertices.size()
        for j in SIDES:
            var angle=TAU*j/SIDES
            var n=axis*cos(angle)+across*sin(angle)
            vert(center+radius*n,n,color,4.,t,float(j)/SIDES)
        if i:
            for j in SIDES:
                var u=offset+j
                var v=offset+(j+1)%SIDES
                quad(u-SIDES,u,v,v-SIDES)
        if i==0 or i==segments:
            var cap=vertices.size()
            vert(center,tangent*(1. if i else -1.),color,4.)
            for j in SIDES:
                var u=offset+j
                var v=offset+(j+1)%SIDES
                if i:tri(cap,v,u)
                else:tri(cap,u,v)

func bicycle():
    var p=Vector3(-2.16,0,12.087)
    start("Post bicycle",p)
    var mint=Color("36b8a7")
    var leather=Color("a84d25")
    var steel=Color("b9bfc0")
    var rubber=Color("352937")
    var rear=p-X*.546+U*.33
    var front=p+X*.547+U*.33
    var crank=p-X*.089+U*.283
    var saddle=p-X*.276+U*.893
    var stem=p+X*.364+U*.911
    solid(p+.42*U,Vector3(1.62,.84,.244))
    for q in [rear,front]:
        hoop(q,X*.31,U*.31,.026,rubber,36)
        hoop(q,X*.289,U*.289,.014,CREAM,36)
        hoop(q,X*.271,U*.271,.009,steel,36)
        for j in 26:
            var a=TAU*j/26.
            rod(q+Z*(.025 if j%2 else -.025),q+(.273*cos(a)*X+.273*sin(a)*U),.0021,.0021,steel,4,0.,false)
        rod(q-Z*.092,q+Z*.092,.029,.029,BRASS,9,4.)
        mudguard(q,q==front,mint)
        for side in [-1,1]:
            var hub=q+Z*side*.069
            if q==rear:
                rod(hub,crank+Z*side*.053,.014,.014,mint)
                var lug=crank.lerp(saddle,.82)
                frame_tube(hub,hub.lerp(lug,.5)+Z*side*.034,hub.lerp(lug,.937)+Z*side*.077,lug,.013,mint,18)
                rod(hub,hub-X*.125+U*.39,.008,.008,TIN)
            else:
                var crown=stem+X*.051-U*.175
                var shoulder=crown-U*.012+Z*side*.058
                frame_tube(hub,hub-X*.095+U*.097,shoulder+X*.022-U*.121,shoulder,.017,mint,20)
                rod(shoulder,crown,.019,.021,mint,12,4.)
    rod(crank-Z*.084,crank+Z*.084,.024,.024,TIN)
    var seat_lug=crank.lerp(saddle,.82)
    rod(crank,seat_lug,.023,.019,mint,16,4.)
    rod(seat_lug,seat_lug.lerp(saddle,.13),.024,.024,BRASS,16,4.)
    rod(seat_lug,saddle,.016,.016,steel,16,4.)
    oval(saddle-X*.019,Vector3(.121,.041,.089),leather,14,8)
    oval(saddle+X*.081,Vector3(.083,.029,.039),leather)
    var lower=stem-U*.18+X*.056
    var upper=stem+U*.052
    rod(lower,upper,.032,.026,mint,18,4.)
    for h in [0.,.11]:
        var socket=lower.lerp(upper,(.012+h)/.232)
        frame_tube(crank.lerp(saddle,h/.61),p+X*(.195-.3*h)+U*(.30+h),
            p+X*(.093-.3*h)+U*(.59+h),socket,.021 if h==0. else .016,mint)
    rod(upper-U*.014,upper+U*.003,.028,.028,BRASS,16,4.)
    var bar=stem+U*.129
    rod(upper,bar,.016,.016,steel,14,4.)
    for side in [-1,1]:
        var grip=bar+Z*side*.264+U*.064-X*.127
        frame_tube(bar,bar+Z*side*.174,grip+X*.099,grip,.013,steel,16)
        rod(grip,grip-X*.124,.022,.022,leather)
        var pedal=crank+Z*.092*side+Vector3(.107,.113,0)*side
        rod(crank+Z*.09*side,pedal,.012,.012,steel)
        rod(pedal,pedal+Z*.102*side,.022,.022,rubber)
    oval(bar-Z*.139+U*.023,Vector3(.037,.033,.037),BRASS)
    hoop(crank-Z*.072,X*.096,U*.096,.009,TIN)
    for s in [-1,1]:
        rod(crank-Z*.072+U*.096*s,rear-Z*.072+U*.037*s,.006,.006,TIN)
    for j in 4:
        var a=rear+U*.408+Z*(j-1.5)*.046
        plank(a-X*.235,a+X*.148,.04,.022,CEDAR)
    var bag=stem+X*.228-U*.141
    basket(bag,.879,false)
    for i in 4:
        posy(bag+U*.207+radial(i*2.4)*.071,.167,[CREAM,Color("fa9147"),Color("ffa4aa"),Color("b691eb")][i],6)
    rod(bag-X*.078-U*.013,stem,.021,.021,TIN)
    rod(crank+X*.02,crank+Vector3(.106,-.29,-.14),.013,.014,TIN)
    finish()


func crate(p,a):
    var x=radial(a)
    var z=x.cross(U)
    for side in [-1,1]:
        for j in 3:
            var q=p+U*(.065+j*.104)
            var c=CEDAR*r(.91,1.18)
            plank(q+x*.32*side-z*.21,q+x*.32*side+z*.21,.026,.086,c)
            plank(q+z*.224*side-x*.332,q+z*.224*side+x*.332,.024,.086,c*.86)
        for d in [-1,1]:
            var e=p+x*.28*side+z*.181*d
            plank(e,e+U*.319,.049,.048,OAK,z)
            for h in [.063,.27]:
                var h0=e+U*h+z*.058*d
                oval(h0,Vector3.ONE*.009,TIN,6,4)
    plank(p-x*.31+U*.024,p+x*.31+U*.024,.422,.03,OAK)
func barn_tools():
    var p=Vector3(1.828,0,-3.308)
    start("Fork and feed crates",p)
    crate(p,PI*.5)
    crate(p+U*.319,1.72)
    solid(p+U*.32,Vector3(.45,.64,.674))
    for j in 77:
        var q=p+U*.61+X*r(-.17,.17)+Z*r(-.3,.3)
        var n=radial(j*2.4)
        var c=Color("efb647")*r(.84,1.22)
        leaf(q-U*.09,q+U*r(.053,.25)+n*.13,.017,c)
        rod(q-U*.09,q+U*r(.05,.188)+n*.133,.005,.003,CREAM,4,0.,false)
    var foot=p+Vector3(-.247,.028,.428)
    var mid=foot+U*.345+X*.1
    var end=foot+U*1.714+X*.477-Z*.158
    rod(mid,end,.02,.024,Color("ebaf67"),9,1.)
    rod(mid-U*.02,mid.lerp(end,.11),.027,.022,TIN,9,4.)
    rod(mid-Z*.149,mid+Z*.149,.017,.017,TIN)
    for i in 4:
        var q=Z*(i-1.5)*.093
        var k=q+foot+U*.138+X*.009
        rod(q+foot,k,.004,.013,TIN)
        rod(k,mid+q,.013,.014,TIN)
    var corner=p+Vector3(-.124,0,-.73)
    pot(corner,.34)
    posy(corner+U*.329,.37,Color("ffb529"),7)
    finish()
    start("Barn hollyhocks",p)
    for j in 9:
        var q=Vector3(r(2.62,3.14),0,r(-2.015,-1.716))
        var tip=q+U*r(.69,1.88)-X*r(.01,.149)
        rod(q,tip,.012,.007,FOLIAGE,5)
        rosette(q,.27,FOLIAGE)
        var c=[Color("fb674b"),Color("f89476"),CREAM,Color("d03554")].pick_random()
        for k in 9:
            var n=radial(k*2.4)
            var a=q.lerp(tip,.249+.092*k)
            if k<5:leaf(a,a+.21*n+U*.094,.09,FOLIAGE*r(.93,1.4))
            else:flower(a+n*.05,n+U*.36,.09-.006*(k-5),c,6,BRASS,2)
    finish()

func borders():
    start("Meadow pockets")
    for data in [[-16.84,.19,.49,2.72],[-9.66,.93,1.36,.81],[-9.07,-2.416,.76,.33],[-7.55,2.89,.61,.72],[-3.27,.32,.97,.388],[-2.16,2.52,.421,.99],[-8.61,11.965,1.01,.29],[-.577,-2.79,.82,.32],[1.43,-1.96,.433,.44],[-15.74,9.5,.51,.23],[-.79,12.18,.32,.14]]:
        var center=Vector3(data[0],0,data[1])
        for j in 19:
            var p=center+radial(j*2.4)*sqrt(randf())*Vector3(data[2],0,data[3])
            var c=[Color("ff5935"),Color("fff3ca"),Color("f8a216"),Color("f6daa9"),Color("9985ef")][(j/4)%5]
            if j%3==0:
                rosette(p,r(.13,.264),Color("86a33d"))
            else:
                var h=r(.145,.384)
                for k in 4:
                    var q=p+radial(k*2.4)*r(.043,.204)+U*h*r(.61,1.24)
                    rod(p,q,.004,.002,Color("84a233"),3,0.,false)
                    flower(q,q-p+U*.09,r(.03,.061),c,6,Color("712e26") if j<4 else Color("f89219"))
    finish(false)
    start("Fence stones")
    for j in 22:
        var p=Vector3(r(-17.41,-17.02),.028,r(-3.5,4.28))
        oval(p,Vector3(.301,.213,.312)*r(.48,1.36),Color("a0947d")*r(.74,1.23),8,5,.38)
        rosette(p+X*.184,.226,Color("769437"))
    finish()


func butterflies():
    var spots=[Vector3(-3.04,.74,.56),Vector3(-9.5,.78,.84),Vector3(-2.81,.978,11.536),Vector3(5.8,.96,6.087),Vector3(1.101,1.113,8.09)]
    for j in spots.size():
        var insect=Node3D.new()
        insect.set_script(load("res://scripts/butterfly.gd"))
        insect.name="Butterfly "+str(j+1)
        insect.phase=2.451*j
        insect.position=spots[j]
        yard.add_child(insect)
        insect.owner=yard
        for k in 3:
            start(["Left","Right","Body"][k])
            if k==2:
                oval(Vector3.ZERO,Vector3(.004,.004,.026),BARK,6,4)
            else:
                var sign_x=1 if k else -1
                var c=[Color("ffaf28"),Color("fff6c4"),Color("80bafd")][j%3]
                for l in 2:
                    var end=Vector3(.049*sign_x,0.,-.032) if l else Vector3(.036*sign_x,0.,.025)
                    var w=.02 if l else .016
                    leaf(Vector3.ZERO,end,w,Color("4e3021"),U,0.)
                    leaf(U*.001,end*.88+U*.001,w*.861,c,U,0.)
                    leaf(-U*.001,end*.88-U*.001,w*.861,c,U,0.)
            finish(false)
            item.owner=null
            item.reparent(insect,false)
            item.name=["Left","Right","Body"][k]
            item.owner=yard
            item.visibility_range_end=18.

func _initialize():
    seed(722)
    noise.seed=712
    noise.frequency=1.
    yard.name="Courtyard"
    old_tree()
    seed(560)
    bench()
    garden()
    paths()
    porch()
    bicycle()
    barn_tools()
    borders()
    butterflies()
    # Only the groups named after --, for example "Sun border": the others stay as they are in the scene.
    var only=OS.get_cmdline_user_args()
    if only:
        var scene=load("res://courtyard.scn").instantiate()
        for label in only:
            var source=ImporterMesh.new()
            source.add_surface(Mesh.PRIMITIVE_TRIANGLES,yard.get_node(label).mesh.surface_get_arrays(0))
            source.generate_lods(25.,60.,[])
            scene.get_node(label).mesh=source.get_mesh()
            print(label,": ",source.get_surface_arrays(0)[Mesh.ARRAY_INDEX].size()/3," triangles")
        yard.free()
        yard=scene
    var packed=PackedScene.new()
    var status=packed.pack(yard)
    if status==OK:status=ResourceSaver.save(packed,"res://courtyard.scn",ResourceSaver.FLAG_COMPRESS)
    print("Courtyard ",status,"  triangles ",tris,"  groups ",yard.get_child_count())
    yard.free()
    quit(status)


