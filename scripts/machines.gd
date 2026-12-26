extends Node3D
# Machines on the deck: the milking machine at the stool that the player works, machines on slots 2..4 that wash and milk by
# themselves, the autowashers, the pipes and the cow sensor. All slots share one wash pail and one store of milk (milking.pail).

# The rim of the hopper on the tank. The lid is too high for the player, the milk goes in here.
const HOPPER=Vector3(-15.76,1.08,10.19)
# The milking machine at the stool: its post between the player and the cow, right of the udder in the view, how high the pump handle
# turns on it, the handle's length and how far it swings. The cups hang on the post until they are on the cow.
const POST=Vector3(-8.6,.56,-5.5)
const HIGH=.3
const HANDLE=.18
const SWING=.5
# Strokes of the pump per second, and seconds a machine on slots 2..4 takes for a cow.
const STROKES=1.4
const AUTO=5.5
# The milk intake: with the pipes it takes the place of the milk pail. Its column stands in a sleeve behind the deck, on the side of the
# garden, IN metres are from there to the middle of the udder. RISE is the height of its arm below the deck and over it.
const COLUMN=Vector3(-8.74,0.,-6.645)
const IN=Vector2(-.118,.745)
const RISE=Vector2(.29,.61)
# The basin of the cloth that is rinsed by itself, and the cooler, seen from the tank.
const BASIN=Vector3(-7.32,0.,-4.98)
const COOLER=Vector3(-.72,0.,-1.5)
const TEAL=Color("1d6468")
const STEEL=Color("94a5ae")
const NAVY=Color("2b4468")
const DARK=Color("34363f")
const BRASS=Color("d99f43")
const COPPER=Color("b8683c")
const RUBBER=Color("4a4650")

@onready var game=get_parent()
@onready var herd=game.get_node("Herd")
@onready var milking=game.milking
# Set by upgrades: what there is, how many of the slots 2..4 have a machine, and which of the things for better milk stand at the tank.
var basin=false
var wash=false
var spring=false
var rig=false
var bays=0
var pipes=false
var sensor=false
var care=[false,false,false,false,false]
# Seconds to clean the dirtiest udder, cows per pail of water, seconds the player pumps for a full cow.
var wash_time=1.
var water=1
var rig_time=1.
# Per slot: the cow being served, cups on her teats, brush and claw reach 0..1.
var served_by=[-1,-1,-1,-1]
var cups=[[],[],[],[]]
var brush=[0.,0.,0.,0.]
var claw=[0.,0.,0.,0.]
# How far the cups at the stool have come from the post to the cow, and where the pump handle is in its swing, in strokes.
var carried=0.
var beat=0.
var stands=[]
var lamps=[]
var brushes=[]
var claws=[]
var cup_meshes=[]
var hoses=[]
var handle:MeshInstance3D
var line:MeshInstance3D
var tub:MeshInstance3D
var extras:MeshInstance3D
# The intake, the milk in its funnel and how much of it there is, 0..1.
var intake:MeshInstance3D
var pool:MeshInstance3D
var fed=0.
var solids=[]
# What the models were built for.
var built=[]
var shapes={}
var glow=[]
var paint=preload("res://shaders/brush.tres")

