extends Node
# Udder dirt and milk of every cow, hand milking at the first slot, the wash cloth, the streams and the milk in the pail.

const SQUIRT=.25
# Strokes per second with the opening of the hand, for a button held at hand milking level 3.
const HOLD=1.5
# Seconds a hand needs to open and let the teat refill, and to move over to the other pair.
const OPEN=.2
const SHIFT=.6
# Speed of the streams and radius they must hit in an empty and in a full pail.
const JET=2.9
const BASIN=[.055,.1]
# Washing: seconds of a dip with the wringing, how much a pixel of motion takes off, the radius of the cloth, the share of the mud in sight that no longer counts,
# and the share one wet cloth takes off at washing level 1. It grows with the square of rub, so a cow needs three, two and one dips.
const SOAK=2.64
const WIPE=.035
const RAG=.07
const CLEAN=.07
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
# The left button is held, the hand that pulls, and whether this press has had its stroke.
var down=false
var active=0
var spent=false
# Per hand: its stroke 0..1, how far it is closed, seconds until it can pull again, seconds left on the way to its teat, the teat, and how close it holds on.
var drag=[0.,0.]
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
# Per cow: pairs of mud left 0..1 and the second of the last wipe, which way the cloth went there, the same two as textures, whether
# those are out of date, and the dirt the shader shows.
var soil=[]
var ways=[]
var skins=[]
var trails=[]
var film=[]
var stale=[]
# Points of the skin seen from the stool: the place, the cell of the map, how readily mud sticks there, and whether the player sees it from viewpoint.
var points=PackedVector3Array()
var spots=PackedInt32Array()
var sight=PackedByteArray()
var viewpoint=Vector3.INF
var sticky=PackedFloat32Array()
# The whole cow and her udder alone, for the cloth to touch.
var body=TriangleMesh.new()
var bag=TriangleMesh.new()
# The cloth is in the hand, seconds until it is out of the pail, where the mouse leads it and where it touches the udder, in cow space.
var rag=false
var soak=0.
var lead=Vector2.ZERO
var swab=Vector3.ZERO
var face=Vector3.BACK
var going=Vector2.RIGHT
var clock=0.
var pail=0.
# Set by upgrades: washing speed, dips per pail of water, hand milking level 0..2, pail volume, litres in a full quarter.
var rub=1.
var dips=6
var grip=0
var capacity=10.
var quota=1.25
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
    solids()
    for j in herd.get_child_count():
        for a in [dirt,turn,film]:a.append(0.)
        milk.append([])
        soil.append(PackedFloat32Array())
        ways.append(PackedVector2Array())
        for a in [[soil,2],[ways,1]]:a[0][j].resize(MAP.x*MAP.y*a[1])
        stale.append(true)
        for a in [[skins,"grime"],[trails,"strokes"]]:
            a[0].append(ImageTexture.create_from_image(Image.create_empty(MAP.x,MAP.y,false,Image.FORMAT_RGF)))
            herd.get_child(j).get_node("Rig/Hide").material_override.set_shader_parameter(a[1],a[0][j])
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
    var all=PackedVector3Array()
    var udder=PackedVector3Array()
    var bare=[]
    for i in a[Mesh.ARRAY_INDEX]:all.append(a[Mesh.ARRAY_VERTEX][i])
    for t in range(0,all.size(),3):
        # Part 4 is the udder, or the inside of the ears.
        if not range(t,t+3).all(func(e):return all[e].x<0. and absf(a[Mesh.ARRAY_CUSTOM0][a[Mesh.ARRAY_INDEX][e]*4+3]-4.)<.4):continue
        udder.append_array(all.slice(t,t+3))
        var c=a[Mesh.ARRAY_COLOR][a[Mesh.ARRAY_INDEX][t]]
        bare.append(c.g<c.r*.88)
    body.create_from_faces(all)
    bag.create_from_faces(udder)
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

func place(p):
    return Vector2i(posmod(int((atan2(p.z,p.x-AXIS)/TAU+.5)*MAP.x),MAP.x),clampi(int((p.y-SPAN.x)/SPAN.y*MAP.y),0,MAP.y-1))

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
    return herd.get_child(j).to_global(TEATS[q]+Vector3(0.,.0188*(1.-milk[j][q]/quota)-(.057*sway[q] if j==cow() else 0.),0.))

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

