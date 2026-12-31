extends Node3D
# The five places where the last picture is signed, one for each ending of story.gd, built of simple shapes when they are needed: the
# office of a big farm, the kitchen with the labels, the bench under the apple tree, the attic in the city and the hall of the gallery.
# build() returns where the view comes to rest. finale.gd shows them, father.gd and supper.gd borrow the chest and the other shapes.
# shortcut: rough shapes until Pavlo has chosen the views, then models of their own.
const Painter=preload("res://scripts/painter.gd")
# The node that gets the next shapes.
var world=self
# In the light of the farm, or in a room with lamps and a sun of its own.
var outside=true
var tex
var works=[]
var canvas
var mats={}

# picture: the signed one, others: what hangs on her walls.
func build(n,picture,others):
    tex=picture
    works=others
    return [office,kitchen,bench,attic,hall][n].call()

# A summer with few pictures shows some of them twice, one without any the last one.
func work(i):
    return works[i%works.size()] if works else tex

func mat(c,glow=0.):
    var k=[c,glow]
    if mats.has(k):return mats[k]
    var m
    if outside and glow==0.:m=Painter.finish_of(Color(c))
    else:
        m=StandardMaterial3D.new()
        m.albedo_color=Color(c)
        m.roughness=.9
        if glow>0.:
            m.emission_enabled=true
            m.emission=Color(c)
            m.emission_energy_multiplier=glow
    mats[k]=m
    return m

func put(mesh,at,c,rot=Vector3.ZERO,glow=0.):
    var n=MeshInstance3D.new()
    n.mesh=mesh
    n.material_override=c if c is Material else mat(c,glow)
    n.position=at
    n.rotation_degrees=rot
    world.add_child(n)
    return n

func box(at,size,c,rot=Vector3.ZERO,glow=0.):
    var m=BoxMesh.new()
    m.size=size
    return put(m,at,c,rot,glow)

func ball(at,r,c,glow=0.,tall=1.):
    var m=SphereMesh.new()
    m.radius=r
    m.height=2.*r*tall
    return put(m,at,c,Vector3.ZERO,glow)

func pipe(a,b,r,c,r2=-1.):
    var m=CylinderMesh.new()
    m.bottom_radius=r
    m.top_radius=r if r2<0. else r2
    m.height=a.distance_to(b)
    var n=put(m,(a+b)*.5,c)
    var y=(b-a).normalized()
    var x=(Vector3.RIGHT if absf(y.x)<.9 else Vector3.BACK).cross(y).normalized()
    n.basis=Basis(x,y,x.cross(y))
    return n

func roof(at,size,c,rot=Vector3.ZERO):
    var m=PrismMesh.new()
    m.size=size
    return put(m,at,c,rot)

# A picture on a wall in a frame.
func pic(at,w,t,rot=Vector3.ZERO,frame="8a5a34",edge=.03):
    var b=Basis.from_euler(rot*PI/180.)
    var q=QuadMesh.new()
    q.size=Vector2(w,w*2./3.)
    var m=StandardMaterial3D.new()
    m.albedo_texture=t
    m.roughness=.8
    put(q,at+b.z*.022,m,rot)
    box(at,Vector3(w+edge*2.,w*2./3.+edge*2.,.04),frame,rot)

# The picture she has signed. At first it is as bright as it was on the whole screen, then the light of the room falls on it.
func last(at,w,rot=Vector3.ZERO,frame="efe6d2",edge=0.):
    var b=Basis.from_euler(rot*PI/180.)
    box(at-b.z*.012,Vector3(w+edge*2.,w*2./3.+edge*2.,.02),frame,rot)
    var q=QuadMesh.new()
    q.size=Vector2.ONE*Vector2(w,w*2./3.)
    var m=ShaderMaterial.new()
    m.shader=preload("res://shaders/signed.gdshader")
    m.set_shader_parameter("picture",tex)
    canvas=put(q,at+b.z*.002,m,rot)

