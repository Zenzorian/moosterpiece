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
var resting=false
var standing=Vector3.ZERO
var seated=false
var enabled=true
# The hip joints seen from the feet: the trunk, the neck and the eyes stand on them.
var hips=Vector3(0.,UPRIGHT,0.)
var bow=0.
var boots=preload("res://scripts/boots.gd").new()

func _ready():
    boots.name="Boots"
    add_child(boots)
    floor_snap_length=.245
    floor_max_angle=deg_to_rad(42.)
    sight()
    if DisplayServer.get_name()!="headless" and not OS.get_cmdline_args().has("--script"):
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func can_rest():
    var local=bench.to_local(global_position)
    return absf(local.x)<1.04 and local.z>.22 and local.z<1.33 and not get_parent().carried

func toggle_seat():
    if resting or (not seated and can_rest()):
        if not resting:standing=global_position
        resting=not resting
        $Capsule.set_deferred("disabled",resting)
        velocity=Vector3.ZERO
        global_position=bench.to_global(Vector3(0.,0.,.074)) if resting else standing
        rotation.y=PI+.45 if resting else .45
        hips=Vector3(0.,.45+Body.SITTING,-Body.EYES.z) if resting else Vector3(0.,UPRIGHT,0.)
        eyes.rotation.x=deg_to_rad(-3 if resting else -7)
        sight()
        return
    if not seated and (get_parent().retired or global_position.distance_to(seat.global_position)>1.6):return
    if not seated:standing=global_position
    seated=not seated
    $Capsule.set_deferred("disabled",seated)
    velocity=Vector3.ZERO
    global_position=seat.global_position if seated else standing
    var look=UDDER-LEAN
    rotation.y=atan2(-look.x,-look.z) if seated else 0.
    hips=Vector3(0.,.428+Body.SITTING if seated else UPRIGHT,0.)
    bow=BOW if seated else 0.
    eyes.rotation.x=atan2(look.y,Vector2(look.x,look.z).length()) if seated else deg_to_rad(-7)
    sight()

# The eyes do not turn on the spot: the neck and the head carry them down and forward, or up and back.
func sight():
    eyes.position=hips+Body.eyes(eyes.rotation.x,bow).rotated(Vector3.UP,eyes.rotation.y)

# The middle between the shoulders, the hands hang on it.
func chest():
    return hips+Body.chest(bow)

# With the boots apart straight legs reach less high. The hips follow slowly, or every quick step would shake the view, and a
# runner stays a little low. Every step pushes them up a little.
func settle(dt):
    var leg=Body.THIGH+Body.SHANK
    var top=UPRIGHT-.06*sqrt(minf(1.,Vector2(velocity.x,velocity.z).length()/4.5))
    for i in 2:
        if boots.flown[i]<1.:continue
        var way=to_local(boots.get_child(i).to_global(Vector3(0.,Body.ANKLE+Body.SOLE,0.)))-Vector3((i*2.-1.)*Body.HIP,0.,0.)
        top=minf(top,way.y+sqrt(maxf(0.,leg*leg-way.x*way.x-way.z*way.z)))
    hips.y=lerpf(hips.y,maxf(top,UPRIGHT-SINK)+.055*boots.push,1.-exp(-dt*3.))
    sight()

func _input(event):
    if not enabled:return
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return
    if event is InputEventMouseMotion and (seated or get_parent().milking.scrubbing()) and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
        get_parent().milking.work(event.relative)
    elif event is InputEventMouseMotion:
        rotate_y(-event.relative.x*.0023)
        eyes.rotation.x=clampf(eyes.rotation.x-event.relative.y*.0023,-1.45,1.45)
        sight()
    if event is InputEventKey and event.pressed and not event.echo:
        match event.physical_keycode:
            KEY_E:toggle_seat()
            KEY_F:
                if seated:herd.advance(0.,true)
                elif get_parent().milking.slot()>0:herd.release(get_parent().milking.slot())
            KEY_R:get_parent().interact(true)
            KEY_H:get_parent().show_hints=not get_parent().show_hints

func held(a,b):
    return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))

func _physics_process(dt):
    if seated or resting or not enabled:return
    var dir=Vector3.ZERO
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        dir=Vector3(held(KEY_D,KEY_RIGHT)-held(KEY_A,KEY_LEFT),0,held(KEY_S,KEY_DOWN)-held(KEY_W,KEY_UP))
    travel(basis*dir.normalized()*(4.5 if Input.is_key_pressed(KEY_SHIFT) else 2.65),dt)
    settle(dt)

func travel(dir,dt):
    velocity.x=dir.x
    velocity.z=dir.z
    velocity.y=-.6 if is_on_floor() else maxf(-25.,velocity.y-19.*dt)
    # Check the raised step at the porch before moving the capsule.
    if is_on_floor() and dir.length_squared()>.01 and test_move(global_transform,dir*dt):
        var raised=global_transform.translated(Vector3.UP*.251)
        if not test_move(global_transform,Vector3.UP*.251) and not test_move(raised,dir*dt):
            var hit=KinematicCollision3D.new()
            if test_move(raised.translated(dir*dt),Vector3.DOWN*.265,hit) and hit.get_normal().y>.92:
                var rise=.251+hit.get_travel().y
                if rise>.012 and rise<.24:
                    global_position.y+=rise+.003
    move_and_slide()
    # The meadow itself goes down to eight metres below the yard.
    if global_position.y< -20.:
        global_position=Vector3(-9.33,.1,-2.07)
        velocity=Vector3.ZERO
