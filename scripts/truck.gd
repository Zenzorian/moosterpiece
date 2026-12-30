extends Node3D
# The milk truck in the flight of the evening: it stands on the road at the cooling tank, then drives off to the west, the way the eyes
# turn. evening.gd makes it and calls drive() with the seconds of the flight.
# The way of its front axle on the road of tools/parcel.gd, on the right side, every eight metres or so. The back axle follows on the same way.
# At its end the eyes are in the barn, and the walls hide that the truck is gone.
const ROAD=[Vector3(-4.,0.,15.4),Vector3(-12.,0.,15.35),Vector3(-20.,0.,14.95),Vector3(-25.6,0.,12.95),Vector3(-29.5,0.,9.9),Vector3(-33.9,0.,8.),
    Vector3(-40.,0.,8.7),Vector3(-44.9,0.,12.4),Vector3(-49.4,0.,17.2),Vector3(-59.,0.,19.7),Vector3(-69.,0.,22.1)]
# Metres of the way to the place at the tank, seconds it stands, metres a second a second and metres a second.
const STAND=14.1
const WAIT=6.
const PULL=1.6
const TOP=8.
# Between the axles, from the back axle to the middle of the model, and the radius of a wheel, see Source/milk_truck.py.
const BASE=3.9
const BACK=1.8
const WHEEL=.47
var way
var paint=preload("res://shaders/truck.tres")
var motor=AudioStreamPlayer3D.new()
@onready var game=get_parent()

func _ready():
    var model=preload("res://meshes/milk_truck.glb").instantiate()
    add_child(model)
    model.get_node("MilkTruck").material_override=paint
    # sound.gd has made it go round.
    motor.stream=preload("res://sound/farm/tractor.ogg")
    motor.bus="Tractor"
    motor.unit_size=16.
    add_child(motor)
    if not game.sound.mute:motor.play()
    drive(0.)

func on(far):
    var p=way.sample_baked(far)
    p.y=game.herd.ground(p)
    return p

func drive(t):
    var s=maxf(0.,t-WAIT)
    var speed=minf(s*PULL,TOP)
    var gone=speed*s-speed*speed*.5/PULL
    visible=STAND+gone<way.get_baked_length()
    motor.stream_paused=not visible
    if not visible:return
    var front=on(STAND+gone)
    var back=on(STAND+gone-BASE)
    basis=Basis.looking_at(front-back)
    position=back.lerp(front,BACK/BASE)
    paint.set_shader_parameter("roll",gone/WHEEL)
    # The idling motor, then a gear or two.
    motor.pitch_scale=.72+.5*smoothstep(0.,TOP,speed)