func _ready():
    for c in ["6d6a5c","7be07a","ffb43c"]:
        var mat=StandardMaterial3D.new()
        mat.albedo_color=Color(c)
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        glow.append(mat)
    var bulb=SphereMesh.new()
    bulb.radius=.075
    bulb.height=.15
    bulb.radial_segments=16
    bulb.rings=8
    var roller=model([[tube(.035,.4),Vector3.ZERO,STEEL,Vector3(0,0,90)],[tube(.085,.32,10),Vector3.ZERO,Color("e6c25a"),Vector3(0,0,90)]])
    # Eight ridges make the rotation of the brush readable.
    var ridges=[]
    for i in 8:ridges.append([block(.32,.02,.024),Vector3(0.,cos(i*PI/4.),sin(i*PI/4.))*.088,Color("b9812f"),Vector3(rad_to_deg(i*PI/4.),0,0)])
    var bristles=model(ridges)
    var bar=model([[tube(.028,1.),Vector3(.2,-.08,-.5),STEEL,Vector3(90,0,0)],[block(.05,.1,.05),Vector3(.2,-.04,0.),DARK]])
    var grip=model([[tube(.028,1.),Vector3(.22,0.,-.5),STEEL,Vector3(90,0,0)],[tube(.12,.035,18),Vector3.ZERO,STEEL],[tube(.05,.07,12),Vector3(0.,.03,0.),DARK],[block(.24,.03,.05),Vector3(.12,0.,0.),DARK]])
    var cup=model([[tube(.024,.1,12),Vector3(0.,.0,0.),STEEL],[tube(.028,.018,12),Vector3(0.,.05,0.),RUBBER],[tube(.009,.13,8),Vector3(0.,-.11,0.),RUBBER]])
    for k in 4:
        var at=herd.station+Vector3(herd.SLOTS[k],0.,0.)
        stands.append(piece(null,at))
        lamps.append(piece(bulb,at+Vector3(.42,2.02,-1.06),glow[0]))
        lamps[k].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        brushes.append(piece(bar,at))
        for m in [roller,bristles]:
            var r=MeshInstance3D.new()
            r.mesh=m
            r.material_override=paint
            brushes[k].add_child(r)
        claws.append(piece(grip,at))
        cup_meshes.append([])
        for q in 4:cup_meshes[k].append(piece(cup,at))
    for q in 4:hoses.append(piece(model([[tube(.007,1.,8),Vector3.ZERO,RUBBER]]),POST))
    handle=piece(model([[tube(.01,HANDLE),Vector3(HANDLE*.5,0.,0.),STEEL,Vector3(0,0,90)],[tube(.016,.12,12),Vector3(HANDLE,0.,0.),Color("9b6236"),Vector3(90,0,0)]]),POST+Vector3.UP*HIGH)
    line=piece(null,Vector3.ZERO)
    tub=piece(model([[ring(.25,.2,.17),Vector3(0.,.1,0.),TEAL],[tube(.245,.01,24),Vector3(0.,.168,0.),Color("a9c4c4")],[hoop(.235,.262),Vector3(0.,.185,0.),NAVY],[block(.2,.03,.13),Vector3(-.02,.17,.02),Color("fff0c8"),Vector3(4,25,6)],[block(.2,.032,.02),Vector3(-.02,.171,.05),Color("b44637"),Vector3(4,25,6)]]),BASIN)
    extras=piece(null,game.tank.position)
    var far=IN.length()
    intake=piece(model(bent([Vector3(0.,-.4,0.),Vector3(0.,-.045,0.),Vector3(.013,-.013,0.),Vector3(.045,0.,0.),Vector3(far-.04,0.,0.),Vector3(far-.012,.01,0.),Vector3(far,.035,0.)],.018,COPPER)
        +[[tube(.024,.035,14),Vector3(0.,-.075,0.),BRASS],[tube(.027,.03,14),Vector3(far,.04,0.),BRASS],[ring(.118,.027,.085),Vector3(far,.0925,0.),Color("dcd8cb")],[tube(.03,.004,14),Vector3(far,.057,0.),DARK],[hoop(.113,.124),Vector3(far,.134,0.),BRASS]]),COLUMN)
    pool=MeshInstance3D.new()
    pool.mesh=tube(game.ROUND,.002,24)
    pool.material_override=milking.surface
    intake.add_child(pool)
    # The player does not walk through the basin and the cooler.
    for s in [[tub,Vector3(.5,.6,.5)],[extras,Vector3(.7,1.8,.6),COOLER]]:
        var body=StaticBody3D.new()
        var shape=CollisionShape3D.new()
        shape.shape=BoxShape3D.new()
        shape.shape.size=s[1]
        s[0].add_child(body)
        body.add_child(shape)
        if s.size()>2:body.position=s[2]
        solids.append(shape)
    build()

