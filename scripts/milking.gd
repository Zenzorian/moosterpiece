extends Node
# Udder dirt and milk of every cow, hand milking at the first slot, the wash cloth, the streams and the milk in the pail.

const QUARTER=2.
const SQUIRT=.25
const STROKE=80.
# Strokes per second of a held button at hand milking level 3.
const HOLD=1.5
# Seconds a hand needs to open and let the teat refill, and to move over to the other pair.
const OPEN=.2
const SHIFT=.6
# Speed of the streams and radius they must hit in an empty and in a full pail.
const JET=2.9
const BASIN=[.055,.1]
# Teat tips in cow space, by quarter: near-rear, near-front, far-rear, far-front.
const TEATS=[Vector3(-.597,.362,.106),Vector3(-.417,.362,.106),Vector3(-.597,.362,-.106),Vector3(-.417,.362,-.106)]

@onready var game=get_parent()
@onready var herd=game.get_node("Herd")
var dirt=[]
var milk=[]
var pull=[0.,0.,0.,0.]
var drag=[0.,0.]
# Per hand: its button is held, how far it is closed, seconds until it can pull again, seconds left on the way to its teat, the teat, and how close it holds on.
var down=[false,false]
var close=[0.,0.]
var rest=[0.,0.]
var shift=[0.,0.]
var at=[0,1]
var grasp=[0.,0.]
# What the player sees of the pull: a spring per teat, the tilt of the milk in the udder and its speed.
var sway=[0.,0.,0.,0.]
var spring=[0.,0.,0.,0.]
var slosh=Vector2.ZERO
var tide=Vector2.ZERO
# Per cow: 0 while the near pair shows its milk, 1 for the far pair.
var turn=[]
var cloth=0.
var pail=0.
# Set by upgrades: washing speed, hand milking level 0..2, pail volume.
var rub=1.
var grip=0
var capacity=12.
var spilled=false
# Per teat: seconds the stream keeps running, and the distance its end and its tip have fallen.
var jet=[0.,0.,0.,0.]
var tail=[0.,0.,0.,0.]
var head=[0.,0.,0.,0.]
var streams=[]
# Splashes: a mesh, its velocity and the height where it lands.
var drops=[]
var next=0
var froth=0.
var surface:ShaderMaterial
var hands

func _ready():
    for j in herd.get_child_count():
        dirt.append(0.)
        milk.append([])
        turn.append(0.)
        refresh(j)
    herd.returned.connect(refresh)
    var drop=SphereMesh.new()
    drop.radius=.0032
    drop.height=.0075
    drop.radial_segments=6
    drop.rings=3
    var mat=StandardMaterial3D.new()
    mat.albedo_color=Color("f6ecdc")
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    drop.material=mat
    var thread=CylinderMesh.new()
    thread.top_radius=.0029
    thread.bottom_radius=.0017
    thread.height=1.
    thread.radial_segments=8
    thread.rings=40
    thread.material=ShaderMaterial.new()
    thread.material.shader=preload("res://shaders/stream.gdshader")
    for i in 24:drops.append([bead(drop),Vector3.ZERO,0.])
    for q in 4:streams.append(bead(thread))
    surface=ShaderMaterial.new()
    surface.shader=preload("res://shaders/milk.gdshader")
    game.milk_pail.get_node("Fresh water").material_override=surface
    hands=preload("res://scripts/hands.gd").new()
    hands.name="Hands"
    add_child(hands)

func bead(mesh):
    var m=MeshInstance3D.new()
    m.mesh=mesh
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    m.hide()
    add_child(m)
    return m

# Back on the meadow: a full udder, dirty again from the grass.
func refresh(j):
    dirt[j]=randf_range(.55,1.)
    milk[j]=[QUARTER,QUARTER,QUARTER,QUARTER]
    turn[j]=0.

# The slot the player works at: a machine slot when standing in front of it, otherwise the hand slot.
func slot():
    if not game.player.seated:
        for k in range(1,4):if herd.halt[k] and game.near(Vector3(herd.station.x+herd.SLOTS[k]-.46,0.,-4.7),1.2):return k
    return 0

func cow():
    return herd.held[slot()]

# At the machine slots a dirty udder is still rubbed by hand until there is an autowasher.
func scrubbing():
    return slot()>0 and cow()>=0 and dirt[cow()]>0 and cloth>0

