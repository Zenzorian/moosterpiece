extends Node3D
# Machines on the deck: autowashers on every open slot, milking machines on slots 2..4, the milk line and the cow sensor.
# All slots share one wash pail and one store of milk (milking.pail).

# The collecting tray stands on the ground west of the stool.
const VAT=Vector3(-10.35,0.,-4.55)
# The rim of the hopper on the tank. The lid is too high for the player, the milk goes in here.
const HOPPER=Vector3(-15.76,1.08,10.19)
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
# Set by upgrades: stage of each branch, 0 is by hand.
var wash=0
var milk=0
var collect=0
var sensor=false
var open=false
# Seconds to clean the dirtiest udder, cows per pail of water, seconds to empty a cow, litres per second into the tank, seconds before the cow is let go.
var wash_time=1.
var water=1
var milk_time=1.
var flow=1.
var delay=0.
# Per slot: the cow being served, cups on her teats, time since she was done, brush and claw reach 0..1.
var last=[-1,-1,-1,-1]
var cups=[[],[],[],[]]
var idle=[0.,0.,0.,0.]
var brush=[0.,0.,0.,0.]
var claw=[0.,0.,0.,0.]
# A cup in the hand of the player: the slot, the teat it is for and where it is.
var loose=null
# The share of the milk still in the collecting tray while the player drains it.
var ebb=1.
var bays=[]
var lamps=[]
var brushes=[]
var claws=[]
var cup_meshes=[]
var vat:MeshInstance3D
var vat_milk:MeshInstance3D
var vat_box:CollisionShape3D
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
        bays.append(piece(null,at))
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
    var bowl=tube(.17,.17,20)
    bowl.bottom_radius=.045
    bowl.cap_top=false
    var ring=TorusMesh.new()
    ring.inner_radius=.158
    ring.outer_radius=.182
    piece(model([[bowl,Vector3(0.,-.085,0.),STEEL],[ring,Vector3.ZERO,TEAL],[tube(.045,.16,12),Vector3(0.,-.24,0.),COPPER],[tube(.045,.36,12),Vector3(-.068,-.32,.146),COPPER,Vector3(90,-24.8,0)],[tube(.058,.03,12),Vector3(0.,-.18,0.),BRASS]]),HOPPER)
    vat=piece(null,VAT)
    vat_milk=piece(model([[block(1.02,.02,.42),Vector3.ZERO,Color("fbf6ea")]]),VAT)
    vat_box=CollisionShape3D.new()
    vat_box.shape=BoxShape3D.new()
    vat_box.shape.size=Vector3(1.12,.62,.52)
    vat_box.position=VAT+Vector3(0.,.31,0.)
    var body=StaticBody3D.new()
    body.add_child(vat_box)
    add_child(body)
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

# Merge [primitive, position, colour, rotation in degrees] parts into one mesh with vertex colours for the brush shader.
func model(parts):
    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for p in parts:
        var b=Basis.from_euler(p[3]*PI/180.) if p.size()>3 else Basis.IDENTITY
        var a=p[0].get_mesh_arrays()
        for i in a[Mesh.ARRAY_INDEX]:
            st.set_color(p[2])
            st.set_uv(Vector2.ZERO)
            st.set_uv2(Vector2.ZERO)
            st.set_normal(b*a[Mesh.ARRAY_NORMAL][i])
            st.add_vertex(b*a[Mesh.ARRAY_VERTEX][i]+p[1])
    st.index()
    return st.commit()

