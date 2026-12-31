extends Node3D
# The day the father is home, see story.gd, and what stays afterwards: his sea chest at the gate, his cap on the pump, the second mug on
# the bench, a rainbow in the morning, his whistle here and there. Nobody ever sees him. The last picture of the girl is here too: it is
# taken from the farm in the dark of that evening and stands on the easel until she signs it, see finale.gd.
const Picture=preload("res://scripts/picture.gd")
const Saves=preload("res://scripts/saves.gd")
const Voice=preload("res://scripts/voice.gd")
const CHEST=Transform3D(Basis(Vector3.UP,1.9),Vector3(-16.3,.02,-3.7))
# On the head of the pump, a little askew, and the place she reads its line from.
const CAP=Vector3(0.,1.42,0.)
const NEAR=2.1
const MUG=Vector3(-4.62,.465,3.02)
# Metres from the player to the rainbow, how high it is and until which share of the day it stands.
const BOW=[260.,120.,.3]
# Seconds of the free morning until he whistles, until he calls the cow, until they answer, until the old painter speaks and is done.
const CALL=[5.,9.,10.,13.5]
# Behind the barn: from there he calls.
const BEHIND=Vector3(7.,1.7,-11.)
# The last picture: where she stands and what she looks at, the hour, and where the cows are: the first at the stool, one before the barn.
const VIEW=[Vector3(-13.,1.8,3.),Vector3(0.,1.9,-3.4)]
const HOUR=.62
const COWS={0:0.,3:5.}
# The canvas on the easel in the house: its lower edge there, how far it leans back, its width, and where she stands before it.
const LEDGE=Vector3(.03,.797,0.)
const LEAN=.165
const WIDE=1.12
const STAND=Vector3(10.3,.1,8.75)

@onready var game=get_parent()
var chest=Node3D.new()
var cap=Node3D.new()
var mug=Node3D.new()
var bow=MeshInstance3D.new()
var canvas=Node3D.new()
var words=Voice.new().low()
var t=0.
var said=0.
# While the last picture is being taken it has to stay dark.
var busy=false
# See saves.gd.
var signing=false

func _ready():
    var things=load("res://meshes/end_things.glb").instantiate()
    for k in [["Chest",chest],["Cap",cap],["Mug",mug]]:
        var n=things.get_node(k[0])
        n.owner=null
        n.reparent(k[1],false)
        n.material_override=preload("res://shaders/brush.tres")
    things.free()
    for n in [chest,cap,mug,bow,canvas]:add_child(n)
    chest.transform=CHEST
    cap.global_transform=game.get_node("Details/Hand pump and stone basin").global_transform*Transform3D(Basis(Vector3(.2,.4,.12).normalized(),.35),CAP)
    mug.position=MUG
    bow.mesh=QuadMesh.new()
    bow.mesh.size=Vector2(BOW[1]*2.2,BOW[1]*1.1)
    bow.material_override=ShaderMaterial.new()
    bow.material_override.shader=preload("res://shaders/rainbow.gdshader")
    bow.cast_shadow=0
    var easel=game.get_node("Garden/Unfinished study")
    var up=Vector3(sin(LEAN),cos(LEAN),0.)
    var out=Vector3(-cos(LEAN),sin(LEAN),0.)
    canvas.global_transform=easel.global_transform*Transform3D(Basis(Vector3.BACK,up,out).scaled(Vector3.ONE*WIDE),LEDGE+up*WIDE/3.+out*.03)
    var layer=CanvasLayer.new()
    add_child(layer)
    layer.add_child(words)
    show_picture()

# He is home on this day or was.
func home():
    return game.story.home>0 and game.day>=game.story.home

# He is somewhere on the farm, whistling.
func near():
    return game.story.home==game.day and "call" in game.story.said

# The morning of that day: somebody has been up before her.
func morning():
    game.milking.dirt.fill(0.)
    game.milking.stale.fill(true)
    game.set_level(game.Fill.FRESH)
    t=0.