# The old painter from behind on a stool.
func painter(at,yaw,coat,seat=.48,arm=true):
    var b=Basis(Vector3.UP,yaw)
    var p=func(x,y,z):return at+b*Vector3(x,y,z)
    pipe(p.call(0.,seat-.03,0.),p.call(0.,seat+.02,0.),.19,"7a5230")
    for i in 3:pipe(p.call(sin(i*2.1)*.13,seat,cos(i*2.1)*.13),p.call(sin(i*2.1)*.2,0.,cos(i*2.1)*.2),.018,"7a5230")
    var hip=p.call(0.,seat+.1,0.)
    ball(hip,.2,coat,0.,.8)
    pipe(hip,p.call(0.,seat+.5,-.05),.17,coat,.15)
    for s in [-1.,1.]:
        ball(p.call(s*.14,seat+.5,-.05),.085,coat)
        pipe(p.call(s*.1,seat+.08,-.05),p.call(s*.13,seat+.06,-.42),.085,"4a4f63",.07)
        pipe(p.call(s*.13,seat+.06,-.42),p.call(s*.13,.06,-.38),.065,"4a4f63",.05)
        box(p.call(s*.13,.04,-.44),Vector3(.09,.08,.24),"3a2a22",Vector3(0.,rad_to_deg(yaw),0.))
    if arm:
        pipe(p.call(.2,seat+.48,-.06),p.call(.3,seat+.24,-.2),.05,coat)
        pipe(p.call(.3,seat+.24,-.2),p.call(.22,seat+.34,-.46),.042,coat)
        ball(p.call(.22,seat+.35,-.49),.04,"d9a68a")
        pipe(p.call(.22,seat+.33,-.46),p.call(.2,seat+.42,-.66),.007,"c9a15a")
    pipe(p.call(-.2,seat+.48,-.06),p.call(-.24,seat+.24,-.12),.05,coat)
    pipe(p.call(-.24,seat+.24,-.12),p.call(-.1,seat+.17,-.32),.042,coat)
    pipe(p.call(0.,seat+.55,-.06),p.call(0.,seat+.66,-.08),.05,"d9a68a")
    ball(p.call(0.,seat+.76,-.1),.105,"d8d4cc",0.,1.12)
    ball(p.call(0.,seat+.8,.01),.055,"c9c4ba")

# Someone who stands, far or dark.
func someone(at,yaw,c,k=1.,step=.1,skin="d9a68a",hair="5a3a26"):
    var b=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*k)
    var p=func(x,y,z):return at+b*Vector3(x,y,z)
    for s in [-1.,1.]:
        pipe(p.call(s*.08,.85,0.),p.call(s*.09,.03,s*step),.07*k,"3e4358",.05*k)
        pipe(p.call(s*.19,1.36,0.),p.call(s*.24,.88,-s*step*.8),.04*k,c)
    pipe(p.call(0.,.8,0.),p.call(0.,1.4,0.),.15*k,c,.17*k)
    ball(p.call(0.,1.6,0.),.11*k,skin,0.,1.15)
    ball(p.call(0.,1.66,.03),.115*k,hair)

func easel(at,yaw,h=1.35):
    var b=Basis(Vector3.UP,yaw)
    for s in [-1.,1.]:pipe(at+b*Vector3(s*.42,0.,-.02),at+b*Vector3(s*.08,h+.65,-.2),.02,"8b5a34")
    pipe(at+b*Vector3(0.,0.,-.75),at+b*Vector3(0.,h+.3,-.2),.02,"8b5a34")
    box(at+b*Vector3(0.,h-.445,.03),Vector3(.95,.05,.1),"8b5a34",Vector3(0.,rad_to_deg(yaw),0.))

func light(at,c,power,far,shadow=true):
    var l=OmniLight3D.new()
    l.light_color=Color(c)
    l.light_energy=power
    l.omni_range=far
    l.shadow_enabled=shadow
    l.position=at
    world.add_child(l)

func sun(yaw,pitch,c,power):
    var l=DirectionalLight3D.new()
    l.rotation_degrees=Vector3(-pitch,yaw,0.)
    l.light_color=Color(c)
    l.light_energy=power
    l.shadow_enabled=true
    l.light_angular_distance=1.5
    world.add_child(l)

