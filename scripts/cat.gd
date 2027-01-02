extends Node3D
# A cat of the farm, game.cats has both: the grey one sleeps under the eaves of the barn, the ginger one before the porch. In the morning
# a cat wakes up, stretches and goes about the yard by the ways of cat_ways.gd: sits, washes, naps, the ginger one plays. Now and then it
# comes to the place behind the platform, where the player on the stool sees it under the cow, and there it begs: then a squirt of milk
# can go to it. In the evening it goes home. Only one of them walks at a time and keeps its distance, so they never meet.
# The clips are described in CLAUDE.md. Here only the legs of a stop and of a start are made of two clips, so that no paw slides.
const Ways=preload("res://scripts/cat_ways.gd")

# speed: metres a second of the walk. From the walk to a stand and back the body goes on for glide metres in step seconds. That is how far
# one fore paw is ahead or behind, so it stays where it is, and the others step in turn. nap: how often it sleeps where it has come to.
# wakes: seconds of the morning. play: what it does standing, one clip after the other.
const KINDS={
    grey={speed=.5036,glide=.106,step=.8,bed="barn",nap=.45,wakes=[20.,45.],pet="E   Погладить кота",hint="R   Брызнуть коту",play=[["stretch"]]},
    ginger={speed=.5368,glide=.075,step=.58,bed="porch",nap=.25,wakes=[6.,20.],pet="E   Погладить кошку",hint="R   Брызнуть кошке",play=[["swat"],["ambush","pounce"],["roll_over","play_back","roll_up"],["stretch"]]}}
# The part of the day from which they go home.
const HOME=.84
# Seconds awake at a place, those of a nap, and those at the platform.
const AWAKE=[30.,70.]
const NAP=[60.,140.]
const VISIT=[60.,110.]
# How often the next way leads to the platform while the cows are milked, and how often a cat plays before it sits down.
const COMES=.4
const PLAYS=.6
# It begs for so many seconds, and again after so many.
const BEGS=12.
const AGAIN=[12.,25.]
# Metres between the two: between their places, and from the way of one to the other.
const APART=6.
const PASS=3.
# It lets the player pass who is so near before it, metres, and goes on when he is so far.
const YIELD=[1.2,1.6]
# Seconds it needs to cross the path of the cows, and how far from it a cow may stand, metres.
const CROSS=9.
const ROAD=1.8
# The point of the walk, 0..1, where the paws are nearest to those of a standing cat.
const STANCE=.35
# The part of the time each leg takes for its step.
const STOP={"FootR":[0.,.7],"HandR":[0.,.65],"FootL":[.6,1.]}
const START={"FootL":[0.,.42],"HandL":[.2,.75],"FootR":[.3,1.]}
# A raised paw: the joints that bend, degrees.
const LIFT={"Foot":{"Shin":-20.,"Thigh":12.},"Hand":{"Arm":-18.,"Forearm":18.,"Shoulder":6.}}
const LEGS={"Foot":["Thigh","HalfThigh","Shin","Hock","Foot"],"Hand":["Shoulder","Arm","HalfArm","Forearm","Hand"]}
# The north fence has its lowest rail .41 above the grass: a cat ducks, and lowers its tail.
const FENCE=-9.
const DUCK=-34.
# How far it turns its head to the player, radians, and from how far it looks at him.
const TURN=.95
const LOOK=9.
# The leap of the pounce: its seconds in the clip, metres ahead and up.
const LEAP=[.36,.70,.72,.13]
# Milk that squirts: metres a second, and the seconds from the squirt until it is swallowed.
const FAST=6.
const GULP=.95
# What it lets itself be petted in, and the clips that end for it at once.
const CALM=["stand","walk","sit","wash","yawn","lie","sleep_curl","stretch","swat"]
const CUT=["wash","yawn","stretch","swat"]
# From standing to sleeping: the clip of each state and the one that leads to it.
const LOOPS=["stand","sit","lie","sleep_curl"]
const DOWN=["","sit_down","lie_down","curl_up"]
# Only the player walks into a cat.
const LAYER=1<<8

