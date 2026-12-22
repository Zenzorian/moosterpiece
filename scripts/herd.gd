extends Node3D
# The herd's day: three rounds. Cows graze on the meadow north of the chute, walk one by one down the chute,
# over the milking deck into their barn stalls, leave at the far end of the barn and return through the orchard.

signal returned(j)
signal day_ended

const SPACE=3.28
const RAMP=2.14
const PULL=.94
const REVERSE=2.38
const AISLE=-5.75
const LANE=-5.9
const SPEED=.64
# Eastern gable and orchard lane, between the two nearest rows of apple trees.
const ENTRY=Vector3(-29.,0.,-6.2)
const EXIT=Vector3(12.5,0.,AISLE)
const ORCHARD=-14.86
const EAST=15.
const LAPS=3
# Seconds of grazing between rounds, and of eating in the stall.
const PAUSE=60.
const STAND=20.
# Speed of the slow grazing walk around each cow's spot.
const GRAZE=.09
# Slots 1..4 along the deck, metres from the hand slot.
const SLOTS=[0.,2.5,5.,7.5]
const Soil=preload("res://scripts/terrain_height.gd")
var terrain:PackedVector3Array
signal tray_moved(amount)
var tray=0.
var departing=-1
enum {MEADOW,IN,STALL,OUT}
var phase=[]
# Inbound: metres along the way to the stall, 0 at the hand slot. Outbound: metres along the way back.
var distance=[]
var walk=[]
var attention=[]
var rigs=[]
var stalls=[]
var spot=[]
var wander=[]
var route=[]
var ahead=[]
var timer=[]
var steps=[]
var done=[]
var went=[]
var clock=0.
# Stops on slots 1..4; milking machines open slots 2..4. held[k] is the cow waiting on slot k.
var halt=[true,false,false,false]
var held=[-1,-1,-1,-1]
var at_stool:
    get:return held[0]
var order=[]
var next=0
var exits=0
var lap=0
var rest=0.
var day_over=false
# Set by upgrades: walking speed to the stool, warm hands, classical music in the barn.
var pace=1.
var warm=false
var music=false
# The autowasher's brush is under the cow on slot 1, so the milk pail waits at the side.
var brushed=false
@onready var deck:Vector3=$"../Platform/Larch planks".position
@onready var station:Vector3=$"../Platform/1 · Hand milking".position

func _ready():
    terrain=$"../Valley/Pastures and bridle paths".mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for j in get_child_count():
        phase.append(MEADOW)
        for a in [distance,walk,attention,timer,steps]:a.append(0.)
        route.append(null)
        done.append(false)
        went.append(false)
        rigs.append(get_child(j).get_node("Rig"))
        # shortcut: seven stalls fit the barn, bought cows will need a rule for the rest.
        stalls.append(Vector3(9.8-1.88*floor(j*.5),.036,AISLE+(-1.856 if j%2==0 else 1.856)))
        spot.append(j)
        wander.append(j*2.1)
        ahead.append(-1)
    begin()
    pose(0.)

func ground(p):
    var y=Soil.height(terrain,p.x,p.z)
    if absf(p.z-LANE)<.7 and absf(p.x-deck.x)<5.+RAMP:
        y=maxf(y,height(p.x))
    return y

# Deck and ramp height along the lane.
func height(x):
    return station.y*clampf(1.-(absf(x-deck.x)-5.)/RAMP,0.,1.)

func turn(j):
    return stalls[j].x-station.x+PULL

func parked(j):
    return phase[j]==STALL

# Grazing spots in zigzag rows on the meadow north of the chute, westmost first; another band every seven cows.
func pasture(k):
    return Vector3(-31.95+2.14*(k%7),0.,-12.69+3.55*(k%2)-5.8*(k/7))

