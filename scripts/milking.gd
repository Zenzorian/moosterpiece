extends Node
# Udder dirt and milk of every cow, hand milking at the first slot, the wash cloth, the streams and the milk in the pail.

const SQUIRT=.25
# Seconds a hand needs to shut a teat off at its base, to pull it down by itself when it works alone and when the hands take turns,
# to open and go back up to the base while the teat refills, and to move over to the other pair.
const SHUT=.09
const DRAG=.33
const TURNS=.61
const OPEN=.25
# At first the mouse pulls the hand: how many pixels a whole stroke is, and the seconds the hand needs for it at least.
const PULL=260.
const QUICK=.3
const SHIFT=.6
# The middle of the fist on a teat in cow space: its height at the base, and the way down to where the end just looks out below.
const BASE=.403
const WAY=.086
# Seconds an open hand waits at the base for the next press.
const STAY=.9
# The share of a stroke that goes to the cat.
const SIP=.04
# Speed of the streams and radius they must hit in an empty and in a full pail.
const JET=2.9
const BASIN=[.055,.1]
# With less water than this the cloth sounds dry.
const DAMP=.25
# Washing: seconds of a dip with the wringing, how much a pixel of motion takes off, the radius of the cloth, the share of the mud in sight that no longer counts,
# and the share one wet cloth takes off at washing level 1. It grows with the square of rub, so a cow needs three, two and one dips.
const SOAK=3.3
const WIPE=.007
const RAG=.07
const CLEAN=.07
# What is left then dissolves by itself in so many seconds, and how many puffs of it a second come off the skin.
const FADE=1.5
const MELT=26.
# So long the cloth stays on the clean skin before the hand takes it away.
const STAYS=.3
const SHARE=.34
# The mud of a cow lies on a map round the upright axis of her udder: angle by height. The height starts at SPAN.x and covers SPAN.y.
const MAP=Vector2i(96,56)
const SPAN=Vector2(.34,.62)
const AXIS=-.507
# Where the mouse can lead the cloth: a window in the middle plane of the near half of the udder.
const REACH=Rect2(-.79,.40,.58,.33)
const MIDDLE=Vector3(-.5,.56,.1)
# Teat tips in cow space, by quarter: near-rear, near-front, far-rear, far-front.
const TEATS=[Vector3(-.597,.362,.106),Vector3(-.417,.362,.106),Vector3(-.597,.362,-.106),Vector3(-.417,.362,-.106)]

@onready var game=get_parent()
@onready var herd=game.get_node("Herd")
var dirt=[]
var milk=[]
var pull=[0.,0.,0.,0.]
# The left button is held, the hand that pulls, and whether this press has had its strokes.
var down=false
var active=0
var spent=false
# This stroke is for the cat, see cat.gd: the hand makes it by itself and lets go.
var treat=false
var fed
# How far down the mouse has led the hand, 0..1.
var tug=0.
# The fingers of the pulling hand are to be closed.
var shut=false
# Per hand: its stroke 0..1, how far down the teat it is, how far its fingers are closed, seconds until it can pull again, seconds
# left on the way to its teat, the teat, seconds it still waits there, and how near it is.
var drag=[0.,0.]
var close=[0.,0.]
var clasp=[0.,0.]
var rest=[0.,0.]
var shift=[0.,0.]
var at=[0,1]
var stay=[0.,0.]
var grasp=[0.,0.]
# How far each teat is shut off by a hand.
var shuts=Vector4.ZERO
# What the player sees of the pull: a spring per teat, the tilt of the milk in the udder and its speed.
var sway=[0.,0.,0.,0.]
var spring=[0.,0.,0.,0.]
var slosh=Vector2.ZERO
var tide=Vector2.ZERO
# Per cow: 0 while the near pair shows its milk, 1 for the far pair.
var turn=[]
var cloth=0.
# Per cow: pairs of mud left 0..1 and the second of the last wipe, which way the cloth went there, the same two as textures, whether
# those are out of date, and the dirt the shader shows.
var soil=[]
var ways=[]
var skins=[]
var trails=[]
var film=[]
var stale=[]
# One material per cow. A newly purchased cow may inherit the previous cow's pose.
var hides:Array[ShaderMaterial]=[]
var shown_milk:Array[Vector4]=[]
var shown_clear:Array[Vector2]=[]
var last_cow=-1
# Points of the skin seen from the stool: the place, the cell of the map, how readily mud sticks there, and whether the player sees it from viewpoint.
var points=PackedVector3Array()
var spots=PackedInt32Array()
var sight=PackedByteArray()
var viewpoint=Vector3.INF
var sticky=PackedFloat32Array()
# The whole cow and her udder alone, for the cloth to touch.
var body=TriangleMesh.new()
# The hind leg beside it, the cloth stays in front of it.
var leg=TriangleMesh.new()
var bag=TriangleMesh.new()
# The arrays of her mesh, face for face as in body.
var coat
# The cloth is in the hand, seconds until it is out of the pail, where the mouse leads it and where it touches the udder, in cow space.
var rag=false
var resting=0.
var soak=0.
var lead=Vector2.ZERO
var swab=Vector3.ZERO
var face=Vector3.BACK
var going=Vector2.RIGHT
var clock=0.
var pail=0.
# Set by upgrades: washing speed, dips per pail of water, whether the mouse has to pull, whether both hands take turns, whether a
# held button is enough, the time their movements take, pail volume, litres in a full quarter.
var rub=1.
var dips=6
var pulled=true
var both=false
var steady=false
var brisk=1.
var capacity=12.
var quota=1.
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
    solids()
    for j in herd.get_child_count():join(j)
    herd.joined.connect(join)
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