# Rebuild the models after a purchase. Heights are from the deck, which is .56 above the ground.
func build():
    for k in 4:
        var parts=[]
        var here=open if k else not game.retired
        if here and (k or wash or sensor):
            parts=[[block(1.5,.23,.62),Vector3(-.1,-.455,-1.06),Color("8d8a86")],[tube(.032,2.36),Vector3(.42,.8,-1.06),DARK],[tube(.1,.03,14),Vector3(.42,2.1,-1.06),NAVY],[tube(.045,.05,12),Vector3(.42,1.95,-1.06),BRASS]]
            if wash:
                parts+=[[tube(.21,.86,18),Vector3(-.58,.09,-1.06),Color("9b6236")],[tube(.218,.05,18),Vector3(-.58,-.16,-1.06),DARK],[tube(.218,.05,18),Vector3(-.58,.36,-1.06),DARK],[block(.3,.16,.12),Vector3(-.3,.13,-.86),TEAL],[tube(.022,.4),Vector3(-.4,-.12,-.88),COPPER]]
            if wash>1:
                parts+=[[tube(.17,.5,18),Vector3(-.58,.8,-1.06),STEEL],[tube(.18,.04,18),Vector3(-.58,1.06,-1.06),NAVY],[tube(.022,.66),Vector3(-.36,.7,-1.06),COPPER],[tube(.022,.26),Vector3(-.47,1.02,-1.06),COPPER,Vector3(0,0,90)],[tube(.05,.03,14),Vector3(-.58,.84,-.88),BRASS,Vector3(90,0,0)]]
            if k and milk:
                parts+=[[block(.56,1.2,.4),Vector3(.06,.26,-1.08),TEAL],[block(.6,.05,.44),Vector3(.06,.88,-1.08),NAVY],[block(.44,.5,.02),Vector3(.06,.5,-.87),STEEL],[tube(.07,.03,16),Vector3(-.05,.6,-.86),BRASS,Vector3(90,0,0)],[tube(.05,.035,16),Vector3(-.05,.6,-.858),Color("fff4d6"),Vector3(90,0,0)],[tube(.045,.03,12),Vector3(.17,.6,-.86),COPPER,Vector3(90,0,0)],[block(.36,.05,.03),Vector3(.06,.34,-.86),NAVY]]
            if k and milk>1:
                parts+=[[tube(.15,.42,18),Vector3(.06,1.11,-1.08),STEEL],[tube(.16,.04,18),Vector3(.06,1.33,-1.08),BRASS],[block(.34,.2,.2),Vector3(-.22,.02,-.84),NAVY]]
            if sensor:
                parts+=[[block(.16,.13,.13),Vector3(.42,1.5,-1.),NAVY],[tube(.04,.04,14),Vector3(.42,1.5,-.92),BRASS,Vector3(90,0,0)],[tube(.026,.05,12),Vector3(.42,1.5,-.915),Color("c9402f"),Vector3(90,0,0)]]
        bays[k].mesh=model(parts) if parts else null
        lamps[k].visible=not parts.is_empty()
    var parts=[]
    if collect:
        # One pipe along the front of the deck joins every slot to the tray.
        parts=[[tube(.024,9.7),Vector3(5.2,.33,-.65),COPPER,Vector3(0,0,90)],[tube(.024,.65),Vector3(.35,.33,-.325),COPPER,Vector3(90,0,0)]]
        for x in [-.46,.46]:
            for z in [-.18,.18]:parts.append([block(.06,.2,.06),Vector3(x,.1,z),DARK])
        parts+=[[block(1.1,.04,.5),Vector3(0.,.2,0.),STEEL],[block(1.1,.36,.03),Vector3(0.,.4,.235),STEEL],[block(1.1,.36,.03),Vector3(0.,.4,-.235),STEEL],[block(.03,.36,.5),Vector3(.535,.4,0.),STEEL],[block(.03,.36,.5),Vector3(-.535,.4,0.),STEEL],[tube(.03,.1),Vector3(-.3,.3,.27),BRASS,Vector3(90,0,0)],[block(.12,.025,.03),Vector3(-.3,.35,.31),Color("c9402f")]]
    if collect>1:parts+=[[block(1.14,.05,.54),Vector3(0.,.6,0.),NAVY],[tube(.15,.26,18),Vector3(.2,.74,0.),TEAL],[tube(.16,.035,18),Vector3(.2,.88,0.),BRASS],[tube(.035,.62),Vector3(-.66,.3,0.),COPPER],[tube(.035,.5),Vector3(-.42,.64,0.),COPPER,Vector3(0,0,90)]]
    vat.mesh=model(parts) if parts else null
    vat_box.disabled=collect==0

func served(j):
    return milking.dirt[j]==0. and milking.left(j)<.001

func has_water():
    return wash>1 or game.contents==game.Fill.FRESH and game.carried!=game.pail