# Each grazing cow walks a small loop around her spot: position and heading.
func grazing(j,a=wander[j]):
    var spin=j*1.3
    return [pasture(spot[j])+Vector3(.7*cos(a),0.,.35*sin(a)).rotated(Vector3.UP,spin),Vector3(-.7*sin(a),0.,.35*cos(a)).rotated(Vector3.UP,spin).normalized()]

# A smooth way through [position, heading, handle] points.
func way(points):
    var c=Curve3D.new()
    c.bake_interval=.1
    for p in points:c.add_point(p[0],-p[1]*p[2],p[1]*p[2])
    return c

func sample_path(j,s):
    var x=station.x+s
    if s<=turn(j):
        var z=lerpf(ENTRY.z,LANE,smoothstep(-13.35,deck.x-5.-RAMP,x))
        z=lerpf(z,AISLE,smoothstep(deck.x+5.,deck.x+5.+RAMP,x))
        return Vector3(x,0.,z)
    var k=smoothstep(turn(j),turn(j)+REVERSE,s)
    return Vector3(stalls[j].x+PULL*(1.-sin(k*PI*.5)),0.,lerpf(AISLE,stalls[j].z,k))

# Position, heading and how far the cow is backed into her stall.
func where(j):
    var s=distance[j]
    match phase[j]:
        MEADOW:
            var g=grazing(j)
            return [g[0],g[1],0.]
        STALL:return [stalls[j],Vector3(0.,0.,signf(AISLE-stalls[j].z)),1.]
        OUT:
            var c:Curve3D=route[j]
            var d=c.sample_baked(minf(s+.06,c.get_baked_length()))-c.sample_baked(maxf(s-.06,0.))
            return [c.sample_baked(s),d.normalized(),1.-smoothstep(0.,1.2,s)]
    var entry=ENTRY.x-station.x
    if s<entry:
        var c:Curve3D=route[j]
        var o=s-entry+c.get_baked_length()
        return [c.sample_baked(o),(c.sample_baked(o+.06)-c.sample_baked(maxf(o-.06,0.))).normalized(),0.]
    var back=smoothstep(turn(j),turn(j)+REVERSE,s)
    var yaw=PI*.5*signf(stalls[j].z-AISLE)*back
    var d=sample_path(j,minf(turn(j),s+.06))-sample_path(j,minf(s,turn(j))-.06)
    return [sample_path(j,s),d.normalized() if back==0 else Vector3(cos(yaw),0.,-sin(yaw)),back]

# A new round: cows leave in spot order, westmost first.
func begin():
    order=range(get_child_count())
    order.sort_custom(func(a,b):return spot[a]<spot[b])
    next=0
    exits=0
    for j in order:
        done[j]=false
        went[j]=false

func release(k,served=true):
    if k==0 and held[k]>=0 and tray>0.:departing=held[k]
    if held[k]>=0:done[held[k]]=served
    held[k]=-1

# The hand slot closes for good; a cow waiting there walks on to the machines.
func retire():
    halt[0]=false
    release(0,false)

# Whether cow j stops at slot k. Cows cannot pass each other on the deck, so the far slots fill first:
# she walks on while a free slot ahead is left for her after the unserved cows in front.
func stops(j,k):
    if not halt[k] or done[j] or held[k]>=0:return false
    var free=0
    var end=SLOTS[3]+.01
    for m in range(k+1,4):
        if held[m]>=0:
            end=SLOTS[m]
            break
        if halt[m]:free+=1
    for i in get_child_count():
        if phase[i]==IN and not done[i] and not held.has(i) and distance[i]>distance[j] and distance[i]<end:free-=1
    return free<=0

func depart(j):
    var g=grazing(j)
    route[j]=way([[g[0],g[1],.4],[Vector3(-34.,0.,-8.15),Vector3.BACK,1.05],[Vector3(-32.05,0.,-6.2),Vector3.RIGHT,1.07],[ENTRY,Vector3.RIGHT,.3]])
    distance[j]=ENTRY.x-station.x-route[j].get_baked_length()
    phase[j]=IN
    went[j]=true
    ahead[j]=order[next-1] if next else -1
    next+=1

