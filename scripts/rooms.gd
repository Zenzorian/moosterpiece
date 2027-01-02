extends Node3D
# The five places where the last picture is signed, one for each ending of story.gd: the office of a big farm, the kitchen with the labels,
# the bench under the apple tree, the attic in the city and the hall of the gallery. Source/rooms.py makes them with the light in them.
# The first three stand in the farm itself, so that its valley is outside of their windows. build() returns where the view comes to rest,
# in the room, and what finale.gd has to know about the farm around it.
const SETS=["office","kitchen","bench","attic","hall"]
# Where a room stands in the yard, the share of the day, and what of the farm is not there any more.
const PLACES={
    0:{at=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-22.,4.4,-3.)),hour=.16,gone=[]},
    1:{at=Transform3D(Basis(Vector3.UP,1.08),Vector3(8.6,.25,8.2)),hour=.7,gone=["Cottage","Garden/Brush crock","Garden/North border","Garden/Unfinished study","Painter"]},
    2:{at=Transform3D.IDENTITY,hour=.86,gone=[]},
}
# Where the view rests in the room: the eyes, what they look at and how wide.
const VIEWS=[[Vector3(-1.55,2.0,3.7),Vector3(.12,1.15,-1.),52.],[Vector3(-1.55,1.8,3.7),Vector3(.45,1.25,-1.),54.],[Vector3(-3.35,1.95,4.55),Vector3(-5.75,1.05,2.05),56.],
    [Vector3(-1.35,1.72,4.3),Vector3(.28,1.3,-1.),54.],[Vector3(-1.7,1.6,6.3),Vector3(.35,1.75,-3.),54.]]
# The signed picture: its middle, its width, how it leans, and the light round it.
const CANVAS=[[Vector3(0.,1.53,-.62),1.2,Vector3(-7.,0.,0.),Vector3(.42,.42,.44)],[Vector3(-.5,1.23,-.5),1.15,Vector3(-8.,0.,0.),Vector3(.5,.47,.42)],[Vector3(-5.3,1.,2.72),.84,Vector3(-20.,62.,0.),Vector3(.42,.36,.40)],
    [Vector3(-.1,1.35,-.1),1.2,Vector3(-7.,0.,0.),Vector3(.44,.43,.44)],[Vector3(0.,2.05,-2.86),3.3,Vector3.ZERO,Vector3(.4,.4,.42)]]
# The sky over the city: grey in the rain, blue over the gallery in the evening.
const AIR={3:Color("8f9db2"),4:Color("46598f")}
# The lamps of the room: from where, to where (nowhere: a bulb), the colour, how bright, how far, how wide.
const LAMPS={
    3:[[Vector3(-.74,1.84,-.56),null,"ffc890",1.5,4.2,0.],[Vector3(4.6,4.9,.7),Vector3(-.2,.6,.4),"b4c8e0",5.,12.,30.]],
    4:[[Vector3(0.,4.6,.7),Vector3(0.,1.95,-2.9),"ffe6c0",9.,9.,30.],[Vector3(-3.4,4.6,.7),Vector3(-3.4,1.9,-2.9),"ffe6c0",5.,9.,24.],[Vector3(5.6,2.9,-4.8),null,"ffdcb0",1.2,5.,0.]],
}
# What the mother's apron has got from the brushes: where, how large, the colour.
const SPOTS=[[-.3,.3,.13,"3f6fa0"],[.35,.55,.16,"d9a63c"],[-.1,.72,.15,"b8402f"],[.5,.25,.1,"5f8f4a"],[-.55,.6,.12,"f0c060"],[.1,.42,.09,"7a4a80"],[-.4,.88,.12,"3f6fa0"],[.4,.8,.1,"b8402f"]]
# The granddaughter with a cow, behind the kitchen window: seconds until they set out, metres before the cow, the way along the barn.
# They are in the window while she says that the girl milks now.
const WAIT=9.
const LEAD=2.1
const LANE=[Vector3(12.5,0.,.3),Vector3(6.5,0.,.15),Vector3(.5,0.,.1),Vector3(-4.,0.,-1.2),Vector3(-12.,0.,-1.6)]
# The last visitors: seconds until they go, to the door, through it and away behind the wall.
const LEAVE=[7.5,6.2,8.6]
const PACE=.72
const STEP=.58
var model
var parts={}
var canvas
var which=0
var t=0.
var herd
var cow=-1
var rope
var ways=[]

