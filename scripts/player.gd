extends CharacterBody3D

@onready var eyes=$Eyes
@onready var seat=$"../Platform/Stool"
@onready var herd=$"../Herd"
@onready var bench=$"../Courtyard/Reading bench"
# The measures of the player's body.
const Body=preload("res://scripts/figure.gd")
# The hip joints of a standing player, and how far they sink in the longest step.
const UPRIGHT=Body.ANKLE+Body.SOLE+Body.SHANK+Body.THIGH
const SINK=.1
# How far the trunk bends to the udder on the stool, 20 degrees. Deeper, the leg of the cow and the edge of the view cut off the hands
# and the pail. LEAN is where that takes the eyes. The stool stands right of the udder, so all four teats show.
const BOW=.35
const LEAN=Vector3(-8.475,1.134,-5.145)
const UDDER=Vector3(-8.86,.97,-5.9)
# The deepest bend: how far the trunk goes forward, and how far the hips go down and back when the knees fold with it.
const DEEP=1.25
const SQUAT=Vector3(0.,-.44,.2)
# The fence round the yard, and how many metres behind it the player turns back.
const YARD=Rect2(-17.5,-9.,35.,21.5)
const STRAY=3.
# A heavy sigh: metres the shoulders and the head go up with the breath and down without it, and how far the head nods with them.
const HEAVE=.035
const NOD=.055
var resting=false
var standing=Vector3.ZERO
var seated=false
var enabled=true
# The hip joints seen from the feet: the trunk, the neck and the eyes stand on them. base and lean are the same without the bending
# down of moves.gd, stoop and crouch, 0..1.
var hips=Vector3(0.,UPRIGHT,0.)
var bow=0.
var base=hips
# Where the legs of a sitting player point. Only the trunk turns from there, a quarter of a turn to either side.
var facing=0.
var lean=0.
var stoop=0.
var crouch=0.
# How far from its point the last bend() leaves a hand.
var short=0.
# 1 is a full breath, -1 all of it let out.
var breath=0.
# Set by upgrades: the player can run.
var sprint=false
var boots=preload("res://scripts/boots.gd").new()
# Where the last two ticks of the physics left the body, and where it was shown last.
var was=Vector3.INF
var now=Vector3.INF
var shown=Vector3.INF

func _ready():
    # The body is shown before moves.gd, the pail and the hands, which follow it.
    process_priority=-2
    boots.name="Boots"
    add_child(boots)
    floor_snap_length=.245
    floor_max_angle=deg_to_rad(42.)
    # Otherwise a body on the floor stops dead at the posts of the porch even when it goes past them at an angle.
    floor_block_on_wall=false
    sight()
    if DisplayServer.get_name()!="headless" and not get_tree().get_script():
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func can_rest():
    var local=bench.to_local(global_position)
    return absf(local.x)<1.04 and local.z>.22 and local.z<1.33 and not get_parent().carried

# Not with a pail in the hand, neither here nor on the bench, and not where the machines do everything.
func can_sit():
    return not get_parent().retired and not get_parent().upgrades.automatic() and not get_parent().carried and global_position.distance_to(seat.global_position)<=1.6

func toggle_seat():
    var was=get_parent().moves.pose()
    if resting or (not seated and can_rest()):
        # She gets up over her feet, straight before the middle of the bench.
        if not resting:
            standing=bench.to_global(Vector3(0.,0.,.55))
            standing.y=global_position.y
        resting=not resting
        $Capsule.set_deferred("disabled",resting)
        velocity=Vector3.ZERO
        global_position=bench.to_global(Vector3(0.,0.,.074)) if resting else standing
        # The seat faces along its local +Z: square to it on the bench and while getting up.
        rotation.y=bench.global_rotation.y+PI
        facing=rotation.y
        base=Vector3(0.,.45+Body.SITTING,-Body.EYES.z) if resting else Vector3(0.,UPRIGHT,0.)
        eyes.rotation.x=deg_to_rad(-3 if resting else -7)
        sight()
        get_parent().moves.sit(was,not resting)
        get_parent().sound.play("BenchSit" if resting else "BenchRise",bench.global_position+Vector3.UP*.45)
        return
    if not seated and not can_sit():return
    if not seated:standing=global_position
    seated=not seated
    herd.clearing=false
    $Capsule.set_deferred("disabled",seated)
    velocity=Vector3.ZERO
    global_position=seat.global_position if seated else standing
    var look=udder()
    rotation.y=look.x if seated else 0.
    facing=rotation.y
    base=Vector3(0.,.428+Body.SITTING if seated else UPRIGHT,0.)
    lean=BOW if seated else 0.
    eyes.rotation.x=look.y if seated else deg_to_rad(-7)
    sight()
    get_parent().moves.sit(was)
    get_parent().sound.play("StoolSit" if seated else "StoolRise",seat.global_position+Vector3.UP*.4)