# The way out: forward out of the stall, east along the aisle, through the far end and west through the orchard.
func leave(j):
    var s=stalls[j]
    spot[j]=exits
    exits+=1
    var to=-Vector3.RIGHT.rotated(Vector3.UP,-j*1.3)
    var a=atan2(-to.x/.7,to.z/.35)
    wander[j]=a
    var g=grazing(j,a)
    var points=[[Vector3(s.x,0.,s.z),Vector3(0.,0.,signf(AISLE-s.z)),.8],[Vector3(s.x+1.,0.,AISLE),Vector3.RIGHT,.6]]
    points+=[[EXIT,Vector3.RIGHT,.64],
        [Vector3(EAST,0.,-8.25),Vector3.FORWARD,1.32],
        [Vector3(EAST,0.,ORCHARD+2.52),Vector3.FORWARD,1.33],
        [Vector3(12.48,0.,ORCHARD),Vector3.LEFT,1.33],
        [Vector3(-11.5,0.,ORCHARD),Vector3.LEFT,1.8]]
    if g[0].x< -17.:points.append([Vector3(g[0].x+3.3,0.,ORCHARD),Vector3.LEFT,1.])
    points.append([g[0],g[1],1.16])
    route[j]=way(points)
    distance[j]=0.
    phase[j]=OUT

# A cow walking inside the barn. Inbound cows wait at the door while one leaves; one leaves at a time, when no one walks in.
func inside(i):
    return phase[i]==IN and distance[i]>door() or phase[i]==OUT and distance[i]<route[i].get_closest_offset(EXIT)+1.4

# Where an inbound cow waits on the barn ramp, nose at the door.
func door():
    return 2.5-1.6-station.x

# Day progress 0..1: laps done plus how far each cow is through the current one.
func progress():
    var f=0.
    for j in get_child_count():
        match phase[j]:
            MEADOW:f+=1. if went[j] else 0.
            IN:f+=.5*clampf(inverse_lerp(ENTRY.x-station.x-8.,turn(j)+REVERSE,distance[j]),0.,1.)
            STALL:f+=.5+.1*minf(timer[j]/STAND,1.)
            OUT:f+=.6+.4*distance[j]/route[j].get_baked_length()
    return clampf((lap+f/get_child_count())/LAPS,0.,1.)