# A cow of the herd or a new one.
func join(j):
    for a in [dirt,turn,film]:a.append(0.)
    milk.append([])
    soil.append(PackedFloat32Array())
    ways.append(PackedVector2Array())
    for a in [[soil,2],[ways,1]]:a[0][j].resize(MAP.x*MAP.y*a[1])
    stale.append(true)
    hides.append(herd.get_child(j).get_node("Rig/Hide").material_override)
    shown_milk.append(Vector4.INF)
    shown_clear.append(Vector2.INF)
    for a in [[skins,"grime"],[trails,"strokes"]]:
        a[0].append(ImageTexture.create_from_image(Image.create_empty(MAP.x,MAP.y,false,Image.FORMAT_RGF)))
        hides[j].set_shader_parameter(a[1],a[0][j])
    refresh(j)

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
    stale[j]=true
    for i in MAP.x*MAP.y:
        soil[j][i*2]=1.
        soil[j][i*2+1]=-100.
    milk[j]=[quota,quota,quota,quota]
    turn[j]=0.

# A better yield fills every udder at once, each keeps the share of milk it had.
func enrich(litres):
    for m in milk:for q in 4:m[q]*=litres/4./quota
    quota=litres/4.

# The cow at rest as triangles, and the skin of her udder in sight from the stool.
func solids():
    var a=herd.get_child(0).get_node("Rig/Hide").mesh.surface_get_arrays(0)
    coat=a
    var all=PackedVector3Array()
    var udder=PackedVector3Array()
    var hind=PackedVector3Array()
    var bare=[]
    for i in a[Mesh.ARRAY_INDEX]:all.append(a[Mesh.ARRAY_VERTEX][i])
    for t in range(0,all.size(),3):
        # Part 4 is the udder, or the inside of the ears.
        if not range(t,t+3).all(func(e):return all[e].x<0. and absf(a[Mesh.ARRAY_CUSTOM0][a[Mesh.ARRAY_INDEX][e]*4+3]-4.)<.4):
            if all[t].x<-.5 and all[t].z>.08 and all[t].y<.70:hind.append_array(all.slice(t,t+3))
            continue
        udder.append_array(all.slice(t,t+3))
        var c=a[Mesh.ARRAY_COLOR][a[Mesh.ARRAY_INDEX][t]]
        bare.append(c.g<c.r*.88)
    body.create_from_faces(all)
    bag.create_from_faces(udder)
    leg.create_from_faces(hind)
    var noise=preload("res://art/Gouache.png").get_image()
    if noise.is_compressed():noise.decompress()
    var eye=(game.player.LEAN-herd.station)/herd.get_child(0).scale.x
    for i in 40*26:
        var hit=touch(eye,Vector3(-.80+.6*(i%40)/39.,.34+.4*(i/40)/25.,.1)-eye)
        if not hit or not bare[hit.face_index]:continue
        var p=hit.position
        points.append(p)
        spots.append(place(p).x+place(p).y*MAP.x)
        # The same mud as in shaders/hide.gdshader, change them together.
        var uv=(Vector2(p.x,-p.z)*1.7+p.y*Vector2(.9,-.6)).posmod(1.)*Vector2(noise.get_size())
        sticky.append(-.55+(.55-p.y)*1.2+(noise.get_pixelv(Vector2i(uv).min(noise.get_size()-Vector2i.ONE)).b-.45)*2.5)
    look(eye)