func piece(mesh,at,mat=paint):
    var m=MeshInstance3D.new()
    m.mesh=mesh
    m.material_override=mat
    m.position=at
    add_child(m)
    return m

func block(x,y,z):
    var m=BoxMesh.new()
    m.size=Vector3(x,y,z)
    return m

func tube(r,h,sides=10):
    var m=CylinderMesh.new()
    m.top_radius=r
    m.bottom_radius=r
    m.height=h
    m.radial_segments=sides
    m.rings=0
    return m

# An open wall, wider at the top.
func ring(top,bottom,h):
    var m=tube(top,h,24)
    m.bottom_radius=bottom
    m.cap_top=false
    m.cap_bottom=false
    return m

func hoop(inner,outer):
    var m=TorusMesh.new()
    m.inner_radius=inner
    m.outer_radius=outer
    m.rings=24
    m.ring_segments=8
    return m

# A bent tube through some points.
func bent(points,r,color):
    var parts=[]
    for i in points.size()-1:
        var d=points[i+1]-points[i]
        parts.append([tube(r,d.length()+r),(points[i]+points[i+1])*.5,color,Basis(Quaternion(Vector3.UP,d.normalized())).get_euler()*180./PI])
    return parts

# A primitive as arrays. They come back from the graphics card, which takes longer than all the rest, so each is asked for once.
func arrays(mesh):
    var key=[mesh.size] if mesh is BoxMesh else [mesh.inner_radius,mesh.outer_radius] if mesh is TorusMesh else [mesh.top_radius,mesh.bottom_radius,mesh.height,mesh.radial_segments]
    if not shapes.has(key):shapes[key]=mesh.get_mesh_arrays()
    return shapes[key]

# Merge [primitive, position, colour, rotation in degrees] parts into one mesh with vertex colours for the brush shader.
func model(parts):
    var points=PackedVector3Array()
    var normals=PackedVector3Array()
    var colors=PackedColorArray()
    var index=PackedInt32Array()
    for p in parts:
        var b=Basis.from_euler(p[3]*PI/180.) if p.size()>3 else Basis.IDENTITY
        var a=arrays(p[0])
        var first=points.size()
        for i in a[Mesh.ARRAY_INDEX]:index.append(first+i)
        points.append_array(Transform3D(b,p[1])*a[Mesh.ARRAY_VERTEX])
        normals.append_array(Transform3D(b,Vector3.ZERO)*a[Mesh.ARRAY_NORMAL])
        var paints=PackedColorArray()
        paints.resize(points.size()-first)
        paints.fill(p[2])
        colors.append_array(paints)
    var flat=PackedVector2Array()
    flat.resize(points.size())
    var all=[]
    all.resize(Mesh.ARRAY_MAX)
    all[Mesh.ARRAY_VERTEX]=points
    all[Mesh.ARRAY_NORMAL]=normals
    all[Mesh.ARRAY_COLOR]=colors
    all[Mesh.ARRAY_TEX_UV]=flat
    all[Mesh.ARRAY_TEX_UV2]=flat
    all[Mesh.ARRAY_INDEX]=index
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,all)
    return mesh