func advance(dt,call_next=false):
    if call_next:release(0)
    clock+=dt
    # The pail goes under a washed udder of a standing cow, and out before her first step.
    var old_tray=tray
    var arrived=at_stool>=0 and walk[at_stool]<=.001 and not brushed and get_parent().milking.dirt[at_stool]==0.
    tray=move_toward(tray,1. if arrived else 0.,dt/.6)
    if old_tray!=tray:tray_moved.emit(smoothstep(0.,1.,tray))
    if tray==0.:departing=-1
    if rest>0.:
        rest-=dt
        if rest<=0.:begin()
    # One by one: the next cow sets off once the one before has entered the chute.
    if not day_over and rest<=0. and next<order.size():
        var a=order[next-1] if next else -1
        if a<0 or phase[a]!=IN or distance[a]>=ENTRY.x-station.x:depart(order[next])
    for j in get_child_count():
        var old=distance[j]
        var moved=0.
        match phase[j]:
            MEADOW:
                # Graze a while, then take a few slow steps.
                var stepping=clampf(sin(clock*.21+j*1.7)*3.,0.,1.)
                wander[j]+=dt*GRAZE*stepping/.55
                moved=dt*GRAZE*stepping
                walk[j]=move_toward(walk[j],.35*stepping,dt*4.)
            IN:
                var limit=turn(j)+REVERSE
                var a=ahead[j]
                # Queue gap behind a walking cow; behind one held on a deck slot, up to the slot before it.
                if a>=0 and phase[a]==IN:
                    # Backing into a stall increases route distance but doesn't
                    # advance the nose along the aisle. Hold the queue until parked.
                    var slot=held.find(a)
                    var lead=minf(distance[a],turn(a))
                    limit=minf(limit,lead-SPACE if slot<1 else SLOTS[slot-1])
                if old<=door() and range(get_child_count()).any(func(i):return phase[i]==OUT and inside(i)):limit=minf(limit,door())
                if j!=departing and not held.has(j) and old<limit:
                    distance[j]=minf(limit,old+SPEED*pace*dt)
                    for k in 4:
                        if old<SLOTS[k] and distance[j]>=SLOTS[k] and stops(j,k):
                            distance[j]=SLOTS[k]
                            held[k]=j
                moved=(distance[j]-old)*(-1. if old>turn(j) else 1.)
                walk[j]=move_toward(walk[j],1. if distance[j]>old else 0.,dt*4.)
                if distance[j]>=turn(j)+REVERSE:
                    phase[j]=STALL
                    timer[j]=0.
            STALL:
                timer[j]+=dt
                walk[j]=move_toward(walk[j],0.,dt*4.)
                if timer[j]>=STAND and not range(get_child_count()).any(func(i):return i!=j and inside(i)):leave(j)
            OUT:
                distance[j]=minf(old+SPEED*dt,route[j].get_baked_length())
                moved=distance[j]-old
                walk[j]=move_toward(walk[j],1.,dt*4.)
                if distance[j]>=route[j].get_baked_length():
                    phase[j]=MEADOW
                    returned.emit(j)
                    finish()
        steps[j]+=moved
        attention[j]=move_toward(attention[j],1. if held.has(j) else 0.,dt*1.18)

# The round ends when every cow is back on the meadow; after the last one the day is over.
func finish():
    for j in get_child_count():
        if phase[j]!=MEADOW or not went[j]:return
    for j in went.size():went[j]=false
    lap+=1
    if lap>=LAPS:
        day_over=true
        day_ended.emit()
    else:rest=PAUSE

func rotate_joint(sk,key,x,y,z):
    sk.set_bone_pose_rotation(sk.find_bone(key),Quaternion.from_euler(Vector3(-x,-y,z)*PI/180.))

func flick(u):
    return sin(22*u)*pow(maxf(0.,cos(1.8*u)),22)*17

func swish(u):
    return sin(3.37*u)*(7+17*pow(maxf(0.,cos(1.37*u)),4))

