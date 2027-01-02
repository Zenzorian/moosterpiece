extends Node3D
# Feeding the herd, one of the deeds of the noon: a third pail is filled at the hay of the tenth stall and strewn into the tubs of the
# nine others, or the feeder does it alone. The feed lies on top of the oats the tubs always have. A fed herd gives more milk in the
# next two milkings, a herd that is not fed gives what it always does.

# The feed by skill: its heap, how it falls and the litres of a cow without it and with it.
const FEEDS=[{heap="feed_hay",dust=Color("d2bd62"),litres=[4.,6.]},
    {heap="feed_clover",dust=Color("86ab4c"),litres=[6.,8.]},
    {heap="feed_apples",dust=Color("e2b064"),litres=[8.,12.]}]
const SKILLS=["milk8","milk12"]
# The tub of a stall beside the middle of it, see TUB in tools/barn.gd, the top of the oats in it and the middle of the heap in a full one.
const TUB=Vector2(.47,.79)
const OATS=.140
const FULL=.262
# The box with the feed on the front bale, and the pail before it.
const STORE=Vector3(4.03,.378,-3.40)
const BOX=Vector3(.74,.17,.42)
const PLACE=Vector3(4.34,.036,-3.86)
# How high the feed stands in the box, and in the pail by the heaps that are left in it: one for each tub.
const HEAPED=.125
const HEAPS=3
const LEVEL=[.03,.09,.155,.215]
# The pipes of the feeder: their height, the mouth of a spout over the head of a cow, the riser beside the hopper, the beams.
const LINE=2.5
const SPOUT=2.02
const RISER=.40
const BEAMS=[5.175,7.5,9.825]
# Seconds the feeder takes for a tub.
const FILL=2.
const BRUSH=preload("res://shaders/brush.tres")
# Where the grip of the pail is while it is tipped over a tub, seen from the chest.
const OVER=Vector3(.16,-.24,-.40)

@onready var game=get_parent()
@onready var herd=game.herd
# How much of its feed each tub has got, 0..1. It lasts from the noon to the next one.
var tubs=[0.,0.,0.,0.,0.,0.,0.,0.,0.]
# Heaps in the pail.
var scoops=0
# The feeder is bought.
var feeder=false:
    set(on):
        # What the player does with the pail comes to its end before it goes.
        if on and not feeder:
            if pail in [game.carried,game.moves.bucket]:game.moves.finish()
            if game.carried==pail:game.carry(null)
        feeder=on
        machine.visible=on
        crate.visible=not on
        pail.visible=not on
        pail.get_node("Solid/Box").set_deferred("disabled",on or game.carried==pail)
var kind=0
var pail:MeshInstance3D
var load_=MeshInstance3D.new()
var crate=MeshInstance3D.new()
var machine=MeshInstance3D.new()
var heaps=[]
# Loaded and not preloaded: tools/feeding.gd takes the places from here and makes them.
var shapes=FEEDS.map(func(f):return load("res://meshes/%s.res"%f.heap))
var stock=[]
var shown_kind=-1
var shown_scoops=-1
var shown_tubs=[-1.,-1.,-1.,-1.,-1.,-1.,-1.,-1.,-1.]

func _ready():
    # The third pail is red.
    pail=game.pail.duplicate()
    pail.name="Feed pail"
    pail.mesh=game.tinted(game.pail.mesh,func(c):return Color(.62,.17,.12).lerp(Color(.80,.30,.20),c.v) if c.g>c.r*1.6 else c)
    for n in ["Fresh water","Muddy water","Cloth"]:pail.get_node(n).free()
    pail.position=PLACE
    game.swing(pail,game.LIES)
    game.get_node("Platform").add_child(pail)
    load_.name="Feed"
    for n in [load_,crate,machine]:n.material_override=BRUSH
    pail.add_child(load_)
    crate.mesh=load("res://meshes/feed_box.res")
    crate.position=STORE
    crate.name="Feed box"
    machine.mesh=load("res://meshes/feeder.res")
    machine.name="Feeder"
    for n in [crate,machine]:add_child(n)
    for x in [-.23,0.,.23]:stock.append(heap(crate,Vector3(x,HEAPED,0.),Vector3(1.05,1.,1.2)))
    stock.append(heap(machine,STORE+Vector3.UP*.40,Vector3(1.75,1.5,1.75)))
    for s in 9:heaps.append(heap(self,tub(s),Vector3.ONE))
    feeder=false
    herd.noon_began.connect(noon)
    herd.noon_ended.connect(served)

