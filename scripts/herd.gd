extends Node3D
# The herd's day: two rounds, the morning and the evening milking. Cows graze on the meadow north of the
# chute, walk one by one down the chute, over the milking deck into a free stall of the barn or straight through it, leave at the far
# end and return through the orchard. Between the rounds it is noon: it begins when the last cow of the morning has been let go, while
# others are still on their way home, and lasts until the player rings the bell. The evening comes when the last cow is in the barn.

signal joined(j)
signal returned(j)
signal day_ended
signal noon_began
signal noon_ended
# Cow j puts a hoof down at a place.
signal stepped(j,at)

const SPACE=3.28
const RAMP=2.14
const PULL=.94
# Five stalls along each wall, BAY wide, their cows stand ASIDE of the middle of the aisle. tools/barn.gd builds them.
const BAY=1.96
const ASIDE=1.76
# In the stall she stands this much askew, radians, with the head to her tub.
const SKEW=.14
const REVERSE=PULL*(PI*.5-1.)+ASIDE
const AISLE=-5.75
const LANE=-5.9
const SPEED=.64
# Eastern gable and orchard lane, between the two nearest rows of apple trees.
const ENTRY=Vector3(-29.,0.,-6.2)
const EXIT=Vector3(12.5,0.,AISLE)
const ORCHARD=-14.86
const EAST=15.
const LAPS=2
# How much of the day the deed of the noon takes. Before .8 the light looks like the noon, after that the rain of rain.gd is over.
const AFTERNOON=.3
# Seconds of eating in the stall.
const STAND=20.
# Speed of the slow grazing walk around each cow's spot.
const GRAZE=.09
# Where the cows graze: on the near meadow, by the firs and in the glade behind them. The first to leave has the first place. Nobody
# has to pass a place that is still taken, and between two cows there is room for the circle of LOOP they walk.
const SPOTS=[Vector2(-31.95,-12.69),Vector2(-29.81,-9.14),Vector2(-27.67,-12.69),Vector2(-25.53,-9.14),Vector2(-23.39,-12.69),Vector2(-21.25,-9.14),Vector2(-19.11,-12.69),
    Vector2(-31.4,-17.2),Vector2(-29.3,-20.9),Vector2(-27.2,-17.2),
    Vector2(-35.6,-31.6),Vector2(-32.7,-28.),Vector2(-31.4,-31.6),Vector2(-29.2,-35.2),Vector2(-29.3,-28.),
    Vector2(-27.2,-31.6),Vector2(-25.1,-28.),Vector2(-23.,-31.6),Vector2(-18.8,-32.),Vector2(-20.2,-27.6)]
const FIRS=7
const GLADE=10
const LOOP=.7
# Cows of one colour, about a third of every herd size: black, tan, chestnut and their mixes.
const PLAIN=[1,3,7,10,12,15,18]
# The gap between the firs through which the cows come into the glade.
const GAP=Vector3(-22.4,0.,-25.5)
# The stalls the cows use, the tenth keeps the hay, and where a cow that finds none goes on to the way back.
const STALLS=9
const THROUGH=6.
# A stride at the usual speed, and how far the cow passes over a standing hoof, metres.
const STRIDE=1.2
const REACH=.75
# When each hoof lands, in strides: left fore, right fore, left hind, right hind.
const BEAT=[.17,.67,0.,.5]
# A grazing cow stands with one fore leg ahead.
const GRAZING=[.13,-.09,-.06,.07]
# How deep the head goes to the tub in the stall, 1 is to the grass, and how far it turns, degrees.
const FEED=Vector2(.72,46.)
const HALF_HOOF=.084
# How the cows of a night rest, the first ones in the stalls. down: how far the trunk is down, roll: how far she leans over to her right,
# in: how far back in the stall she lies, off: how far to her right, neck and head: degrees for rotate_joint(), eyes: how far open,
# legs: fore left, fore right, hind left, hind right, each with the ways of its three parts over the ground, degrees from straight ahead
# to her right, and where the elbow or the stifle goes. A cow rests on one thigh with both hind legs out on the other side; deep asleep
# she lays the head on her flank or the chin on the ground, and now and then she lies flat on her side. "side" 1 or -1 mirrors it.
const CHEST=[[-6.,172.,180.,Vector3.ZERO],[6.,-172.,180.,Vector3.ZERO],[-150.,-28.,-24.,Vector3(.06,.04,-.10)],[-172.,-50.,-48.,Vector3(.02,-.02,-.05)]]
const RESTING={
    "awake":{down=.63,roll=13.,back=.20,off=0.,neck=Vector3(0.,-10.,7.),head=Vector3(0.,-8.,-6.),eyes=.45,legs=CHEST},
    "reach":{down=.63,roll=11.,back=.16,off=0.,neck=Vector3(0.,-24.,-6.),head=Vector3(0.,-16.,-8.),eyes=.3,
        legs=[[-4.,-2.,0.,Vector3(.04,0.,0.)],CHEST[1],CHEST[2],CHEST[3]]},
    "chin":{down=.63,roll=12.,back=.16,off=0.,neck=Vector3(0.,26.,-50.),head=Vector3(0.,24.,54.),eyes=.07,legs=CHEST},
    "tucked":{down=.63,roll=15.,back=.18,off=0.,neck=Vector3(0.,-60.,-22.),head=Vector3(0.,-84.,-6.),eyes=.07,legs=CHEST},
    "flat":{down=-.09,roll=82.,back=-.06,off=-.80,neck=Vector3(0.,9.,-14.),head=Vector3(0.,-3.,6.),eyes=.07,
        legs=[[-62.,-74.,-70.,Vector3.ZERO],[-40.,-96.,-100.,Vector3.ZERO],[-88.,-68.,-64.,Vector3.ZERO],[-106.,-62.,-58.,Vector3.ZERO]]}}
# The pose of each stall and the side, "" stands.
const NIGHT=[["awake",1.],["",1.],["flat",1.],["tucked",-1.],["",1.],["reach",1.],["chin",1.],["",1.],["tucked",1.]]
# Slots 1..4 along the deck, metres from the hand slot.
const SLOTS=[0.,2.5,5.,7.5]
const Soil=preload("res://scripts/terrain_height.gd")
var terrain:PackedVector3Array
signal tray_moved(amount)
var tray=0.
# Seconds the player on the stool needs to take the milk pail before it moves, what is left of them, and where it goes, 0 or 1. With the
# pipes tray is the way of the intake instead, which takes TURN seconds and needs no hands.
const HUSH=.5
const TURN=1.3
var hush=0.
var bound=0.
# The player takes the pail away before letting the cow go or getting up.
var clearing=false
var departing=-1
enum {MEADOW,IN,STALL,OUT}
var phase=[]
# Inbound: metres along the way to the stall, 0 at the hand slot. Outbound: metres along the way back.
var distance=[]
var walk=[]
var attention=[]
# They have heard somebody call: no head stays in the grass, see father.gd.
var hark=false
var listen=0.
var rigs=[]
const FAR_POSE=12.
# Metres round the middle of a cow that hold all of her.
const COW=2.5
const CALM_HEAD={turn=0.,roll=0.,neck=0.,head=0.,tail=0.}
var leg_bones=PackedInt32Array()
# The stall of a cow, -1 for none, UNSURE until she comes to the barn. Her place on the meadow, or -1 while she is away from it.
const UNSURE=-2
var stall=[]
var spot=[]
var wander=[]
var route=[]
var ahead=[]
var timer=[]
# The gait: strides made, size of the steps, seconds since the cow stopped, and the four hooves.
var steps=[]
var amble=[]
var still=[]
var hooves=[]
# Heading of the last pose, and how much a cow turns in a stride.
var course=[]
var veer=[]
var limbs=[]
var bone={}
var done=[]
var went=[]
# The cow the player pets or -1, metres until she stands, how much each one shows it, 0..1, and how, see scripts/petting.gd.
var petted=-1
var coast=0.
var fond=[]
# How far her head is down in the tub, 0..1.
var feed=[]
var answer=[]
var clock=0.
# In the opening view the cows graze normally until the first round is called.
var grazing_only=false
# Stops on slots 1..4; milking machines open slots 2..4. held[k] is the cow waiting on slot k.
var halt=[true,false,false,false]
var held=[-1,-1,-1,-1]
var at_stool:
    get:return held[0]
