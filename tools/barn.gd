extends "res://tools/cottage.gd"
# The five stalls along each wall of the barn, all of one width: meshes/barn_stalls.res. The old rails and the old litter are taken out of
# the timberwork, only once. The boxes for walking are in farm.tscn, the places of the cows in scripts/herd.gd, both by hand.
const BARN=Vector3(7.5,0.,-5.75)
# A stall is as wide as this, five fill the barn from wall to wall. All the depths below are metres from the middle of the aisle.
const BAY=1.96
const FRONT=1.35
const BACK=3.12
# The second post of the rails.
const POST=2.35
# The feed tub: off the middle of the stall towards the exit, where no hoof comes down on the way in or out.
const TUB=Vector3(.47,0.,.79)
const LITTER=[Color("9c6b35"),Color("d9a54a"),Color("f3cd7c")]
const STALKS=[Color("eeba52"),Color("ffdb87"),Color("d59d4c")]
const HAY=Color("a9a651")
const ROPE=Color("d8bb84")
# Strokes of the numbers on the plates.
const DIGITS=[[[1,0],[0,1.4],[0,3.2],[1,4.6],[2,3.2],[2,1.4],[1,0]],[[.3,3.7],[1.2,4.6],[1.2,0]],[[0,4],[1.2,4.6],[2,3.6],[0,0],[2.1,0]],[[0,4.4],[2,4.4],[.9,2.7],[2,1.6],[1,0],[0,.4]],[[1.5,0],[1.5,4.6],[0,1.4],[2.2,1.4]],
    [[2,4.5],[.2,4.5],[.1,2.6],[1.5,2.7],[2,1.4],[1.2,0],[0,.3]],[[1.8,4.5],[.5,3],[0,1.2],[1,0],[2,1.1],[1.1,2.3],[.1,1.5]],[[0,4.5],[2.1,4.5],[.8,0]],
    [[1,2.5],[.2,3.6],[1,4.6],[1.8,3.6],[1,2.5],[0,1.2],[1,0],[2,1.2],[1,2.5]],[[1.9,3.1],[1,2.2],[0,3.4],[1,4.6],[1.9,3.4],[1.6,1.5],[.6,0]]]

# The rails, the litter and the slabs of the old stalls.
func old(p):
    var c=p.box.get_center()
    return absf(c.x)<4.75 and absf(c.z)<3.08 and p.box.end.y<1.3 and p.box.size.x<2.

func clear_out():
    var ps=parts(corners(load("res://meshes/barn_·_timberwork.res")))
    var rest=ps.filter(func(p):return not old(p))
    if rest.size()==ps.size():return OK
    var out=[]
    for p in rest:out.append_array(p.list)
    return store(out,"barn_·_timberwork")

# ---- The stalls. The frame of a stall: x to its side, z from the middle of the aisle to the wall.

func straw(p,angle,length,wide,color,rise=0.):
    var d=radial(angle)*length*.5
    var w=Vector3(-d.z,0.,d.x).normalized()*wide*.5
    var up_=U*rise*.5
    plane(p-d-w-up_,p+d-w+up_,p+d+w+up_,p-d+w-up_,U,color)

