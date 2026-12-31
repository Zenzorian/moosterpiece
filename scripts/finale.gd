extends CanvasLayer
# She signs the last picture. The farm stands there as it was that summer, an old hand writes a name in its corner, the yard turns to flat
# paint, the canvas gets an edge and round it is one of the five rooms of rooms.gd, story.gd says which. The old painter tells the rest.
# father.gd saves the game before, nothing is saved meanwhile, and it loads again under the opening menu afterwards: everything is as it
# was before the name.
const Saves=preload("res://scripts/saves.gd")
const Father=preload("res://scripts/father.gd")
const Voice=preload("res://scripts/voice.gd")
const Picture=preload("res://scripts/picture.gd")
const Rooms=preload("res://scripts/rooms.gd")
const DIM=1.4
# Seconds, from and to: the hand comes, writes and leaves, the yard turns flat, the view goes back into the room.
const COME=4.
const SIGN=[5.6,9.4]
const FLAT=[10.6,13.2]
const BACK=[13.8,21.5]
const AFTER=1.4
# The name on the picture, shares of its size from the upper left corner, and how thick it is there.
const NAME=Rect2(.70,.80,.2,.055)
const INK=Color("2b2233")
const THICK=.0042
const STEPS=160
# While it is written it stands in the air so far before the eyes, as large as the frame of the picture is there.
const GLASS=.55

@onready var game=get_parent()
@onready var player=game.player
@onready var hands=game.milking.hands
@onready var end=game.story.ending()
# For game.gd, see evening.gd.
var away=true
var hint=""
var t=0.
var shade=ColorRect.new()
var screen=TextureRect.new()
var ink=MeshInstance3D.new()
var pane=Vector2(1.5,1.)*2.*GLASS*tan(deg_to_rad(Picture.FOV*.5))
var words=Voice.new().low()
var view=SubViewport.new()
var room=Rooms.new()
var eyes=Camera3D.new()
var rest
# Seconds at which each line begins, and the end.
var lines=[]
var last=0.
var staged=false
var flat=false
var bus=AudioServer.get_bus_index("Farm")
var loud=AudioServer.get_bus_volume_db(bus)

func _ready():
    layer=2
    game.scene=self
    game.moves.finish()
    if game.carried:game.carry(null)
    player.enabled=false
    player.velocity=Vector3.ZERO
    for n in [screen,shade]:
        n.mouse_filter=Control.MOUSE_FILTER_IGNORE
        add_child(n)
        n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(words)
    shade.color=Color("1c120e00")
    screen.modulate.a=0.
    screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    var at=BACK[1]+AFTER
    for s in game.story.ENDS[end]:
        lines.append(at)
        at+=Voice.long(s)+1.3
    last=at+1.

func _exit_tree():
    AudioServer.set_bus_volume_db(bus,loud)
    get_viewport().disable_3d=false
    game.father.signing=false
    ink.queue_free()
    game.moves.grip=[null,null]
    game.painter.hold("")
    old(0.)
    if Rooms.PLACES.has(end):room.queue_free()

# The hand of the girl or that of the old painter.
func old(share):
    var mat=preload("res://shaders/hand.tres")
    while mat:
        mat.set_shader_parameter("old",share)
        mat=mat.next_pass

# In the dark: the farm of the picture before the eyes, the room behind it.
func stage():
    staged=true
    player.get_node("Capsule").set_deferred("disabled",true)
    player.boots.hide()
    player.boots.set_physics_process(false)
    game.set_process(false)
    game.father.pose()
    game.herd.set_process(false)
    var at=Father.view()
    player.rotation.y=at.basis.get_euler().y
    player.eyes.rotation=Vector3(at.basis.get_euler().x,0.,0.)
    player.sight()
    player.global_position+=at.origin-player.eyes.global_position
    # The picture is as wide as the screen.
    player.eyes.fov=rad_to_deg(2.*atan(tan(deg_to_rad(Picture.FOV*.5))*minf(1.,1.5/aspect())))
    ink.material_override=paint()
    ink.position.z=-GLASS
    player.eyes.add_child(ink)
    hands.model(0).hide()
    hands.hide()
    old(1.)
    var works=[]
    for i in game.painter.gallery.hung:works.append(game.painter.gallery.hung[i].get_child(0).material_override.get_shader_parameter("picture"))
    for k in ["msaa_3d","screen_space_aa","use_debanding","scaling_3d_scale"]:view.set(k,get_viewport().get(k))
    view.render_target_update_mode=SubViewport.UPDATE_DISABLED
    # Before the room: its lamps are turned by their place in the tree.
    add_child(view)
    if Rooms.PLACES.has(end):
        view.world_3d=game.get_world_3d()
        game.add_child(room)
    else:
        view.own_world_3d=true
        view.add_child(room)
    rest=room.build(end,game.father.texture(),works)
    var signed=MeshInstance3D.new()
    signed.mesh=stroke(STEPS,room.canvas.mesh.size)
    signed.material_override=paint()
    signed.position.z=.0015
    room.canvas.add_child(signed)
    # Three of the rooms are in the yard that is seen until then: they wait, and while the one picture passes into the other only the second
    # one has the canvas, and nothing else.
    room.hide()
    room.model.hide()
    player.eyes.cull_mask&=~Picture.LAYER
    for n in room.find_children("*","GeometryInstance3D",true,false):n.layers=Picture.LAYER
    view.add_child(eyes)
    eyes.cull_mask=Picture.LAYER
    # The finish of the painted farm, see Canvas in farm.tscn.
    var grain=CanvasLayer.new()
    view.add_child(grain)
    grain.add_child(game.get_node("Canvas/Paper grain").duplicate())
    eyes.near=player.eyes.near
    eyes.far=player.eyes.far
    eyes.fov=rest.fov
    eyes.current=true
    screen.texture=view.get_texture()
    pull(0.)

