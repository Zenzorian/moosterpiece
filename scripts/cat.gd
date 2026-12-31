extends Node3D
# The grey cat. From the third day on he comes in the morning out of the orchard, under the north fence, and sits down in the grass behind
# the platform, where the player on the stool sees him under the cow. He washes, yawns, naps and leaves at the end of the day. While the
# player milks by hand, a squirt of milk can go to him. He has no body for the physics: nobody ever stumbles over him.
# The clips are described in CLAUDE.md. Here only the legs of a stop and of a start are made of two clips, so that no paw slides.

const FIRST=3
# The part of the day he spends here, see daylight.gd, and how long he stays awake and naps, seconds.
const HOURS=[.03,.99]
const AWAKE=[70.,130.]
const NAP=[35.,60.]
# His ways as herd.way() takes them, straight lines and arcs of 1.1 metres: in a sharper bend the paws would turn on the ground. The first
# begins behind a trunk of the orchard and ends at his place, half turned to the stool, the second leads from there behind the next trunk.
const HOME=Vector3(-8.4,0.,-7.9)
const SLANT=Vector3(.7071,0.,.7071)
const COMING=[[Vector3(-10.75,0.,-13.),SLANT,.603],[Vector3(-9.47,0.,-11.72),SLANT,.292,.603],[Vector3(-9.148,0.,-10.942),Vector3.BACK,.613,.292],[Vector3(-9.148,0.,-9.102),Vector3.BACK,.292,.613],[Vector3(-8.826,0.,-8.324),SLANT,.2,.292],[HOME,SLANT,.2]]
const GOING=[[HOME,SLANT,.292],[Vector3(-7.622,0.,-7.578),Vector3.RIGHT,.507,.292],[Vector3(-6.1,0.,-7.578),Vector3.RIGHT,.608,.507],[Vector3(-5.,0.,-8.678),Vector3.FORWARD,1.141,.608],[Vector3(-5.,0.,-12.1),Vector3.FORWARD,.292,1.141],[Vector3(-5.322,0.,-12.878),-SLANT,.167,.292],[Vector3(-5.675,0.,-13.231),-SLANT,.167]]
# The walk: metres a second, and the point of its round, 0..1, where his paws are nearest to those of a standing cat.
const SPEED=.5036
const STANCE=.35
# From the walk to a stand and back the body goes on for GLIDE metres in STEP seconds. That is how far one fore paw is ahead or behind, so
# it stays where it is, and the other legs step in turn: the part of the time each one takes.
const GLIDE=.106
const STEP=.8
const STOP={"FootR":[0.,.7],"HandR":[0.,.65],"FootL":[.6,1.]}
const START={"FootL":[0.,.42],"HandL":[.2,.75],"FootR":[.3,1.]}
# A raised paw: the joints that bend, degrees.
const LIFT={"Foot":{"Shin":-20.,"Thigh":12.},"Hand":{"Arm":-18.,"Forearm":18.,"Shoulder":6.}}
const LEGS={"Foot":["Thigh","HalfThigh","Shin","Hock","Foot"],"Hand":["Shoulder","Arm","HalfArm","Forearm","Hand"]}
# The north fence has its lowest rail .41 above the grass: he ducks.
const FENCE=-9.
const DUCK=-34.
# How far he turns his head to the player, radians.
const TURN=.95
# Milk that squirts: metres a second, and the seconds from the squirt until he has swallowed it.
const FAST=6.
const GULP=.95
# From standing to sleeping: the clip of each state and the one that leads to it.
const LOOPS=["stand","sit","lie","sleep_curl"]
const DOWN=["","sit_down","lie_down","curl_up"]

