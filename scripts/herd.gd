extends Node3D

const COUNT=7
const SPACE=3.28
const RAMP=2.14
const PULL=.94
const REVERSE=2.38
const AISLE=-5.75
const LANE=-5.9
const SPEED=.64
var distance=[]
var walk=[]
var attention=[]
var rigs=[]
var stalls=[]
var at_stool=0
var clock=0.
# Set by upgrades: walking speed factor, warm hands, classical music in the barn.
var pace=1.
var warm=false
var music=false
@onready var deck:Vector3=$"../Platform/Larch planks".position
@onready var station:Vector3=$"../Platform/1 · Hand milking".position

func _ready():
    for j in COUNT:
        distance.append(-j*SPACE)
        walk.append(0.)
        attention.append(1. if j==0 else 0.)
        rigs.append(get_child(j).get_node("Rig"))
        stalls.append(Vector3(9.8-1.88*floor(j*.5),.036,AISLE+(-2.01 if j%2==0 else 2.01)))
    pose(0.)

func height(x):
    return station.y*clampf(1.-(absf(x-deck.x)-5.)/RAMP,0.,1.)

func turn(j):
    return stalls[j].x-station.x+PULL

func parked(j):
    return distance[j]>=turn(j)+REVERSE

func sample_path(j,s):
    var x=station.x+s
    if s<=turn(j):
        var z=lerpf(-6.2,LANE,smoothstep(-13.35,deck.x-5.-RAMP,x))
        z=lerpf(z,AISLE,smoothstep(deck.x+5.,deck.x+5.+RAMP,x))
        return Vector3(x,height(x),z)
    var k=smoothstep(turn(j),turn(j)+REVERSE,s)
    return Vector3(stalls[j].x+PULL*(1.-sin(k*PI*.5)),.036*k,lerpf(AISLE,stalls[j].z,k))

func advance(dt,call_next):
    # The cow at the hand slot waits for the button.
    if call_next:at_stool=-1
    for j in COUNT:
        var old=distance[j]
        var limit=turn(j)+REVERSE
        if j and not parked(j-1):limit=minf(limit,distance[j-1]-SPACE)
        if j!=at_stool and old<limit:
            distance[j]=minf(limit,old+SPEED*pace*dt)
            if old<0 and distance[j]>=0:
                distance[j]=0.
                at_stool=j
        walk[j]=move_toward(walk[j],1. if distance[j]>old else 0.,dt*4.)
        attention[j]=move_toward(attention[j],1. if at_stool==j else 0.,dt*1.18)

func rotate_joint(sk,key,x,y,z):
    sk.set_bone_pose_rotation(sk.find_bone(key),Quaternion.from_euler(Vector3(-x,-y,z)*PI/180.))

func flick(u):
    return sin(22*u)*pow(maxf(0.,cos(1.8*u)),22)*17

func swish(u):
    return sin(3.37*u)*(7+17*pow(maxf(0.,cos(1.37*u)),4))

func animate(j,t,gait,back,pitch):
    var s=rigs[j]
    var w=walk[j]
    # Under the music the whole herd sways its heads to one beat.
    var sway=9.*sin(1.7*t) if music else 0.
    t+=j*3.54
    # Cold hands: the cow at the stool shifts from one hind leg to the other.
    var fidget=0. if warm else attention[j]
    var breath=sin(1.69*t)
    s.set_bone_pose_scale(1,Vector3(1,1+.011*breath,1+.023*breath))
    var nod=lerpf(-3+1.5*breath+w*3*sin(2*gait),-17+4*sin(t*1.12),back)
    var glance=23*smoothstep(0.,1.,attention[j])+5*sin(.73*t)+2*sin(.37*t)+sway
    rotate_joint(s,"Neck",0,glance*.32,nod*.55)
    rotate_joint(s,"Head",2*sin(t)+sway*.7,glance*.68,nod*.45+1.6*sin(1.4*t)-5.2)
    var chew=(.5+.5*cos(5.6*t))*clampf(1+2*sin(.78*t),0,1)
    rotate_joint(s,"Jaw",0,1.2*chew,-3.2*chew)
    rotate_joint(s,"Bell",3*sin(t)+w*8*cos(gait),0,-.5*nod+w*12*sin(2*gait-.8)-rad_to_deg(pitch)*.72)
    var blink=absf(fposmod(t+1.1,4.18)-2.09)
    for eye in ["EyeL","EyeR"]:
        s.set_bone_pose_scale(s.find_bone(eye),Vector3(1,.07+.93*smoothstep(0.,.125,blink),1))
    rotate_joint(s,"EarL",4*sin(t)+flick(t),3*sin(t*.76),0)
    rotate_joint(s,"EarR",-3*cos(t)+flick(t-1.32),4*sin(t),0)
    rotate_joint(s,"Tail",swish(t),0,-3-2*cos(t))
    rotate_joint(s,"Switch",swish(t-.25)*1.4,0,4*sin(t*3.37))
    var body=get_child(j)
    for k in 4:
        var key=["ForeL","ForeR","HindL","HindR"][k]
        var leg=s.find_bone(key)
        var phase=gait+(k%2)*PI+(1.96 if k>1 else 0.)
        var reach=17*w*sin(phase)
        var lift=maxf(0,cos(phase))*w
        if k>1:lift+=.75*fidget*pow(maxf(0.,sin(.8*t)*(5-2*k)),8)
        var flex=(-29 if k<2 else 26)*lift
        rotate_joint(s,key,0,0,reach-.38*flex)
        rotate_joint(s,key+"Shin",0,0,flex)
        var pos=s.get_bone_rest(leg).origin
        pos.y+=.056*lift-.83*(1.-cos(deg_to_rad(reach)))
        var delta=0.
        if back==0.:
            var stride=(.59 if k<2 else -.68)+.89*sin(deg_to_rad(reach))
            var x=body.position.x+stride*body.scale.x
            pos.y+=(height(x)-body.position.y)/body.scale.x-stride*sin(pitch)
            delta=rad_to_deg(atan2(height(x+.1)-height(x-.1),.2)-pitch)
        s.set_bone_pose_position(leg,pos)
        rotate_joint(s,key+"Foot",0,0,-reach-.62*flex-12*lift+delta)

func pose(time):
    for j in COUNT:
        var s=distance[j]
        var p=sample_path(j,s)
        var back=smoothstep(turn(j),turn(j)+REVERSE,s)
        var d=sample_path(j,minf(turn(j),s+.06))-sample_path(j,minf(s,turn(j))-.06)
        var yaw=-atan2(d.z,d.x) if back==0 else PI*.5*signf(stalls[j].z-AISLE)*back
        var gait=(minf(s,turn(j))+j*SPACE-REVERSE*back)*4.62+j*2.45
        var body=get_child(j)
        var length=body.scale.x
        var front=height(p.x+.59*length)
        var rear=height(p.x-.68*length)
        var pitch=atan2(front-rear,1.27*length)
        p.y=lerpf(rear,front,.68/1.27)+.036*back+.007*walk[j]*sin(2*gait)
        body.position=p
        body.rotation=Vector3(0,yaw,pitch)
        animate(j,time,gait,back,pitch)

func _process(dt):
    clock+=dt
    advance(dt,false)
    pose(clock)