# The bed: trodden flat in the middle, heaped along the wall and the rails, with a frayed front.
func bed(k):
    var nx=16
    var nz=18
    var high=func(x,z):
        var side=smoothstep(.52,.95,absf(x))*(1.-smoothstep(.95,.98,absf(x)))
        var back=smoothstep(2.55,3.05,z)
        var lump=.5+.5*noise.get_noise_2d(x*2.6+k*7.,z*2.6)
        var front=smoothstep(0.,.3,z-1.10-.17*noise.get_noise_2d(x*2.1+k*5.,3.))
        return -.03+front*(.036+.008*lump+maxf(side*.12,back*.19)*(.35+1.3*lump))
    var first=vertices.size()
    for j in nz+1:for i in nx+1:
        var x=lerpf(-BAY*.5,BAY*.5,float(i)/nx)
        var z=lerpf(.95,3.16,float(j)/nz)
        var n=Vector3(high.call(x-.03,z)-high.call(x+.03,z),.06,high.call(x,z-.03)-high.call(x,z+.03)).normalized()
        var t=clampf(.40+.95*noise.get_noise_2d(x*3.1-k*4.,z*3.1)+high.call(x,z)*2.4,0.,1.)
        # Darker where they stand.
        t*=lerpf(.55,1.,clampf(Vector2(x*1.5,(z-2.4)*1.2).length(),0.,1.))
        var c=LITTER[0].lerp(LITTER[1],minf(t*2.,1.)).lerp(LITTER[2],maxf(t*2.-1.,0.))
        vert(Vector3(x,high.call(x,z),z),n,c,0.,x,z)
        if i and j:
            var q=first+j*(nx+1)+i
            quad(q-nx-2,q-nx-1,q,q-1)
    for i in 300:
        var x=r(-.95,.95)
        var z=1.0+2.1*pow(randf(),.85)
        var h=high.call(x,z)
        straw(Vector3(x,maxf(h,0.)+r(.004,.012),z),r(0.,TAU),r(.10,.30),r(.007,.014),STALKS.pick_random()*r(.88,1.1),r(-.02,.03))
    # Tufts stick out of the heaps.
    for i in 54:
        var side=i%3
        var p=Vector3(r(.78,.93)*(1. if side==0 else -1.),0.,r(1.45,3.)) if side<2 else Vector3(r(-.85,.85),0.,r(2.8,3.05))
        p.y=high.call(p.x,p.z)
        for e in 4:leaf(p,p+radial(r(0.,TAU))*r(.06,.18)+U*r(.02,.09),.008,STALKS.pick_random(),U,0.)

func rails(x):
    var tone=r(.92,1.06)
    for z in [FRONT,POST]:
        box(Vector3(x,.60,z),Vector3(.115,1.24,.115),WOOD*tone,"y")
        cap(x,z,tone)
    for i in 4:
        var y=.30+.25*i
        var tilt=r(-.012,.012)
        var a=Vector3(x,y+tilt,FRONT-.03)
        var b=Vector3(x,y-tilt,BACK+.02)
        plank(a,b,.045 if i<3 else .075,.17 if i<3 else .10,PINE*r(.84,1.12))
        for z in [FRONT,POST]:for s in [-1.,1.]:for d in [-.035,.035]:
            if i<3:stud(Vector3(x+.0575*s,y+d,z),X*s,.011,.010,DARK,5)

# Worn round by the necks.
func cap(x,z,tone):
    var was=frame
    frame=frame*Transform3D(Basis.IDENTITY,Vector3(x,0.,z))
    loft([[1.215,.066,.066,WOOD*1.1*tone],[1.25,.066,.066,WOOD*1.15*tone],[1.275,.045,.045,WOOD*1.2*tone],[1.275,0.,0.,WOOD*1.2*tone]],8,4.,1.)
    frame=was

# A coopered tub with two hoops, hay in it and sometimes a windfall.
func tub(p,k):
    var was=frame
    frame=frame*Transform3D(Basis(U,k*1.3),p)
    spun([[0.,.140,WOOD],[.050,.146,WOOD],[.050,.151,DARK],[.078,.154,DARK],[.078,.149,PINE],[.205,.163,PINE],[.205,.168,DARK],[.233,.171,DARK],[.233,.166,PINE],[.295,.172,PINE*1.12],[.295,.150,PINE*1.12],[.205,.143,WOOD*.8]],16,1.)
    for i in 14:
        var a=TAU*i/14.
        box_at(radial(a)*.159+U*.141,a,Vector3(.004,.12,.006),WOOD*.62)
    # Oats up to the rim, wisps of hay on them.
    oval(Vector3(0.,.225,0.),Vector3(.146,.060,.146),Color("dcae58"),12,5,.10)
    for i in 60:
        var t=r(0.,TAU)
        var q=radial(t)*r(.0,.10)+U*r(.25,.29)
        leaf(q,q+radial(t+r(-1.2,1.2))*r(.07,.14)+U*r(-.01,.065),.007,[HAY,STALKS[0],STALKS[1]].pick_random()*r(.85,1.15),U,0.)
    if k%4==1:for a in [.4,2.3]:apple(radial(a)*.075+U*.315,.036)
    frame=was
    # Spilled round it.
    for i in 16:straw(p+radial(r(0.,TAU))*r(.17,.36)+U*r(.004,.010),r(0.,TAU),r(.05,.15),r(.006,.011),STALKS.pick_random())

