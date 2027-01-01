extends Node
# What the player does with the whole body. An action is a row of beats: the player steps up to a thing, turns and bends to it as far as
# the arms of scripts/figure.gd need, the hands fly to it or carry it, and when the beat is over the game changes.
# A beat is a dictionary, everything but time may be left out:
#   time   seconds, more if the way to stand is long
#   stand  the place to step up to
#   face   the point to look at
#   back   look where the player looked before the action
#   reach  points the left and the right hand have to get to, null leaves a hand out. Without it the player stands up
#   bow    or how deep to bend, 0..1
#   grip   what the left and the right hand do: a function of hands.gd that places the hand it gets
#   bucket the pail the right hand takes by the bail
#   to     properties of game.gd and the values they come to
#   each   called every frame with the share of the beat
#   end    called at its end, here the game changes
#   follow bend after what the hands take by themselves, see follow()
#   free   the player may already walk, look round and begin something else
#   sit    the pose before sitting down or getting up, see sitting()
#   gentle get up from the bench softly

# Walking speed on the way to a thing.
const PACE=2.
# How fast the player turns, radians per second on the average.
const SPIN=3.
# Seconds to get up from the bench without haste.
const RISE=2.
# A bend this much deeper is heard in the clothes, 0..1.
const RUSTLE=.15
# The water in the trough.
const POOL=.36
# Where a player who has taken something looks: not down at the empty place.
const LOOK=[-.5,.6]

@onready var game=get_parent()
@onready var player=game.player
@onready var hands=game.milking.hands
var queue=[]
var beat={}
# The share of the beat, its seconds, where it began and what is left to turn and to bend.
var t=0.
var span=1.
var stand=Vector3.ZERO
var from={}
var bent=Vector2.ZERO
var goal=Vector2.ZERO
# Where a bend after the hands goes, so that it begins gently.
var wish=Vector2.ZERO
var way=Vector2.ZERO
var home=Vector2.ZERO
# What the hands do now, counted, so that a hand knows when it is something new, and the seconds it has to get there.
var grip=[null,null]
var turn=[0,0]
var pace=.35
var bucket=null

func _init():
    # The body moves first, then the pail hangs on it and the hands take the pail.
    process_priority=-1

func busy():
    return not beat.is_empty() and not beat.get("free",false)

func play(beats):
    var left=1.-smoothstep(0.,1.,t) if beat else 0.
    home=player.udder() if player.fixed() else Vector2(player.rotation.y,player.eyes.rotation.x+way.y*left)
    # A free beat cut short: what it still had to move, the pail on its way to the hand, comes to its end in the first new beat.
    if from:beats[0].to=beats[0].get("to",{}).merged(beat.to)
    queue=beats
    next()

func next():
    beat=queue.pop_front() if queue else {}
    t=0.
    way=Vector2.ZERO
    from={}
    bucket=beat.get("bucket")
    var now=beat.get("grip",[null,null])
    for i in 2:if now[i]!=grip[i]:turn[i]+=1
    grip=now
    if beat.is_empty():return
    var here=player.global_position
    stand=beat.get("stand",here)
    stand.y=here.y
    span=maxf(beat.time,here.distance_to(stand)/PACE)
    pace=hands.REACH if beat.has("free") else span
    for p in beat.get("to",{}):from[p]=game.get(p)
    if beat.has("sit"):
        sitting(0.)
        return
    var yaw=player.rotation.y
    if beat.has("face"):yaw=atan2(stand.x-beat.face.x,stand.z-beat.face.z)
    elif beat.has("back"):yaw=home.x
    var place=Transform3D(Basis(Vector3.UP,yaw),stand)
    bent=Vector2(player.stoop,player.crouch)
    goal=player.bend(beat.reach,place) if beat.has("reach") else Vector2(beat.get("bow",0.),0.)
    var pitch=player.eyes.rotation.x
    if beat.has("face"):
        # The eyes go with the bend and with the nod itself.
        for i in 3:
            var d=beat.face-place*player.head(goal,pitch)
            pitch=clampf(atan2(d.y,Vector2(d.x,d.z).length()),-1.35,1.2)
    elif beat.has("back"):pitch=home.y
    elif beat.has("free"):pitch=clampf(home.y,LOOK[0],LOOK[1])
    way=Vector2(wrapf(yaw-player.rotation.y,-PI,PI),pitch-player.eyes.rotation.x)
    if goal.x>bent.x+RUSTLE:game.sound.play("Cloth",player.to_global(player.chest()))
    span=maxf(span,absf(way.x)/SPIN)
    pace=maxf(pace,span) if not beat.has("free") else pace