# The place that was given last, the cow that left the meadow last, when the next one is due at the chute, the rounds each cow has made
# today, and how far along her way back she is out of the barn.
var given=-1
var last=-1
var due=0.
var trips=[]
var clear=[]
var lap=0
# From the end of the morning milking until the bell, see ring(). Nothing calls the cows or the player.
var noon=false
var day_over=false
# Set by upgrades: walking speed to the stool, warm hands, classical music in the barn.
var pace=1.
var gap=28.
var warm=false
var music=false
# The autowasher's brush is under the cow on slot 1, so the milk pail waits at the side.
var brushed=false
@onready var deck:Vector3=$"../Platform/Larch planks".position
@onready var station:Vector3=$"../Platform/1 · Hand milking".position

# A fore or a hind limb at rest in the cow's frame. The hub is the shoulder blade or the hip, top the elbow or the
# stifle, mid the knee or the hock. The top joint swings round the hub with the hoof and folds as it lifts.
class Limb:
    var hub:Vector3
    var top:Vector3
    var fetlock:Vector3
    var sole:Vector3
    var upper:Vector2
    var lower:Vector2
    var upper_len:float
    var lower_len:float
    var upper_angle:float
    var lower_angle:float
    var bend:float
    var swing:float
    var fold:float
    var centre:float
    func _init(rig,key,hub_,sole_,bend_,swing_,fold_,centre_):
        var at=["","Shin","Foot"].map(func(part):return rig.get_bone_global_rest(rig.find_bone(key+part)).origin*Vector3(1.,1.,0.))
        hub=hub_
        sole=sole_
        bend=bend_
        swing=swing_
        fold=fold_
        centre=centre_
        top=at[0]
        fetlock=at[2]
        upper=Vector2(at[1].x-top.x,at[1].y-top.y)
        lower=Vector2(fetlock.x-at[1].x,fetlock.y-at[1].y)
        upper_len=upper.length()
        lower_len=lower.length()
        upper_angle=upper.angle()
        lower_angle=lower.angle()

enum {REST,STANCE,SWING}
class Hoof:
    var mode=-1
    # Where the hoof touched down or took off, and where it is.
    var from=Vector3.ZERO
    var at=Vector3.ZERO
    var start=1.
    var yaw=0.
    var grade=0.
    var roll=0.
    var tilt=0.
    var back=false

func _ready():
    terrain=$"../Valley/Pastures and bridle paths".mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for j in get_child_count():join(j)
    for i in rigs[0].get_bone_count():bone[rigs[0].get_bone_name(i)]=i
    for key in ["ForeL","ForeR","HindL","HindR"]:leg_bones.append(bone[key])
    limbs=[Limb.new(rigs[0],"ForeL",Vector3(.56,1.3,0.),Vector3(.598,.003,0.),1.,.5,.9,-.04),
        Limb.new(rigs[0],"HindL",Vector3(-.72,1.16,0.),Vector3(-.672,.003,0.),-1.,.5,1.3,.04)]
    begin()
    pose(0.)

# A cow comes to the herd, at the place with her number.
func join(j):
    phase.append(MEADOW)
    for a in [distance,walk,attention,timer,veer,clear,fond,feed]:a.append(0.)
    answer.append({})
    course.append(Vector2.ZERO)
    steps.append(j*.39)
    amble.append(.25)
    still.append(9.)
    hooves.append(range(4).map(func(_k):return Hoof.new()))
    route.append(null)
    done.append(false)
    # Bought after the last milking she waits for the morning.
    went.append(lap>=LAPS)
    rigs.append(get_child(j).get_node("Rig"))
    fit(rigs[j])
    rigs[j].get_node("Hide").material_override.set_shader_parameter("plain",j in PLAIN)
    stall.append(UNSURE)
    spot.append(j)
    wander.append(j*2.1)
    ahead.append(-1)
    trips.append(float(lap))

# Buy cows until there are so many. They look like the first ones, in other colours.
func grow(count):
    while get_child_count()<count:
        var j=get_child_count()
        var cow=get_child(j%7).duplicate()
        cow.name="Heifer%d"%(j+1)
        var hide=cow.get_node("Rig/Hide")
        var paint=hide.material_override.duplicate()
        paint.set_shader_parameter("patch",paint.get_shader_parameter("patch").lerp(get_child((j*3+2)%7).get_node("Rig/Hide").material_override.get_shader_parameter("patch"),.45))
        hide.material_override=paint
        add_child(cow)
        join(j)
        joined.emit(j)

# At night the first cows are in the stalls, whatever the day has left of them, see NIGHT. evening.gd sets it in
# the dark and ends it in the dark.
var asleep=false:
    set(on):
        asleep=on
        for j in mini(STALLS,rigs.size()):rigs[j].get_node("Hide").material_override.set_shader_parameter("bed",ground(berth(j,j))+.01 if lies(j) else -100.)

func housed(j):
    return asleep and j<STALLS

func lies(j):
    return housed(j) and NIGHT[j][0]!=""

# The way over the ground of a part of a leg, how much it goes down or up over its length.
func along(degrees,drop,length):
    var e=clampf(drop/length,-.98,.98)
    var a=deg_to_rad(degrees)
    return Vector3(cos(a)*sqrt(1.-e*e),e,sin(a)*sqrt(1.-e*e))

# Turns a part that points along v at rest to where to points, its hinge to n.
func turned(v,to,n):
    n=(n-to*n.dot(to)).normalized()
    return (Basis(to,n.cross(to),n)*Basis(v,Vector3.BACK.cross(v),Vector3.BACK).transposed()).get_rotation_quaternion()