# Rebuild the models after a purchase that changes them. Heights are from the deck, which is .56 above the ground.
func build():
    var now=[bays,wash,spring,sensor,rig,pipes,basin,care,game.retired]
    if now==built:return
    built=now
    for k in 4:
        var parts=[]
        var here=k<=bays if k else not game.retired
        if here and (k or wash or sensor):
            parts=[[block(1.5,.23,.62),Vector3(-.1,-.455,-1.06),Color("8d8a86")],[tube(.032,2.36),Vector3(.42,.8,-1.06),DARK],[tube(.1,.03,14),Vector3(.42,2.1,-1.06),NAVY],[tube(.045,.05,12),Vector3(.42,1.95,-1.06),BRASS]]
            if wash:
                parts+=[[tube(.21,.86,18),Vector3(-.58,.09,-1.06),Color("9b6236")],[tube(.218,.05,18),Vector3(-.58,-.16,-1.06),DARK],[tube(.218,.05,18),Vector3(-.58,.36,-1.06),DARK],[block(.3,.16,.12),Vector3(-.3,.13,-.86),TEAL],[tube(.022,.4),Vector3(-.4,-.12,-.88),COPPER]]
            if spring:
                parts+=[[tube(.17,.5,18),Vector3(-.58,.8,-1.06),STEEL],[tube(.18,.04,18),Vector3(-.58,1.06,-1.06),NAVY],[tube(.022,.66),Vector3(-.36,.7,-1.06),COPPER],[tube(.022,.26),Vector3(-.47,1.02,-1.06),COPPER,Vector3(0,0,90)],[tube(.05,.03,14),Vector3(-.58,.84,-.88),BRASS,Vector3(90,0,0)]]
            if k:
                parts+=[[block(.56,1.2,.4),Vector3(.06,.26,-1.08),TEAL],[block(.6,.05,.44),Vector3(.06,.88,-1.08),NAVY],[block(.44,.5,.02),Vector3(.06,.5,-.87),STEEL],[tube(.07,.03,16),Vector3(-.05,.6,-.86),BRASS,Vector3(90,0,0)],[tube(.05,.035,16),Vector3(-.05,.6,-.858),Color("fff4d6"),Vector3(90,0,0)],[tube(.045,.03,12),Vector3(.17,.6,-.86),COPPER,Vector3(90,0,0)],[block(.36,.05,.03),Vector3(.06,.34,-.86),NAVY]]
            if k:
                parts+=[[tube(.15,.42,18),Vector3(.06,1.11,-1.08),STEEL],[tube(.16,.04,18),Vector3(.06,1.33,-1.08),BRASS],[block(.34,.2,.2),Vector3(-.22,.02,-.84),NAVY]]
            if sensor:
                parts+=[[block(.16,.13,.13),Vector3(.42,1.5,-1.),NAVY],[tube(.04,.04,14),Vector3(.42,1.5,-.92),BRASS,Vector3(90,0,0)],[tube(.026,.05,12),Vector3(.42,1.5,-.915),Color("c9402f"),Vector3(90,0,0)]]
        # The post of the machine at the stool, with the pump on it and a hook for the cups.
        if k==0 and here and rig:
            var at=POST-stands[0].position
            parts+=[[tube(.014,.26),at+Vector3(0.,.13,0.),DARK],[block(.1,.016,.1),at+Vector3(0.,.008,0.),DARK],[tube(.036,.1,16),at+Vector3(0.,.24,0.),TEAL],[tube(.04,.012,16),at+Vector3(0.,.295,0.),BRASS],[tube(.012,.05,10),at+Vector3(0.,HIGH,0.),BRASS,Vector3(90,0,0)],[tube(.006,.19),at+Vector3(-.095,.27,0.),STEEL,Vector3(0,0,90)]]
            # The milk runs over the edge of the deck into the pail, or into the pipe before it.
            parts+=bent([at+Vector3(0.,.12,.03),at+Vector3(-.01,.07,.2)]+([at+Vector3(-.01,.02,.27),at+Vector3(-.01,-.2,.29)] if pipes else [at+Vector3(-.05,.02,.33),at+Vector3(-.13,-.16,.4),at+Vector3(-.2,-.33,.44)]),.011,RUBBER)
        stands[k].mesh=model(parts) if parts else null
        lamps[k].visible=not parts.is_empty() and (k>0 or wash or sensor)
    var parts=[]
    if bays or pipes:
        # One pipe along the front of the deck joins the slots to the milk pail, or runs under the yard to the tank.
        var last=herd.station.x+(herd.SLOTS[bays]+.4 if bays else -.19)
        var high=Vector3(0.,.36,-5.21)
        if pipes:
            parts+=bent([high+Vector3.RIGHT*last,high+Vector3.RIGHT*-9.9,Vector3(-9.98,.28,-5.21),Vector3(-9.98,-.05,-5.21)],.024,COPPER)
            var up=game.tank.position
            parts+=bent([Vector3(HOPPER.x+.42,-.05,HOPPER.z-.1),Vector3(HOPPER.x+.42,HOPPER.y+.18,HOPPER.z-.1),Vector3(HOPPER.x+.34,HOPPER.y+.26,HOPPER.z-.08),Vector3(HOPPER.x+.08,HOPPER.y+.26,HOPPER.z-.02),Vector3(HOPPER.x,HOPPER.y+.18,HOPPER.z),HOPPER],.024,COPPER)
            parts+=[[tube(.034,.05,14),Vector3(HOPPER.x+.42,.62,HOPPER.z-.1),BRASS],[tube(.045,.014,14),Vector3(HOPPER.x+.42,.62,HOPPER.z-.03),Color("c9402f"),Vector3(90,0,0)]]
            # The sleeve of the intake, the way from it to the pipe is under the deck.
            if not rig:
                var foot=COLUMN+Vector3.UP*.2
                parts+=[[tube(.028,.3,14),COLUMN+Vector3.UP*.1,COPPER],[tube(.036,.03,14),COLUMN+Vector3.UP*.245,BRASS],[tube(.06,.03,14),COLUMN+Vector3.UP*.005,DARK]]+bent([foot,Vector3(foot.x,.2,-5.24),Vector3(foot.x,.23,-5.21),Vector3(foot.x,.36,-5.21)],.018,COPPER)
        else:parts+=bent([high+Vector3.RIGHT*last,high+Vector3.RIGHT*-8.74,Vector3(-8.82,.36,-5.13),Vector3(-8.82,.24,-5.08)],.024,COPPER)
        for k in range(1,bays+1):parts+=bent([Vector3(herd.station.x+herd.SLOTS[k],.36,-5.21),Vector3(herd.station.x+herd.SLOTS[k],.5,-5.24)],.018,COPPER)
    line.mesh=model(parts) if parts else null
    solids[0].disabled=not basin or wash
    solids[1].disabled=not care[3]
    tub.visible=basin and not wash
    handle.visible=rig and not game.retired
    # The milking machine has its own hose.
    intake.visible=pipes and not rig
    extras.mesh=model(better()) if care.slice(2).any(func(c):return c) else null