func animate(j,t,gait,back,pitch,low):
    var s=rigs[j]
    var w=walk[j]
    # Under the music the whole herd sways its heads to one beat.
    var sway=9.*sin(1.7*t) if music else 0.
    t+=j*3.54
    # Cold hands: the cow at the stool shifts from one hind leg to the other.
    var fidget=0. if warm else attention[j]
    var breath=sin(1.69*t)
    s.set_bone_pose_scale(1,Vector3(1,1+.011*breath,1+.023*breath))
    var nod=lerpf(-3+1.5*breath+w*3*sin(2*gait),-17+4*sin(t*1.12),maxf(back,low))
    var glance=23*smoothstep(0.,1.,attention[j])+5*sin(.73*t)+2*sin(.37*t)+sway
    rotate_joint(s,"Neck",0,glance*.32,nod*.55-22.*low-12.*back)
    rotate_joint(s,"Head",2*sin(t)+sway*.7,glance*.68,nod*.45+1.6*sin(1.4*t)-5.2-12.*low-10.*back)
    var chew=(.5+.5*cos(5.6*t))*clampf(1+2*sin(.78*t),0,1)
    rotate_joint(s,"Jaw",0,1.2*chew,-3.2*chew)
    rotate_joint(s,"Bell",3*sin(t)+w*8*cos(gait),0,-.5*nod+w*12*sin(2*gait-.8)-rad_to_deg(pitch)*.72)
    var blink=absf(fposmod(t+1.1,4.18)-2.09)
    for eye in ["EyeL","EyeR"]:
        s.set_bone_pose_scale(s.find_bone(eye),Vector3(1,.07+.93*smoothstep(0.,.125,blink),1))
    rotate_joint(s,"EarL",4*sin(t)+flick(t),3*sin(t*.76),0)
    rotate_joint(s,"EarR",-3*cos(t)+flick(t-1.32),4*sin(t),0)
    var body=get_child(j)
    var on_deck=1.-smoothstep(5.9,7.3,absf(body.position.x-deck.x))
    var freedom=1.-maxf(on_deck*.55,back*.69)
    rotate_joint(s,"Tail",swish(t)*freedom,0,lerpf(-3.-2.*cos(t),3.,back))
    rotate_joint(s,"Switch",swish(t-.25)*1.4*freedom,0,4*sin(t*3.37))
    var ahead_dir=Vector3(body.basis.x.x,0.,body.basis.x.z).normalized()
    for k in 4:
        var key=["ForeL","ForeR","HindL","HindR"][k]
        var leg=s.find_bone(key)
        var phase_k=gait+(k%2)*PI+(1.96 if k>1 else 0.)
        var reach=17*w*sin(phase_k)
        var lift=maxf(0,cos(phase_k))*w
        if k>1:lift+=.75*fidget*pow(maxf(0.,sin(.8*t)*(5-2*k)),8)
        var flex=(-29 if k<2 else 26)*lift
        rotate_joint(s,key,0,0,reach-.38*flex)
        rotate_joint(s,key+"Shin",0,0,flex)
        var pos=s.get_bone_rest(leg).origin
        var foot=s.find_bone(key+"Foot")
        s.set_bone_pose_position(leg,pos)
        rotate_joint(s,key+"Foot",0,0,-reach-.62*flex-12*lift)
        # Trace the real ankle, including each leg's lateral offset on cross-slopes.
        var ankle=body.global_transform*s.get_bone_global_pose(foot)
        var sole=ankle*Vector3(.041,-.151,0.)
        var toe=ground(sole+ahead_dir*.078)
        var heel=ground(sole-ahead_dir*.078)
        var grade=atan2(toe-heel,.156)
        rotate_joint(s,key+"Foot",0,0,-reach-.62*flex-12*lift+rad_to_deg(grade-pitch))
        ankle=body.global_transform*s.get_bone_global_pose(foot)
        sole=ankle*Vector3(.041,-.151,0.)
        # Take the highest contact under the sole. Shift vertically in world space
        # so compensation on a hillside cannot move a foot sideways into the hill.
        var across=body.basis.z.normalized()*.061
        var support=ground(sole)-sole.y
        for dx in [-.087,.0,.087]:
            var point=sole+ankle.basis.x*dx
            support=maxf(support,maxf(ground(point+across),ground(point-across))-point.y)
        pos+=body.basis.inverse()*Vector3.UP*(support+.036*back+.058*lift+.001)
        s.set_bone_pose_position(leg,pos)

func pose(time):
    for j in get_child_count():
        var w=where(j)
        var p=w[0]
        var d=w[1]
        var back=w[2]
        var body=get_child(j)
        var length=body.scale.x
        var front=ground(p+d*.59*length)
        var rear=ground(p-d*.68*length)
        var pitch=atan2(front-rear,1.27*length)
        var gait=steps[j]*4.62+j*2.45
        p.y=lerpf(rear,front,.68/1.27)+.036*back+.007*walk[j]*sin(2*gait)
        body.position=p
        body.rotation=Vector3(0,-atan2(d.z,d.x),pitch)
        animate(j,time,gait,back,pitch,1. if phase[j]==MEADOW else 0.)

func _process(dt):
    advance(dt,false)
    pose(clock)