# A leg of a lying cow: every joint rests on the ground, floor_ is how high that is in her frame before she leans over.
func fold(s,k,rest,side,lean,floor_):
    var own=rest.legs[k if side>0. else k^1]
    var l=limbs[k/2]
    var fore=k<2
    var i=bone[["ForeL","ForeR","HindL","HindR"][k]]
    var top=l.top+Vector3(own[3].x,own[3].y,own[3].z*side+(.229 if k%2 else -.229))
    var y=(lean*top).y-floor_
    var knee=.075 if fore else .085
    var ways=[along(own[0]*side,knee-y,l.upper.length())]
    var end=y+ways[0].y*l.upper.length()
    ways.append(along(own[1]*side,.055-end,l.lower.length()))
    end+=ways[1].y*l.lower.length()
    ways.append(along(own[2]*side,.045-end,.17))
    # The knee bends one way, the hock the other. A straight leg has its hinge across.
    var hinge=ways[0].cross(ways[1])*(-1. if fore else 1.)+lean*Vector3.BACK*.12
    var into=lean.inverse()
    var q=[turned(Vector3(l.upper.x,l.upper.y,0.).normalized(),ways[0],hinge),turned(Vector3(l.lower.x,l.lower.y,0.).normalized(),ways[1],hinge),
        turned((l.sole-l.fetlock).normalized(),ways[2],hinge)]
    s.set_bone_pose_position(i,top-Vector3(0.,1.03,0.))
    s.set_bone_pose_rotation(i,into*q[0])
    s.set_bone_pose_rotation(i+1,q[0].inverse()*q[1])
    s.set_bone_pose_rotation(i+2,q[1].inverse()*q[2])

# The joints come with the mesh, the scene only names the bones.
func fit(rig):
    var hide=rig.get_node("Hide")
    var joints=hide.mesh.get_meta("joints")
    for i in joints.size():
        var parent=rig.get_bone_parent(i)
        rig.set_bone_rest(i,Transform3D(Basis(),joints[i]-(joints[parent] if parent>=0 else Vector3.ZERO)))
    rig.reset_bone_poses()
    hide.skin=rig.create_skin_from_rest_transforms()

func ground(p:Vector3) -> float:
    var y=Soil.height(terrain,p.x,p.z)
    if absf(p.z-LANE)<.7 and absf(p.x-deck.x)<5.+RAMP:
        y=maxf(y,height(p.x))
    return y

# Deck and ramp height along the lane.
func height(x):
    return station.y*clampf(1.-(absf(x-deck.x)-5.)/RAMP,0.,1.)

# Metres to where a cow begins to back into her stall, or to where she leaves for the way back.
func turn(j):
    return berth(j).x+PULL-station.x if stall[j]>=0 else THROUGH-station.x

func berth(j,s=stall[j]):
    return Vector3(7.5+BAY*(2.-floor(s*.5)),.036,AISLE+(-ASIDE if s%2==0 else ASIDE))

func pasture(k):
    return Vector3(SPOTS[k].x,0.,SPOTS[k].y)

# Each grazing cow walks a small circle around her spot: position and heading.
func grazing(j,a=wander[j]):
    return [pasture(spot[j])+Vector3(cos(a),0.,sin(a))*LOOP,Vector3(-sin(a),0.,cos(a))]

# A smooth way through [position, heading, handle, handle before the point if it differs] points.
func way(points):
    var c=Curve3D.new()
    c.bake_interval=.1
    for p in points:c.add_point(p[0],-p[1]*p[-1],p[1]*p[2])
    return c

# How sharply the way of cow j turns, radians per metre.
func bend(j):
    var c:Curve3D=route[j]
    var s=distance[j]
    if phase[j]==IN:s+=c.get_baked_length()-ENTRY.x+station.x
    if s>=c.get_baked_length()-.3:return 0.
    var a=c.sample_baked(maxf(s,0.)+.05)-c.sample_baked(maxf(s-.05,0.))
    var b=c.sample_baked(s+.35)-c.sample_baked(s+.25)
    return absf(Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z)))/.3

func sample_path(j,s):
    var x=station.x+s
    if s<=turn(j):
        var z=lerpf(ENTRY.z,LANE,smoothstep(-13.35,deck.x-5.-RAMP,x))
        z=lerpf(z,AISLE,smoothstep(deck.x+5.,deck.x+5.+RAMP,x))
        return Vector3(x,0.,z)
    # Backwards round a quarter of a circle, then straight into the stall.
    var a=swing(j,s)
    var straight=maxf(0.,s-turn(j)-PULL*PI*.5)
    var place=berth(j)
    return Vector3(place.x+PULL*(1.-sin(a)),0.,AISLE+signf(place.z-AISLE)*minf(PULL*(1.-cos(a))+straight,absf(place.z-AISLE)))

# The heading of a cow in her stall.
func askew(j,s=stall[j]):
    return Vector3(sin(SKEW),0.,signf(AISLE-berth(j,s).z)*cos(SKEW))

# How far the cow has turned while backing, 0..PI/2.
func swing(j,s):
    return clampf((s-turn(j))/PULL,0.,PI*.5)

# Position, heading and how far the cow is backed into her stall.
func where(j):
    if housed(j):
        var on=Vector3(0.,0.,signf(AISLE-berth(j,j).z))
        if not lies(j):return [berth(j,j)-on*.21,askew(j,j),1.]
        var rest=RESTING[NIGHT[j][0]]
        return [berth(j,j)-on*rest.back+on.cross(Vector3.UP)*rest.off*NIGHT[j][1],on.rotated(Vector3.UP,.12*sin(j*2.3)),0.]
    var s=distance[j]
    match phase[j]:
        MEADOW:
            var g=grazing(j)
            return [g[0],g[1],0.]
        STALL:return [berth(j),askew(j),1.]
        OUT:
            var c:Curve3D=route[j]
            var d=c.sample_baked(minf(s+.06,c.get_baked_length()))-c.sample_baked(maxf(s-.06,0.))
            return [c.sample_baked(s),d.normalized(),1.-smoothstep(0.,1.2,s) if stall[j]>=0 else 0.]
    var entry=ENTRY.x-station.x
    if s<entry:
        var c:Curve3D=route[j]
        var o=s-entry+c.get_baked_length()
        return [c.sample_baked(o),(c.sample_baked(o+.06)-c.sample_baked(maxf(o-.06,0.))).normalized(),0.]
    var back=smoothstep(turn(j),turn(j)+REVERSE,s)
    var d=sample_path(j,minf(turn(j),s+.06))-sample_path(j,minf(s,turn(j))-.06)
    if s<=turn(j):return [sample_path(j,s),d.normalized(),back]
    var yaw=signf(berth(j).z-AISLE)*(swing(j,s)-SKEW*smoothstep(turn(j)+PULL*PI*.5,turn(j)+REVERSE,s))
    return [sample_path(j,s),Vector3(cos(yaw),0.,-sin(yaw)),back]

# The rounds of this day.
# The bell ends the noon: the evening milking begins. At any other time it calls the next cow, who then does not wait for her turn
# but sets out as soon as the way is free, see call_next_cow().
func ring():
    if not noon:
        due=minf(due,clock)
        return
    noon=false
    noon_ended.emit()
    begin()

# A new round: the cows leave one by one, the westmost first.
func begin():
    went.fill(false)
    last=-1
    due=0.

