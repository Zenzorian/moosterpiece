extends Node3D
# The evening under the apple tree when the father is at home, instead of the flight of evening.gd: the table, the lamp on the branch,
# fireflies, two figures seen from the gate. One waves his arms and tells, the other laughs. No face can be seen.
const LASTS=17.
# The eyes move in a little.
const FROM=Vector3(-14.4,1.6,4.15)
const AT=Vector3(-13.2,1.55,3.8)
const TO=Vector3(-4.,1.95,2.2)
const FOV=42.
# The middle of the table and the bulb over it.
const TABLE=Vector3(-6.1,0.,2.4)
const BULB=Vector3(0.,-1.04,0.)
# Seconds between two sounds of the plates.
const PLATES=[1.4,3.4]

@onready var game=get_parent()
@onready var player=game.player
var set_=preload("res://meshes/end_supper.glb").instantiate()
var words=preload("res://scripts/voice.gd").new().low()
var parts={}
var wide=0.
var t=0.
var clink=2.

func _ready():
    set_.position=TABLE
    add_child(set_)
    for n in set_.find_children("*","MeshInstance3D",true,false):
        # What moves takes its strokes along.
        n.material_override=preload("res://shaders/brush.tres") if n.name=="Things" else preload("res://shaders/truck.tres")
        parts[str(n.name)]=n
    var lamp=OmniLight3D.new()
    lamp.position=BULB
    lamp.light_color=Color("ffc070")
    lamp.light_energy=3.5
    lamp.omni_range=7.
    lamp.shadow_enabled=true
    # The shade throws no shadow of its own over the whole table.
    parts.Lamp.cast_shadow=0
    parts.Lamp.add_child(lamp)
    # Her last picture is painted meanwhile and has nothing of this evening in it, see father.gd.
    for n in find_children("*","VisualInstance3D",true,false):n.layers=game.painter.OWN
    wide=player.eyes.fov
    player.eyes.fov=FOV
    var layer=CanvasLayer.new()
    # Under the darkness of the evening.
    layer.layer=1
    add_child(layer)
    layer.add_child(words)
    words.text=game.story.FATHER.face
    advance(0.)

func _exit_tree():
    player.eyes.fov=wide

func advance(dt):
    t+=dt
    var eyes=FROM.lerp(AT,smoothstep(0.,LASTS,t))
    var to=TO-eyes
    player.rotation.y=atan2(-to.x,-to.z)
    player.eyes.rotation=Vector3(atan2(to.y,Vector2(to.x,to.z).length()),0.,0.)
    player.sight()
    player.global_position+=eyes-player.eyes.global_position
    parts.Lamp.rotation=Vector3(.02*sin(t*1.7),0.,.03*sin(t*1.3))
    # He tells of something big, in bursts: the arms go up and apart, the whole man goes along. She laughs after each of them.
    var burst=smoothstep(-.2,.7,sin(t*1.1))
    for i in 2:
        var s=i*2.-1.
        parts["ManArm%d"%i].rotation=Vector3(.55*(1.-burst)-.12*burst*sin(t*6.3+i*1.9),0.,s*(.22*burst+.14*burst*sin(t*4.1+i)))
        parts["ManArm%dFore"%i].rotation=Vector3(.5*(1.-burst)+.3*burst*sin(t*5.2+i*1.3),0.,-s*.25*burst)
    parts.Man.rotation=Vector3(.07*burst+.02*sin(t*2.9),0.,.03*burst*sin(t*2.1))
    parts.ManHead.rotation=Vector3(-.1*burst,.12*sin(t*.9),.05*sin(t*1.9))
    var laugh=smoothstep(.1,.8,sin(t*1.1-1.3))
    parts.Girl.rotation.x=-.05+.16*laugh+.025*laugh*sin(t*17.)
    parts.GirlHead.rotation=Vector3(-.22+.3*laugh,.1*sin(t*.7),.06*sin(t*1.3))
    words.modulate.a=smoothstep(5.,5.8,t)*(1.-smoothstep(LASTS-2.6,LASTS-1.8,t))
    if t>clink:
        clink=t+randf_range(PLATES[0],PLATES[1])
        game.sound.play("CupOff",TABLE+Vector3.UP*.8)