enum {AWAY,COME,STAY,GO}
@onready var game=get_parent()
@onready var herd=game.get_node("Herd")
@onready var player=game.player
var state=AWAY
var day=-1
var level=0
# Seconds he is still awake, below zero he naps until -nap.
var mood=0.
var nap=0.
var clock=0.
var model=preload("res://meshes/cat_grey.glb").instantiate()
var bones:Skeleton3D
var clips:AnimationPlayer
# The clip, its second, whether it runs backwards, and the seconds after which a round one ends.
var clip=""
var at=0.
var back=false
var until=0.
# The change to it: the pose before, how far it is, its seconds, and the steps of the legs.
var before=[]
var last=0.
var mix=1.
var span=1.
var steps={}
var legs={}
# The way, metres done and the metre where he stops, and how fast he goes.
var route:Curve3D
var gone=0.
var end=0.
var rate=1.
var walking=false
var gaze=0.
# Seconds since the milk left the teat, below zero for none.
var gulp=-1.
var wet=false

func _ready():
    add_child(model)
    model.find_children("*","MeshInstance3D",true,false)[0].material_override=preload("res://shaders/cat_grey.tres")
    bones=model.find_children("*","Skeleton3D",true,false)[0]
    clips=model.find_children("*","AnimationPlayer",true,false)[0]
    nap=randf_range(NAP[0],NAP[1])
    clips.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    for paw in LEGS:for part in LEGS[paw]:for side in ["L","R"]:legs[bones.find_bone(part+side)]=paw+side
    hide()

func wanted():
    var t=game.daylight_cycle.phase
    # He stays at home on the wet day.
    return game.day>=FIRST and game.day!=game.rain.DAY and t>HOURS[0] and t<HOURS[1] and not herd.day_over

# Nobody sees him come out of nothing or go. On the stool the cow, the fence and the trunk are before the place.
func seen(place):
    return not player.seated and player.eyes.is_position_in_frustum(place+Vector3.UP*.2) and player.eyes.global_position.distance_to(place)<30.

# Begin a clip, over so many seconds from the pose of now.
func take(n,time=.3,legs_=null,from=0.,reverse=false):
    before=snapshot()
    last=at
    mix=0. if time>0. else 1.
    span=time
    steps=legs_ if legs_ else {}
    clip=n
    at=from
    back=reverse
    until=0.
    clips.play(n)

func snapshot():
    return range(bones.get_bone_count()).map(func(b):return [bones.get_bone_pose_position(b),bones.get_bone_pose_rotation(b),bones.get_bone_pose_scale(b)])

func long():
    return clips.get_animation(clip).length

func path(points):
    route=herd.way(points)
    route.bake_interval=.02
    gone=0.

func come():
    if seen(COMING[0][0]):return
    path(COMING)
    state=COME
    level=0
    end=route.get_baked_length()-GLIDE
    take("walk",0.)
    # He arrives with the paws as he needs them there.
    at=fposmod(STANCE-end/SPEED/long(),1.)*long()
    rate=1.
    walking=true
    show()

# A saved game that goes on in the middle of the day: he is there already.
func settle():
    path(COMING)
    gone=route.get_baked_length()
    put()
    state=STAY
    level=1
    mood=randf_range(AWAKE[0],AWAKE[1])
    take("sit",0.)
    until=6.
    show()

func leave():
    path(GOING)
    walking=true
    take("walk",STEP,START,STANCE*clips.get_animation("walk").length)
    rate=.5
    # Whole strides, so that he can stop at the end.
    var stride=SPEED*long()
    end=GLIDE+floorf((route.get_baked_length()-2.*GLIDE)/stride)*stride

func away():
    state=AWAY
    walking=false
    gulp=-1.
    hide()

# The point of his way at so many metres. Before its first and after its last point it goes straight on, so that he stands the same at the
# end of one way and at the start of the next.
func along(d):
    var all=route.get_baked_length()
    var over=d-clampf(d,0.,all)
    var way=route.sample_baked(all)-route.sample_baked(all-.01) if over>0. else route.sample_baked(.01)-route.sample_baked(0.)
    return route.sample_baked(d)+way*over*100.