# The cow whose turn it is, or -1: the one with the first place on the meadow, also while she is still on her way there.
func following():
    var best=-1
    for j in get_child_count():if not went[j] and spot[j]>=0 and (best<0 or spot[j]<spot[best]):best=j
    return best

# Every cow of this round has been milked and let go.
func served():
    return range(get_child_count()).all(func(j):return went[j] and (phase[j]!=IN or done[j]))

func release(k,served=true):
    if k==0 and held[k]>=0 and tray>0.:departing=held[k]
    if k==0:clearing=false
    if held[k]>=0:done[held[k]]=served
    held[k]=-1

# She stops for the player until petted is -1 again.
func pet(j,pose):
    petted=j
    answer[j]=pose
    coast=.1*pace if walk[j]>0. else 0.

# The hand slot closes for good; a cow waiting there walks on to the machines.
func retire():
    halt[0]=false
    release(0,false)

# Whether cow j stops at slot k. Cows cannot pass each other on the deck, so the far slots fill first:
# she walks on while a free slot ahead is left for her after the unserved cows in front.
func stops(j,k):
    return halt[k] and not done[j] and held[k]<0 and (room(j,k)<=0 or k==0 and by_hand(j))

# While the player sits at the stool every machine takes a third of the cows from the hands: one of three in a row with one machine, two of
# three with two. By the free slots alone the first machine would take half of them and the second only a sixth.
func by_hand(j):
    return get_parent().player.seated and rank(j)%3>=halt.count(true)-1

# How many cows have set out before cow j in this round.
func rank(j):
    var n=0
    while ahead[j]>=0:
        j=ahead[j]
        n+=1
    return n

# How many free slots ahead of slot k are left for cow j.
func room(j,k):
    var free=0
    var end=SLOTS[3]+.01
    for m in range(k+1,4):
        if held[m]>=0:
            end=SLOTS[m]
            break
        if halt[m]:free+=1
    for i in get_child_count():
        if phase[i]==IN and not done[i] and not held.has(i) and distance[i]>distance[j] and distance[i]<end:free-=1
    return free

# The corners on the way from place k to the chute: round the firs from the glade, then the gate.
func corners(k):
    var list=[[Vector3(-34.,0.,-8.15),Vector3.BACK,1.05,2.6],[Vector3(-32.05,0.,-6.2),Vector3.RIGHT,1.07],[ENTRY,Vector3.RIGHT,.3]]
    if k>=FIRS:list.push_front([Vector3(-34.,0.,-14.5),Vector3.BACK,2.,2.5])
    if k>=GLADE:list.push_front([Vector3(-34.1,0.,-22.),Vector3.BACK,2.5,2.5])
    return list

# Seconds from place k to the chute.
func trek(k):
    var at=pasture(k)
    var way=0.
    for p in corners(k):
        way+=at.distance_to(p[0])
        at=p[0]
    return way/(SPEED*pace)

func depart(j):
    var g=grazing(j)
    var ways=corners(spot[j])
    var goal=ways[0][0]
    var points=[[g[0],g[1],.1]]
    # She turns towards the first corner a little with every step.
    for i in 9:
        var p=points[-1]
        var off=p[1].signed_angle_to(goal-p[0],Vector3.UP)
        if absf(off)<.2:break
        var d=p[1].rotated(Vector3.UP,clampf(off,-.42,.42))
        points.append([p[0]+(p[1]+d)*.15,d,.1])
    points[-1].append_array([.1])
    points[-1][2]=.4
    route[j]=way(points+ways)
    distance[j]=ENTRY.x-station.x-route[j].get_baked_length()
    phase[j]=IN
    stall[j]=UNSURE
    spot[j]=-1
    went[j]=true
    done[j]=false
    ahead[j]=last
    last=j

# The way out: forward out of the stall or straight on, east along the aisle, through the far end and west through the orchard. She
# gets the next free place on the meadow.
func leave(j):
    phase[j]=OUT
    for i in SPOTS.size():
        given=(given+1)%get_child_count()
        if not spot.has(given):break
    spot[j]=given
    var g
    if given<GLADE:
        wander[j]=PI*.5
        g=grazing(j)
    else:
        # Straight on from the gap between the firs.
        var on=(pasture(given)-GAP).normalized()
        wander[j]=atan2(-on.x,on.z)
        g=grazing(j)
    var points=[[Vector3(THROUGH,0.,AISLE),Vector3.RIGHT,.6]]
    if stall[j]>=0:
        var s=berth(j)
        var on=Vector3(0.,0.,signf(AISLE-s.z))
        # The quarter of a circle she came in on, so that she passes the tub and the rails the same way.
        points=[[Vector3(s.x,0.,s.z),askew(j),.4],[Vector3(s.x,0.,AISLE)-on*PULL,on,PULL*.5523,.4],[Vector3(s.x+PULL,0.,AISLE),Vector3.RIGHT,.6,PULL*.5523]]
    if points[-1][0].x<EXIT.x-1.:points.append([EXIT,Vector3.RIGHT,.64])
    points+=[
        [Vector3(EAST,0.,-8.25),Vector3.FORWARD,1.32],
        [Vector3(EAST,0.,ORCHARD+2.52),Vector3.FORWARD,1.33],
        [Vector3(12.48,0.,ORCHARD),Vector3.LEFT,1.33],
        [Vector3(-11.5,0.,ORCHARD),Vector3.LEFT,1.8]]
    if given>=GLADE:points+=[[Vector3(-19.4,0.,ORCHARD),Vector3.LEFT,1.6],[Vector3(-22.4,0.,-18.6),Vector3.FORWARD,1.8],[GAP,Vector3.FORWARD,1.4]]
    elif g[0].x< -17.:points.append([Vector3(g[0].x+3.3,0.,ORCHARD),Vector3.LEFT,2.2])
    points.append([g[0],g[1],1.8])
    route[j]=way(points)
    distance[j]=0.
    clear[j]=route[j].get_closest_offset(EXIT)+1.4

# How far east a cow walking in the barn or towards it is, or -INF for the others.
func aisle(j):
    if phase[j]==IN:return station.x+minf(distance[j],turn(j))
    return route[j].sample_baked(distance[j]).x if phase[j]==OUT and distance[j]<clear[j] else -INF

# How far a cow in the aisle may go for the next one before her, metres.
func space(j):
    var x=aisle(j)
    var best=INF
    if x< -1e9:return best
    for i in get_child_count():
        if i==j or phase[i]!=OUT and (phase[j]==IN or phase[i]!=IN):continue
        var off=aisle(i)-x
        if off>0. and off<best:best=off
    # Nor does she walk over the player who feeds the herd.
    var off=get_parent().feeding.here()-x
    if off>0. and off<best:best=off
    return maxf(0.,best-SPACE)

# How far a cow on the way back may go for the next one there, who may stand still because she is petted. From the exit on all go the same way.
func queue(j):
    var best=INF
    for i in get_child_count():
        if i==j or phase[i]!=OUT or distance[i]<clear[i]:continue
        var off=distance[i]-clear[i]-distance[j]+clear[j]
        if off>0. and off<best:best=off
    return maxf(0.,best-SPACE)