func aspect():
    var s=get_viewport().get_visible_rect().size
    return s.x/s.y

# From where the canvas fills the screen to the place in the room.
func pull(share):
    var size=room.canvas.mesh.size
    var far=tan(deg_to_rad(rest.fov*.5))
    var near=room.canvas.global_transform*Transform3D(Basis.IDENTITY,Vector3(0.,0.,minf(size.x*.5/far/aspect(),size.y*.5/far)))
    var there=room.global_transform*Transform3D(Basis.looking_at(rest.look-rest.eye),rest.eye)
    eyes.global_transform=Transform3D(near.basis.orthonormalized().slerp(there.basis,share),near.origin.lerp(there.origin,share))

# The name nobody can read, 0..1 along it: a large loop, a few waves that get lower, a stroke back under them.
static func trace(u):
    if u<.22:
        var a=u/.22*TAU*1.15
        return Vector2(.11+.10*sin(a+2.4),.42-.42*cos(a+2.4))
    if u<.8:
        var v=(u-.22)/.58
        return Vector2(lerpf(.18,.98,v)+.018*sin(v*62.),.62+lerpf(.30,.10,v)*sin(v*44.)-.35*exp(-pow((v-.42)*14.,2.)))
    var w=(u-.8)/.2
    return Vector2(lerpf(1.,.12,w),1.02+.08*sin(w*3.))

# A place of it on a picture of this size with its middle at the origin.
static func dot(u,size):
    return (NAME.position+trace(u)*NAME.size-Vector2(.5,.5))*size*Vector2(1.,-1.)

# The first steps of it.
static func stroke(n,size):
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in n:
        var a=dot(float(i)/STEPS,size)
        var b=dot(float(i+1)/STEPS,size)
        var side=(b-a).orthogonal().normalized()*THICK*.5*size.x
        for p in [a-side,a+side,b+side,a-side,b+side,b-side]:tool.add_vertex(Vector3(p.x,p.y,0.))
    return tool.commit()

static func paint():
    var mat=StandardMaterial3D.new()
    mat.albedo_color=INK
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.disable_fog=true
    return mat

func written():
    return clampf((t-SIGN[0])/(SIGN[1]-SIGN[0]),0.,1.)

# The brush of the old painter before the eyes, its tip on the name.
func hold(hand):
    var off=smoothstep(COME,SIGN[0]-.3,t)-smoothstep(SIGN[1]+.2,SIGN[1]+1.1,t)
    var at=dot(written(),pane)
    at=ink.to_global(Vector3(at.x,at.y,.002))
    var b=player.eyes.global_basis
    hands.pen(hand,at+(b.x*.16-b.y*.22+b.z*.1)*(1.-off),b.z)

func advance(dt):
    t+=dt
    if t<DIM*2.:
        # A last look at the canvas on the easel.
        shade.color.a=smoothstep(DIM,DIM*2.-.1,t)
        return
    if not staged:stage()
    view.size=get_window().size
    shade.color.a=maxf(1.-smoothstep(DIM*2.,DIM*3.,t),smoothstep(last,last+DIM,t))
    if t>=COME and t-dt<COME:
        hands.show()
        game.moves.grip=[null,hold]
        game.moves.turn[1]+=1
        game.painter.hold("brush")
        game.sound.play("Draw",player.eyes.global_position)
    if t>=SIGN[1]+1.2:
        hands.hide()
        game.painter.hold("")
    if not flat:ink.mesh=stroke(int(written()*STEPS),pane) if written()>0. else null
    if t<FLAT[0]:return
    room.show()
    view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    screen.modulate.a=smoothstep(FLAT[0],FLAT[1],t)
    if t>=FLAT[1] and not flat:
        # The farm is not seen any more, only from a window or from the bench.
        flat=true
        get_viewport().disable_3d=true
        room.model.show()
        eyes.cull_mask=player.eyes.cull_mask&~game.painter.OWN|Picture.LAYER
        room.arrange(game)
    if flat:room.advance(dt)
    var share=smoothstep(BACK[0],BACK[1],t)
    pull(share)
    room.canvas.material_override.set_shader_parameter("lit",share)
    # In the city there is no farm to hear, behind the windows of the office and of the kitchen it is quieter.
    AudioServer.set_bus_volume_db(bus,loud-[12.,12.,0.,60.,60.][end]*smoothstep(FLAT[0],BACK[1],t))
    for i in lines.size():
        var from=lines[i]
        var to=lines[i+1] if i+1<lines.size() else last
        if t<from or t>=to:continue
        words.text=game.story.ENDS[end][i]
        words.modulate.a=smoothstep(from,from+.7,t)*(1.-smoothstep(to-.6,to-.1,t))
    if t>=last+DIM+.6:leave()

func leave():
    set_process(false)
    if Saves.path:get_tree().reload_current_scene()
    else:queue_free()

func held():
    return false

func _process(dt):
    advance(dt)