# The turn and the nod that keep the udder in the middle of the view on the stool.
func udder():
    var look=UDDER-LEAN
    return Vector2(atan2(-look.x,-look.z),atan2(look.y,Vector2(look.x,look.z).length()))

# How far towards a yaw the player can turn.
func within(yaw):
    return facing+clampf(angle_difference(facing,yaw),-PI/2.,PI/2.) if seated or resting else yaw

# With a cow at the stool the look stays on her udder, only moves.gd turns it. While she is on her way it is free.
func fixed():
    return seated and herd.at_stool>=0

# The eyes do not turn on the spot: the neck and the head carry them down and forward, or up and back.
func sight():
    # The hips stay on the seat while the trunk turns.
    hips=base.rotated(Vector3.UP,facing-rotation.y)+SQUAT*crouch
    bow=lerpf(lean,DEEP,stoop)
    eyes.position=hips+Vector3.UP*HEAVE*breath+Body.eyes(eyes.rotation.x,bow).rotated(Vector3.UP,eyes.rotation.y)

# The middle between the shoulders, the hands hang on it.
func chest():
    return hips+Vector3.UP*HEAVE*breath+Body.chest(bow)

# The eyes in a bend with a nod.
func head(bend,look):
    return base+SQUAT*bend.y+Body.eyes(look,lerpf(lean,DEEP,bend.x))

func shoulder(i):
    return to_global(chest()+Vector3((i*2.-1.)*Body.SHOULDER.x,0.,0.))

# The least bend that brings the hands to their points from a place, null leaves a hand out: first with straight legs, then with
# folding knees. Returns stoop and crouch, or the best there is if a point is too far.
func bend(points,place):
    # From the shoulder to a thing in the fist, the elbow not quite straight.
    var arm=Body.UPPER+Body.FOREARM+.04
    var best=Vector2.ZERO
    var least=INF
    for n in 26:
        for low in 1 if seated or resting else 2:
            var bend=Vector2(n,n*low)/25.
            var middle=base+SQUAT*bend.y+Body.chest(lerpf(lean,DEEP,bend.x))
            var miss=0.
            for i in 2:
                if points[i]!=null:miss=maxf(miss,(place*(middle+Vector3((i*2.-1.)*Body.SHOULDER.x,0.,0.))).distance_to(points[i])-arm)
            if miss<least-.002:
                least=miss
                short=miss
                best=bend
            if miss==0.:return best
    return best

# With the boots apart straight legs reach less high. The hips follow slowly, or every quick step would shake the view, and a
# runner stays a little low. Every step pushes them up a little.
func settle(dt):
    var leg=Body.THIGH+Body.SHANK
    var top=UPRIGHT-.06*sqrt(minf(1.,Vector2(velocity.x,velocity.z).length()/4.5))
    for i in 2:
        if boots.flown[i]<1.:continue
        var way=to_local(boots.get_child(i).to_global(Vector3(0.,Body.ANKLE+Body.SOLE,0.)))-Vector3((i*2.-1.)*Body.HIP,0.,0.)
        top=minf(top,way.y+sqrt(maxf(0.,leg*leg-way.x*way.x-way.z*way.z)))
    base.y=lerpf(base.y,maxf(top,UPRIGHT-SINK)+.055*boots.push,1.-exp(-dt*3.))
    sight()

func _unhandled_input(event):
    # The skill sheet has its own Esc.
    if get_parent().upgrades.menu.visible:return
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
        get_parent().pause.toggle()
        return
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
        return
    if not enabled or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or get_parent().moves.busy():return
    if event is InputEventMouseMotion and fixed() and Input.is_action_pressed("milk"):
        get_parent().milking.work(event.screen_relative)
    elif event is InputEventMouseMotion and not fixed():
        rotation.y=within(rotation.y-event.screen_relative.x*.0023)
        eyes.rotation.x=clampf(eyes.rotation.x-event.screen_relative.y*.0023,-1.45,1.45)
        sight()
    press(event)

