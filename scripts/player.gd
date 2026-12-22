extends CharacterBody3D

@onready var eyes=$Eyes
@onready var seat=$"../Platform/Stool"
@onready var herd=$"../Herd"
@onready var bench=$"../Courtyard/Reading bench"
# Eyes of a person sitting on the stool and bending a little to the udder. The stool stands right of it, so all four teats show.
const LEAN=Vector3(-8.36,1.19,-4.97)
const UDDER=Vector3(-8.86,.97,-5.9)
var resting=false
var standing=Vector3.ZERO
var seated=false
var enabled=true
var boots=preload("res://scripts/boots.gd").new()

func _ready():
    boots.name="Boots"
    add_child(boots)
    floor_snap_length=.245
    floor_max_angle=deg_to_rad(42.)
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
        eyes.position.y=1.18 if resting else 1.61
        eyes.rotation.x=deg_to_rad(-3 if resting else -7)
        return
    if not seated and (get_parent().retired or global_position.distance_to(seat.global_position)>1.6):return
    if not seated:standing=global_position
    seated=not seated
    $Capsule.set_deferred("disabled",seated)
    velocity=Vector3.ZERO
    global_position=seat.global_position if seated else standing
    var look=UDDER-LEAN
    rotation.y=atan2(-look.x,-look.z) if seated else 0.
    eyes.position=Vector3(0.,1.61,0.)
    if seated:eyes.global_position=LEAN
    eyes.rotation.x=atan2(look.y,Vector2(look.x,look.z).length()) if seated else deg_to_rad(-7)

func _input(event):
    if not enabled:return
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return
    if event is InputEventMouseMotion and (seated or get_parent().milking.scrubbing()) and event.button_mask&(MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT):
        get_parent().milking.work(0 if event.button_mask&MOUSE_BUTTON_MASK_LEFT else 1,event.relative)
    elif event is InputEventMouseMotion:
        rotate_y(-event.relative.x*.0023)
        eyes.rotation.x=clampf(eyes.rotation.x-event.relative.y*.0023,-1.45,1.45)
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