func standing(j):
    return j>=0 and herd.walk[j]<=.001

# The next teat of the cow on slot k that waits for the player to put a cup on, or -1.
func bare(k):
    var j=herd.held[k]
    if k==0 or milk!=1 or not standing(j) or milking.dirt[j]>0:return -1
    for q in 4:if milking.milk[j][q]>0 and not cups[k].has(q):return q
    return -1

# R by the slot: put on the next cup.
func attach(k,use):
    var q=bare(k)
    if q<0:return ""
    if use:cups[k].append(q)
    return "R   Надеть стакан     %d из 4"%cups[k].size()

# Lamp over slot k (0 idle, 1 working, 2 needs the player) and what to tell the player there.
func state(k):
    var j=herd.held[k]
    if not standing(j):return [0,""]
    if milking.dirt[j]>0:
        if wash==0:return [2,"Грязное вымя · "+("ЛКМ + мышь   Мыть" if milking.cloth>0 else "принесите ведро с чистой водой, R смочить тряпку")]
        return [1,"Автомойка моет вымя"] if has_water() else [2,"Автомойка ждёт чистую воду"]
    if not served(j):
        if k==0:return [2,""]
        if not milking.ready_pail():return [2,milking.full()]
        return [2,"Аппарат ждёт стаканы"] if bare(k)>=0 else [1,"Аппарат доит     Осталось %.1f л"%milking.left(j)]
    return [1,"Корова подоена · датчик отпускает"] if sensor else [2,"Корова подоена · F отпустить"]

func advance(dt):
    for k in 4:
        var j=herd.held[k]
        if j!=last[k]:
            last[k]=j
            cups[k]=[]
            idle[k]=0.
        var here=standing(j)
        var dirty=here and milking.dirt[j]>0
        var full=here and not dirty and not served(j) and k>0 and milk>0
        # The arms reach in only while the cow stands, one after the other.
        brush[k]=move_toward(brush[k],1. if dirty and wash and has_water() else 0.,dt/.4)
        if k==0:herd.brushed=brush[0]>0.
        claw[k]=move_toward(claw[k],1. if full and brush[k]==0. else 0.,dt/.4)
        if dirty and brush[k]==1.:
            milking.dirt[j]=maxf(0.,milking.dirt[j]-dt/wash_time)
            if milking.dirt[j]==0. and wash==1:game.cloud(1./water)
        if full and claw[k]==1.:
            if milk>1:cups[k]=[0,1,2,3]
            for q in cups[k]:
                if not milking.ready_pail():break
                var amount=minf(milking.milk[j][q],minf(milking.quota*dt/milk_time,milking.capacity-milking.pail))
                milking.milk[j][q]-=amount
                milking.pail+=amount
        if here and served(j):
            cups[k]=[]
            idle[k]+=dt
            if sensor and idle[k]>=delay and brush[k]==0. and claw[k]==0.:herd.release(k)
    if collect>1 and milking.pail>0:
        var amount=minf(milking.pail,flow*dt)
        milking.pail-=amount
        game.earn(amount)

func _process(dt):
    advance(dt)
    show_state(dt)

func show_state(dt):
    for k in 4:
        lamps[k].material_override=glow[state(k)[0]]
        brushes[k].visible=brush[k]>0.
        brushes[k].position=herd.station+Vector3(herd.SLOTS[k]-.46,.25,lerpf(-.8,0.,smoothstep(0.,1.,brush[k])))
        for r in brushes[k].get_children():r.rotation.x+=dt*11.
        claws[k].visible=claw[k]>0.
        claws[k].position=herd.station+Vector3(herd.SLOTS[k]-.46,.11,lerpf(-.8,0.,smoothstep(0.,1.,claw[k])))
        for q in 4:
            var cup=cup_meshes[k][q]
            var taken=loose!=null and loose[0]==k and loose[1]==q
            cup.visible=taken or herd.held[k]>=0 and cups[k].has(q)
            if taken:cup.position=loose[2]
            elif cup.visible:cup.position=milking.tip(herd.held[k],q)
    var fill=milking.pail/milking.capacity*ebb
    vat_milk.visible=collect==1 and fill>0.
    vat_milk.position.y=.23+.3*fill