# Nobody walks beside the stall or comes along before the cow is out of it.
func quiet(j):
    var x=berth(j).x
    var player=get_parent().feeding.here()
    return (player<x-1.5 or player>x+SPACE+.5) and range(get_child_count()).all(func(i):return i==j or aisle(i)<x-3.-3.*pace or aisle(i)>x+SPACE+.5)

# The easternmost free stall, or -1.
func vacant():
    for s in STALLS:if not range(get_child_count()).any(func(i):return stall[i]==s and (phase[i]!=OUT or distance[i]<3.)):return s
    return -1

# Day progress 0..1: laps done plus how far each cow is through the current one. The last one ends in the barn, not on the meadow.
func progress():
    var sum=0.
    for j in get_child_count():
        var f=0.
        match phase[j]:
            IN:f=.5*clampf(inverse_lerp(ENTRY.x-station.x-8.,turn(j)+REVERSE,distance[j]),0.,1.)
            STALL:f=.5+.1*minf(timer[j]/STAND,1.)
            OUT:f=.6+.4*distance[j]/route[j].get_baked_length()
        sum+=trips[j]+(f if trips[j]<LAPS-1 else minf(1.,f*2.))
    return clampf(sum/get_child_count()/LAPS,0.,1.)

# The hour for the sun, 0..1: every cow carries the day on, and so does the deed of the noon. The evening milking has what is left of it.
func hour():
    var p=progress()
    return p+AFTERNOON*get_parent().spent()*minf(1.,2.-2.*p)

# Share of a stride a hoof stands on the ground. A faster cow takes longer strides, with small steps she stands more.
func duty(j):
    return lerpf(.86,REACH/(STRIDE*pow(pace,.35)),clampf((amble[j]-.35)/.65,0.,1.))

# Speed of a cow with some way left before she stops: she starts and halts within a third of a second and is slower
# with small steps and in sharp turns.
func speed(j,top,left):
    return minf(top*minf(1.,.25+.75*amble[j]),.6/maxf(bend(j),.1))*clampf(minf(.2+.8*walk[j],sqrt(left/(.15*top))),.06,1.)

func advance(dt,call_next=false):
    if call_next:release(0)
    clock+=dt
    listen=move_toward(listen,float(hark),dt*1.3)
    # The pail goes under a washed udder of a standing cow while the player sits, and out before her first step.
    var old_tray=tray
    var hands=get_parent().player.seated
    var pipes=get_parent().machines.pipes
    # The hands reach the pail only after the player has sat down.
    var ready=hands and (pipes or not get_parent().moves.beat.has("sit"))
    var arrived=at_stool>=0 and walk[at_stool]<=.001 and not brushed and not clearing and not get_parent().machines.rig and get_parent().milking.dirt[at_stool]==0. and ready
    if bound!=float(arrived):
        bound=float(arrived)
        hush=HUSH if hands and not pipes and tray!=bound else 0.
    hush=maxf(0.,hush-dt)
    if hush==0.:tray=move_toward(tray,bound,dt/(TURN if pipes else .9))
    if old_tray!=tray:tray_moved.emit(smoothstep(0.,1.,tray))
    if tray==0.:departing=-1
    # Nobody sits at the stool: the cow there goes on to a machine as soon as one is free and the way to it is.
    if at_stool>=0 and not hands and tray==0. and not get_parent().machines.cups[0] and walk[at_stool]<=.001 and room(at_stool,0)>0:
        var a=ahead[at_stool]
        if a<0 or phase[a]!=IN or distance[a]>SLOTS[1]+.01:release(0,false)
    if not noon and not day_over and not grazing_only:
        call_next_cow()
        if lap<LAPS and served():
            lap+=1
            noon=lap<LAPS
            if noon:noon_began.emit()
        # The last cow is in the barn. Whoever still carries a pail has time until the whole herd is home.
        if lap>=LAPS and not phase.has(IN) and (not get_parent().carried or phase.all(func(p):return p==MEADOW)):
            day_over=true
            day_ended.emit()
    for j in get_child_count():
        var old=distance[j]
        var moved=0.
        match phase[j]:
            MEADOW:
                # Graze a while, then take a few slow steps.
                var stepping=clampf(sin(clock*.21+j*1.7)*3.,0.,1.) if j!=petted and not asleep else 0.
                wander[j]+=dt*GRAZE*stepping/.7
                moved=dt*GRAZE*stepping
                walk[j]=move_toward(walk[j],.35*stepping,dt*4.)
            IN:
                if stall[j]==UNSURE and old>-station.x:stall[j]=vacant()
                var limit=turn(j)+(REVERSE if stall[j]>=0 else 0.)
                var a=ahead[j]
                # Queue gap behind a walking cow; behind one held on a deck slot, up to the slot before it.
                if a>=0 and phase[a]==IN and distance[a]>old:
                    # Backing into a stall increases route distance but doesn't
                    # advance the nose along the aisle. Hold the queue until parked.
                    var slot=held.find(a)
                    var lead=minf(distance[a],turn(a))
                    limit=minf(limit,lead-SPACE if slot<1 else SLOTS[slot-1])
                # With three machines nobody stops at the stool: she waits before it until one is free. Without any she walks on.
                if not halt[0] and halt.has(true) and not done[j] and old<=-SPACE and room(j,0)<=0:limit=minf(limit,-SPACE)
                if old<turn(j):limit=minf(limit,old+space(j))
                if j==petted:limit=minf(limit,old+coast)
                if j!=departing and not held.has(j) and old<limit:
                    var halt_at=limit
                    for k in 4:if old<SLOTS[k] and SLOTS[k]-old<.5 and stops(j,k):halt_at=minf(halt_at,SLOTS[k])
                    # She also stops for a moment before she backs up.
                    if old<turn(j):halt_at=minf(halt_at,turn(j))
                    else:halt_at=minf(halt_at,2.*old-turn(j)+.005)
                    distance[j]=minf(limit,old+speed(j,SPEED*pace,halt_at-old)*dt)
                    for k in 4:
                        if old<SLOTS[k] and distance[j]>=SLOTS[k] and stops(j,k):
                            distance[j]=SLOTS[k]
                            held[k]=j
                moved=(distance[j]-old)*(-1. if old>turn(j) else 1.)
                walk[j]=move_toward(walk[j],1. if distance[j]>old else 0.,dt*4.)
                if stall[j]<0:
                    if distance[j]>=turn(j):leave(j)
                elif distance[j]>=turn(j)+REVERSE:
                    phase[j]=STALL
                    timer[j]=0.
            STALL:
                timer[j]+=dt
                walk[j]=move_toward(walk[j],0.,dt*4.)
                if timer[j]>=STAND and quiet(j) and j!=petted:leave(j)
            OUT:
                var left=minf(minf(space(j),queue(j)),route[j].get_baked_length()-old)
                if j==petted:left=minf(left,coast)
                if left>0.:distance[j]=old+minf(left,speed(j,SPEED*pace,left+.01)*dt)
                moved=distance[j]-old
                walk[j]=move_toward(walk[j],1. if moved>0. else 0.,dt*4.)
                if distance[j]>=route[j].get_baked_length():
                    phase[j]=MEADOW
                    trips[j]+=1.
                    returned.emit(j)
        if j==petted:coast=maxf(0.,coast-absf(moved))
        fond[j]=move_toward(fond[j],1. if j==petted else 0.,dt/.8)
        feed[j]=move_toward(feed[j],1. if phase[j]==STALL and timer[j]<STAND-2. or housed(j) and j%6==4 else 0.,dt/1.6)
        # The first steps are short, the stride grows over a metre; backwards and in a bend the steps are short too.
        still[j]=still[j]+dt if moved==0. else 0.
        var size=.25 if phase[j]==MEADOW else .5 if moved==0. else .6 if moved<0. else clampf(.75/maxf(bend(j),.1),.5,1.)
        if phase[j]==OUT:size=minf(size,.25+.35*(route[j].get_baked_length()-distance[j]))
        # Careful past the tub.
        if phase[j]==OUT and stall[j]>=0 and distance[j]<2.:size=minf(size,.5)
        amble[j]=move_toward(amble[j],size,dt*2. if moved==0. else absf(moved)*(2. if size<amble[j] else .6))
        var rate=duty(j)/(REACH*amble[j])
        # She times her steps to come to the stool with the near hind leg back, out of the way of the pail.
        if phase[j]==IN and moved>0. and distance[j]<0. and distance[j]>-4. and stops(j,0):
            var left=-distance[j]*rate
            rate*=clampf(1.-wrapf(steps[j]+left,-.5,.5)/left,.75,1.25)
        steps[j]+=moved*rate
        attention[j]=move_toward(attention[j],1. if held.has(j) or hark else 0.,dt*1.18)