# The velocity that brings the player to the place in time to bend there.
func steer():
    var d=stand-player.global_position
    d.y=0.
    if d.length()<.015:return Vector3.ZERO
    return (d/maxf((.8-t)*span,1./60.)).limit_length(PACE*1.6)

func advance(dt):
    var was=smoothstep(0.,1.,t)
    t=minf(1.,t+dt/span)
    var s=smoothstep(0.,1.,t)
    # First the steps, then the thing in the hand.
    var late=smoothstep(.25,1.,t) if beat.has("stand") else s
    for p in from:game.set(p,lerp(from[p],beat.to[p],late))
    if beat.has("sit"):sitting(t)
    else:
        if player.seated and (beat.has("free") or beat.has("follow")):follow(dt)
        else:
            # Going down the body is ahead of the hands, coming up it is with them.
            var k=smoothstep(0.,.8,t) if goal.x>bent.x else s
            player.stoop=lerpf(bent.x,goal.x,k)
            player.crouch=lerpf(bent.y,goal.y,k)
            wish=Vector2(player.stoop,player.crouch)
        # Steps of the way, so the mouse can turn the head of a free player.
        player.rotation.y+=way.x*(s-was)
        player.eyes.rotation.x=clampf(player.eyes.rotation.x+way.y*(s-was),-1.45,1.45)
        player.sight()
    if beat.has("each"):beat.each.call(t)
    if t==1.:close()

func close():
    if beat.has("end"):beat.end.call()
    next()

# Skip to the end of the action, for the tests: everything happens but the player does not walk.
func finish():
    while beat:
        for p in from:game.set(p,beat.to[p])
        if beat.has("sit"):sitting(1.)
        if beat.has("each"):beat.each.call(1.)
        close()
    player.stoop=0.
    player.crouch=0.
    player.sight()
    if game.carried:game.hold()

func _process(dt):
    if beat:advance(dt)
    elif not game.scene and follow(dt):player.sight()

# On the stool the hands take the milk pail and hang up the cloth by themselves, the player only bends after them. Returns whether
# there is anything to bend or to straighten.
func follow(dt):
    var points=hands.wanted()
    var idle=points==[null,null]
    if idle and player.stoop+player.crouch==0.:return false
    var k=1.-exp(-dt*12.)
    # Deeper, the cow would fill the view.
    wish=wish.lerp(Vector2.ZERO if idle else player.bend(points,player.global_transform).limit_length(.5),k)
    var now=Vector2(player.stoop,player.crouch).lerp(wish,k)
    if idle and now.length()<.002:now=Vector2.ZERO
    player.stoop=now.x
    player.crouch=now.y
    return true

# The pose of a sitting or standing player, for sitting() to come from or to go to.
func pose():
    return [player.global_position,player.rotation.y,player.eyes.rotation.x,player.base,player.lean,player.stoop]

func sit(was,gentle=false):
    var now={time=maxf(RISE if gentle else 1.,absf(angle_difference(was[1],player.rotation.y))/SPIN+.4),sit=[was,pose()]}
    if gentle:now.gentle=true
    play([now])

# From 0 at a to 1 at b without a jolt at either end.
func ease_in_out(a,b,u):
    var x=clampf((u-a)/(b-a),0.,1.)
    return x*x*x*(x*(x*6.-15.)+10.)