func air(sky,ambient,power):
    outside=false
    var e=Environment.new()
    e.background_mode=Environment.BG_COLOR
    e.background_color=Color(sky)
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color(ambient)
    e.ambient_light_energy=power
    e.tonemap_mode=Environment.TONE_MAPPER_ACES
    e.tonemap_white=4.
    e.ssao_enabled=true
    e.ssao_intensity=1.6
    var w=WorldEnvironment.new()
    w.environment=e
    world.add_child(w)

# Four walls and a floor with a window [x0,x1,y0,y1] in the back wall.
func shell(x0,x1,z0,z1,h,wall,floor_,win,frame="f2ead8"):
    box(Vector3((x0+x1)*.5,-.05,(z0+z1)*.5),Vector3(x1-x0,.1,z1-z0),floor_)
    box(Vector3((x0+x1)*.5,h+.05,(z0+z1)*.5),Vector3(x1-x0,.1,z1-z0),Color(wall).lightened(.2))
    for x in [x0-.05,x1+.05]:box(Vector3(x,h*.5,(z0+z1)*.5),Vector3(.1,h,z1-z0),wall)
    var a=win
    box(Vector3((x0+a[0])*.5,h*.5,z0),Vector3(a[0]-x0,h,.12),wall)
    box(Vector3((x1+a[1])*.5,h*.5,z0),Vector3(x1-a[1],h,.12),wall)
    box(Vector3((a[0]+a[1])*.5,a[2]*.5,z0),Vector3(a[1]-a[0],a[2],.12),wall)
    box(Vector3((a[0]+a[1])*.5,(h+a[3])*.5,z0),Vector3(a[1]-a[0],h-a[3],.12),wall)
    for x in [a[0],a[1]]:box(Vector3(x,(a[2]+a[3])*.5,z0),Vector3(.07,a[3]-a[2],.18),frame)
    for y in [a[2],a[3]]:box(Vector3((a[0]+a[1])*.5,y,z0),Vector3(a[1]-a[0]+.07,.07,.2),frame)
    var n=maxi(1,roundi((a[1]-a[0])/.9))
    for i in range(1,n):box(Vector3(lerpf(a[0],a[1],float(i)/n),(a[2]+a[3])*.5,z0),Vector3(.045,a[3]-a[2],.08),frame)

func label(at,w,rot=Vector3.ZERO,frame="",hue=0):
    if frame:box(at,Vector3(w+.05,w*1.25+.05,.03),frame,rot)
    var b=Basis.from_euler(rot*PI/180.)
    box(at+b.z*.02,Vector3(w,w*1.25,.01),"f3ead2",rot)
    var c=["5f8f4a","7fa3b8","d9a63c","b8503a","8d7ab0","5f8f4a"][hue%6]
    var disc=CylinderMesh.new()
    disc.top_radius=w*.36
    disc.bottom_radius=w*.36
    disc.height=.008
    put(disc,at+b*Vector3(0.,w*.14,.03),c).basis=b*Basis(Vector3.RIGHT,PI*.5)
    box(at+b*Vector3(0.,-w*.12,.034),Vector3(w*.07,w*.24,.006),"6a4028",rot)
    box(at+b*Vector3(0.,-w*.45,.03),Vector3(w*.7,w*.09,.006),"4a4452",rot)