enum {AWAY,STAY,GO}
@onready var game=get_parent()
@onready var herd=game.get_node("Herd")
@onready var player=game.player
var kind="grey"
var own
var state=AWAY
var day=-1
# Where it is, or comes from, and where it goes.
var here=""
var target=""
var level=0
# Seconds it is still awake, below zero it naps until -nap. What it plays before.
var mood=0.
var nap=0.
var todo=[]
var clock=0.
# Seconds until it begs, below zero it does.
var beg=0.
var model
# The strongest bone of every vertex, for the hand of petting.gd: found at load, or the first petting would cost a frame.
var strong=PackedInt32Array()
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
# The ways that are left, the one it is on, metres done, the metre where it stops, and the one where it wants to. How fast it goes, and how
# much longer its strides are than those of the clip, so that the last one ends there.
var plan=[]
var route:Curve3D
var gone=0.
var end=0.
var finish=0.
var rate=1.
var stretch=1.
var walking=false
# The player pets it, see petting.gd, and how far its eyes are closed for that, 0..1.
var petted=false
var fond=0.
var gaze=0.
# Seconds since the milk left the teat, below zero for none.
var gulp=-1.
var wet=false
var body=CollisionShape3D.new()

func _ready():
    own=KINDS[kind]
    model=load("res://meshes/cat_%s.glb"%kind).instantiate()
    add_child(model)
    model.find_children("*","MeshInstance3D",true,false)[0].material_override=load("res://shaders/cat_%s.tres"%kind)
    bones=model.find_children("*","Skeleton3D",true,false)[0]
    clips=model.find_children("*","AnimationPlayer",true,false)[0]
    var a=model.find_children("*","MeshInstance3D",true,false)[0].mesh.surface_get_arrays(0)
    var on=a[Mesh.ARRAY_BONES]
    var weights=a[Mesh.ARRAY_WEIGHTS]
    var width=on.size()/a[Mesh.ARRAY_VERTEX].size()
    for v in a[Mesh.ARRAY_VERTEX].size():
        var most=v*width
        for e in range(v*width+1,(v+1)*width):if weights[e]>weights[most]:most=e
        strong.append(on[most])
    clips.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    for paw in LEGS:for part in LEGS[paw]:for side in ["L","R"]:legs[bones.find_bone(part+side)]=paw+side
    var solid=StaticBody3D.new()
    solid.collision_layer=LAYER
    solid.collision_mask=0
    add_child(solid)
    body.shape=CylinderShape3D.new()
    body.shape.radius=.16
    body.shape.height=.5
    body.position.y=.25
    body.disabled=true
    solid.add_child(body)
    player.collision_mask|=LAYER
    hide()

# On the wet day they stay in the barn.
func wanted():
    return game.day!=game.rain.DAY

func other():
    for c in game.cats:if c!=self:return c

# The player has it in sight.
func seen(place):
    return player.eyes.is_position_in_frustum(place+Vector3.UP*.2) and player.eyes.global_position.distance_to(place)<30.

func spot(place):
    return Vector3(Ways.PLACES[place][0],0.,Ways.PLACES[place][1])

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

# It is at a place, sitting or asleep.
func settle(place,down):
    here=place
    target=place
    plan=[]
    todo=[]
    walking=false
    petted=false
    gulp=-1.
    state=STAY
    level=down
    var p=Ways.PLACES[place]
    var way=Vector2.from_angle(deg_to_rad(p[2]))
    route=Ways.curve([[p[0]-way.x,p[1]-way.y,p[2]],p])
    gone=route.get_baked_length()
    put()
    take(LOOPS[down],0.)
    until=6.
    show()

# Nobody looks, and it lies in its bed until the morning.
func sleep():
    if state!=AWAY:settle(own.bed,3)

# The first frame of the farm, or a new day in the dark. A game loaded in the middle of the day finds it somewhere.
func begin():
    day=game.day
    state=AWAY
    walking=false
    hide()
    if not wanted():return
    var t=game.daylight_cycle.phase
    settle(own.bed,3)
    mood=0.
    nap=randf_range(own.wakes[0],own.wakes[1])
    if t<.03 or t>HOME:return
    settle(pick(),1)
    mood=randf_range(AWAKE[0],AWAKE[1])
    nap=0.
    beg=randf_range(AGAIN[0],AGAIN[1])