# A player who stands at a machine slot sees less of the udder: mud out of sight does not count.
func look(eye):
    if eye.distance_to(viewpoint)<.1:return
    viewpoint=eye
    sight.resize(points.size())
    for i in points.size():
        var hit=touch(eye,points[i]-eye)
        sight[i]=int(not hit.is_empty() and hit.position.distance_to(points[i])<.02)

# How many of the spots in sight still show mud, or did before the wash.
func muddy(j,fresh=false):
    var n=0
    for i in spots.size():
        if not sight[i]:continue
        var mud=dirt[j]*(1. if fresh else soil[j][spots[i]*2])
        if mud>.05 and mud*.9+sticky[i]>0.:n+=1
    return n

# Where a look from the eye meets the udder; empty if it misses or a leg is in the way.
func touch(eye,dir):
    var hit=bag.intersect_ray(eye,dir.normalized())
    if hit and body.intersect_ray(eye,dir.normalized()).position.distance_to(hit.position)>.004:return {}
    return hit

# The cloth touches the udder at swab, but beside the leg the hand lays it a little in front of that, so that it does not run into
# the leg. Returns how far; sheet is how the cloth lies, in cow space.
func clear(sheet):
    var ahead=0.
    for x in [-.1,0.,.1]:for z in [-.115,-.04,.04,.115]:
        var p=swab+sheet*Vector3(x,.015,z)
        var hit=leg.intersect_ray(p+Vector3(.3,0.,0.),Vector3.LEFT)
        if hit:ahead=maxf(ahead,hit.position.x+.012-p.x)
    return minf(ahead,.1)

# The skin beside swab, so far in front of it.
func beside(eye,ahead):
    var p=swab+Vector3(ahead,0.,0.)
    var hit=touch(eye,p-eye)
    return hit.position if hit and hit.position.distance_to(p)<.06 else p

func place(p):
    return Vector2i(posmod(int((atan2(p.z,p.x-AXIS)/TAU+.5)*MAP.x),MAP.x),clampi(int((p.y-SPAN.x)/SPAN.y*MAP.y),0,MAP.y-1))

# The slot the player works at: a machine slot when standing in front of it, otherwise the hand slot.
func slot():
    if not game.player.seated:
        for k in range(1,4):if herd.halt[k] and game.near(Vector3(herd.station.x+herd.SLOTS[k]-.46,0.,-4.7),1.2):return k
    return 0

func cow():
    return herd.held[slot()]

func left(j):
    return milk[j][0]+milk[j][1]+milk[j][2]+milk[j][3]

func quarter(j,hand):
    return hand+(0 if milk[j][0]+milk[j][1]>.001 else 2)

# Where the opening of a teat is now: an empty quarter draws it up, a pull stretches it, a fist presses it longer. Same numbers as in shaders/hide.gdshader.
func tip(j,q):
    return herd.get_child(j).to_global(TEATS[q]+Vector3(0.,.0188*(1.-milk[j][q]/quota)-(.084*sway[q]+.012*shuts[q] if j==cow() else 0.),0.))

# Where the middle of the fist of a hand is on a teat, in cow space.
func fist(j,q,hand):
    return Vector3(TEATS[q].x,BASE-WAY*smoothstep(0.,1.,close[hand])+.0188*(1.-milk[j][q]/quota),TEATS[q].z)

# How far a hand has closed its fingers round its teat, 0..1. They wait until it is there.
func closed(hand):
    return clasp[hand]*smoothstep(.4,1.,grasp[hand])

# Height of the milk in the pail model. It rises fast at first, so the player on the stool sees it over the rim.
func level():
    return .04+.29*pow(pail/capacity,.6)