# The office of a big farm.
func office():
    air("bcd3dc","c9d6e2",.5)
    sun(205.,30.,"fff0d0",2.6)
    shell(-3.2,3.,-1.3,5.,2.8,"d5d2c4","a58c6c",[-2.7,2.3,.95,2.45])
    # Outside: rows of roofs, tanks with her label, the milk trucks.
    box(Vector3(0.,-2.6,-40.),Vector3(160.,.2,76.),"8fae6a")
    box(Vector3(0.,-2.45,-10.),Vector3(160.,.1,7.),"b9b2a0")
    for r in 4:for i in 9:
        var at=Vector3((i-4)*8.4+r*1.5,-1.3,-19.-r*11.)
        box(at,Vector3(6.4,2.6,8.),"b0402e")
        roof(at+Vector3.UP*2.2,Vector3(7.,1.8,8.4),"4d5a68")
        box(at+Vector3(0.,-.2,4.02),Vector3(1.8,2.,.06),"f0e6d0")
    for i in 5:
        var x=-6.4+i*2.5
        pipe(Vector3(x,-2.4,-11.5),Vector3(x,1.15,-11.5),.95,"e9ecea")
        ball(Vector3(x,1.15,-11.5),.95,"d5dcdc",0.,.5)
        label(Vector3(x,-.1,-10.52),1.1,Vector3.ZERO,"",0)
    for i in 3:
        var x=-3.5+i*5.
        pipe(Vector3(x-1.5,-1.35,-8.),Vector3(x+1.2,-1.35,-8.),.62,"f0eee4")
        box(Vector3(x+1.95,-1.5,-8.),Vector3(1.,1.3,1.2),"3f7fa0")
    # The desk along the window, its papers, the telephone, the box with the new paints.
    box(Vector3(-.2,.74,-.62),Vector3(4.6,.06,1.),"6d4a30")
    for x in [-2.3,-.9,1.9]:box(Vector3(x,.37,-.62),Vector3(.5,.72,.85),"5c3d28")
    for i in 5:box(Vector3(-1.7+i*.02,.785+i*.02,-.6),Vector3(.3,.018,.4),["f4efe0","e6dcc4"][i%2],Vector3(0.,i*7.,0.))
    box(Vector3(1.55,.83,-.55),Vector3(.26,.12,.22),"2f3a44")
    pipe(Vector3(1.4,.93,-.55),Vector3(1.7,.93,-.55),.035,"2f3a44")
    box(Vector3(-.95,.8,-.35),Vector3(.42,.05,.24),"e2d3b0",Vector3(0.,14.,0.))
    for i in 6:pipe(Vector3(-1.1+i*.06,.84,-.42+i*.015),Vector3(-1.1+i*.06,.84,-.3+i*.015),.018,["b8402f","d9a63c","3f6fa0","5f8f4a","f4efe0","7a4a80"][i])
    # The crate with the canvas, the sheet that lay over it.
    box(Vector3(0.,.94,-.72),Vector3(.62,.34,.4),"c99a5a")
    for y in [.84,.94,1.04]:box(Vector3(0.,y,-.51),Vector3(.62,.07,.02),"a87a42")
    last(Vector3(0.,1.53,-.62),1.2,Vector3(-7.,0.,0.))
    ball(Vector3(-1.2,.12,.75),.42,"f3efe6",0.,.5)
    ball(Vector3(-.85,.06,1.),.32,"e9e4d8",0.,.4)
    box(Vector3(2.55,.7,.6),Vector3(.75,1.4,.6),"8b949a")
    for y in [.35,.8,1.2]:box(Vector3(2.55,y,.92),Vector3(.2,.03,.03),"d8dcde")
    label(Vector3(2.97,1.75,1.9),.6,Vector3(0.,-90.,0.),"8a5a34",0)
    painter(Vector3(.62,0.,.55),.25,"6f7f8f",.62)
    return {eye=Vector3(-1.55,2.0,3.7),look=Vector3(.12,1.15,-1.),fov=52.}