# One by one, so that they come to the chute gap seconds apart. While the queue stands the rest go on grazing.
func call_next_cow():
    var j=following()
    if j<0 or phase[j]!=MEADOW or j==petted:return
    # The first cow of the evening lets those of the morning out: cows on their way in would keep them in their stalls to the end.
    if last<0 and phase.count(IN)+phase.count(STALL)>1:return
    var way=trek(spot[j])
    if clock<due-way:return
    if last>=0 and phase[last]==IN and (distance[last]<ENTRY.x-station.x and walk[last]==0. or distance[last]<ENTRY.x-station.x-way*SPEED*pace+SPACE):return
    if not free_way(j):return
    due=maxf(due,clock+way)+gap
    depart(j)

# Whether cow j would meet nobody coming home on her way to the chute. All walk at the same pace, but she starts with small
# steps and falls up to six metres behind. Those coming home may have been petted once.
# shortcut: a cow petted again and again on her way home can meet one who has set out, give both a look ahead if anybody sees it.
func free_way(j):
    var home=range(get_child_count()).filter(func(i):return phase[i]==OUT and distance[i]>clear[i])
    var at=pasture(spot[j])
    var gone=0.
    for p in corners(spot[j]) if home else []:
        var way=at.distance_to(p[0])
        for s in ceili(way):for i in home:for late in [-4,-2,0,2,4,6]:
            var off=distance[i]+gone+s+late
            if off<route[i].get_baked_length() and route[i].sample_baked(off).distance_to(at.move_toward(p[0],s))<2.4:return false
        gone+=way
        at=p[0]
    return true

# In the dark: whoever is still in the barn or on the way back is on the meadow at once.
func home():
    held.fill(-1)
    for j in get_child_count():
        if phase[j]==MEADOW:continue
        if phase[j]!=OUT:leave(j)
        phase[j]=MEADOW
        walk[j]=0.
        trips[j]+=1.
        returned.emit(j)

# The next morning: the herd is on the meadow and a new day begins. The first cow, Rowan, is the first to come every morning: in the
# dark she has changed places with whoever had the first one.
func dawn():
    home()
    day_over=false
    noon=false
    get_parent().story.tally(get_parent().noon_deed)
    get_parent().noon_deed=""
    lap=0
    trips.fill(0.)
    var j=spot.find(spot.min())
    for a in [spot,wander]:
        var own=a[0]
        a[0]=a[j]
        a[j]=own
    begin()

func rotate_joint(sk:Skeleton3D,key:String,x:float,y:float,z:float):
    sk.set_bone_pose_rotation(bone[key],Quaternion.from_euler(Vector3(-x,-y,z)*PI/180.))

func flick(u):
    return sin(22*u)*pow(maxf(0.,cos(1.8*u)),22)*17

func swish(u):
    return sin(3.37*u)*(7+17*pow(maxf(0.,cos(1.37*u)),4))

func animate(j,t,beat,back,pitch,low,draw_pose):
    var s:Skeleton3D=rigs[j]
    var body:Node3D=get_child(j)
    var w=walk[j]*amble[j]
    # Under the music the whole herd sways its heads to one beat.
    var sway=9.*sin(1.7*t) if music else 0.
    t+=j*3.54
    # A petted cow raises her head from the grass, half closes her eyes, lets her ears hang and turns to the hand or stretches to it.
    var joy=smoothstep(0.,1.,fond[j])
    var a=answer[j] if joy>0. else CALM_HEAD
    # In the stall she eats from the tub, on that side of her where the exit is.
    var dip=smoothstep(0.,1.,feed[j])*(1.-joy)
    low=low*(1.-joy)+FEED.x*dip
    # Foot contacts also drive the sound and dust. Advance them even between two poses.
    if not lies(j):
        var fidget=0. if warm else attention[j]
        var inverse=body.transform.affine_inverse() if draw_pose else Transform3D.IDENTITY
        var graze=low if phase[j]==MEADOW and not housed(j) else 0.
        for k in 4:
            var shift=fidget*pow(maxf(0.,sin(.8*t)*(5-2*k)),8) if k>1 and fidget>0. else 0.
            var sole=tread(j,k,body,back,graze,shift)
            if draw_pose:limb(s,k,inverse*sole,hooves[j][k],body.rotation.y,pitch)
    if not draw_pose:return
    var eats=back*(1.-joy)
    var breath=sin(2.3*t)
    s.set_bone_pose_scale(1,Vector3(1,1+.011*breath,1+.023*breath))
    # The head dips as each fore leg takes the weight.
    var nod=lerpf(-3+1.5*breath,-17+4*sin(t*1.12),maxf(eats,low))-3.4*w*cos(2*(beat-2.))
    var glance=lerpf(23*smoothstep(0.,1.,attention[j]),a.turn,joy)+(5*sin(.73*t)+2*sin(.37*t))*(1.-.6*dip)+FEED.y*dip*signf(get_child(j).rotation.y)+sway+2.5*w*sin(beat)
    var bent=nod*.55-42.*low-12.*eats+a.neck*joy
    rotate_joint(s,"Neck",0,glance*.32,bent)
    # The neck reaches forward to the grass, else the dewlap would fold into the chest.
    s.set_bone_pose_position(bone["Neck"],s.get_bone_rest(bone["Neck"]).origin+Vector3(.08*low,0.,0.))
    rotate_joint(s,"Head",2*sin(t)+sway*.7+a.roll*joy,glance*.68,nod*.45+1.6*sin(1.4*t)-5.2-6.*low-10.*eats+a.head*joy)
    var chew=(.5+.5*cos(5.6*t))*clampf(1+2*sin(.78*t),0,1)
    rotate_joint(s,"Jaw",0,1.2*chew,-3.2*chew)
    # The bell hangs straight down whatever the neck does, and swings with the steps.
    rotate_joint(s,"Bell",3*sin(t)+w*8*cos(beat),0,-bent-rad_to_deg(pitch)+w*12*sin(2*beat-.8))
    var blink=absf(fposmod(t+1.1,4.18)-2.09)
    for eye in ["EyeL","EyeR"]:
        s.set_bone_pose_scale(bone[eye],Vector3(1,.07+.93*smoothstep(0.,.125,blink)*(1.-.5*joy),1))
    var bounce=3.*w*cos(2*(beat-2.4))
    rotate_joint(s,"EarL",4*sin(t)+flick(t)*(1.-joy)+bounce-16.*joy,3*sin(t*.76),0)
    rotate_joint(s,"EarR",-3*cos(t)+flick(t-1.32)*(1.-joy)-bounce+16.*joy,4*sin(t),0)
    var on_deck=1.-smoothstep(5.9,7.3,absf(body.position.x-deck.x))
    var freedom=(1.-maxf(on_deck*.55,back*.69))*(1.-.7*joy)
    rotate_joint(s,"Tail",swish(t)*freedom+3.*w*sin(beat)+a.tail*joy,0,lerpf(-3.-2.*cos(t),3.,back))
    rotate_joint(s,"Switch",swish(t-.25)*1.4*freedom+4.*w*sin(beat-.9),0,4*sin(t*3.37))
    if lies(j):repose(j,s,t,breath,blink)