func put():
    var way=(along(gone+.03)-along(gone-.03)).normalized()
    var p=along(gone)
    var front=herd.ground(p+way*.12)
    var rear=herd.ground(p-way*.2)
    way.y=(front-rear)/.32
    position=Vector3(p.x,lerpf(rear,front,.62),p.z)
    basis=Basis.looking_at(way)

# How far he wants to lie down: 1 sits, 3 sleeps.
func goal():
    return 0 if state==GO else 1 if mood>0. else 3

# The clip is over.
func next():
    var to=goal()
    if to>level:
        level+=1
        take(DOWN[level])
    elif to<level:
        # Nothing leads up from sleeping but the way down, backwards.
        if level==1:take("stand_up")
        else:take(DOWN[level],.3,null,0.,true)
        level-=1
    elif level==0:leave()
    elif level==1 and clip=="sit" and randf()<.6:take("wash" if randf()<.7 else "yawn")
    else:
        take(LOOPS[level])
        until=randf_range(5.,12.)

# The player can send him milk: he sits, awake, and somebody milks a clean cow by hand.
func thirsty():
    var j=herd.at_stool
    return state==STAY and level==1 and clip in ["sit","wash","yawn"] and player.seated and j>=0 and herd.tray==1. and not game.machines.rig and game.milking.dirt[j]==0. and game.milking.left(j)>.001

func mouth():
    return bones.global_transform*bones.get_bone_global_pose(bones.find_bone("Jaw")).origin

# The milk leaves a teat for his mouth, called as long as the hand pulls.
func catch(from):
    if gulp>=0.:return
    gulp=0.
    wet=false
    mood=maxf(mood,30.)
    if clip!="sit":take("sit",.25)
    until=INF
    var way=mouth()-from
    var fall=way.length()/FAST
    for i in 4:fall=(way+Vector3.UP*4.9*fall*fall).length()/FAST
    game.effects.burst("squirt",from,way/fall+Vector3.UP*4.9*fall)

func advance(dt):
    if day!=game.day:
        # The first frame of the farm, or a new morning in the dark.
        var first=day<0
        day=game.day
        away()
        if first and wanted():settle()
    if state==AWAY:
        if wanted():come()
        if state==AWAY:return
    clock+=dt
    if state==STAY:
        mood-=dt
        if mood<-nap:
            mood=randf_range(AWAKE[0],AWAKE[1])
            nap=randf_range(NAP[0],NAP[1])
        if not wanted():state=GO
    if gulp>=0.:
        gulp+=dt
        if gulp>.37 and not wet:
            wet=true
            game.effects.burst("patter",mouth(),Vector3.UP,Color("fbf6ea"))
            game.sound.play("Drip",mouth())
        if gulp>GULP:
            gulp=-1.
            take("wash")
    if mix<1.:
        # The body goes on over the standing paw.
        var was=glide()
        mix=minf(1.,mix+dt/span)
        gone+=(glide()-was)*GLIDE
    elif walking:walk(dt)
    if not walking and (steps.is_empty() or mix==1.):
        at+=dt
        # At the end of his way he waits until nobody looks.
        if state==GO and until==INF:
            if not seen(global_position):away()
        elif gulp<0. and (at>=until if until>0. else at>=long()) or until>0. and until<INF and goal()!=level:next()
    if state!=AWAY:
        if walking or not steps.is_empty():put()
        pose(dt)

func glide():
    if steps.is_empty():return 0.
    return mix*mix if walking else 1.-(1.-mix)*(1.-mix)

func walk(dt):
    var left=end-gone
    if left<=0.:
        walking=false
        if state==COME:
            state=STAY
            level=1
            mood=randf_range(AWAKE[0],AWAKE[1])
            take("sit_down",STEP,STOP)
        else:
            take("stand",STEP,STOP)
            until=INF
        return
    rate=minf(move_toward(rate,1.,dt/.6),clampf(sqrt(left/.4),.55,1.))
    var far=minf(left,SPEED*rate*dt)
    gone+=far
    at+=far/SPEED