# The same house, the large kitchen, her labels in frames.
func kitchen():
    air("a9d3e6","ecd9bd",.5)
    sun(158.,33.,"ffdf9e",3.)
    shell(-3.4,3.4,-1.5,5.,2.7,"e9d9b4","b07a48",[.42,3.05,.95,2.25],"7fa3b0")
    box(Vector3(0.,-.4,-30.),Vector3(120.,.2,57.),"7fa650")
    box(Vector3(1.9,-.28,-6.),Vector3(24.,.06,1.6),"c9a670")
    # The barn, the tree, somebody young with a cow.
    box(Vector3(10.6,1.3,-19.),Vector3(8.,3.4,5.),"b0402e")
    roof(Vector3(10.6,4.,-19.),Vector3(8.6,2.2,5.6),"46525f")
    for x in [7.6,9.6,11.6]:box(Vector3(x,1.8,-16.46),Vector3(1.1,.7,.06),"f0e6d0")
    pipe(Vector3(3.9,-.3,-15.),Vector3(3.9,2.2,-15.),.3,"6a4028")
    ball(Vector3(3.8,3.6,-15.),2.1,"4f8a3c",0.,.8)
    someone(Vector3(3.55,-.3,-6.),-PI*.5,"d9723c",1.,.22,"d9a68a","8a4a22")
    var cow=Vector3(5.1,-.3,-6.)
    box(cow+Vector3(0.,.95,0.),Vector3(1.5,.62,.55),"efe4d0")
    box(cow+Vector3(-.95,1.25,0.),Vector3(.45,.32,.3),"8a4a2c",Vector3(0.,0.,-14.))
    box(cow+Vector3(-1.14,1.2,0.),Vector3(.12,.22,.24),"e9c9b0",Vector3(0.,0.,-14.))
    for x in [-.55,.55]:for z in [-.18,.18]:box(cow+Vector3(x,.33,z),Vector3(.13,.66,.13),"e9dcc8")
    pipe(Vector3(3.75,.55,-6.),cow+Vector3(-1.1,1.15,0.),.015,"d8c08a")
    # The labels.
    for i in 10:label(Vector3(-3.02+(i%5)*.68,2.2 if i<5 else 1.45,-1.42),.42,Vector3.ZERO,["8a5a34","4a4452","c9a15a"][i%3],i)
    for i in 4:label(Vector3(3.38,1.9,-.7+i*.8),.42,Vector3(0.,-90.,0.),["8a5a34","4a4452"][i%2],i+2)
    # The table, the stove, the shelf.
    box(Vector3(-.1,.76,-.35),Vector3(3.,.07,1.),"a86f3c")
    for x in [-1.45,1.25]:for z in [-.75,.05]:box(Vector3(x,.37,z),Vector3(.09,.74,.09),"7a4f2a")
    box(Vector3(-2.85,.46,.9),Vector3(.95,.92,1.1),"3f5f70")
    pipe(Vector3(-2.85,.95,.7),Vector3(-2.85,1.2,.7),.17,"c95a3c")
    box(Vector3(3.05,.44,.2),Vector3(.65,.88,2.4),"7fa3b0")
    for i in 4:pipe(Vector3(3.1,.88,-.5+i*.3),Vector3(3.1,1.12,-.5+i*.3),.055,"f3efe4")
    pipe(Vector3(1.05,.8,-.3),Vector3(1.05,.91,-.3),.045,"4f86a0")
    pipe(Vector3(-1.1,.8,-.2),Vector3(-1.1,.92,-.2),.05,"e8dcc4")
    for i in 4:pipe(Vector3(-1.1,.88,-.2),Vector3(-1.16+i*.04,1.14,-.22),.006,"8b5a34")
    last(Vector3(-.5,1.23,-.5),1.15,Vector3(-8.,0.,0.))
    pipe(Vector3(-.75,.8,-.7),Vector3(-.5,1.7,-.7),.014,"8b5a34")
    pipe(Vector3(-.25,.8,-.7),Vector3(-.5,1.7,-.7),.014,"8b5a34")
    painter(Vector3(.1,0.,.75),.25,"b06a52",.55)
    light(Vector3(-.4,2.35,1.2),"ffd59a",.6,5.,false)
    return {eye=Vector3(-1.55,1.8,3.7),look=Vector3(.45,1.25,-1.),fov=54.}

