extends Node3D
# The evening under the apple tree when the father is at home, instead of the flight of evening.gd: the table, the lamp on the branch,
# fireflies, two dark figures seen from the gate. One waves its arms and tells, the other laughs. No face can be seen.
# shortcut: rough shapes until Pavlo has chosen the view, then figures of their own.
const LASTS=17.
# The eyes move in a little.
const FROM=Vector3(-14.4,1.6,4.15)
const AT=Vector3(-13.2,1.55,3.8)
const TO=Vector3(-4.,1.95,2.2)
const FOV=42.
# Seconds between two sounds of the plates.
const PLATES=[1.4,3.4]

var make=preload("res://scripts/rooms.gd").new()
@onready var game=get_parent()
@onready var player=game.player
var girl_=Node3D.new()
var arms=[Node3D.new(),Node3D.new()]
var words=preload("res://scripts/voice.gd").new().low()
var wide=0.
var t=0.
var clink=2.

func _ready():
    for n in [girl_]+arms:add_child(n)
    make.world=self
    set_table()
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
    make.free()
    player.eyes.fov=wide

func advance(dt):
    t+=dt
    var eyes=FROM.lerp(AT,smoothstep(0.,LASTS,t))
    var to=TO-eyes
    player.rotation.y=atan2(-to.x,-to.z)
    player.eyes.rotation=Vector3(atan2(to.y,Vector2(to.x,to.z).length()),0.,0.)
    player.sight()
    player.global_position+=eyes-player.eyes.global_position
    # He tells of something big, in bursts. She laughs after each of them.
    var burst=smoothstep(-.2,.7,sin(t*1.1))
    for i in 2:arms[i].rotation=Vector3(-.5*burst+.35*burst*sin(t*6.3+i*1.9),0.,(i*2.-1.)*(-.25+.5*burst*sin(t*4.1+i)))
    var laugh=smoothstep(.1,.8,sin(t*1.1-1.3))
    girl_.rotation.x=.16*laugh+.025*laugh*sin(t*17.)
    words.modulate.a=smoothstep(5.,5.8,t)*(1.-smoothstep(LASTS-2.6,LASTS-1.8,t))
    if t>clink:
        clink=t+randf_range(PLATES[0],PLATES[1])
        game.sound.play("CupOff",Vector3(-6.1,.8,2.4))

# The table with two chairs, the girl on the left and the father half up on the right, all of them dark against the lamp.
func set_table():
    var dark="3a2c3c"
    var t=Vector3(-6.1,0.,2.4)
    make.box(t+Vector3(0.,.74,0.),Vector3(.8,.05,1.5),"8a5a34")
    for x in [-.33,.33]:for z in [-.65,.65]:make.box(t+Vector3(x,.36,z),Vector3(.06,.72,.06),"6a4028")
    make.box(t+Vector3(0.,.77,0.),Vector3(.82,.01,1.1),"f3ead2")
    for c in [[.1,-.45,"e8dcc4"],[-.1,.42,"4f86a0"]]:make.pipe(t+Vector3(c[0],.77,c[1]),t+Vector3(c[0],.87,c[1]),.045,c[2])
    for c in [[-.05,-.2],[.12,.2]]:make.pipe(t+Vector3(c[0],.775,c[1]),t+Vector3(c[0],.79,c[1]),.12,"f4efe4")
    make.pipe(t+Vector3(.15,.77,-.05),t+Vector3(.15,1.02,-.05),.05,"5f8f4a",.03)
    # The lamp hangs from the branch.
    make.pipe(t+Vector3(.1,1.95,.05),t+Vector3(.1,3.,.05),.008,dark)
    make.pipe(t+Vector3(.1,1.9,.05),t+Vector3(.1,2.,.05),.1,"3a4a4a",.03)
    make.ball(t+Vector3(.1,1.86,.05),.06,"ffdf9a",5.).cast_shadow=0
    make.light(t+Vector3(.1,1.84,.05),"ffc070",3.5,7.)
    # She leans back and laughs.
    var girl=t+Vector3(0.,0.,1.15)
    var man=t+Vector3(0.,0.,-1.2)
    for a in [[girl,1.],[man,-1.]]:
        make.box(a[0]+Vector3(0.,.44,.05*a[1]),Vector3(.42,.05,.42),"6a4028")
        for x in [-.17,.17]:for z in [-.17,.17]:make.pipe(a[0]+Vector3(x,0.,z+.05*a[1]),a[0]+Vector3(x,.44,z+.05*a[1]),.02,"6a4028")
        for x in [-.18,.18]:make.pipe(a[0]+Vector3(x,.44,.25*a[1]),a[0]+Vector3(x,.98,.3*a[1]),.018,"6a4028")
        make.box(a[0]+Vector3(0.,.9,.29*a[1]),Vector3(.4,.1,.03),"6a4028")
    var g=func(x,y,z):return girl+Vector3(x,y,z)
    for x in [-.09,.09]:
        make.pipe(g.call(x,.52,0.),g.call(x,.5,-.4),.07,"4a5a78")
        make.pipe(g.call(x,.5,-.4),g.call(x,.05,-.34),.055,"4a5a78")
    make.world=girl_
    make.pipe(g.call(0.,.5,0.),g.call(0.,1.02,.16),.13,"c9704a",.12)
    make.ball(g.call(0.,1.2,.24),.1,"d9a68a",0.,1.15)
    make.ball(g.call(0.,1.23,.29),.11,"6a3a22")
    make.pipe(g.call(0.,1.25,.33),g.call(0.,.95,.42),.05,"6a3a22",.02)
    make.pipe(g.call(-.13,.98,.14),g.call(-.2,.74,-.05),.04,"c9704a")
    make.pipe(g.call(-.2,.74,-.05),g.call(-.06,.98,-.02),.035,"d9a68a")
    make.pipe(g.call(.13,.98,.14),g.call(.18,.76,-.12),.04,"c9704a")
    make.pipe(g.call(.18,.76,-.12),g.call(.12,.8,-.42),.035,"d9a68a")
    make.world=self
    var f=func(x,y,z):return man+Vector3(x,y,z)
    make.pipe(f.call(0.,.5,0.),f.call(0.,1.12,.06),.17,"3f5a78",.17)
    make.ball(f.call(0.,1.33,.1),.11,"c99a7a",0.,1.15)
    make.ball(f.call(0.,1.24,.15),.085,"b9b4aa")
    make.ball(f.call(0.,1.39,.07),.112,"b9b4aa",0.,.9)
    for x in [-.1,.1]:
        make.pipe(f.call(x,.52,0.),f.call(x,.5,.44),.08,"4a4038")
        make.pipe(f.call(x,.5,.44),f.call(x,.05,.4),.065,"4a4038")
    # His arms go up and down from the shoulders.
    for i in 2:
        var s=i*2.-1.
        arms[i].position=f.call(s*.18,1.08,.05)
        make.world=arms[i]
        make.pipe(Vector3.ZERO,Vector3(s*.14,.15,.2),.055,"3f5a78")
        make.pipe(Vector3(s*.14,.15,.2),Vector3(s*.1,.46,.32),.045,"c99a7a")
    # She rocks on her seat, everything of her above it.
    for n in girl_.get_children():n.position-=girl+Vector3.UP*.5
    girl_.position=girl+Vector3.UP*.5