func ready_pail():
    return game.carried!=game.milk_pail and pail<capacity-.001

func dip():
    cloth=1.
    soak=SOAK

# The cloth follows the mouse over the udder, as seen by the player, and takes the mud off where it passes.
func wipe(j,motion):
    var eye=herd.get_child(j).to_local(game.player.eyes.global_position)
    if not swab:aim(eye)
    look(eye)
    var n=ceilf(motion.length()/12.)
    var all=muddy(j,true)
    var mud=muddy(j)
    for i in n:
        var view=Basis.looking_at(swab-eye)
        var way=(view.x*motion.x-view.y*motion.y)/n*.002*swab.distance_to(eye)
        lead=(lead+Vector2(way.x,way.y)).clamp(REACH.position,REACH.end)
        var last=swab
        follow(eye)
        if swab!=last:
            # As seen on the map: round the udder and up.
            var out=Vector3(swab.x-AXIS,0.,swab.z).normalized()
            going=Vector2((swab-last).dot(Vector3(-out.z,0.,out.x)),swab.y-last.y).normalized()
            # There and back is the same streak.
            if going.x<0.:going=-going
        game.sound.run("Wipe" if cloth>DAMP else "WipeDry",game.herd.get_child(j).to_global(swab))
        if cloth==0.:continue
        # A cloth rubs at full strength until it is half dry. The mud it takes off dries it, not the way it goes.
        scour(j,motion.length()/n*WIPE*rub*clampf(cloth*2.,.3,1.))
        var was=mud
        mud=muddy(j)
        cloth=maxf(0.,cloth-float(was-mud)/maxi(all,1)/(SHARE*rub*rub))
        if mud>CLEAN*all:continue
        # The cloth is spent on a clean udder, the next cow starts with a new dip.
        dirt[j]=0.
        cloth=0.
        resting=STAYS
        return

# The brush of the autowasher wets the udder patch by patch.
func drench(j):
    var at=Vector2i(randi()%MAP.x,randi()%MAP.y)
    for y in range(maxi(0,at.y-7),mini(MAP.y,at.y+8)):
        for x in range(at.x-9,at.x+10):
            if Vector2((x-at.x)/9.,(y-at.y)/7.).length()>1.:continue
            var i=posmod(x,MAP.x)+y*MAP.x
            soil[j][i*2+1]=clock
            ways[j][i]=Vector2.DOWN
    stale[j]=true

func aim(eye):
    lead=Vector2(-.44,.57)
    swab=Vector3(-.417,.55,.19)
    follow(eye)

# Lay the cloth where the mouse leads it, or past the rim on the nearest skin towards the middle.
func follow(eye):
    for i in 11:
        var hit=touch(eye,Vector3(lead.x,lead.y,.1).lerp(MIDDLE,i*.1)-eye)
        if not hit:continue
        face=hit.normal*-signf(hit.normal.dot(hit.position-eye))
        swab=hit.position
        return

func scour(j,amount):
    var mud=soil[j]
    var c=place(swab)
    for y in range(maxi(0,c.y-7),mini(MAP.y,c.y+8)):
        for x in range(c.x-7,c.x+8):
            var off=Vector2((x-c.x)*1.07/MAP.x,(y-c.y)*SPAN.y/MAP.y).length()/RAG
            if off>=1.:continue
            var i=posmod(x,MAP.x)+y*MAP.x
            var gone=minf(mud[i*2],amount*(1.-smoothstep(.45,1.,off)))
            mud[i*2]-=gone
            if cloth>0.:
                mud[i*2+1]=clock
                ways[j][i]=going
    stale[j]=true

# Hand motion while the left button is held: rub a dirty udder, or pull the teat of a clean one down as long as the mouse has to.
func work(motion):
    var j=cow()
    if j<0:return
    if dirt[j]>0:
        if soak==0. and motion:wipe(j,motion)
    elif pulled:tug=clampf(tug+motion.y/PULL,0.,1.)

func stretch():
    pull=[0.,0.,0.,0.]
    for hand in 2:pull[at[hand]]=drag[hand]