# What stands at the tank for better milk: the filter in the hopper, the cooler beside the tank and the label on it.
func better():
    var parts=[]
    var hop=HOPPER-game.tank.position
    if care[2]:parts+=[[tube(.165,.014,20),hop+Vector3(0.,.012,0.),Color("fff6e2")],[tube(.03,.03,12),hop+Vector3(0.,.025,0.),Color("c9402f")]]
    if care[3]:
        parts+=[[block(.62,.8,.5),COOLER+Vector3(0.,.46,0.),STEEL],[block(.66,.05,.54),COOLER+Vector3(0.,.88,0.),NAVY],[block(.7,.08,.58),COOLER+Vector3(0.,.04,0.),DARK]]
        for i in 3:parts.append([block(.36,.045,.02),COOLER+Vector3(0.,.52,-.265),Color("6fb6e0"),Vector3(0,0,i*60)])
        parts+=bent([COOLER+Vector3(0.,.7,.2),COOLER+Vector3(.02,.72,.42),Vector3(-.35,.72,-.8)],.03,COPPER)
    if care[4]:parts+=[[block(.5,.34,.02),hop+Vector3(-.5,-.2,.02),Color("efae2c")],[block(.54,.02,.024),hop+Vector3(-.5,-.03,.02),Color("9b6236")],[block(.54,.02,.024),hop+Vector3(-.5,-.37,.02),Color("9b6236")],[block(.13,.13,.03),hop+Vector3(-.5,-.21,.02),Color("c9402f"),Vector3(0,0,45)],[tube(.062,.03,16),hop+Vector3(-.546,-.164,.02),Color("c9402f"),Vector3(90,0,0)],[tube(.062,.03,16),hop+Vector3(-.454,-.164,.02),Color("c9402f"),Vector3(90,0,0)]]
    return parts