# The attic in the city.
func attic():
    air("76828e","8fa0b4",.62)
    var k="d7cbb8"
    box(Vector3(0.,-.05,1.8),Vector3(6.4,.1,7.),"8a6544")
    for i in 14:box(Vector3(-3.05+i*.46,.004,1.8),Vector3(.012,.006,7.),"6f4f34")
    # Low walls and the slopes of the roof, a window in the right one.
    box(Vector3(0.,1.7,-1.3),Vector3(6.4,3.4,.1),k)
    for s in [-1.,1.]:box(Vector3(s*3.1,.5,1.8),Vector3(.1,1.,7.),k)
    box(Vector3(-1.82,2.17,1.8),Vector3(3.7,.08,7.),Color(k).darkened(.06),Vector3(0.,0.,44.))
    for part in [[2.74,1.23,1.],[.8,3.1,1.75]]:box(Vector3(part[0],part[1],1.8),Vector3(part[2],.08,7.),Color(k).darkened(.06),Vector3(0.,0.,-44.))
    for part in [[3.6,3.4],[-1.,.5]]:box(Vector3(1.95,2.,part[0]),Vector3(1.6,.08,part[1]),Color(k).darkened(.06),Vector3(0.,0.,-44.))
    for z in [-.75,.55,1.9]:box(Vector3(1.95,2.,z),Vector3(1.7,.1,.07),"f0eee6",Vector3(0.,0.,-44.))
    for b in [[1.38,2.55],[2.5,1.46]]:box(Vector3(b[0],b[1],.6),Vector3(.07,.1,2.7),"f0eee6",Vector3(0.,0.,-44.))
    for i in 60:
        var u=fposmod(i*.618,1.)
        box(Vector3(1.95,2.,-.7+fposmod(i*.377,1.)*2.55)+Vector3(.72,-.69,0.)*(u*2.-1.)*.75,Vector3(.16,.012,.012),"dfe9f2",Vector3(0.,0.,-44.),.7)
    # The roofs of the city beyond.
    for i in 16:
        var at=Vector3(5.+fposmod(i*.7,1.)*7.,-1.5+fposmod(i*.37,1.)*2.,-6.+i*1.1)
        box(at,Vector3(2.4,4.5,1.5),["7d6f74","8c7a70","6f7886"][i%3])
        roof(at+Vector3.UP*2.8,Vector3(2.7,1.2,1.7),["5a4b52","4d5766"][i%2])
        box(at+Vector3(.4,3.2,0.),Vector3(.3,.9,.3),"7a5a50")
    box(Vector3(-.2,3.42,1.8),Vector3(1.6,.1,7.),Color(k).darkened(.1))
    last(Vector3(-.1,1.35,-.1),1.2,Vector3(-7.,0.,0.))
    easel(Vector3(-.1,0.,-.06),0.,1.35)
    var i_=0
    for a in [[-2.05,1.15,.62,0],[-1.25,1.72,.55,1],[-2.05,.55,.5,2],[.95,1.85,.6,1],[1.05,1.25,.5,2],[-.35,2.42,.5,0],[.38,2.36,.42,2]]:
        pic(Vector3(a[0],a[1]+.1,-1.23),a[2],work(i_),Vector3.ZERO,"8a5a34",.02)
        i_+=1
    for i in 3:pic(Vector3(2.55,.42,.2+i*.12),.95,work(7+i),Vector3(-12.,-62.,0.),"efe6d2",0.)
    # The apron of the mother, all in paint.
    var apron=preload("res://scripts/apron.gd")
    var n=MeshInstance3D.new()
    var spots=[[-.3,.3,.13,"3f6fa0"],[.35,.55,.16,"d9a63c"],[-.1,.72,.15,"b8402f"],[.5,.25,.1,"5f8f4a"],[-.55,.6,.12,"f0c060"],[.1,.42,.09,"7a4a80"],[-.4,.88,.12,"3f6fa0"],[.4,.8,.1,"b8402f"]]
    n.mesh=apron.cloth(func(u,v,c):
        for s in spots:if Vector2(u-s[0],(v-s[1])*1.6).length()<s[2]:return Color(s[3])
        return c)
    var m=StandardMaterial3D.new()
    m.vertex_color_use_as_albedo=true
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    n.material_override=m
    n.position=Vector3(1.75,1.62,-1.24)
    world.add_child(n)
    ball(Vector3(1.75,1.63,-1.22),.015,"3a3a40")
    # A table with paints and the wireless.
    box(Vector3(-1.75,.68,.35),Vector3(1.05,.05,.6),"7a5230")
    for x in [-2.2,-1.3]:for z in [.12,.58]:box(Vector3(x,.33,z),Vector3(.05,.66,.05),"5c3d28")
    box(Vector3(-2.02,.84,.3),Vector3(.38,.26,.16),"8a4a2c")
    ball(Vector3(-2.12,.85,.38),.08,"d9c08a",0.,1.)
    for i in 7:pipe(Vector3(-1.7+i*.07,.73,.3+fposmod(i*.4,1.)*.2),Vector3(-1.72+i*.075,.73,.42+fposmod(i*.4,1.)*.2),.02,["b8402f","d9a63c","3f6fa0","5f8f4a","f4efe0","7a4a80","3a3a40"][i])
    pipe(Vector3(-1.42,.7,.2),Vector3(-1.42,.84,.2),.05,"c9d0d0")
    for i in 5:pipe(Vector3(-1.42,.8,.2),Vector3(-1.5+i*.04,1.08,.18),.006,"8b5a34")
    box(Vector3(-2.35,.98,-1.1),Vector3(.03,.03,.03),k)
    pipe(Vector3(-1.05,.0,-.9),Vector3(-1.05,1.75,-.9),.015,"3a3a40")
    pipe(Vector3(-1.05,1.75,-.9),Vector3(-.75,1.95,-.6),.012,"3a3a40")
    ball(Vector3(-.75,1.93,-.58),.06,"ffd9a0",3.).cast_shadow=0
    light(Vector3(-.7,1.88,-.5),"ffc890",1.1,3.6)
    var l=SpotLight3D.new()
    l.position=Vector3(4.4,4.6,.8)
    world.add_child(l)
    l.look_at(Vector3(-.2,.8,.3))
    l.light_color=Color("a9c0da")
    l.light_energy=7.
    l.spot_range=12.
    l.spot_angle=32.
    l.shadow_enabled=true
    painter(Vector3(.52,0.,1.12),.22,"5f7f86",.5)
    return {eye=Vector3(-1.35,1.72,4.3),look=Vector3(.28,1.3,-1.),fov=54.}