func left(j):
    return milk[j][0]+milk[j][1]+milk[j][2]+milk[j][3]

func quarter(j,hand):
    return hand+(0 if milk[j][0]+milk[j][1]>.001 else 2)

# Where the opening of a teat is now: an empty quarter draws it up, a pull stretches it. Same numbers as in shaders/hide.gdshader.
func tip(j,q):
    return herd.get_child(j).to_global(TEATS[q]+Vector3(0.,.0188*(1.-milk[j][q]/QUARTER)-(.057*sway[q] if j==cow() else 0.),0.))

# Height of the milk in the pail model. It rises fast at first, so the player on the stool sees it over the rim.
func level():
    return .04+.29*pow(pail/capacity,.6)

func ready_pail():
    return game.carried!=game.milk_pail and pail<capacity-.001

func dip():
    cloth=1.

# Hand motion while a mouse button is held at the stool: rub a dirty udder, otherwise pull a teat down.
func work(hand,motion):
    var j=cow()
    if j<0:return
    if dirt[j]>0:
        dirt[j]=maxf(0.,dirt[j]-motion.length()*cloth*.0011*rub)
        cloth=maxf(0.,cloth-motion.length()*.0009/rub)
        return
    if slot()>0 or rest[hand]>0.:return
    var was=drag[hand]
    drag[hand]=clampf(was+motion.y,0.,STROKE)
    close[hand]=drag[hand]/STROKE
    # Milk runs for as long as the hand moves down.
    if drag[hand]>was:for t in teats(hand):squeeze(j,t,SQUIRT*(drag[hand]-was)/STROKE*(2. if grip and down[0] and down[1] else 1.))
    if drag[hand]>=STROKE:
        drag[hand]=0.
        rest[hand]=OPEN
    stretch()

# From level 2 one stroke works both teats of the pair. With both buttons held each hand keeps to its own teat for the same milk.
func teats(hand):
    return [at[hand],at[hand]^1] if grip and not (down[0] and down[1]) else [at[hand]]

func stretch():
    pull=[0.,0.,0.,0.]
    for hand in 2:for t in teats(hand):pull[t]=maxf(pull[t],close[hand])

# The hands open after a stroke and move over once their pair is empty.
func advance(dt):
    var j=cow()
    for hand in 2:
        rest[hand]=maxf(0.,rest[hand]-dt)
        shift[hand]=maxf(0.,shift[hand]-dt)
        close[hand]=maxf(drag[hand]/STROKE,move_toward(close[hand],0.,dt/OPEN))
        if j>=0 and quarter(j,hand)!=at[hand]:
            at[hand]=quarter(j,hand)
            drag[hand]=0.
            rest[hand]=SHIFT
            shift[hand]=SHIFT
    stretch()

# Level 3: a held button keeps stroking without mouse motion. It milks, it does not wash.
func hold(hand,dt):
    var j=cow()
    if j<0 or grip<2 or dirt[j]>0:return
    # With both buttons held the hands take turns.
    if drag[hand]==0. and drag[1-hand]>0. and drag[1-hand]<STROKE*.7:return
    work(hand,Vector2(0,STROKE*dt/(1./HOLD-OPEN)))

func squeeze(j,q,amount=SQUIRT):
    # The last drops leave with the stroke that reaches them.
    amount=milk[j][q] if milk[j][q]-amount<.001 else amount
    if amount<=0 or not ready_pail():return 0.
    amount=minf(amount,capacity-pail)
    milk[j][q]-=amount
    pail+=amount
    jet[q]=.05
    return amount

func full():
    return ["Ведро полное · отнесите к резервуару","Лоток полный · слейте в резервуар","Молоко уходит в резервуар"][game.machines.collect] if game.carried!=game.milk_pail else "Поставьте ведро для молока под корову"

func hint():
    var j=cow()
    if j<0:return ""
    if dirt[j]>0:
        if game.machines.wash:return game.machines.state(0)[1]
        return "ЛКМ + мышь   Мыть вымя"+("" if cloth>0 else "     Тряпка сухая · R смочить в ведре")
    if left(j)<.001:return "Корова подоена · F следующая"
    if not ready_pail():return full()
    return ("Зажать ЛКМ / ПКМ" if grip>1 else "ЛКМ / ПКМ, тянуть вниз")+"   Доить     %s %.1f / %d л"%[["Ведро","Лоток","Бак"][game.machines.collect],pail,capacity]