# The hands open after a stroke and move over once their pair is empty.
func advance(dt):
    var j=cow()
    # Now the hands turn the cloth, see wringing() in hands.gd.
    if soak>SOAK*.85 and soak-dt<=SOAK*.85:game.sound.play("Dip",game.pail.global_position+Vector3.UP*.25)
    if soak>SOAK*.45 and soak-dt<=SOAK*.45:game.sound.play("Wring",game.pail.global_position+Vector3.UP*.4)
    soak=maxf(0.,soak-dt)
    # With the pail in the other hand there is no wringing.
    if game.carried and soak<SOAK*.4:soak=0.
    # With this skill the hand rinses a dry cloth by itself as long as the water is clean.
    var dirty=j>=0 and dirt[j]>0 and herd.walk[j]<=.001 and not game.machines.wash and game.player.seated
    if dirty and game.machines.basin and cloth==0. and not game.moves.busy() and game.contents==game.Fill.FRESH:
        game.dip()
        game.moves.rinse()
    # The cloth stays in the hand until the udder is clean or the player leaves.
    resting=maxf(0.,resting-dt)
    rag=dirty and (rag or cloth>0. or soak>0.) or rag and resting>0. and j>=0 and game.player.seated
    if not rag:swab=Vector3.ZERO
    for hand in 2:
        rest[hand]=maxf(0.,rest[hand]-dt)
        shift[hand]=maxf(0.,shift[hand]-dt)
        close[hand]=maxf(drag[hand],move_toward(close[hand],0.,dt/OPEN/brisk))
        if j>=0 and quarter(j,hand)!=at[hand]:
            at[hand]=quarter(j,hand)
            # A stroke cut short by an empty pair counts, the far pair needs a new press.
            if drag[hand]>0.:
                spent=true
                shut=false
            drag[hand]=0.
            rest[hand]=SHIFT
            shift[hand]=SHIFT
        if not shut or hand!=active:clasp[hand]=move_toward(clasp[hand],0.,dt/SHUT/brisk)
        stay[hand]=STAY if down and (both or hand==active) else maxf(0.,stay[hand]-dt)
        grasp[hand]=move_toward(grasp[hand],float(stay[hand]>0.),dt/(.14 if stay[hand]>0. else .35))
    stretch()

# The held left button closes the hand round a teat at its base. At first the mouse pulls it down, later the hand goes by itself.
# At the bottom the milk stops, the next stroke needs a new press. Of two hands one press leads the left, then the right one, and
# in the end they go on as long as the button is held. With the milking machine the button works its pump.
func hold(dt):
    var j=cow()
    shut=false
    if game.machines.rig:
        treat=false
        return game.machines.pump(dt)
    if j<0 or slot()>0 or dirt[j]>0:
        # A button still held from washing or from the last cow does not start a stroke.
        spent=true
        treat=false
        return
    if treat:
        treat=herd.tray==1.
        spent=false
        tug=1.
    if spent and not steady or herd.tray<1.:
        tug=0.
        return
    dt/=brisk
    # One hand empties its teat stroke by stroke, then the other one does. Two hands change after every stroke.
    if drag[0]+drag[1]==0. and (not both or milk[j][at[active]]<.001):active=int(milk[j][at[0]]<.001)
    var was=drag[active]
    # A hand that let go in the middle has to go back up first, or quick clicks would milk faster than whole strokes.
    if rest[active]>0. or was==0. and (close[active]>0. or hands.coming(active)):return
    shut=true
    # Only closed fingers pull.
    if clasp[active]<1.:
        if clasp[active]==0.:game.sound.play("Squeeze",tip(j,at[active]))
        clasp[active]=minf(1.,clasp[active]+dt/SHUT)
        return
    drag[active]=maxf(was,move_toward(was,tug,dt/QUICK)) if pulled else minf(1.,was+dt/(TURNS if both else DRAG))
    close[active]=drag[active]
    # Milk runs for as long as the hand moves down.
    squeeze(j,at[active],SQUIRT*(drag[active]-was))
    if drag[active]>=1.:treat=false
    # A hand that the mouse pulls stays down until the button is let go.
    if not pulled and drag[active]>=1.:
        drag[active]=0.
        rest[active]=OPEN*brisk
        # The press is over after the right hand, or after the left one if the right teat is empty.
        spent=not both or active==1 or milk[j][at[1]]<.001
        if both:active^=1
        shut=false
    stretch()