# The big white hall in the evening.
func hall():
    air("2c3550","aeb6cc",.5)
    box(Vector3(0.,-.05,4.),Vector3(16.,.1,20.),"b9a68c")
    box(Vector3(0.,2.5,-3.),Vector3(16.,5.,.2),"efece4")
    for s in [-1.,1.]:box(Vector3(s*6.,2.5,4.),Vector3(.2,5.,14.),"e6e3dc")
    # A doorway to the next hall on the left and windows with the evening under the ceiling.
    box(Vector3(0.,5.05,4.),Vector3(16.,.1,20.),"dcd9d2")
    for i in 5:box(Vector3(-4.4+i*2.2,4.99,1.5),Vector3(1.1,.02,6.),"6a7fb0",Vector3.ZERO,.5)
    box(Vector3(4.55,1.35,-2.88),Vector3(1.7,2.7,.06),"4a4452")
    box(Vector3(4.55,1.33,-2.84),Vector3(1.5,2.6,.02),"8a7a68",Vector3.ZERO,.35)
    last(Vector3(0.,2.05,-2.86),3.3,Vector3.ZERO,"5c3d28",.05)
    pic(Vector3(-3.4,2.05,-2.86),1.5,work(0),Vector3.ZERO,"5c3d28",.04)
    for i in 4:
        pic(Vector3(-5.86,2.,-1.6+i*2.3),1.5,work(1+i*2),Vector3(0.,90.,0.),"5c3d28",.04)
        pic(Vector3(5.86,2.,-1.6+i*2.3),1.5,work(2+i*2),Vector3(0.,-90.,0.),"5c3d28",.04)
    for x in [-3.4,0.]:
        var l=SpotLight3D.new()
        l.position=Vector3(x,4.7,.6)
        world.add_child(l)
        l.look_at(Vector3(x,1.9,-2.9))
        l.light_color=Color("ffe9c8")
        l.light_energy=5. if x==0. else 3.
        l.spot_range=8.
        l.spot_angle=32.
        l.shadow_enabled=true
    # The bench and the painter on it.
    box(Vector3(0.,.44,1.9),Vector3(2.2,.09,.55),"7a5a40")
    for x in [-.85,.85]:box(Vector3(x,.2,1.9),Vector3(.09,.4,.45),"4a4452")
    painter(Vector3(.35,0.,1.9),0.,"7a4a50",.48,false)
    # The last visitors go.
    someone(Vector3(3.9,0.,-1.7),PI*-.12,"4d5a70",1.05,.16)
    someone(Vector3(3.3,0.,-1.35),PI*-.12,"8a5a4a",.97,-.14,"d9a68a","2f2a2a")
    someone(Vector3(4.75,0.,-2.5),0.,"5a5048",1.02,.14)
    return {eye=Vector3(-1.7,1.6,6.3),look=Vector3(.35,1.75,-3.),fov=54.}