func served(j):
    return milking.dirt[j]==0. and milking.left(j)<.001

func has_water():
    return spring or game.contents==game.Fill.FRESH and game.carried!=game.pail

func standing(j):
    return j>=0 and herd.walk[j]<=.001

# The cow at the stool is clean and waits for the cups.
func ready_for_cups():
    var j=herd.at_stool
    return rig and standing(j) and milking.dirt[j]==0. and milking.left(j)>.001 and cups[0].is_empty()

# The held button works the pump: all four quarters of the cow at the stool run into the pail.
func pump(dt):
    var j=herd.at_stool
    if j<0 or cups[0].is_empty() or not milking.ready_pail():return
    var was=beat
    beat+=dt*STROKES
    # The handle knocks at the bottom of its swing, at the top the pump draws air.
    if int(beat+.5)>int(was+.5):game.sound.play("Pump",hold())
    if int(beat)>int(was):game.sound.play("Puff",hold())
    suck(j,dt/rig_time)

# Draw such a share of a full cow, less if the pail is full.
func suck(j,share):
    var want=[]
    for q in 4:want.append(minf(milking.milk[j][q],milking.quota*share))
    var all=want.reduce(func(a,b):return a+b)
    if all<=0. or not milking.ready_pail():return
    var part=minf(1.,(milking.capacity-milking.pail)/all)
    for q in 4:
        milking.milk[j][q]-=want[q]*part
        if milking.milk[j][q]<.0005:milking.milk[j][q]=0.
    milking.pail+=all*part
    game.sound.run("Hose",herd.get_child(j).global_position+Vector3.UP*.4)

# The hand works the pump while the cups are on a cow that still has milk.
func pumping():
    return rig and game.player.seated and herd.at_stool>=0 and not cups[0].is_empty() and milking.left(herd.at_stool)>.001

func hold():
    return handle.to_global(Vector3(HANDLE,0.,0.))

# Where cup q hangs on the post.
func hook(q):
    return POST+Vector3(-.066-.036*q,.255,0.)

# The hand carries all four cups at once.
func bundle():
    return cup_meshes[0].reduce(func(sum,c):return sum+c.position*.25,Vector3.DOWN*.06)

# Lamp over slot k (0 idle, 1 working, 2 needs the player) and what to tell the player there.
func state(k):
    var j=herd.held[k]
    if not standing(j):return [0,""]
    if milking.dirt[j]>0:
        return [1,"Автомойка моет вымя"] if has_water() else [2,"Автомойка ждёт чистую воду"]
    if not served(j):
        if k==0:return [2,""]
        return [1,"Станок доит     "+tr("Осталось %s л")%game.tenth(milking.left(j))] if milking.ready_pail() else [2,milking.full()]
    return [1,"Корова подоена · датчик отпускает"] if sensor else [2,"Корова подоена     F   Отпустить"]