func press(event):
    if event.is_action_pressed("seat"):
        if parting():send(true)
        elif seated and herd.tray>0. and not get_parent().machines.pipes:get_parent().moves.rise()
        elif get_parent().interact(false).begins_with("E   "):get_parent().interact(true)
        elif not get_parent().petting.begin():toggle_seat()
    elif event.is_action_pressed("next"):
        # A choice on the notes comes before the cow at a machine near by.
        if seated or get_parent().milking.slot()>0 and not "F   " in get_parent().interact(false):send()
        else:get_parent().interact(false,true)
    elif event.is_action_pressed("use") and not get_parent().interact(false).begins_with("E   "):get_parent().interact(true)
    elif event.is_action_pressed("hints"):get_parent().show_hints=not get_parent().show_hints

# The cow is milked, however full the pail is: nothing is left to do with her, so getting up lets her go.
func parting():
    return fixed() and get_parent().milking.left(herd.at_stool)<.001

# Let the cow go: the next one comes to the stool. With up the player gets up after that.
func send(up=false):
    var k=get_parent().milking.slot()
    var go=herd.advance.bind(0.,true) if seated else herd.release.bind(k)
    if not seated and k==0:return
    if get_parent().machines.standing(herd.held[k]):get_parent().moves.pat(k,go,up)
    else:go.call()

# Where the keys lead, seen from the player.
func way():
    return Vector3(Input.get_axis("left","right"),0.,Input.get_axis("forward","back")).normalized()

# Whoever puts the player somewhere else, sitting down or loading, does it at once.
func placed():
    if global_position==shown:return
    was=global_position
    now=was

func standing_free():
    return not (seated or resting or not enabled or get_parent().moves.beat.has("sit"))

# The physics moves the body in its ticks. Between them it is shown on the way from the last place to the new one, or with more frames
# than ticks the view would stand and jump.
func _process(dt):
    if not is_physics_processing():return
    placed()
    global_position=was.lerp(now,Engine.get_physics_interpolation_fraction())
    shown=global_position
    if standing_free():settle(dt)

func _physics_process(dt):
    placed()
    was=now
    global_position=now
    tread(dt)
    now=global_position
    shown=now
    if was.distance_to(now)>1.:was=now

func tread(dt):
    var moves=get_parent().moves
    # The cow has come: back to her udder.
    if fixed() and not moves.beat and Vector2(angle_difference(rotation.y,udder().x),eyes.rotation.x-udder().y).length()>.002:
        moves.play([{time=.6,back=true,follow=true}])
    if not standing_free():return
    if moves.busy():
        travel(moves.steer(),dt)
        return
    var dir=Vector3.ZERO
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        dir=way()
    walk(basis*dir*pace(),dt)

# How far a place is from the fence on the outside.
func outside(at):
    var p=Vector2(at.x,at.z)
    return p.distance_to(p.clamp(YARD.position,YARD.end))

func breathe(to):
    eyes.rotation.x+=(to-breath)*NOD
    breath=to
    sight()

# Too far behind the fence the player stops, sighs heavily, and only then turns to the middle of the yard.
func walk(dir,dt):
    if outside(global_position+dir*dt)>maxf(STRAY,outside(global_position)):
        var middle=YARD.get_center()
        var moves=get_parent().moves
        var turn=absf(angle_difference(rotation.y,atan2(global_position.x-middle.x,global_position.z-middle.y)))
        get_parent().sound.play("Sigh",eyes.global_position-basis.z*.4)
        moves.play([{time=.6,each=func(t):breathe(smoothstep(0.,1.,t))},
            {time=.8,each=func(t):breathe(1.-2.*smoothstep(0.,1.,t))},
            {time=maxf(.72,turn*1.2/moves.SPIN),face=Vector3(middle.x,global_position.y+1.3,middle.y),each=func(t):breathe(smoothstep(0.,1.,t)-1.)}])
        dir=Vector3.ZERO
    travel(dir,dt)

func pace():
    return 4.5 if sprint and Input.is_action_pressed("run") else 2.65

func travel(dir,dt):
    velocity.x=dir.x
    velocity.z=dir.z
    velocity.y=-.6 if is_on_floor() else maxf(-25.,velocity.y-19.*dt)
    move_and_slide()
    # The meadow itself goes down to eight metres below the yard.
    if global_position.y< -20.:
        global_position=Vector3(-9.33,.1,-2.07)
        velocity=Vector3.ZERO