func box_at(p,angle,size,color):
    var was=frame
    frame=frame*Transform3D(Basis(U,-angle),p)
    box(Vector3.ZERO,size,color,"x")
    frame=was

# An enamel plate with the number, over the cow on the wall.
func plate_(number,back):
    var was=frame
    frame=frame*Transform3D(Basis(U,PI),Vector3(0.,1.96,back))
    var ring=func(rx,ry,z,c,n):
        var first=vertices.size()
        vert(Vector3(0.,0.,z),n,c,4.)
        for i in 21:
            var t=TAU*i/20.
            vert(Vector3(rx*cos(t),ry*sin(t),z),n,c,4.)
            if i:tri(first,first+i+1,first+i)
    ring.call(.150,.112,.016,TEAL*.8,Z)
    ring.call(.134,.096,.019,LINEN,Z)
    var first=vertices.size()
    for i in 21:
        var t=TAU*i/20.
        var e=Vector3(cos(t)*.150,sin(t)*.112,0.)
        vert(e,e.normalized(),DARK,4.)
        vert(e+Z*.016,e.normalized(),TEAL*.7,4.)
        if i:quad(first+2*i-2,first+2*i-1,first+2*i+1,first+2*i)
    var text=[number] if number<10 else [1,0]
    for n in text.size():
        var strokes=DIGITS[text[n]]
        var at=Vector3((n-(text.size()-1)*.5)*.082,-.064,.0205)
        for i in range(1,strokes.size()):
            var a=at+Vector3(strokes[i-1][0]-1.,strokes[i-1][1],0.)*.0278
            var b=at+Vector3(strokes[i][0]-1.,strokes[i][1],0.)*.0278
            var d=(b-a).normalized()*.006
            var s=Vector3(-d.y,d.x,0.)
            plane(a-d-s,b+d-s,b+d+s,a-d+s,Z,INK,4.)
    for x in [-.118,.118]:stud(Vector3(x,0.,.018),Z,.008,.008,BRASS,6)
    frame=was

# What hangs on the rails, seen from the aisle: every side has something else.
func hang(k,x,s):
    var at=Vector3(x+s*.066,1.02,FRONT+.30)
    match k%5:
        0:
            # A lick of salt on a rope.
            cable([Vector3(x,1.11,1.85),Vector3(x+s*.07,1.07,1.85),Vector3(x+s*.09,.86,1.85)],.007,ROPE,5)
            box(Vector3(x+s*.095,.79,1.85),Vector3(.095,.14,.12),Color("f3cfc2"),"",4.)
            box(Vector3(x+s*.095,.865,1.85),Vector3(.07,.02,.09),Color("fbe6dc"),"y",4.)
        1:
            # A halter and its rope on a peg.
            rod(Vector3(x,1.00,FRONT),Vector3(x+s*.15,1.03,FRONT),.012,.014,PINE,6,1.,false)
            for i in 4:hoop(Vector3(x+s*(.085+.014*i),.86-.012*i,FRONT),U*(.15+.012*i),Z*(.075+.006*i),.0075,ROPE*r(.9,1.08),14)
            hoop(Vector3(x+s*.10,.71,FRONT+.02),U*.028,Z*.028,.005,BRASS,10)
        2:
            # A brush on a loop.
            cable([at+U*.08,at+U*.0],.004,ROPE,4)
            box(at-U*.09,Vector3(.028,.19,.075),PINE*1.05,"",1.)
            box(at-U*.09+X*s*.026,Vector3(.026,.17,.062),Color("e9d2a0"),"",0.)
        3:
            # A tin pail on a hook.
            var was=frame
            frame=frame*Transform3D(Basis.IDENTITY,Vector3(x+s*.19,.70,FRONT+.02))
            spun([[0.,.085,STEEL*.85],[.012,.09,STEEL*.9],[.20,.118,STEEL],[.207,.124,STEEL],[.214,.118,STEEL],[.20,.112,STEEL*.6],[.02,.086,STEEL*.5]],12,4.)
            cable(range(9).map(func(i):return Vector3(cos(PI*i/8.)*.118,.205+sin(PI*i/8.)*.135,0.)),.004,DARK,4)
            frame=was
            cable([Vector3(x,1.06,FRONT+.02),Vector3(x+s*.19,1.06,FRONT+.02),Vector3(x+s*.19,1.03,FRONT+.02)],.008,DARK,5)
        4:
            # A horseshoe for luck.
            var pts=range(11).map(func(i):
                var t=lerpf(-.35,PI+.35,i/10.)
                return Vector3(x+s*.066,1.0-sin(t)*.062,FRONT+cos(t)*.050))
            cable(pts,.010,TIN,5)