func late():
    return herd.day_over or game.daylight_cycle.phase>HOME

# The next place: far enough from the other cat and from where that one goes.
func pick():
    if late():return own.bed
    var o=other()
    var free=Ways.PLACES.keys().filter(func(k):return k!=here and k!="milk" and k!=o.own.bed)
    if o.state!=AWAY:free=free.filter(func(k):return spot(k).distance_to(o.global_position)>APART and spot(k).distance_to(spot(o.target))>APART)
    if here!="milk" and here!="" and o.target!="milk" and not herd.noon and not herd.grazing_only and randf()<COMES:return "milk"
    return free.pick_random()

# Off to the next place, unless the other one is on its way or near this way.
func leave():
    var o=other()
    if o.state==GO:return false
    var to=pick()
    if to==here:return false
    var p=global_position
    var ways=Ways.legs([p.x,p.z,rad_to_deg(atan2(-global_basis.z.z,-global_basis.z.x))],here,to)
    if o.state!=AWAY:
        for w in ways:
            for i in int(w.get_baked_length()*2.)+1:
                if w.sample_baked(i*.5).distance_to(o.global_position*Vector3(1.,0.,1.))<PASS:return false
    plan=ways
    target=to
    state=GO
    level=0
    follow()
    return true

func follow():
    route=plan.pop_front()
    gone=0.
    finish=route.get_baked_length()-own.glide
    stride()

# From a stand into the walk, whole strides to the end of the way.
func stride():
    walking=true
    take("walk",own.step,START,STANCE*clips.get_animation("walk").length)
    rate=.5
    var far=finish-gone-own.glide
    var one=own.speed*long()
    stretch=far/one/maxf(1.,roundf(far/one))
    end=finish

# It has come: what it does here.
func arrive():
    state=STAY
    here=target
    todo=[]
    nap=0.
    beg=randf_range(2.,6.)
    mood=randf_range(AWAKE[0],AWAKE[1])
    if late():return
    if here=="milk":mood=randf_range(VISIT[0],VISIT[1])
    elif randf()<own.nap:nap=randf_range(NAP[0],NAP[1])
    elif randf()<PLAYS:todo=own.play.pick_random().duplicate()

# No cow is on the path before it, nor will be while it crosses.
func clear():
    var way=herd.SPEED*herd.pace*CROSS+ROAD
    for c in herd.get_children():
        var p=c.global_position
        if absf(p.z-herd.ENTRY.z)<2. and p.x<Ways.KERB[0]+ROAD and p.x>Ways.KERB[0]-way:return false
    return true

# The player is before it, nearer than so much.
func barred(near):
    var off=(player.global_position-global_position)*Vector3(1.,0.,1.)
    return off.length()<near and off.dot(-global_basis.z)>0.

# The point of its way at so many metres. Before its first and after its last point it goes straight on, so that it stands the same at the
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

# How far it wants to lie down: 1 sits, 3 sleeps.
func goal():
    if petted:return level
    if state==GO or todo:return 0
    if late() and here==own.bed:return 3
    if mood>0.:return 1
    # It gets up when it can go.
    return 3 if mood>-nap else level if other().state==GO else 0

# The clip is over.
func next():
    if petted:
        # Standing it rubs its head against the hand.
        take("nuzzle" if level==0 else LOOPS[level])
        if level>0:until=INF
        return
    var to=goal()
    if state==GO:
        # Between two ways it waits for the cows, before the player for him.
        var go=not barred(YIELD[1]) and (gone<finish-.01 or clear())
        if not go:until=at+.5
        elif gone<finish-.01:stride()
        else:follow()
    elif to>level:
        level+=1
        take(DOWN[level])
    elif to<level:
        # Nothing leads up from sleeping but the way down, backwards.
        if level==1:take("stand_up")
        else:take(DOWN[level],.3,null,0.,true)
        # After a sleep it stretches.
        if level==3:todo=["stretch"]
        level-=1
    elif todo:
        take(todo.pop_front())
        if looped():until=long()
    elif level==0:
        if leave():return
        if clip!="stand":take("stand")
        until=at+3.
    elif level==1 and clip=="sit" and not thirsty() and randf()<.6:take("wash" if randf()<.7 else "yawn")
    else:
        take(LOOPS[level])
        until=randf_range(5.,12.)

