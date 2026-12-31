extends "res://tools/cottage.gd"
# The feed of the herd, places in scripts/feeding.gd: three kinds of it as heaps that lie in a tub, the box on the bale of hay from which
# the player takes it, and the feeder: a hopper in the place of the box and pipes under the beams with a spout over every tub.
# Pack the files with tools/pack.gd.
const PARTS={"hay":"feed_hay","clover":"feed_clover","apples":"feed_apples","feedbox":"feed_box","feeder":"feeder"}
const Feeding=preload("res://scripts/feeding.gd")
const WIDE=.15

# A heap from 0 up, blades stick out of it all round.
func heap(high,color,blades,colors,long,wide,flat):
    oval(Vector3.ZERO,Vector3(WIDE,high,WIDE),color,14,8,.16)
    for i in blades:
        var t=r(0.,TAU)
        var k=sqrt(r(0.,1.))
        var p=radial(t)*WIDE*.92*k+U*high*sqrt(1.-.84*k*k)*.93
        var out=(radial(t)*k+U*flat).normalized()
        leaf(p,p+(radial(r(0.,TAU))+out*r(.1,.7)).normalized()*r(long.x,long.y),wide,colors.pick_random()*r(.85,1.12),out,0.)

func hay():
    heap(.085,Color("b9a04c"),95,[Color("a9a651"),Color("c9bf62"),Color("eeba52"),Color("8f9a45")],Vector2(.06,.15),.0055,.8)

func clover():
    heap(.080,Color("4f7a34"),60,[Color("6f9c3d"),Color("88b04a"),Color("5b8a38")],Vector2(.035,.07),.016,1.4)
    for i in 9:
        var t=i*2.4
        var k=sqrt((i+.5)/9.)*.8
        var p=radial(t)*WIDE*k+U*(.080*sqrt(1.-.8*k*k)+.012)
        oval(p,Vector3(.017,.016,.017),[Color("d679a9"),Color("e7a3c4"),Color("c65f97")][i%3],7,5,.2)

func apples():
    heap(.062,Color("dba75c"),26,[Color("f0cb86"),Color("b98140"),Color("e9b765")],Vector2(.012,.03),.007,1.)
    for i in 6:
        var t=i*2.4+.4
        var k=sqrt((i+.35)/6.)*.74
        var p=radial(t)*WIDE*k+U*(.062*sqrt(1.-.8*k*k)+.012)
        oval(p,Vector3(.031,.028,.031),[Color("d23a24"),Color("e9572a"),Color("e8a332")][i%3],9,6,.03)
        rod(p+U*.024,p+U*.040+X*.006,.0025,.002,WOOD*.7,4)

func feedbox():
    var s=Feeding.BOX
    plank(Vector3(-s.x*.5+.01,.010,0.),Vector3(s.x*.5-.01,.010,0.),s.z-.03,.02,PINE*.8)
    for side in [-1.,1.]:
        for y in [.047,.129]:
            var c=PINE*(1.04 if y<.1 else .97)
            plank(Vector3(-s.x*.5,y,side*(s.z*.5-.009)),Vector3(s.x*.5,y,side*(s.z*.5-.009)),.078,.018,c,Z)
            plank(Vector3(side*(s.x*.5-.010),y,-s.z*.5+.019),Vector3(side*(s.x*.5-.010),y,s.z*.5-.019),.078,.018,c*.95,X)
        for x in [-1.,1.]:plank(Vector3(x*(s.x*.5-.030),.0,side*(s.z*.5+.006)),Vector3(x*(s.x*.5-.030),s.y-.004,side*(s.z*.5+.006)),.045,.012,WOOD,Z)

# A pipe between two places, with a collar at both.
func line_(a,b,wide=.042):
    rod(a,b,wide,wide,STEEL,10,4.,false)

func collar(at,along,wide=.056):
    rod(at-along*.032,at+along*.032,wide,wide,GOLD,12,4.)

func feeder():
    var at=Feeding.STORE
    frame=Transform3D(Basis.IDENTITY,at)
    turned(up([[0.,.150,DARK],[.030,.150,DARK],[.036,.105,DARK],[.120,.105,IRON],[.150,.118,IRON],[.440,.288,IRON],[.446,.302,CREAM],[.470,.302,CREAM],[.474,.288,CREAM]]),24)
    turned(up([[.474,.288,CREAM],[.440,.276,IRON*.7],[.300,.190,IRON*.55],[.300,0.,IRON*.5]]),24,1.,true)
    # The motor that turns the auger.
    turned([[-.10,.075,.0,DARK],[-.10,.075,.030,DARK],[-.135,.075,.030,GOLD],[-.140,.075,.062,GOLD],[-.155,.075,.062,TEAL],[-.300,.075,.062,TEAL],[-.310,.075,.050,DARK],[-.310,.075,0.,DARK]],14)
    frame=Transform3D.IDENTITY
    var rise=at+Vector3(Feeding.RISER,.075,0.)
    var top=Vector3(rise.x,Feeding.LINE,rise.z)
    line_(at+Vector3(.10,.075,0.),rise)
    line_(rise,top)
    line_(top,Vector3(top.x,top.y,Feeding.tub(0).z))
    for p in [[rise,X],[rise,U],[top,U],[top,Z]]:collar(p[0]-p[1]*.03*(1. if p[0]==rise and p[1]==X or p[0]==top and p[1]==U else -1.),p[1])
    for south in 2:
        var z=Feeding.tub(south).z
        var corner=Vector3(top.x,top.y,z)
        collar(corner,Z,.060)
        var ends=range(9).filter(func(s):return s%2==south).map(func(s):return Feeding.tub(s).x)
        line_(Vector3(minf(ends.min(),top.x),top.y,z),Vector3(ends.max()+.10,top.y,z))
        collar(Vector3(ends.max()+.10,top.y,z),X)
        if ends.min()<top.x:collar(Vector3(ends.min()-.02,top.y,z),X)
        # It hangs on the beams.
        for x in Feeding.BEAMS:
            rod(Vector3(x,top.y+.04,z),Vector3(x,3.64,z),.007,.007,DARK,5,4.,false)
            rod(Vector3(x-.012,top.y,z),Vector3(x+.012,top.y,z),.052,.052,DARK,10,4.)
        for x in ends:
            collar(Vector3(x,top.y,z),X,.052)
            frame=Transform3D(Basis.IDENTITY,Vector3(x,Feeding.SPOUT,z))
            turned(up([[0.,.070,IRON],[.012,.074,CREAM],[.026,.072,IRON],[.150,.036,IRON],[.158,.036,GOLD],[.162,.044,GOLD],[.186,.044,GOLD],[.190,.032,STEEL],[Feeding.LINE-Feeding.SPOUT,.032,STEEL]]),12)
            turned(up([[0.,.070,IRON],[.140,.030,DARK],[.140,0.,DARK]]),12,1.,true)
            frame=Transform3D.IDENTITY

func _initialize():
    var status=OK
    var args=OS.get_cmdline_user_args()
    for what in PARTS:
        if args and not args.has(what):continue
        tris=0
        seed(77)
        noise.seed=77
        noise.frequency=1.
        frame=Transform3D.IDENTITY
        start(what)
        call(what)
        finish()
        print("%s: %d triangles, %s"%[what,tris,item.mesh.get_aabb()])
        var err=ResourceSaver.save(item.mesh,"res://meshes/%s.res"%PARTS[what],ResourceSaver.FLAG_COMPRESS)
        if err!=OK:status=err
    yard.free()
    quit(status)