func _process(dt):
    for hand in 2:
        down[hand]=game.player.seated and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed([MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT][hand])
    for hand in 2:
        if down[hand]:hold(hand,dt)
        else:drag[hand]=0.
        # From level 2 either button works both hands.
        grasp[hand]=move_toward(grasp[hand],1. if down[hand] or grip and close[1-hand]>0. else 0.,dt/.14)
    advance(dt)
    show_state(dt)

func show_state(dt):
    var step=minf(dt,.033)
    var push=Vector2.ZERO
    for q in 4:
        # The bag wobbles after each pull.
        spring[q]+=((pull[q]-sway[q])*900.-spring[q]*24.)*step
        sway[q]+=spring[q]*step
        push+=Vector2(1. if q%2 else -1.,-1. if q<2 else 1.)*spring[q]
    tide+=(push*.35-slosh*260.-tide*7.)*step
    slosh=(slosh+tide*step).limit_length(.35)
    for j in herd.get_child_count():
        var mat=herd.get_child(j).get_node("Rig/Hide").material_override
        var m=milk[j]
        mat.set_shader_parameter("dirt",dirt[j])
        mat.set_shader_parameter("milk",Vector4(m[0],m[1],m[2],m[3])/QUARTER)
        # The wall clears on the near pair first, on the far one when the near is empty.
        turn[j]=move_toward(turn[j],0. if m[0]+m[1]>.001 else 1.,dt/.9)
        mat.set_shader_parameter("clear",Vector2(1.-turn[j],turn[j])*herd.attention[j])
        mat.set_shader_parameter("pull",Vector4(sway[0],sway[1],sway[2],sway[3]) if j==cow() else Vector4.ZERO)
        mat.set_shader_parameter("slosh",slosh if j==cow() else Vector2.ZERO)
    pour(dt)

# Streams from the teats, splashes where they land, and ripples and froth on the milk.
func pour(dt):
    var j=cow()
    var fill=pail/capacity
    var hits=[Vector3.ZERO,Vector3.ZERO]
    froth=move_toward(froth,0.,dt*.012)
    for q in 4:
        jet[q]=maxf(0.,jet[q]-dt)
        var m=streams[q]
        m.hide()
        if j<0 or game.carried==game.milk_pail:
            head[q]=0.
            continue
        if jet[q]>0.:tail[q]=0.
        elif head[q]>0.:tail[q]+=JET*dt
        else:continue
        var from=tip(j,q)
        var to=game.milk_pail.to_global(Vector3(0.,level(),0.))
        var out=Vector2(from.x-to.x,from.z-to.z).limit_length(lerpf(BASIN[0],BASIN[1],fill))
        to+=Vector3(out.x,0.,out.y)
        var path=from.distance_to(to)
        head[q]=minf(head[q]+JET*dt,path)
        if tail[q]>=path:
            head[q]=0.
            continue
        m.show()
        var down=(from-to)/path
        m.basis=Basis(Vector3.RIGHT.slide(down).normalized(),down,Vector3.RIGHT.slide(down).normalized().cross(down))*Basis.from_scale(Vector3(1.,head[q]-tail[q],1.))
        m.position=from-down*(head[q]+tail[q])*.5
        if head[q]<path:continue
        froth=minf(1.,froth+dt*.16)
        var spot=game.milk_pail.to_local(to)
        hits[q%2]=Vector3(spot.x,spot.z,1.)
        if randf()<dt*55.:
            var d=drops[next%drops.size()]
            next+=1
            d[0].position=to
            d[1]=Vector3(randf_range(-.12,.12),randf_range(.4,.85),randf_range(-.12,.12))
            d[2]=to.y
            d[0].show()
    for d in drops:
        if not d[0].visible:continue
        d[1].y-=9.8*dt
        d[0].position+=d[1]*dt
        d[0].visible=d[0].position.y>=d[2]
    for i in 2:
        var old=surface.get_shader_parameter("hit"+str(i))
        old=old if old!=null else Vector3.ZERO
        surface.set_shader_parameter("hit"+str(i),hits[i] if hits[i].z>0. else Vector3(old.x,old.y,move_toward(old.z,0.,dt*2.2)))
    surface.set_shader_parameter("froth",froth*smoothstep(0.,.12,fill))