# The player reaches out to it: a walking cat stops after this stride. Then it waits to be let go.
func pet():
    petted=true
    if clip in CUT or clip==LOOPS[level]:next()

# It stands, sits or lies for the hand.
func still():
    return not walking and mix==1. and clip==("nuzzle" if level==0 else LOOPS[level])

func release():
    petted=false
    mood=maxf(mood,12.) if level<2 else mood
    if looped():until=at+1.5

func looped():
    return clips.get_animation(clip).loop_mode!=Animation.LOOP_NONE

# It sits behind the platform, and somebody milks a clean cow by hand.
func hopes():
    var j=herd.at_stool
    return state==STAY and not petted and here=="milk" and level==1 and clip in ["sit","wash","yawn"] and player.seated and j>=0 and herd.tray==1. and not game.machines.rig and game.milking.dirt[j]==0. and game.milking.left(j)>.001

# The player can send it milk.
func thirsty():
    return beg<=0. and hopes()

func mouth():
    return bones.global_transform*bones.get_bone_global_pose(bones.find_bone("Jaw")).origin

# The milk leaves a teat for its mouth, called as long as the hand pulls.
func catch(from):
    if gulp>=0.:return
    gulp=0.
    wet=false
    mood=maxf(mood,20.)
    beg=randf_range(AGAIN[0],AGAIN[1])
    if clip!="sit":take("sit",.25)
    until=INF
    var way=mouth()-from
    var fall=way.length()/FAST
    for i in 4:fall=(way+Vector3.UP*4.9*fall*fall).length()/FAST
    game.effects.burst("squirt",from,way/fall+Vector3.UP*4.9*fall)

# With the length of a frame on the screen a cat far from sight leaves its bones alone.
func advance(dt,frame=false):
    if day!=game.day:begin()
    if state==AWAY:return
    clock+=dt
    if herd.day_over and (here!=own.bed or state==GO) and not seen(global_position) and not seen(spot(own.bed)):sleep()
    if state==STAY:
        mood-=dt
        if hopes():
            # It begs sitting still, so it ends its washing first.
            if beg<=0. or beg>dt or clip=="sit":beg-=dt
            if beg<0.:mood=maxf(mood,2.)
            if beg<-BEGS:beg=randf_range(AGAIN[0],AGAIN[1])
        elif beg<0.:beg=randf_range(2.,6.)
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
        gone+=(glide()-was)*own.glide
    elif walking:walk(dt)
    var high=0.
    if not walking and (steps.is_empty() or mix==1.):
        var was=leapt()
        at+=dt
        gone+=(leapt()-was)*LEAP[2]
        high=LEAP[3]*4.*leapt()*(1.-leapt())
        if gulp<0. and (at>=until if until>0. else at>=long()) or until>0. and until<INF and state==STAY and goal()!=level and clip in LOOPS:next()
    if walking or not steps.is_empty() or clip=="pounce":
        put()
        position.y+=high
    # Whoever stands in the cat is let out first.
    var far=(player.global_position-global_position)*Vector3(1.,0.,1.)
    if walking:body.disabled=true
    elif far.length()>.5:body.disabled=false
    if not frame or seen(global_position) or player.eyes.global_position.distance_to(global_position)<8.:pose(dt)

func leapt():
    return clampf(inverse_lerp(LEAP[0],LEAP[1],at),0.,1.) if clip=="pounce" else 0.

func glide():
    if steps.is_empty():return 0.
    return mix*mix if walking else 1.-(1.-mix)*(1.-mix)