func bale(p,angle,color):
    var was=frame
    frame=frame*Transform3D(Basis(U,angle),p)
    box(Vector3(0.,.19,0.),Vector3(.86,.37,.45),color,"y",0.)
    for x in [-.22,.22]:
        for f in [[Vector3(x,.19,.227),Vector3(.014,.37,.004)],[Vector3(x,.19,-.227),Vector3(.014,.37,.004)],[Vector3(x,.377,0.),Vector3(.014,.004,.45)]]:box(f[0],f[1],Color("8d5a34"),"",0.)
    for i in 130:
        var face=i%4
        var q=Vector3(r(-.42,.42),.38,r(-.21,.21))
        var out=U
        if face==1:
            q=Vector3(r(-.42,.42),r(.02,.36),.227)
            out=Z
        elif face==2:
            q=Vector3(r(-.42,.42),r(.02,.36),-.227)
            out=-Z
        elif face==3:
            var s=[-1.,1.].pick_random()
            q=Vector3(.432*s,r(.02,.36),r(-.21,.21))
            out=X*s
        var d=Vector3(r(-1.,1.),r(-1.,1.),r(-1.,1.))
        d=(d-out*d.dot(out)*.8+out*.12).normalized()
        leaf(q,q+d*r(.06,.15),.0055,STALKS.pick_random()*r(.85,1.1),out,0.)
    frame=was

# The tenth stall keeps the hay. The stool comes into its corner at the end, scripts/stool.gd.
func store_room():
    bale(Vector3(.48,0.,2.86),0.,Color("cf9f47"))
    bale(Vector3(.50,0.,2.36),.05,Color("d9ab52"))
    bale(Vector3(.46,.375,2.80),-.07,Color("d4a54b"))
    # A fork against the wall.
    var foot=Vector3(-.12,.02,2.78)
    var top=Vector3(-.15,1.62,3.10)
    rod(foot.lerp(top,.24),top,.016,.015,PINE*1.1,8,1.,false)
    for i in 4:
        var q=X*(i-1.5)*.062
        rod(foot+q,foot.lerp(top,.19)+q,.004,.007,TIN,5,0.,false)
    rod(foot.lerp(top,.19)-X*.10,foot.lerp(top,.19)+X*.10,.010,.010,TIN,6,0.,false)
    rod(foot.lerp(top,.18),foot.lerp(top,.27),.012,.018,TIN,6,0.,false)

func stalls():
    noise.seed=1205
    noise.frequency=1.
    seed(1205)
    for k in 10:
        # In the order in which the cows fill them, from the east: even in the north, odd in the south.
        var south=k%2==1
        var x=BARN.x+BAY*(2-k/2)
        var e=1. if south else -1.
        place(Vector3(x,0.,BARN.z),0. if south else PI)
        bed(k)
        plate_(k+1,3.135 if k/2!=2 else 2.945)
        if k<9:tub(Vector3(TUB.x*e,0.,TUB.z),k)
        else:store_room()
        # The rails on the west side of the stall, both its faces have something on them.
        if k/2<4:
            rails(-BAY*.5*e)
            hang(k,-BAY*.5*e,e)
            hang(k+2,-BAY*.5*e,-e)
    frame=Transform3D.IDENTITY

func _initialize():
    var status=clear_out()
    start("Stalls",BARN)
    stalls()
    finish()
    print("Stalls: %d triangles, %s"%[item.mesh.get_faces().size()/3,item.mesh.get_aabb()])
    status=maxi(status,ResourceSaver.save(item.mesh,"res://meshes/barn_stalls.res",ResourceSaver.FLAG_COMPRESS))
    yard.free()
    quit(status)