# Hand motion while the left button is held: rub a dirty udder.
func work(motion):
    var j=cow()
    if j>=0 and dirt[j]>0 and soak==0. and motion:wipe(j,motion)

# From level 2 one stroke works both teats of the pair.
func teats(hand):
    return [at[hand],at[hand]^1] if grip else [at[hand]]

func stretch():
    pull=[0.,0.,0.,0.]
    for hand in 2:for t in teats(hand):pull[t]=maxf(pull[t],close[hand])

# The hands open after a stroke and move over once their pair is empty.
func advance(dt):
    var j=cow()
    soak=maxf(0.,soak-dt)
    # With the pail in the other hand there is no wringing.
    if game.carried and soak<SOAK*.4:soak=0.
    # The cloth stays in the hand until the udder is clean or the player leaves.
    rag=j>=0 and dirt[j]>0 and herd.walk[j]<=.001 and not game.machines.wash and (game.player.seated or slot()>0 and game.carried==game.pail) and (rag or cloth>0. or soak>0.)
    if not rag:swab=Vector3.ZERO
    for hand in 2:
        rest[hand]=maxf(0.,rest[hand]-dt)
        shift[hand]=maxf(0.,shift[hand]-dt)
        close[hand]=maxf(drag[hand],move_toward(close[hand],0.,dt/OPEN))
        if j>=0 and quarter(j,hand)!=at[hand]:
            at[hand]=quarter(j,hand)
            # A stroke cut short by an empty pair counts, the far pair needs a new press.
            if drag[hand]>0.:spent=true
            drag[hand]=0.
            rest[hand]=SHIFT
            shift[hand]=SHIFT
    stretch()

# A held left button pulls a teat from top to bottom once, the next stroke needs a new press. Level 3 goes on without one.
func hold(dt):
    var j=cow()
    if j<0 or slot()>0 or dirt[j]>0:
        # A button still held from washing or from the last cow does not start a stroke.
        spent=true
        return
    if spent and grip<2 or herd.tray<1.:return
    # At level 1 the hands take turns: the next stroke goes to the fuller teat of the pair.
    if drag[0]+drag[1]==0.:active=int(grip==0 and milk[j][at[1]]>milk[j][at[0]])
    if rest[active]>0.:return
    var was=drag[active]
    drag[active]=minf(1.,was+dt/(1./HOLD-OPEN))
    close[active]=drag[active]
    # Milk runs for as long as the hand moves down.
    for t in teats(active):squeeze(j,t,SQUIRT*(drag[active]-was))
    if drag[active]>=1.:
        drag[active]=0.
        rest[active]=OPEN
        spent=true
    stretch()

func release():
    drag=[0.,0.]
    spent=false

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
        if cloth>0:return "ЛКМ + мышь   Мыть вымя"
        return ["Ведро пустое · зачерпните воду в корыте","Тряпка сухая · R смочить в ведре","Вода грязная · вылейте на клумбу и наберите чистую"][game.contents]
    if left(j)<.001:return "Корова подоена · F следующая"
    if not ready_pail():return full()
    return ("Держать ЛКМ" if grip>1 else "Зажать ЛКМ, потом отпустить")+"   Доить     %s %.1f / %d л"%[["Ведро","Лоток","Бак"][game.machines.collect],pail,capacity]

func _process(dt):
    down=(game.player.seated or scrubbing()) and not game.moves.busy() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
    if down:hold(dt)
    else:release()
    # From level 2 both hands work together.
    for hand in 2:grasp[hand]=move_toward(grasp[hand],1. if down and (grip or hand==active) else 0.,dt/.14)
    advance(dt)
    show_state(dt)

func show_state(dt):
    clock+=dt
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
        # The last streaks fade when the udder is done.
        film[j]=maxf(dirt[j],film[j]-dt*2.5)
        mat.set_shader_parameter("dirt",film[j])
        mat.set_shader_parameter("now",clock)
        if stale[j]:
            stale[j]=false
            skins[j].update(Image.create_from_data(MAP.x,MAP.y,false,Image.FORMAT_RGF,soil[j].to_byte_array()))
            trails[j].update(Image.create_from_data(MAP.x,MAP.y,false,Image.FORMAT_RGF,ways[j].to_byte_array()))
        mat.set_shader_parameter("milk",Vector4(m[0],m[1],m[2],m[3])/quota)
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