# picture: the signed one, others: what hangs on her walls.
func build(n,picture,others):
    which=n
    if PLACES.has(n):transform=PLACES[n].at
    model=load("res://meshes/end_%s.glb"%SETS[n]).instantiate()
    add_child(model)
    for m in model.find_children("*","MeshInstance3D",true,false):
        var k=str(m.name)
        parts[k]=m
        # A summer with few pictures shows some of them twice, one without any the last one.
        if k.begins_with("Work"):m.material_override=image(others[int(k)%others.size()] if others else picture)
        elif k=="Labels":m.material_override=image(preload("res://art/Labels.webp"))
        elif k=="OutLabels":
            m.material_override=preload("res://scripts/painter.gd").finish_of(Color.WHITE)
            m.material_override.set_shader_parameter("picture",preload("res://art/Labels.webp"))
        elif k=="Yard" or n==2:m.material_override=preload("res://shaders/brush.tres")
        elif k.begins_with("Kid"):m.material_override=preload("res://shaders/truck.tres")
        elif k=="Glass":
            m.material_override=ShaderMaterial.new()
            m.material_override.shader=preload("res://shaders/drops.gdshader")
            m.cast_shadow=0
        else:
            m.material_override=preload("res://shaders/studio.tres")
            # The walls have one side only, they keep out the sun from the other one too.
            m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
    last(picture,CANVAS[n])
    if AIR.has(n):
        var air=WorldEnvironment.new()
        air.environment=Environment.new()
        air.environment.background_mode=Environment.BG_COLOR
        air.environment.background_color=AIR[n]
        add_child(air)
    for l in LAMPS.get(n,[]):lamp(l)
    if n==2:
        # The chest of the father is her table now.
        var things=load("res://meshes/end_things.glb").instantiate()
        var chest=things.get_node("Chest")
        chest.owner=null
        chest.reparent(model,false)
        chest.transform=Transform3D(Basis(Vector3.UP,.9),Vector3(-5.75,0.,3.75))
        chest.material_override=preload("res://shaders/brush.tres")
        things.free()
    if n==3:apron()
    if n==4:for i in 3:
        var from=parts["Guest%d"%i].position
        ways.append(way([from,Vector3(4.55,0.,-2.7),Vector3(4.7,0.,-4.3),Vector3(8.8,0.,-4.9)]))
    var v=VIEWS[n]
    return {eye=v[0],look=v[1],fov=v[2]}

func lamp(l):
    var n=SpotLight3D.new() if l[1]!=null else OmniLight3D.new()
    add_child(n)
    n.position=l[0]
    n.light_color=Color(l[2])
    n.light_energy=l[3]
    n.shadow_enabled=true
    n.shadow_blur=1.5
    if l[1]==null:
        n.omni_range=l[4]
        return
    n.look_at(to_global(l[1]))
    n.spot_range=l[4]
    n.spot_angle=l[5]

func apron():
    var n=MeshInstance3D.new()
    n.mesh=preload("res://scripts/apron.gd").cloth(func(u,v,c):
        for s in SPOTS:if Vector2(u-s[0],(v-s[1])*1.6).length()<s[2]:return Color(s[3])
        return c)
    n.material_override=preload("res://shaders/studio.tres").duplicate()
    n.material_override.set_shader_parameter("around",Vector3(.26,.26,.29))
    n.position=Vector3(2.02,1.56,-1.25)
    add_child(n)

# A walk through these places, round the corners.
static func way(points):
    var c=Curve3D.new()
    for i in points.size():
        var on=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])*.18
        c.add_point(points[i],-on,on)
    return c