# Sitting down the player steps up first and bends forward on the way down, getting up it is the other way round.
func sitting(u):
    var a=beat.sit[0]
    var b=beat.sit[1]
    var down=player.seated or player.resting
    var go=smoothstep(0.,.55,u) if down else smoothstep(.4,1.,u)
    var sink=smoothstep(.3,1.,u) if down else smoothstep(0.,.7,u)
    var bow=.3*sin(PI*sink)
    if beat.has("gentle"):
        # The trunk leans ahead, the weight comes over the feet, then the legs straighten and the trunk with them.
        go=ease_in_out(.05,.8,u)
        sink=ease_in_out(.2,1.,u)
        bow=.3*ease_in_out(0.,.5,u)*(1.-ease_in_out(.4,1.,u))
    player.global_position=a[0].lerp(b[0],go)
    player.rotation.y=lerp_angle(a[1],b[1],go)
    player.eyes.rotation.x=lerpf(a[2],b[2],sink)
    player.base=a[3].lerp(b[3],sink)
    player.lean=lerpf(a[4],b[4],sink)
    # What is left of a bend after the hands goes on the way.
    player.stoop=lerpf(a[5],0.,sink)+bow
    wish=Vector2.ZERO
    player.sight()

# A place to stand before a point, on the side the player comes from.
func by(point,d):
    var off=player.global_position-point
    off.y=0.
    return point+(off.normalized() if off.length()>.05 else player.global_basis.z)*d

func beside(at):
    return by(at,.42)

func take(pail):
    var at=game.rest(pail)
    play([{time=.6,stand=beside(at),face=at+Vector3.UP*.15,reach=[null,game.grip(pail)],bucket=pail,end=func():
            game.carry(pail,true)
            game.sound.play("PailTake",at)},
        {time=.65,to={"down":0.},free=true}])

func put():
    var pail=game.carried
    var at=game.rest(pail)
    game.dock_at(at)
    play([{time=.65,stand=beside(at),face=at+Vector3.UP*.15,reach=[null,game.lying(pail,at)],to={"down":1.},end=func():
            game.carry(null)
            game.effects.burst("dust",at)
            game.sound.play("PailPut",at)},
        {time=.5,free=true}])

# The left hand under the bottom of the pail tips it.
func under(hand):
    var pail=game.carried
    if pail:hands.palm(hand,pail.to_global(Vector3(-.1,0.,.07)),-pail.global_basis.y.normalized(),-pail.global_basis.z.normalized())

# Dip the pail into the trough with its mouth ahead and draw it out full.
func scoop():
    var at=game.trough.global_position
    at.x=clampf(player.global_position.x,at.x-.25,at.x+.25)
    var place=by(at,.56)
    var ahead=(at-place).normalized()
    game.dock_at(at+Vector3.UP*.74,ahead)
    play([{time=.6,stand=place,face=at+Vector3.UP*.35,reach=[null,at+Vector3.UP*.9],grip=[under,null],to={"down":1.,"tip":.9},end=func():
            game.sound.play("Scoop",at+Vector3.UP*POOL)},
        {time=.32,reach=[null,at+Vector3.UP*.6],grip=[under,null],to={"dock":at+ahead*.02+Vector3.UP*.43,"tip":1.5},end=func():
            game.set_level(game.Fill.FRESH)
            game.rounds[0]+=1
            for kind in ["splash","wave"]:game.effects.burst(kind,at+Vector3.UP*POOL)
            game.effects.burst("drip",game.carried.global_position,Vector3.DOWN,Color.WHITE,game.carried)},
        {time=.42,reach=[null,at+Vector3.UP*.62],to={"dock":at+ahead*.05+Vector3.UP*.46,"tip":.1}},
        {time=.7,to={"down":0.,"tip":0.},free=true}])

# Tip the pail over a point ahead: raise it on the bail, turn it over with the other hand. done comes when it runs out. The player
# stands and looks so far to the right of it that the pail does not hide what runs out.
func tip_out(place,point,right,aloft,color,splash,done):
    game.aloft=aloft
    var aside=(point-place).slide(Vector3.UP).normalized().cross(Vector3.UP)*right
    place+=aside
    var run=func(_u):game.spill(point,color,splash)
    play([{time=.55,stand=place,face=point+aside,bow=.12,to={"raise":1.,"tip":.35,"askew":.8}},
        {time=1.35,bow=.15,grip=[under,null],to={"tip":1.5},each=run},
        {time=.5,bow=.18,grip=[under,null],to={"tip":1.75},each=run,end=func():
            game.pouring=false
            game.left=1.
            done.call()},
        {time=.65,to={"raise":0.,"tip":0.,"askew":0.},free=true}])

