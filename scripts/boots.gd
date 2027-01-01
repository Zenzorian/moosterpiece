extends Node3D
# The player's boots. There are no legs: a boot stands where it was put down and flies after the body when that has moved on.
# On the move they keep the beat of a girl of 1.65 m: at 2.65 m/s that is a jog, both boots are off the ground for a moment.

# Half the gap between the boots of a standing and of a running player, the turn of the toes.
const GAP=.086
const TRACK=.045
const TOES=.12
# A standing player moves a boot when it is this far from its place.
const SLACK=.07
# The share of the way on the ground a boot spends before the body, and the ball of the foot it rolls off.
const AHEAD=.4
const BALL=Vector3(0.,0.,-.12)
# Beside the stool: the pails stand on both sides and the deck is in front.
const ASTRIDE=Vector3(.33,0.,-.06)

# A boot comes down at a place, speed is 0..1.
signal landed(at,speed)
@onready var player=get_parent()
# Where each boot took off or was put down, and how far it has flown, 0..1.
var from=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var flown=[1.,1.]
# The left boot in its cycle, 0..1 from landing to landing, below 0 when the player stands. The right one is half a cycle away.
var cycle=-1.
# How hard the legs push the body up from the ground, -1..1: in the second half of the way on it.
var push=0.

# The boots after the last two ticks of the physics. Between them they are shown on the way, like the body in player.gd.
var was=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var now=[Transform3D.IDENTITY,Transform3D.IDENTITY]
# While standing still recheck both supports every six ticks, or immediately on a turn or step.
var support_pose=Transform3D.IDENTITY
var support_state=Vector2i.ZERO
var reuse=0

func _ready():
    # The player stands on them.
    process_priority=-3
    top_level=true
    for side in 2:
        var model=preload("res://meshes/boot.glb").instantiate()
        add_child(model)
        for m in model.find_children("*","MeshInstance3D",true,false):m.material_override=preload("res://shaders/boot.tres")

func _process(_dt):
    if is_physics_processing():for i in 2:get_child(i).global_transform=was[i].interpolate_with(now[i],Engine.get_physics_interpolation_fraction())

func _physics_process(dt):
    var state=Vector2i(int(player.seated),int(player.resting))
    var still=player.velocity.is_zero_approx() and cycle<0. and flown[0]==1. and flown[1]==1.
    if still and reuse>0 and player.global_transform==support_pose and state==support_state and was==now:
        reuse-=1
        return
    support_pose=player.global_transform
    support_state=state
    reuse=5 if still else 0
    for i in 2:get_child(i).global_transform=now[i]
    was=now
    tread(dt)
    now=[get_child(0).global_transform,get_child(1).global_transform]
    for i in 2:if was[i].origin.distance_to(now[i].origin)>1.:was[i]=now[i]

func tread(dt):
    var speed=Vector3(player.velocity.x,0.,player.velocity.z)
    var run=clampf(speed.length()/4.5,0.,1.)
    # Seconds from step to step, in the air and on the ground: 160 steps a minute at 2.65 m/s, 176 at 4.5.
    var beat=lerpf(.42,.34,run)
    var span=lerpf(.32,.5,sqrt(run))
    var stay=2.*beat-span
    var away=[0.,0.]
    for i in 2:
        var now=get_child(i).global_transform
        var place=ground(i,speed*stay*AHEAD)
        away[i]=now.origin.distance_to(place.origin)+.25*now.basis.z.angle_to(place.basis.z)
        # Carried off at once: the first frame, a fade, the edge of the world.
        if away[i]>2.:
            get_child(i).global_transform=place
            from[i]=place
            flown[i]=1.
            away[i]=0.
    var next=0 if away[0]>=away[1] else 1
    if speed.length()<.1:
        cycle=-1.
        if flown[0]==1. and flown[1]==1. and away[next]>SLACK:lift(next)
    elif cycle<0.:
        # The first step: the other boot is under the body.
        cycle=fposmod(AHEAD*stay/(2.*beat)+.5*(1-next),1.)
    else:cycle=fposmod(cycle+dt/(2.*beat),1.)
    push=run*sin(2.*TAU*(cycle-stay/(4.*beat))) if cycle>=0. else 0.
    for i in 2:
        # Seconds until it lands.
        var left=(1.-flown[i])*span
        if cycle>=0.:
            left=(1.-fposmod(cycle+.5*i,1.))*2.*beat
            if flown[i]==1. and left<=span and left>.15:lift(i)
            elif left>span:left=0.
        if flown[i]==1.:
            if cycle>=0.:roll(i,speed,stay)
            continue
        flown[i]=minf(1.,flown[i]+(1.-flown[i])*dt/maxf(left,dt))
        var t=flown[i]
        var goal=ground(i,speed*(maxf(0.,left-dt)+stay*AHEAD))
        var pose=from[i].interpolate_with(goal,smoothstep(0.,1.,t))
        # The heel swings up behind, then the toes come up to land.
        var kick=sin(TAU*t)
        pose.basis=pose.basis*Basis(Vector3.RIGHT,-lerpf(0.,.8,sqrt(run))*(kick if kick>0. else kick*.35))
        pose.origin.y+=lerpf(.11,.22,run)*sin(PI*pow(t,.8))*clampf(from[i].origin.distance_to(goal.origin)*2.5,.25,1.)
        get_child(i).global_transform=pose
        if t==1.:
            from[i]=pose
            landed.emit(pose.origin,run)

func lift(i):
    flown[i]=0.
    from[i]=get_child(i).global_transform

# The body has passed over a boot: the heel comes up, the ball of the foot stays.
func roll(i,speed,stay):
    var behind=(player.to_global(Vector3.ZERO)-from[i].origin).dot(speed.normalized())
    var up=smoothstep(.25,1.,behind/(speed.length()*stay*(1.-AHEAD)))
    get_child(i).global_transform=from[i]*Transform3D(Basis.IDENTITY,BALL)*Transform3D(Basis(Vector3.RIGHT,-.7*up),Vector3.ZERO)*Transform3D(Basis.IDENTITY,-BALL)

# The place of a boot under the body, ahead of it by lead, on whatever lies there.
func ground(i,lead):
    var side=i*2.-1.
    var spot=Vector3(side*lerpf(GAP,TRACK,minf(1.,player.velocity.length())),0.,0.)
    var body=player.global_transform
    if player.seated:
        spot=ASTRIDE*Vector3(side,1.,1.)
        # They stay by the stool while the player turns to the pails.
        body.basis=Basis.looking_at((player.UDDER-player.LEAN).slide(Vector3.UP))
    elif player.resting:spot=Vector3(side*GAP*1.5,0.,-.42)
    var at=body*spot+lead
    var ray=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at+Vector3.DOWN*.8,0xffffffff,[player.get_rid()])
    var hit=get_world_3d().direct_space_state.intersect_ray(ray)
    var up=hit.normal if hit and hit.normal.y>.6 else Vector3.UP
    if hit:at=hit.position
    var x=(-body.basis.z.rotated(Vector3.UP,-side*TOES)).cross(up).normalized()
    return Transform3D(Basis(x*side,up,x.cross(up)),at)