# The next squirt, or what is left of this one, goes to the cat. A hand that is held down comes up for it first.
func give(cat):
    if drag[active]>=1.:release()
    treat=true
    fed=cat

func release():
    # Let go in the middle of a stroke, the next press is for the other hand.
    if both and drag[active]>0.:active^=1
    drag=[0.,0.]
    tug=0.
    shut=false
    spent=false

func squeeze(j,q,amount=SQUIRT):
    if treat:
        milk[j][q]=maxf(0.,milk[j][q]-amount*SIP)
        fed.catch(tip(j,q))
        return 0.
    # The last drops leave with the stroke that reaches them.
    amount=milk[j][q] if milk[j][q]-amount<.001 else amount
    if amount<=0 or not ready_pail():return 0.
    amount=minf(amount,capacity-pail)
    milk[j][q]-=amount
    if milk[j][q]==0.:game.sound.play("LastDrops",tip(j,q))
    pail+=amount
    jet[q]=.05
    return amount

func full():
    return "Ведро полное · отнесите к резервуару" if game.carried!=game.milk_pail else "Поставьте ведро для молока на место"

# What keeps the cloth dry, by what is in the pail for it.
const WATER=["Ведро пустое · зачерпните воду в корыте","Тряпка сухая","Вода грязная · вылейте на клумбу и наберите чистую"]

# What the hand with the mouse has to do at the stool now: "wash" is to rub, "pull" to press and pull down, "press" to press and let go,
# "hold" to keep the button down, "" nothing. scripts/lesson.gd shows it.
func gesture():
    var j=herd.at_stool
    var m=game.machines
    if not game.player.seated or not m.standing(j):return ""
    if dirt[j]>0:return "wash" if cloth>0. and soak==0. and not m.wash else ""
    if left(j)<.001 or not ready_pail() or (m.cups[0].is_empty() if m.rig else herd.tray<1.):return ""
    return "hold" if m.rig or steady else "pull" if pulled else "press"

func hint():
    var j=cow()
    # A cow that waits for the player at a machine holds up all behind her.
    if j<0:return "У станка ждёт корова · подойдите к ней" if range(1,4).any(func(k):return game.machines.state(k)[0]==2) else ""
    if dirt[j]>0:
        if game.machines.wash:return game.machines.state(0)[1]
        if cloth>0:return "ЛКМ   Мыть вымя"
        return WATER[game.contents]
    if left(j)<.001:return "Корова подоена"
    if game.machines.rig and game.machines.cups[0].is_empty():return "Аппарат ждёт стаканы"
    if not ready_pail():return full()
    # How to do it shows scripts/lesson.gd, how full the pail is stands on it, see gauge.gd.
    return "ЛКМ   Доить"+("     Молоко уходит в резервуар" if game.machines.pipes else "")

func _process(dt):
    down=game.player.seated and not game.moves.busy() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("milk") or treat
    work_on(dt)
    show_state(dt)

# A stroke is a row of short parts and each ends with the step it is in. Long frames made those steps long and the milk slower, so a
# frame is cut into parts of at most 1/240 s.
func work_on(dt):
    var n=ceili(dt*240.)
    for i in n:
        if down:hold(dt/n)
        else:release()
        advance(dt/n)