func _process(dt):
    var today=home() and game.day==game.story.home
    for n in [chest,cap,mug]:n.visible=home()
    var phase=game.daylight_cycle.phase
    bow.visible=today and phase<BOW[2]
    if bow.visible:
        # It goes with the eyes, as they do, in the west over the road to the village.
        bow.global_position=game.player.eyes.global_position*Vector3(1.,0.,1.)+Vector3(-BOW[0],BOW[1]*.5-6.,30.)
        bow.rotation.y=PI*.5
        bow.material_override.set_shader_parameter("strength",1.-smoothstep(BOW[2]*.4,BOW[2],phase))
    words.modulate.a=move_toward(words.modulate.a,float(said>0.),dt*2.)
    said-=dt
    if not today or game.scene or game.herd.grazing_only:return
    if phase<.8 and randf()<dt*4.:game.effects.keep(1.,["steam"],mug.global_position+Vector3.UP*.13)
    var once=game.story.said
    if not "call" in once:
        var old=t
        t+=dt
        var past=func(i):return old<CALL[i] and t>=CALL[i]
        if past.call(0):game.sound.summon(BEHIND)
        if past.call(1):say("call",2.)
        if past.call(2):
            for i in 5:get_tree().create_timer(i*.45+randf()*.3,false).timeout.connect(game.sound.call_out.bind("Cow"))
        game.herd.hark=t>CALL[1] and t<CALL[3]+5.
        if past.call(3):
            say("came")
        if t>CALL[3]+5.:once.append("call")
    elif not "cap" in once and said<-1.:
        var eyes=game.player.eyes
        var way=cap.global_position-eyes.global_position
        if way.length()<NEAR and way.normalized().dot(-eyes.global_basis.z)>.86:
            once.append("cap")
            say("cap")

func say(k,seconds=0.):
    words.text=game.story.FATHER[k]
    said=seconds if seconds else Voice.long(words.text)+1.5

# The farm as she paints it, for the next moments: a clear afternoon with two cows at the milking. Only in the dark, home() of the herd
# and the hour of the day undo it.
func pose():
    var herd=game.herd
    herd.asleep=false
    herd.home()
    for j in COWS:
        if j>=herd.get_child_count():continue
        herd.phase[j]=herd.IN
        herd.distance[j]=COWS[j]
        herd.walk[j]=0.
    game.daylight_cycle.phase=HOUR
    game.daylight(HOUR)
    herd.pose(herd.clock)

# Before the easel, the look on the canvas.
func stand():
    var player=game.player
    player.base=Vector3(0.,player.UPRIGHT,0.)
    player.lean=0.
    player.global_position=STAND
    player.eyes.rotation=Vector3.ZERO
    player.sight()
    var to=canvas.global_position-player.eyes.global_position
    player.rotation.y=atan2(-to.x,-to.z)
    player.eyes.rotation=Vector3(atan2(to.y,Vector2(to.x,to.z).length()),0.,0.)
    player.sight()

# The picture waits for the name.
func offer():
    return game.story.over and home()

func sign_():
    # Everything after this is lost on purpose, so it needs a file. If there is none, the notice beside the money says so.
    game.pause.kept=Saves.write(game)
    if not game.pause.kept:return
    signing=true
    var scene=preload("res://scripts/finale.gd").new()
    game.add_child(scene)

# Which way the picture is seen, for a camera.
static func view():
    return Transform3D(Basis.looking_at(VIEW[1]-VIEW[0]),VIEW[0])

func paint():
    busy=true
    var hour=game.daylight_cycle.phase
    for n in [game,game.herd]:n.set_process(false)
    pose()
    var eyes=Camera3D.new()
    for k in ["near","far","cull_mask"]:eyes.set(k,game.player.eyes.get(k))
    add_child(eyes)
    eyes.global_transform=view()
    var p=Picture.new()
    add_child(p)
    await p.capture(eyes,game.painter.OWN)
    game.herd.home()
    game.herd.pose(game.herd.clock)
    game.daylight_cycle.phase=hour
    game.daylight(hour)
    for n in [game,game.herd]:n.set_process(true)
    p.hand(1.,4)
    if await p.finished():
        var img=p.sheet.get_texture().get_image()
        img.convert(Image.FORMAT_RGB8)
        game.story.last=img.save_webp_to_buffer(true,.9)
    for n in [eyes,p]:n.queue_free()
    show_picture()
    busy=false

# The picture for the easel and for the rooms of the finale, an empty sheet without a window.
func texture():
    var img=Image.new()
    if game.story.last.is_empty() or img.load_webp_from_buffer(game.story.last)!=OK:img=Image.create(3,2,false,Image.FORMAT_RGB8)
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)

func show_picture():
    for n in canvas.get_children():n.queue_free()
    canvas.visible=not game.story.last.is_empty()
    if not canvas.visible:return
    var face=MeshInstance3D.new()
    face.mesh=QuadMesh.new()
    face.mesh.size=Vector2(1.,2./3.)
    face.material_override=game.painter.finish_of(Color.WHITE)
    face.material_override.set_shader_parameter("picture",texture())
    var wood=MeshInstance3D.new()
    wood.mesh=BoxMesh.new()
    wood.mesh.size=Vector3(1.,2./3.,.02)
    wood.position.z=-.011
    wood.material_override=game.painter.finish_of(Color("efe6d2"))
    for n in [face,wood]:canvas.add_child(n)