func walk(dt):
    # Before the player it stops after this stride.
    if end==finish and (petted or barred(YIELD[0])):
        var one=own.speed*long()*stretch
        end=minf(finish,finish-floorf((finish-gone)/one-.2)*one)
    var left=end-gone
    if left<=0.:
        walking=false
        # Here or on the way, it stands first.
        take("stand",own.step,STOP)
        until=own.step+.6
        if end==finish and plan.is_empty():arrive()
        return
    rate=minf(move_toward(rate,1.,dt/.6),clampf(sqrt(left/.4),.55,1.))
    var far=minf(left,own.speed*rate*dt)
    gone+=far
    at+=far/own.speed/stretch

func pose(dt):
    var length=long()
    var now=at
    # A paw that waits for its step, or has made it, goes on as in the walk, so it keeps its place while the body moves.
    if mix<1. and walking:now-=(1.-glide())*own.glide/own.speed/stretch
    elif mix<1. and not steps.is_empty():
        clips.play("walk")
        clips.seek(fposmod(last+glide()*own.glide/own.speed/stretch,clips.get_animation("walk").length),true)
        before=snapshot()
        clips.play(clip)
    var loop=looped()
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
    if under>0.:
        turn("Neck",Quaternion(Vector3.RIGHT,deg_to_rad(DUCK)*under))
        if kind=="ginger":turn("Tail1",Quaternion(Vector3.RIGHT,deg_to_rad(-DUCK*2.)*under))
    # Awake it watches the player, and now and then something else.
    var open=smoothstep(0.,.25,gulp)*(1.-smoothstep(.55,.75,gulp)) if gulp>=0. else 0.
    # It begs with an open mouth.
    if thirsty() and gulp<0.:open=(.35+.25*sin(clock*6.))*minf(1.,minf(-beg,BEGS+beg)*2.)
    var watching=clip in ["sit","lie"] and not back and (gulp>=0. or beg<=0. or player.global_position.distance_to(global_position)<LOOK and sin(clock*.41)+.5*sin(clock*.23+1.)>-.5)
    gaze=move_toward(gaze,float(watching),dt/.7)
    if gaze>0.:
        var off=bones.global_transform.affine_inverse()*player.eyes.global_position-bones.get_bone_global_pose(bones.find_bone("Head")).origin
        var w=smoothstep(0.,1.,gaze)
        var yaw=clampf(atan2(-off.x,-off.z),-TURN,TURN)*w
        var pitch=clampf(atan2(off.y,Vector2(off.x,off.z).length()),-.2,.35)*w+.12*open
        for part in [["Neck",.25],["Nape",.3],["Head",.45]]:turn(part[0],Quaternion(Vector3.UP,yaw*part[1]))
        turn("Head",Quaternion(Vector3.RIGHT.rotated(Vector3.UP,yaw),pitch))
    fond=move_toward(fond,float(petted and level<2),dt/.6)
    if fond>0.:
        # The ears lie back under the hand.
        for side in [["EarL",1.],["EarR",-1.]]:turn(side[0],Quaternion.IDENTITY.slerp(Quaternion(Vector3.RIGHT,1.)*Quaternion(Vector3.BACK,.6*side[1]),smoothstep(0.,1.,fond)))
        for side in [["LidL",1.],["LidR",-1.]]:
            var b=bones.find_bone(side[0])
            bones.set_bone_pose_rotation(b,bones.get_bone_rest(b).basis.get_rotation_quaternion()*Quaternion(Vector3.UP,deg_to_rad(72.)*side[1]*smoothstep(0.,1.,fond)))
            bones.set_bone_pose_scale(b,Vector3.ONE*lerpf(1.,1.14,fond))
    if open>0.:
        var b=bones.find_bone("Jaw")
        bones.set_bone_pose_rotation(b,bones.get_bone_pose_rotation(b)*Quaternion(Vector3.RIGHT,deg_to_rad(-26.)*open))

# Turn a bone and all that hangs on it, seen from the cat.
func turn(key,by):
    var b=bones.find_bone(key)
    var parent=bones.get_bone_global_pose(bones.get_bone_parent(b)).basis.get_rotation_quaternion()
    bones.set_bone_pose_rotation(b,parent.inverse()*by*parent*bones.get_bone_pose_rotation(b))

func _process(dt):
    advance(dt,true)