func heap(on,at,size):
    var h=MeshInstance3D.new()
    h.material_override=BRUSH
    h.position=at
    h.scale=size
    # The same heap everywhere, each turned another way.
    h.rotation.y=on.get_child_count()*2.1
    on.add_child(h)
    return h

# The middle of the tub of a stall, on the ground.
static func tub(s):
    return Vector3(7.5+1.96*(2-s/2)+TUB.x,0.,-5.75+(TUB.y if s%2 else -TUB.y))

# The share of the herd that is fed.
func share():
    return tubs.reduce(func(sum,a):return sum+a,0.)/9.

# What a cow gives. At noon the feed is still in the tubs.
func litres():
    var l=FEEDS[game.upgrades.count(SKILLS)].litres
    return lerpf(l[0],l[1],0. if herd.noon else share())

# The feed of the last noon is eaten up and the udders come back to what they give without.
func noon():
    tubs.fill(0.)
    game.milking.enrich(litres())

# The noon is over: the herd has its feed.
func served():
    if feeder:tubs.fill(1.)
    game.milking.enrich(litres())

# How much of the feed is still in the tubs: the evening milking takes a half, the morning the rest.
func left():
    return clampf((1.5 if herd.lap>0 else .5)-herd.progress(),0.,1.)

func by_hand():
    return herd.noon and not feeder and game.noon_deed=="feed"

func full():
    return tubs.all(func(a):return a==1.)

# What the player can do about the pail with empty hands, for things in game.interact().
func offer():
    if not by_hand():return []
    return [[PLACE,"Все кадки полные"] if full() else [PLACE,"R   Взять ведро для корма",game.moves.take.bind(pail)]]

# The nearest tub before the player that is not full yet, or -1.
func ahead():
    var best=-1
    var least=INF
    for s in 9:
        if tubs[s]==1.:continue
        var off=(tub(s)-game.player.global_position)*Vector3(1.,0.,1.)
        var score=game.aside(tub(s))
        if off.length()>1.5 or score>least:continue
        least=score
        best=s
    return best

# How far east the player goes about with the pail in the barn, or -INF: no cow walks into the player there.
func here():
    var at=game.player.global_position
    return at.x if game.carried==pail and absf(at.x-7.5)<6. and absf(at.z+5.75)<3. else -INF

# Where the player stands to fill a tub and looks: in the aisle, so far to the left that the pail in the right hand is over it.
func before(s):
    var at=tub(s)
    var off=(game.player.global_position-at)*Vector3(1.,0.,1.)
    off.z=signf(-5.75-at.z)*maxf(absf(off.z),.4)
    off=off.normalized()
    at+=off.cross(Vector3.UP)*.16
    return [at+off*.58,at+Vector3.UP*FULL]

# A cow is there already, has her head over the tub or walks in or out of the stall: the player would bend into her.
func busy(s):
    var at=before(s)[0]
    return range(herd.get_child_count()).any(func(j):
        var p=herd.get_child(j).to_local(at)
        return absf(p.x)<1.6 and absf(p.z)<.6 or herd.stall[j]==s and (herd.phase[j]==herd.STALL or herd.phase[j]==herd.IN and herd.distance[j]>herd.turn(j)-1. or herd.phase[j]==herd.OUT and herd.distance[j]<3.))