# What a lying cow does otherwise than a standing one: the folded legs, the heavy neck, slow deep breaths, the tail on the straw.
func repose(j,s,t,breath,blink):
    var rest=RESTING[NIGHT[j][0]]
    var side=NIGHT[j][1]
    var lean=Quaternion(Vector3.RIGHT,deg_to_rad(rest.roll)*side)
    for k in 4:fold(s,k,rest,side,lean,rest.down)
    var slow=sin(1.1*t)
    s.set_bone_pose_scale(1,Vector3(1,1+.014*slow,1+.034*slow))
    # Awake she looks about a little.
    var look=rest.eyes*(8.*sin(.31*t)+4.*sin(.73*t))
    rotate_joint(s,"Neck",rest.neck.x*side,rest.neck.y*side+look*.4,rest.neck.z+.8*slow)
    rotate_joint(s,"Head",rest.head.x*side,rest.head.y*side+look*.6,rest.head.z)
    if rest.eyes<.1:s.set_bone_pose_rotation(bone["Jaw"],Quaternion.IDENTITY)
    # The bell hangs down as far as the ground lets it, then it lies beside the neck.
    var ring=(lean*s.get_bone_global_pose(bone["Bell"]).origin).y-rest.down
    s.set_bone_pose_rotation(bone["Bell"],Quaternion(Vector3.DOWN,(lean*s.get_bone_pose_rotation(bone["Neck"])).inverse()*along(70.*side,.05-ring,.2)))
    var root=s.get_bone_rest(bone["Tail"]).origin+Vector3.UP*1.03
    var part=s.get_bone_rest(bone["Switch"]).origin
    var high=(lean*root).y-rest.down
    var ways=[along((172. if rest.roll<45. else -138.)*side,.09-high,part.length())]
    ways.append(along(-112.*side,.05-high-ways[0].y*part.length(),.45))
    var q=ways.map(func(w):return turned(part.normalized(),w,lean*Vector3.BACK))
    s.set_bone_pose_rotation(bone["Tail"],lean.inverse()*q[0])
    s.set_bone_pose_rotation(bone["Switch"],q[0].inverse()*q[1])
    for eye in ["EyeL","EyeR"]:s.set_bone_pose_scale(bone[eye],Vector3(1.,.07+(rest.eyes-.07)*smoothstep(0.,.3,blink),1.))

# Height of the ground under a hoof, and its slope along the heading.
func footing(p:Vector3,heading:Vector3) -> Vector2:
    var toe=ground(p+heading*.078)
    var heel=ground(p-heading*.078)
    return Vector2(maxf(ground(p),(toe+heel)*.5)+.001,atan2(toe-heel,.156))

func apart(a,b):
    return Vector2(a.x-b.x,a.z-b.z).length()

# The hoof stands on its print while it carries the cow and swings over to the next one. When she stops, the hooves
# square up one after another. Returns the place of the sole in the world, h.roll is the lean over the toe.
func tread(j:int,k:int,body:Node3D,back:float,low:float,shift:float) -> Vector3:
    var h:Hoof=hooves[j][k]
    var l:Limb=limbs[k/2]
    var yaw=body.rotation.y
    var heading=Vector3(cos(yaw),0.,-sin(yaw))
    var home=l.sole+Vector3(low*GRAZING[k],0.,.229 if k%2 else -.229)
    var floor_=Vector3.UP*.036*back
    var u=fposmod(steps[j]-BEAT[k],1.)
    if still[j]>0.:
        var goal=body.transform*home
        if h.mode!=REST:
            h.mode=REST
            h.from=h.at
            h.tilt=h.roll
        elif shift==0. and h.start==0. and apart(goal,h.at)<.0005:return h.at
        var foot=footing(goal,heading)
        goal.y=foot.x+floor_.y
        if apart(goal,h.from)>.8:
            h.from=goal
            h.tilt=0.
        var e=1.
        if still[j]<1.31:
            var turn_=0
            for i in 4:if fposmod(steps[j]-BEAT[i],1.)>u:turn_+=1
            e=smoothstep(0.,1.,(still[j]-.28*turn_)/.46)
        h.start=1.-e
        h.yaw=lerp_angle(h.yaw,yaw,e)
        h.grade=lerpf(h.grade,foot.y,e)
        h.roll=h.tilt*(1.-e)+.3*shift
        h.at=h.from.lerp(goal,e)+Vector3.UP*(sin(PI*e)*minf(.05,.4*apart(h.from,goal))+.085*shift)
        return h.at
    var span=REACH*amble[j]/body.scale.x
    var stand=duty(j)
    var reverse=phase[j]==IN and distance[j]>turn(j) or phase[j]==STALL
    var left=(u-stand if reverse else 1.-u)/(1.-stand)
    # Too late for this swing: a cow that has just set off waits for the next one.
    if u<stand or h.mode!=SWING and left<.25:
        var v=minf(u/stand,1.)
        var due=body.transform*(home+Vector3(l.centre+span*(.5-v),0.,0.)).rotated(Vector3.UP,veer[j]*stand*(.5-v))
        if h.mode==SWING or apart(due,h.at)>.8:
            var foot=footing(due,heading)
            h.from=Vector3(due.x,foot.x,due.z)
            h.yaw=yaw
            h.grade=foot.y
            stepped.emit(j,h.from)
        elif h.mode==REST:h.from=h.at-floor_
        h.mode=STANCE
        h.roll=walk[j]*amble[j]*(.5*smoothstep(.7,1.,v)*(.3 if reverse else 1.)-.1*(1.-smoothstep(0.,.1,v)))
        h.at=h.from+floor_
        return h.at
    # A cow that starts to back up takes the hoof the other way from where it is.
    if h.mode!=SWING or h.back!=reverse:
        h.mode=SWING
        h.back=reverse
        h.from=h.at
        h.start=maxf(left,.01)
        h.tilt=h.roll
    # A change of the stride can put the hoof back a little, but not before its start.
    var w=clampf(1.-left/h.start,0.,1.)
    # The print is where the cow will be when the hoof comes down.
    var travel=(.5+left*(1.-stand)/stand)*(-1. if reverse else 1.)
    var goal=body.transform*(home+Vector3(l.centre+span*travel,0.,0.)).rotated(Vector3.UP,veer[j]*stand*travel)
    var foot=footing(goal,heading)
    goal.y=foot.x+floor_.y
    if apart(goal,h.from)>2.5:h.from=goal
    h.yaw=lerp_angle(h.yaw,yaw,w)
    h.grade=lerpf(h.grade,foot.y,w)
    h.roll=h.tilt*(1.-smoothstep(.2,.85,w))+amble[j]*(.45*sin(PI*minf(w/.6,1.))*(.3 if reverse else 1.)-.1*smoothstep(.6,1.,w))
    h.at=h.from.lerp(goal,smoothstep(0.,1.,w))
    h.at.y=maxf(h.at.y,ground(h.at)+floor_.y)+(.09 if k<2 else .065)*amble[j]*sin(PI*pow(w,.8))
    return h.at