# The sea chest of the father.
func chest(into,at=Vector3.ZERO,yaw=0.,k=1.):
    world=into
    var b=Basis(Vector3.UP,yaw)
    var r=Vector3(0.,rad_to_deg(yaw),0.)
    box(at+b*Vector3(0.,.2,0.)*k,Vector3(.86,.4,.46)*k,"2f5a66",r)
    box(at+b*Vector3(0.,.44,0.)*k,Vector3(.9,.09,.5)*k,"3a6b78",r)
    for x in [-.3,.3]:box(at+b*Vector3(x,.24,0.)*k,Vector3(.05,.49,.51)*k,"7a5230",r)
    box(at+b*Vector3(0.,.36,.24)*k,Vector3(.09,.12,.03)*k,"c9a15a",r)

# Between two milkings: the bench under the apple tree.
func bench():
    var seat=Vector3(-4.72,0.,2.3)
    painter(seat,PI*.5+.35,"8a6a9a",.42)
    last(Vector3(-5.3,1.,2.72),.84,Vector3(-20.,62.,0.))
    chest(self,Vector3(-5.75,0.,3.75),.9)
    pipe(Vector3(-5.65,.49,3.6),Vector3(-5.65,.59,3.6),.045,"4f86a0")
    pipe(Vector3(-5.85,.49,3.8),Vector3(-5.85,.59,3.8),.045,"e8dcc4")
    for i in 5:pipe(Vector3(-5.72+i*.05,.5,3.92),Vector3(-5.74+i*.055,.5,4.05),.016,["b8402f","d9a63c","3f6fa0","5f8f4a","f4efe0"][i])
    return {eye=Vector3(-3.35,1.95,4.55),look=Vector3(-5.75,1.05,2.05),fov=56.}

# His cap: a dark band, a white top and a short peak.
func cap(into):
    world=into
    pipe(Vector3.ZERO,Vector3(0.,.045,0.),.098,"27324a",.1)
    pipe(Vector3(0.,.045,0.),Vector3(0.,.085,0.),.1,"f1ece0",.128)
    pipe(Vector3(0.,.085,0.),Vector3(0.,.1,0.),.128,"f1ece0",.09)
    box(Vector3(0.,.004,.105),Vector3(.13,.008,.075),"1c2233",Vector3(18.,0.,0.))
    ball(Vector3(0.,.04,.103),.014,"d9a63c")

func mug(into,c):
    world=into
    pipe(Vector3.ZERO,Vector3(0.,.09,0.),.04,c,.043)
    pipe(Vector3(0.,.086,0.),Vector3(0.,.0905,0.),.037,"6a4028")
    for a in [[.07,.02,.075,.035],[.075,.035,.075,.06],[.075,.06,.04,.075]]:pipe(Vector3(a[0],a[1],0.),Vector3(a[2],a[3],0.),.006,c)