# The pail is in the hand: the hint, and with use the action.
func carrying(use):
    var s=ahead() if scoops>0 else -1
    if s>=0:
        # She waits for the player to go before she comes out.
        if busy(s):return "Здесь корова · отойдите и пропустите её"
        if use:strew(s)
        return "R   Насыпать корм в кадку"
    # Whoever comes back with an empty pail has come for more, not to put it down.
    if scoops<HEAPS and by_hand() and not full() and (game.near(STORE+Vector3.FORWARD*.55,.8) or scoops==0 and game.near(PLACE)):
        if use:scoop()
        return "R   Набрать корм"
    if game.near(PLACE):
        if use:game.moves.put()
        return "R   Поставить ведро"
    if full() or not by_hand():return "Ведро для корма · на место к сену"
    return "Корм · к кадкам в стойлах" if scoops>0 else "Пустое ведро · к сену в коровнике"

# Push the pail into the feed with its mouth ahead and lift it out full.
func scoop():
    var at=STORE+Vector3.UP*(HEAPED+.04)
    at.x=clampf(game.player.global_position.x,at.x-.2,at.x+.2)
    var under=game.moves.under
    game.dock_at(at+Vector3(0.,.34,.0),Vector3.BACK)
    game.moves.play([{time=.5,stand=at+Vector3.FORWARD*.56,face=at,reach=[null,at+Vector3.UP*.5],grip=[under,null],to={"down":1.,"tip":.9}},
        {time=.3,reach=[null,at+Vector3.UP*.24],grip=[under,null],to={"dock":at+Vector3(0.,.08,-.02),"tip":1.45},end=func():
            scoops=HEAPS
            game.sound.play("StepBarn",at)
            game.effects.burst("feed",at,Vector3.UP,FEEDS[kind].dust)},
        {time=.36,reach=[null,at+Vector3.UP*.26],to={"dock":at+Vector3(0.,.12,-.05),"tip":.1}},
        {time=.6,to={"down":0.,"tip":0.},free=true}])

# Shake a third of the pail out over a tub.
func strew(s):
    var place=before(s)
    var under=game.moves.under
    var was=tubs[s]
    var from=[0.]
    game.aloft=OVER
    game.moves.play([{time=.45,stand=place[0],face=place[1],bow=.3,to={"raise":1.,"tip":.5,"askew":.3}},
        {time=.75,bow=.34,grip=[under,null],to={"tip":1.7},each=func(u):
            if u<.2:return
            tubs[s]=lerpf(was,1.,(u-.2)/.8)
            fall(pail.to_global(Vector3(0.,.33,-.12)),(u-from[0])*.75)
            from[0]=u,end=func():
                tubs[s]=1.
                scoops-=1},
        {time=.5,to={"raise":0.,"tip":0.,"askew":0.},free=true}])

# Feed runs from a place.
func fall(at,dt,what="feed"):
    game.effects.keep(dt*26.,[what],at,Vector3.DOWN,FEEDS[kind].dust)
    game.sound.run("WipeDry",at)

func advance(dt):
    if not feeder or not herd.noon:return
    var s=tubs.find_custom(func(a):return a<1.)
    if s<0:return
    if tubs[s]==0.:game.sound.play("Intake",tub(s)+Vector3.UP*SPOUT)
    tubs[s]=minf(1.,tubs[s]+dt/FILL)
    fall(tub(s)+Vector3.UP*SPOUT,dt,"grain")

func show_state():
    if kind!=shown_kind:
        shown_kind=kind
        for h in heaps+stock+[load_]:h.mesh=shapes[kind]
    var rest=left()
    for s in 9:
        var amount=tubs[s]*rest
        if shown_tubs[s]==amount:continue
        shown_tubs[s]=amount
        heaps[s].visible=amount>.02
        # It comes up out of the oats and goes down into them. The tub is narrower there.
        heaps[s].position.y=lerpf(OATS-.08,FULL,amount)
        heaps[s].scale=Vector3(1.,1.,1.)-Vector3(.14,0.,.14)*(1.-amount)
    if shown_scoops==scoops:return
    shown_scoops=scoops
    load_.visible=scoops>0
    # The heap in the pail is as wide as the pail there.
    var high=LEVEL[scoops]
    load_.position.y=high
    load_.scale=Vector3(1.,.8,1.)*(.140+.12*high)/.150

func _process(dt):
    advance(dt)
    show_state()