func pose(dt):
    var length=long()
    var now=at
    # A paw that waits for its step, or has made it, goes on as in the walk, so it keeps its place while the body moves.
    if mix<1. and walking:now-=(1.-glide())*GLIDE/SPEED
    elif mix<1. and not steps.is_empty():
        clips.play("walk")
        clips.seek(fposmod(last+glide()*GLIDE/SPEED,clips.get_animation("walk").length),true)
        before=snapshot()
        clips.play(clip)
    var loop=clips.get_animation(clip).loop_mode!=Animation.LOOP_NONE
    clips.seek(length-minf(now,length) if back else fposmod(now,length) if loop else minf(now,length),true)
    if mix<1.:
        var even=smoothstep(0.,1.,mix) if steps.is_empty() else glide()
        # The one paw that makes no step takes the pose of the walk early and leaves it late.
        var firm=even if steps.is_empty() else smoothstep(0.,.65,mix) if walking else smoothstep(.5,1.,mix)
        for b in before.size():
            var w=even
            if legs.has(b):w=firm
            if steps.has(legs.get(b)):w=smoothstep(steps[legs[b]][0],steps[legs[b]][1],mix)
            bones.set_bone_pose_position(b,before[b][0].lerp(bones.get_bone_pose_position(b),w))
            bones.set_bone_pose_rotation(b,before[b][1].slerp(bones.get_bone_pose_rotation(b),w))
            bones.set_bone_pose_scale(b,before[b][2].lerp(bones.get_bone_pose_scale(b),w))
        for leg in steps:
            var up=sin(PI*clampf(inverse_lerp(steps[leg][0],steps[leg][1],mix),0.,1.))
            var bend=LIFT[leg.left(4)]
            for part in bend:
                var b=bones.find_bone(part+leg.right(1))
                bones.set_bone_pose_rotation(b,bones.get_bone_pose_rotation(b)*Quaternion(Vector3.RIGHT,deg_to_rad(bend[part])*up))
    var under=0.
    if walking:under=1.-smoothstep(.2,.6,absf((global_position-global_basis.z*.2).z-FENCE))
    if under>0.:turn("Neck",Quaternion(Vector3.RIGHT,deg_to_rad(DUCK)*under))
    # Awake he watches the player, and now and then something else.
    var open=smoothstep(0.,.25,gulp)*(1.-smoothstep(.55,.75,gulp)) if gulp>=0. else 0.
    var watching=clip in ["sit","lie"] and not back and (gulp>=0. or sin(clock*.41)+.5*sin(clock*.23+1.)>-.5)
    gaze=move_toward(gaze,float(watching),dt/.7)
    if gaze>0.:
        var off=bones.global_transform.affine_inverse()*player.eyes.global_position-bones.get_bone_global_pose(bones.find_bone("Head")).origin
        var w=smoothstep(0.,1.,gaze)
        var yaw=clampf(atan2(-off.x,-off.z),-TURN,TURN)*w
        var pitch=clampf(atan2(off.y,Vector2(off.x,off.z).length()),-.2,.35)*w+.12*open
        for part in [["Neck",.25],["Nape",.3],["Head",.45]]:turn(part[0],Quaternion(Vector3.UP,yaw*part[1]))
        turn("Head",Quaternion(Vector3.RIGHT.rotated(Vector3.UP,yaw),pitch))
    if open>0.:
        var b=bones.find_bone("Jaw")
        bones.set_bone_pose_rotation(b,bones.get_bone_pose_rotation(b)*Quaternion(Vector3.RIGHT,deg_to_rad(-26.)*open))

# Turn a bone and all that hangs on it, seen from the cat.
func turn(key,by):
    var b=bones.find_bone(key)
    var parent=bones.get_bone_global_pose(bones.get_bone_parent(b)).basis.get_rotation_quaternion()
    bones.set_bone_pose_rotation(b,parent.inverse()*by*parent*bones.get_bone_pose_rotation(b))

func _process(dt):
    advance(dt)