# Take all four cups from the post and put them on the cow at the stool, or back with off.
func cups(off=false):
    var m=game.machines
    var hold=[null,func(i):hands.fist(i,m.bundle(),Vector3.DOWN)]
    # She does not bend to the udder, or the cow would fill the view.
    return [{time=.35,grip=hold,end=func():if off:game.sound.play("CupOff",m.bundle())},
        {time=.55,grip=hold,each=func(u):m.carried=1.-u if off else u,end=func():
            m.cups[0]=[] if off else [0,1,2,3]
            if not off:game.sound.play("CupOn",m.bundle())}]

func attach():
    play(cups()+[{time=.35,back=true}])

# Two pats on the flank tell the cow on slot k to go. On the stool the milk pail comes out from under her first, the intake goes by
# itself meanwhile. With up the player gets up at the end.
func pat(k,done,up=false):
    var cow=game.herd.get_child(game.herd.held[k])
    var eye=cow.to_local(player.eyes.global_position)
    var hit=game.milking.body.intersect_ray(eye,(Vector3(-.42,.98,0.)-eye).normalized())
    if not hit:return done.call()
    var skin=cow.to_global(hit.position)
    var out=(cow.global_basis*hit.normal).normalized()
    out*=signf(out.dot(player.eyes.global_position-skin))
    var i=0 if game.carried else 1
    var off=[.1]
    var pats=[0]
    var hold=[null,null]
    hold[i]=func(h):hands.palm(h,skin+out*off[0],out,(Vector3.UP*.7-player.global_basis.x*(h*2.-1.)).slide(out).normalized())
    var reach=[null,null]
    reach[i]=skin
    var beats=[{time=.42,face=skin,reach=reach,grip=hold},
        {time=.54,reach=reach,grip=hold,each=func(u):
            off[0]=.1*absf(cos(TAU*u))
            # The hand touches her at a quarter and at three quarters.
            if int(u*2.+.5)>pats[0]:
                pats[0]=int(u*2.+.5)
                game.sound.play("Pat",skin),end=func():
            if game.machines.served(game.herd.held[k]):game.sound.play("Hum",game.sound.head(game.herd.held[k]))
            done.call()},
        {time=.48,back=true}]
    # A beat cannot begin another action before it is over.
    if up:beats[-1].end=func():player.toggle_seat.call_deferred()
    else:beats[-1].free=true
    var herd=game.herd
    if k==0 and game.machines.cups[0]:beats=cups(true)+beats
    if k==0 and herd.tray>0.:
        if game.machines.pipes:herd.clearing=true
        else:beats.push_front(away())
    play(beats)

# The beat in which the hands take the milk pail out from under the cow. then is what comes after it.
func away(then=null):
    var herd=game.herd
    herd.clearing=true
    return {time=herd.HUSH+.92,follow=true,end=func():
        herd.tray=0.
        herd.tray_moved.emit(0.)
        if then:then.call()}

# Get up from a cow that stays: first the milk pail goes back to its place.
func rise():
    # A beat cannot begin another action before it is over.
    play([away(func():player.toggle_seat.call_deferred())])

# On the stool: bend to the wash pail while the cloth is rinsed and wrung out over it, see wash() in hands.gd. The player only half
# turns to it.
func rinse():
    var pail=game.pail.global_position
    var ahead=pail+Vector3(-.12,.25,-.18)
    var soak=game.milking.SOAK
    play([{time=soak*.27,face=ahead,reach=[null,pail+Vector3.UP*.34]},
        {time=soak*.5,reach=[pail+Vector3(-.06,.44,0.),pail+Vector3.UP*.34]},
        {time=soak*.23,back=true}])

# Ring the bell for the cows: the right hand swings the rope. The player stands before it, the post is on the left.
func ring():
    var bell=game.bell
    var at=bell.grip()
    var hold=[null,func(i):hands.fist(i,bell.grip(),Vector3.DOWN)]
    play([{time=.6,stand=at+Vector3(-.17,0.,.4),face=bell.get_node("Shell").global_position,reach=[null,at],grip=hold},
        {time=TAU*1.5/bell.BEAT,reach=[null,at],grip=hold,each=bell.pull,end=game.herd.ring},
        {time=.5,back=true,free=true}])

func stow(way):
    var at=player.seat.global_position
    play([{time=.4,stand=by(at,.5),face=at+Vector3.UP*.3,end=game.stow.bind(way)}])