# Two-bone reach from the elbow or stifle to the fetlock above the sole.
func limb(s:Skeleton3D,k:int,sole:Vector3,h:Hoof,yaw:float,pitch:float):
    var l:Limb=limbs[k/2]
    var side=.229 if k%2 else -.229
    var turned=Quaternion(Vector3.UP,clampf(angle_difference(yaw,h.yaw),-.35,.35))
    var hoof=turned*Quaternion(Vector3.BACK,h.grade-pitch-h.roll)
    var edge=Vector3(HALF_HOOF*signf(h.roll),0.,0.)
    var fetlock=sole+turned*Quaternion(Vector3.BACK,h.grade-pitch)*edge+hoof*(l.fetlock-l.sole-edge)
    var off=fetlock-l.fetlock-Vector3(0.,0.,side)
    var top=l.hub+(l.top-l.hub).rotated(Vector3.BACK,l.swing*off.x+l.fold*maxf(0.,off.y))+Vector3(0.,0.,side+.35*off.z)
    var v=fetlock-top
    var a=l.upper_len
    var b=l.lower_len
    var r=v.length()
    # The shoulder blade and the hip give way before a leg would have to stretch.
    if r>(a+b)*.9985:
        top+=v*(1.-(a+b)*.9985/r)
        v=fetlock-top
        r=v.length()
    var lean=Quaternion(Vector3.RIGHT,atan2(-v.z,-v.y))
    var to=Vector2(v.x,-Vector2(v.y,v.z).length())
    var upper=to.angle()+l.bend*acos(clampf((a*a+r*r-b*b)/(2.*a*r),-1.,1.))
    var lower=(to-Vector2.from_angle(upper)*a).angle()-l.lower_angle
    upper-=l.upper_angle
    var i=leg_bones[k]
    s.set_bone_pose_position(i,top-Vector3(0.,1.03,0.))
    s.set_bone_pose_rotation(i,lean*Quaternion(Vector3.BACK,upper))
    s.set_bone_pose_rotation(i+1,Quaternion(Vector3.BACK,lower-upper))
    s.set_bone_pose_rotation(i+2,(lean*Quaternion(Vector3.BACK,lower)).inverse()*hoof)

# Is neither the cow in the view nor her shadow? The shadow ends at tip, seen from the middle of the cow.
func unseen(at:Vector3,tip:Vector3,planes:Array[Plane]) -> bool:
    for q in planes:
        if q.distance_to(at)>COW and q.distance_to(at+tip)>COW:return true
    return false

# Explicit poses (loading, scene transitions) are always complete. In a live frame of so many seconds the cows
# nobody sees move their bones every fourth time. At normal frame rates alternate distant grazing skeletons by
# cow number, keeping at least 24 poses/s.
func pose(time,frame=0.):
    var camera=get_viewport().get_camera_3d() if frame>0. else null
    var eye=camera.global_position if camera else Vector3.ZERO
    var count=Engine.get_process_frames()
    var parity=count%2
    # The last scene looks at the herd with a camera of its own, see rooms.gd.
    var planes:Array[Plane]=[]
    var tip=Vector3.ZERO
    if camera and not grazing_only:
        planes=camera.get_frustum()
        var ray:Vector3=-get_parent().sun.global_basis.z
        # From her back to the ground. Shadows longer than 50 m are beyond the shadow map.
        tip=ray*2./maxf(-ray.y,.04)
    for j in get_child_count():
        var w=where(j)
        var p=w[0]
        var d=w[1]
        var back=w[2]
        var body=get_child(j)
        var length=body.scale.x
        # The trunk sinks while both legs of a pair stand and leans over the pair that carries it.
        var beat=TAU*steps[j]
        var sway=walk[j]*amble[j]
        var front=ground(p+d*.59*length)-.011*sway*cos(2*(beat-1.7))
        var rear=ground(p-d*.68*length)-.011*sway*cos(2*(beat-.44))
        var pitch=atan2(front-rear,1.27*length)
        var over=sway*cos(beat-2.)
        p.y=lerpf(rear,front,.68/1.27)+.036*back-.014*sway
        body.position=p-Vector3(-d.z,0.,d.x)*.012*over
        body.rotation=Vector3(.024*over,-atan2(d.z,d.x),pitch)
        if lies(j):
            var rest=RESTING[NIGHT[j][0]]
            body.position.y=.04-rest.down*length
            body.rotation=Vector3(deg_to_rad(rest.roll)*NIGHT[j][1],body.rotation.y,0.)
        # A cow in a bend sets her hooves down round it.
        var made=steps[j]-course[j].y
        if absf(made)>.004:
            var bend=angle_difference(course[j].x,body.rotation.y)/made
            veer[j]=lerpf(veer[j],clampf(bend,-1.6,1.6) if absf(made)<.3 else 0.,1.-exp(-absf(made)*24.))
            course[j]=Vector2(body.rotation.y,steps[j])
        var grazing_now=phase[j]==MEADOW and not housed(j)
        var skip=frame<=1./48. and camera and j%2==parity and grazing_now and fond[j]<=0. and hooves[j][0].mode!=-1 and body.global_position.distance_squared_to(eye)>FAR_POSE*FAR_POSE
        if not skip and (j+count)%4 and fond[j]<=0. and hooves[j][0].mode!=-1:skip=unseen(body.global_position+Vector3.UP,tip,planes)
        animate(j,time,beat,back,pitch,1.-smoothstep(0.,1.,listen) if grazing_now else 0.,not skip)

func _process(dt):
    advance(dt,false)
    pose(clock,dt)