# The farm round the room gets its hour and loses what stood in this place. The herd grazes, nobody milks. The game loads it again
# afterwards, see finale.gd.
func arrange(farm):
    if not PLACES.has(which):return
    for k in PLACES[which].gone:farm.get_node(k).hide()
    farm.daylight_cycle.phase=PLACES[which].hour
    farm.daylight(PLACES[which].hour)
    farm.father.hide()
    for c in farm.cats:
        c.set_process(false)
        c.hide()
    herd=farm.herd
    herd.home()
    herd.grazing_only=true
    herd.set_process(true)
    if which!=1:return
    cow=mini(3,herd.get_child_count()-1)
    herd.pace=.8
    herd.leave(cow)
    herd.route[cow]=way(LANE)
    herd.clear[cow]=0.
    rope=MeshInstance3D.new()
    rope.mesh=CylinderMesh.new()
    rope.mesh.top_radius=.011
    rope.mesh.bottom_radius=.011
    rope.mesh.height=1.
    rope.mesh.radial_segments=5
    rope.material_override=StandardMaterial3D.new()
    rope.material_override.albedo_color=Color("a98f62")
    rope.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    parts.Kid.add_child(rope)

# Somebody walks: legs and arms after so many metres.
func stride(k,s,far=1.,arms=1.):
    var a=s*PI/STEP
    for i in 2:
        var u=sin(a+PI*i)
        parts[k+"Leg%d"%i].rotation.x=(.34*u+.04)*far
        parts[k+"Shin%d"%i].rotation.x=-(.10+.62*maxf(0.,cos(a+PI*i)))*far
        parts[k+"Arm%d"%i].rotation.x=-.28*u*far*arms
    parts[k+"Head"].rotation.y=.04*sin(a)
    return .018*absf(cos(a))*far

func go(k,line,s,at=Transform3D.IDENTITY):
    s=clampf(s,0.,line.get_baked_length()-.12)
    var p=line.sample_baked(s)
    var on=line.sample_baked(s+.1)-p
    parts[k].transform=at*Transform3D(Basis(Vector3.UP,atan2(-on.x,-on.z)),p)

# finale.gd calls it as soon as the room is there.
func advance(dt):
    t+=dt
    # She breathes, looks from the place she paints to the whole and back, the brush goes on.
    if "PainterHead" in parts:
        var up=smoothstep(.2,.8,sin(t*.42))
        parts.PainterHead.rotation=Vector3(.05*up+.012*sin(t*1.3),-.07*up,.03*sin(t*.31))
        if "PainterArm" in parts:parts.PainterArm.rotation=Vector3(.022*sin(t*2.3)*(1.-up)-.05*up,.03*sin(t*1.7+1.)*(1.-up),.012*sin(t*3.1))
    for i in ways.size():
        var s=maxf(0.,t-LEAVE[i])*PACE
        var k="Guest%d"%i
        go(k,ways[i],s)
        parts[k].position.y=stride(k,s,smoothstep(0.,.5,s)*(1. if s<ways[i].get_baked_length()-.2 else 0.))
        parts[k+"Head"].rotation.y+=.5*smoothstep(1.5,3.,t+i)*(1.-smoothstep(LEAVE[i]-1.5,LEAVE[i],t))*[-.5,.9,0.][i]
    if cow>=0:lead()

func lead():
    if t<WAIT:herd.distance[cow]=0.
    var s=herd.distance[cow]+LEAD
    var k="Kid"
    var line=herd.route[cow]
    go(k,line,s,model.global_transform.affine_inverse())
    var p=parts.Kid.global_position
    parts.Kid.global_position.y=herd.ground(p)+stride(k,s,1.,1.)
    # The hand behind her holds the rope to the halter.
    parts.KidArm1.rotation.x=-.55+.04*sin(s*PI/STEP)
    var hand=parts.KidArm1.global_transform*Vector3(.03,-.5,-.06)
    var rig=herd.rigs[cow]
    var head=rig.global_transform*rig.get_bone_global_pose(herd.bone["Head"])*Vector3(.24,-.12,0.)
    var d=head-hand
    rope.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(1.,d.length(),1.)),hand+d*.5)

func image(tex):
    var m=ShaderMaterial.new()
    m.shader=preload("res://shaders/signed.gdshader")
    m.set_shader_parameter("picture",tex)
    return m

# The picture she has signed. At first it is as bright as it was on the whole screen, then the light of the room falls on it.
func last(tex,place):
    canvas=MeshInstance3D.new()
    canvas.mesh=QuadMesh.new()
    canvas.mesh.size=Vector2(place[1],place[1]*2./3.)
    canvas.material_override=image(tex)
    canvas.material_override.set_shader_parameter("baked",false)
    canvas.material_override.set_shader_parameter("around",place[3])
    canvas.position=place[0]
    canvas.rotation_degrees=place[2]
    add_child(canvas)