func show_state(dt):
    clock+=dt
    var step=minf(dt,.033)
    var push=Vector2.ZERO
    for q in 4:
        # The bag wobbles after each pull.
        spring[q]+=((smoothstep(0.,1.,pull[q])-sway[q])*900.-spring[q]*24.)*step
        sway[q]+=spring[q]*step
        push+=Vector2(1. if q%2 else -1.,-1. if q<2 else 1.)*spring[q]
    tide+=(push*.35-slosh*260.-tide*7.)*step
    slosh=(slosh+tide*step).limit_length(.35)
    shuts=Vector4.ZERO
    var heights=Vector4.ZERO
    var current=cow()
    if current>=0:for hand in 2:
        shuts[at[hand]]=closed(hand)
        heights[at[hand]]=fist(current,at[hand],hand).y
    for j in herd.get_child_count():
        var mat=hides[j]
        var m=milk[j]
        # The last mud dissolves when the udder is done.
        var dirt_now=maxf(dirt[j],film[j]-dt/FADE)
        if j==current and dirt[j]==0. and film[j]>.35:melt(j,dt)
        if stale[j] or dirt_now!=film[j]:
            film[j]=dirt_now
            mat.set_shader_parameter("dirt",film[j])
        mat.set_shader_parameter("now",clock)
        if j==current or j==last_cow or stale[j]:
            mat.set_shader_parameter("pull",Vector4(sway[0],sway[1],sway[2],sway[3]) if j==current else Vector4.ZERO)
            mat.set_shader_parameter("clasp",shuts if j==current else Vector4.ZERO)
            mat.set_shader_parameter("fist",heights if j==current else Vector4.ZERO)
            mat.set_shader_parameter("slosh",slosh if j==current else Vector2.ZERO)
        if stale[j]:
            stale[j]=false
            skins[j].update(Image.create_from_data(MAP.x,MAP.y,false,Image.FORMAT_RGF,soil[j].to_byte_array()))
            trails[j].update(Image.create_from_data(MAP.x,MAP.y,false,Image.FORMAT_RGF,ways[j].to_byte_array()))
        var amount=Vector4(m[0],m[1],m[2],m[3])/quota
        if shown_milk[j]!=amount:
            shown_milk[j]=amount
            mat.set_shader_parameter("milk",amount)
        # The wall clears on the near pair first, on the far one when the near is empty.
        turn[j]=move_toward(turn[j],0. if m[0]+m[1]>.001 else 1.,dt/.9)
        var opening=Vector2(1.-turn[j],turn[j])*herd.attention[j]
        if shown_clear[j]!=opening:
            shown_clear[j]=opening
            mat.set_shader_parameter("clear",opening)
    last_cow=current
    pour(dt)

# The mud that is still there comes off in puffs, a little of it runs down. Where the cloth has been they are the last of what it smeared.
func melt(j,dt):
    if randf()>dt*MELT*film[j]:return
    var i=-1
    for n in 12:
        i=randi()%points.size()
        if sight[i] and soil[j][spots[i]*2]>.1 and sticky[i]>-.6:break
    if not sight[i]:return
    var from=herd.get_child(j).to_global(points[i])
    game.effects.burst("melt",from.lerp(game.player.eyes.global_position,.04))
    if randf()<.4:game.effects.burst("trickle",from,Vector3.DOWN)

# Streams from the teats, splashes where they land, and ripples and froth on the milk.
func pour(dt):
    var j=cow()
    var fill=pail/capacity
    var hits=[Vector3.ZERO,Vector3.ZERO]
    # What they fall into: the milk in the pail, or in the funnel of the intake, whose wall is .081 high at .06 from its middle.
    var piped=game.machines.pipes
    var into=game.machines.pool if piped else game.milk_pail
    var high=maxf(0.,.081-into.position.y) if piped else level()
    var wide=.06 if piped else lerpf(BASIN[0],BASIN[1],fill)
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
        var to=into.to_global(Vector3(0.,high,0.))
        var out=Vector2(from.x-to.x,from.z-to.z).limit_length(wide)
        to+=Vector3(out.x,0.,out.y)
        var path=from.distance_to(to)
        # The steel bottom rings until the milk covers it.
        if head[q]==0.:
            var deep=smoothstep(.02,.2,fill)
            if piped:game.sound.play("Funnel",to)
            elif deep<1.:game.sound.play("SquirtEmpty",to,linear_to_db(1.-deep))
            if deep>0.:game.sound.play("SquirtFull",to,linear_to_db(deep))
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
        var spot=into.to_local(to)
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
    game.machines.fed=move_toward(game.machines.fed,1. if piped and hits[0].z+hits[1].z>0. else 0.,dt/.5)
    for i in 2:
        var old=surface.get_shader_parameter("hit"+str(i))
        old=old if old!=null else Vector3.ZERO
        surface.set_shader_parameter("hit"+str(i),hits[i] if hits[i].z>0. else Vector3(old.x,old.y,move_toward(old.z,0.,dt*2.2)))
    surface.set_shader_parameter("froth",froth*smoothstep(0.,.12,fill))