func advance(dt):
    if care[3]:game.sound.run("Cooler",extras.to_global(COOLER+Vector3.UP*.4))
    for k in 4:
        var j=herd.held[k]
        if j!=served_by[k]:
            served_by[k]=j
            if j>=0:game.sound.play("Snort",game.sound.head(j))
            cups[k]=[]
            if k==0:carried=0.
        var here=standing(j)
        var dirty=here and milking.dirt[j]>0
        var full=here and not dirty and not served(j) and k>0
        # The arms reach in only while the cow stands, one after the other.
        brush[k]=move_toward(brush[k],1. if dirty and wash and has_water() else 0.,dt/.4)
        if k==0:herd.brushed=brush[0]>0.
        claw[k]=move_toward(claw[k],1. if full and brush[k]==0. else 0.,dt/.4)
        if dirty and brush[k]==1.:
            milking.dirt[j]=maxf(0.,milking.dirt[j]-dt/wash_time)
            if randf()<dt*60.:milking.drench(j)
            game.sound.run("Washer",brushes[k].global_position)
            game.effects.keep(dt*6.,["plop"],brushes[k].global_position+Vector3.UP*.1)
            if milking.dirt[j]==0. and not spring:game.cloud(1./water)
        if full and claw[k]==1.:
            if not cups[k]:game.sound.play("CupOn",claws[k].global_position)
            cups[k]=[0,1,2,3]
            if milking.ready_pail():game.sound.run("Milker",stands[k].global_position)
            suck(j,dt/AUTO)
        if here and served(j):
            if k and cups[k]:
                cups[k]=[]
                game.sound.play("CupOff",claws[k].global_position)
            if sensor and brush[k]==0. and claw[k]==0. and not (k==0 and game.moves.busy()):
                # The cups at the stool let go by themselves.
                if k==0 and carried==1.:game.sound.play("CupOff",bundle())
                if k==0:carried=move_toward(carried,0.,dt/.4)
                if k or carried==0.:
                    game.sound.play("Sensor",lamps[k].global_position)
                    herd.release(k)
    if pipes and milking.pail>0:
        game.earn(milking.pail)
        milking.pail=0.

func _process(dt):
    advance(dt)
    show_state(dt)

# The intake comes up behind the deck and turns in under the udder, between the fore and the hind legs. share is that of its way.
func reach(share):
    intake.position.y=lerpf(RISE.x,RISE.y,smoothstep(0.,.42,share))
    intake.rotation.y=-atan2(IN.y,IN.x)*smoothstep(.34,1.,share)

func show_state(dt):
    reach(herd.tray)
    # The milk gathers over the drain and runs off.
    pool.visible=fed>0.
    var full=lerpf(.12,.7,smoothstep(0.,1.,fed))
    pool.position=Vector3(IN.length(),.05+.085*full,0.)
    pool.scale=Vector3(1.,0.,1.)*(.94*lerpf(.027,.118,full)/game.ROUND)+Vector3.UP
    for k in 4:
        var lit=glow[state(k)[0]]
        if lit!=lamps[k].material_override and lamps[k].visible:game.sound.play("Lamp",lamps[k].global_position)
        lamps[k].material_override=lit
        brushes[k].visible=brush[k]>0.
        brushes[k].position=herd.station+Vector3(herd.SLOTS[k]-.46,.25,lerpf(-.8,0.,smoothstep(0.,1.,brush[k])))
        for r in brushes[k].get_children():r.rotation.x+=dt*11.
        claws[k].visible=claw[k]>0.
        claws[k].position=herd.station+Vector3(herd.SLOTS[k]-.46,.11,lerpf(-.8,0.,smoothstep(0.,1.,claw[k])))
        for q in 4:
            var cup=cup_meshes[k][q]
            cup.visible=k==0 and handle.visible or herd.held[k]>=0 and cups[k].has(q)
            if not cup.visible:continue
            var on=smoothstep(0.,1.,carried) if k==0 else 1.
            cup.position=hook(q).lerp(milking.tip(herd.held[k],q),on) if herd.held[k]>=0 else hook(q)
    handle.rotation.z=SWING*(.4+.6*cos(TAU*beat))
    for q in 4:
        var cup=cup_meshes[0][q]
        hoses[q].visible=cup.visible
        if not cup.visible:continue
        var end=cup.position+Vector3.DOWN*.16
        var way=POST+Vector3(-.02,.16,0.)-end
        hoses[q].transform=Transform3D(Basis(Quaternion(Vector3.UP,way.normalized())).scaled_local(Vector3(1.,way.length(),1.)),end+way*.5)
