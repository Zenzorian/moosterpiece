extends Node
# Udder dirt and milk of every cow, hand milking at the first slot, the wash cloth and the milk stream.

const QUARTER=2.
const SQUIRT=.25
const STROKE=80.
# Strokes per second of a held button at hand milking level 3.
const HOLD=1.5
# Teat tips in cow space, by quarter: near-rear, near-front, far-rear, far-front.
const TEATS=[Vector3(-.597,.37,.106),Vector3(-.416,.37,.106),Vector3(-.597,.37,-.106),Vector3(-.416,.37,-.106)]

@onready var game=get_parent()
@onready var herd=game.get_node("Herd")
var dirt=[]
var milk=[]
var pull=[0.,0.,0.,0.]
var drag=[0.,0.]
var cloth=0.
var pail=0.
# Set by upgrades: washing speed, hand milking level 0..2, pail volume.
var rub=1.
var grip=0
var capacity=12.
var spilled=false
var squirts=[]
var drops=[]

func _ready():
    for j in herd.get_child_count():
        dirt.append(0.)
        milk.append([])
        refresh(j)
    herd.returned.connect(refresh)
    var drop=SphereMesh.new()
    drop.radius=.009
    drop.height=.026
    drop.radial_segments=6
    drop.rings=3
    var mat=StandardMaterial3D.new()
    mat.albedo_color=Color("fffaf0")
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    drop.material=mat
    for i in 16:
        var m=MeshInstance3D.new()
        m.mesh=drop
        m.hide()
        add_child(m)
        drops.append(m)

# Back on the meadow: a full udder, dirty again from the grass.
func refresh(j):
    dirt[j]=randf_range(.55,1.)
    milk[j]=[QUARTER,QUARTER,QUARTER,QUARTER]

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
    if slot()>0:return
    var q=quarter(j,hand)
    drag[hand]=clampf(drag[hand]+motion.y,0.,STROKE)
    var done=drag[hand]>=STROKE
    if done:drag[hand]=0.
    # From level 2 one stroke works both teats of the pair.
    for t in ([q,q^1] if grip else [q]):
        pull[t]=drag[hand]/STROKE
        if done:squeeze(j,t)

# Level 3: a held button keeps stroking without mouse motion. It milks, it does not wash.
func hold(hand,dt):
    var j=cow()
    if j>=0 and grip>1 and dirt[j]==0:work(hand,Vector2(0,STROKE*HOLD*dt))

func squeeze(j,q):
    var amount=minf(SQUIRT,milk[j][q])
    if amount<=0 or not ready_pail():return 0.
    amount=minf(amount,capacity-pail)
    milk[j][q]-=amount
    pail+=amount
    squirts.append([q,0.])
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
    if game.player.seated and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        for hand in 2:if Input.is_mouse_button_pressed([MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT][hand]):hold(hand,dt)
    for j in herd.get_child_count():
        var mat=herd.get_child(j).get_node("Rig/Hide").material_override
        var m=milk[j]
        mat.set_shader_parameter("dirt",dirt[j])
        mat.set_shader_parameter("milk",Vector4(m[0],m[1],m[2],m[3])/QUARTER)
        mat.set_shader_parameter("sheer",herd.attention[j])
        mat.set_shader_parameter("pull",Vector4(pull[0],pull[1],pull[2],pull[3]) if j==cow() else Vector4.ZERO)
    for s in squirts:s[1]+=dt
    squirts=squirts.filter(func(s):return s[1]<.42)
    for i in drops.size():
        var s=squirts[i/8] if i/8<squirts.size() else null
        drops[i].visible=s!=null and cow()>=0
        if not drops[i].visible:continue
        var t=clampf((s[1]-(i%8)*.03)/.2,0.,1.)
        var tip=herd.get_child(cow()).to_global(TEATS[s[0]])
        drops[i].position=tip.lerp(game.milk_pail.to_global(Vector3(0,.24*pail/capacity,0)),t)
        drops[i].visible=t>0. and t<1.
