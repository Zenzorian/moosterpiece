extends Node3D
# The girl who paints: the sheet on its board, the pencil and the brush, the sketch of this noon and the pictures on the walls. Noon is
# played by sketch.gd, evening.gd lets her paint at the desk, picture.gd makes the strokes.
# Every picture has a file of its own beside the save, and the save names it: first the pictures are written, then the save, then the
# files go that it no longer names. So whatever breaks off, nothing it speaks of is lost. scripts/saves.gd calls keep() and sweep().
const Picture=preload("res://scripts/picture.gd")
const Saves=preload("res://scripts/saves.gd")
# What she has on and in her hands lies on a layer of its own, her pictures leave it out.
const OWN=1<<18
# The sheet in metres, on the desk it covers the one that lies there.
const SPAN=Vector2(.42,.28)
const DESK=1.07
const LAMP=.8
# After so many pictures she is as good as she gets this summer.
const GROWS=13.
# Seconds at the desk with a sketch, and from when to when she paints.
const EVENING=16.
const BUSY=[2.6,13.2]
# Degrees the view has at the desk.
const CLOSE=40.
# How the ends of a pencil stand out of her fist: a row of rings, how far from the tip, how thick and which colour.
const PENCIL=[[0.,.0004,"39363a"],[.006,.0016,"39363a"],[.0061,.0016,"e3bd87"],[.017,.0037,"e3bd87"],[.0171,.0038,"b5452f"],[.15,.0038,"b5452f"],[.1501,.0034,"e3bd87"],[.1502,0.,"e3bd87"]]
const BRUSH=[[0.,.0005,"5b4a3c"],[.008,.0034,"6b5746"],[.02,.0046,"7a644f"],[.0201,.0043,"c9c6bd"],[.043,.0036,"d9d6cc"],[.0431,.0040,"3f6a6d"],[.085,.0050,"3f6a6d"],[.2,.0022,"3f6a6d"],[.2001,0.,"3f6a6d"]]

@onready var game=get_parent()
@onready var player=game.player
@onready var hands=game.milking.hands
@onready var wide=player.eyes.fov
# The paints her father has sent, in the order of his letters: blue, yellow, red, white.
var paints=0
# Her pictures in the order she made them: name, skill and paints. One that still has to be painted has the map of its sketch too, open.
var works=[]
# The sketch of this noon: name and open, or {}.
var sketch={}
# The strokes are only there while they are needed.
var picture
# Whose sketch lies on the sheet.
var shown=""
var gallery=preload("res://scripts/gallery.gd").new()
var board=Node3D.new()
var face=MeshInstance3D.new()
var tools={}
# Files that are not on the disk yet, and those the next save no longer names.
var pending={}
var gone=[]
# The thread that packs the sketch.
var task=-1
var packed
# A new game takes the pictures of the old one away together with its save.
var anew=Saves.anew
var at_desk=false
# How far the painting of the evening is, and where the brush was heard last.
var stage=0.
var heard=Vector2.ZERO

func _ready():
    add_child(gallery)
    var wood=MeshInstance3D.new()
    wood.mesh=BoxMesh.new()
    wood.mesh.size=Vector3(SPAN.x+.035,SPAN.y+.035,.008)
    wood.position.z=-.0045
    wood.material_override=finish_of(Color("b98a58"))
    face.mesh=QuadMesh.new()
    face.mesh.size=SPAN
    face.material_override=finish_of(Color.WHITE)
    for n in [wood,face]:board.add_child(n)
    board.hide()
    add_child(board)
    for n in [["pencil",PENCIL],["brush",BRUSH]]:
        tools[n[0]]=turned(n[1])
        hands.model(1).add_child(tools[n[0]])
        tools[n[0]].transform=hands.tool()
        tools[n[0]].hide()
    for n in [hands,player.boots,board]:for m in n.find_children("*","MeshInstance3D",true,false):m.layers=OWN
    # The first sketch must not wait for its shaders, see also effects.gd.
    if not Picture.blind and not get_tree().get_script():warm.call_deferred()

static func finish_of(color):
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://shaders/picture.gdshader")
    mat.set_shader_parameter("tint",Vector3(color.r,color.g,color.b))
    return mat

# A thing from the lathe, its tip at the origin and the rest along +Y.
static func turned(rings):
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in rings.size()-1:for i in 8:
        var p=[]
        for c in [[k,i],[k,i+1],[k+1,i+1],[k+1,i]]:p.append(Vector3(0.,rings[c[0]][0],0.)+Vector3.RIGHT.rotated(Vector3.UP,TAU*c[1]/8.)*rings[c[0]][1])
        for j in [0,3,2,0,2,1]:
            tool.set_color(Color(rings[k+1][2]))
            tool.set_normal(Vector3(p[j].x,0.,p[j].z).normalized())
            tool.add_vertex(p[j])
    var n=MeshInstance3D.new()
    n.mesh=tool.commit()
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    n.material_override=finish_of(Color.WHITE)
    return n

func _exit_tree():
    settle()

func warm():
    # A picture of last night is being painted already.
    if picture:return
    open_sheet()
    for i in 3:await get_tree().process_frame
    await picture.capture(player.eyes,OWN)
    picture.brush.show()
    await picture.finished()
    if not sketch and not game.scene:close_sheet()

# At a noon she has chosen for it, wherever she can sit in the yard: not on boards, not in the way of the cows through the barn and home, not beside the bench.
# Returns the hint, with use she sits down.
func offer(use):
    var at=player.global_position
    if not game.herd.noon or game.noon_deed!="sketch" or sketch or player.outside(at)>0. or player.resting or player.can_rest() or game.sound.ground(at)=="Wood":return ""
    if game.sound.within(at) and absf(at.z-game.herd.AISLE)<1.3 or at.x>11. and at.z<-4.5:return ""
    if use:
        game.scene=preload("res://scripts/sketch.gd").new()
        game.add_child(game.scene)
    return "E   Сесть и рисовать"

func open_sheet():
    close_sheet()
    picture=Picture.new()
    add_child(picture)
    face.material_override.set_shader_parameter("picture",picture.sheet.get_texture())
    picture.draw()

func close_sheet():
    if not picture:return
    settle()
    face.material_override.set_shader_parameter("picture",null)
    picture.queue_free()
    picture=null
    shown=""

# 0 at the first picture, 1 when she has painted most of the summer.
func skill():
    return minf(1.,works.size()/GROWS)

func hold(tool):
    for k in tools:tools[k].visible=k==tool

# A place of the sheet in the world, 0..1 from its upper left corner, so far off the paper.
func spot(at,off=0.):
    return board.to_global(Vector3((at.x-.5)*SPAN.x,(.5-at.y)*SPAN.y,off))

# The first stroke of a noon: from now on there is a sketch.
func start():
    if sketch:return
    sketch={name="%d_%d"%[Time.get_unix_time_from_system(),works.size()],open=picture.open}
    shown=sketch.name
    var from=picture
    task=WorkerThreadPool.add_task(func():packed=from.pack())

# The thread is done with the sketch.
func settle():
    # Only from her own sheet: after a load the one of warm() lies there, and it is blank.
    if picture and sketch and shown==sketch.name:sketch.open=picture.open.duplicate()
    if task<0:return
    WorkerThreadPool.wait_for_task_completion(task)
    task=-1
    pending[scribble(sketch.name)]=packed
    packed=null

static func scribble(name):
    return name+"_sketch.webp"

static func file(name):
    return Saves.path.get_basename()+"_"+name

# Whether every picture is safe on the disk.
func keep():
    settle()
    for n in pending.keys():if Saves.swap(file(n),func(f):return f.store_buffer(pending[n])):pending.erase(n)
    return pending.is_empty()

# The save is written, what it does not name can go.
func sweep():
    if anew:
        anew=false
        var names=works.map(func(w):return w.name)+[sketch.get("name","")]
        for n in DirAccess.get_files_at(Saves.path.get_base_dir()):
            var own=Saves.path.get_file().get_basename()+"_"
            if n.begins_with(own) and n.ends_with(".webp") and not names.has(n.trim_prefix(own).trim_suffix(".webp").trim_suffix("_sketch")):gone.append(n.trim_prefix(own))
    if pending:return
    for n in gone:DirAccess.remove_absolute(file(n))
    gone=[]

func read(name):
    if pending.has(name):return pending[name]
    return FileAccess.get_file_as_bytes(file(name)) if Saves.path and FileAccess.file_exists(file(name)) else PackedByteArray()

# The save is read: hang up what there is. A file that is gone or broken leaves its place on the wall empty.
func hang_all():
    # Only as many as there is room for: the older ones are not on the wall any more.
    for i in range(maxi(0,works.size()-gallery.PLACES),works.size()):
        if works[i].has("open"):continue
        var bytes=read(works[i].name+".webp")
        var img=Image.new()
        if bytes and img.load_webp_from_buffer(bytes)==OK:gallery.show_work(i,img)
    catch_up()

# Lay a sketch on the sheet, from its file if the game was left since. Returns whether there is one.
func lay(of):
    if not of:return false
    if picture and picture.here and shown==of.name:return true
    var bytes=read(scribble(of.name))
    open_sheet()
    if not picture.unpack(bytes):
        close_sheet()
        return false
    if of.open.size()==picture.open.size():picture.open=of.open.duplicate()
    picture.show_map(picture.opened,picture.open)
    shown=of.name
    return true

# She sits down at the desk. Returns whether she has something to paint.
func sit(sheet):
    if not lay(sketch):return false
    at_desk=true
    stage=0.
    picture.brush.show()
    picture.hand(skill(),paints)
    picture.paint(0.)
    board.global_transform=Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP).scaled(Vector3.ONE*DESK),sheet+Vector3(0.,.007,.025))
    face.material_override.set_shader_parameter("glare",LAMP)
    board.show()
    hold("brush")
    return true

# A moment of the evening at the desk, in seconds. Between two strokes the brush leaves the paper.
func paint(t):
    var u=share(t)
    if u!=stage:
        stage=u
        picture.paint(u)
        var at=Picture.where(u)
        if at.distance_to(heard)>.3:
            heard=at
            game.sound.play("Stroke",spot(at),-5.)
    player.eyes.fov=lerpf(wide,CLOSE,smoothstep(1.,3.4,t))

func share(t):
    return clampf((t-BUSY[0])/(BUSY[1]-BUSY[0]),0.,1.)

# Where the brush is at that moment. It dabs, so the hand is not drawn along a line.
func dab(t):
    var rest=1.-smoothstep(BUSY[0]-.8,BUSY[0],t)+smoothstep(BUSY[1],BUSY[1]+.6,t)
    return spot(Picture.where(share(t)).lerp(Vector2(.86,.72),rest),.004+.014*absf(sin(t*7.))+.05*rest)

# The evening is over, or was cut short: the sketch becomes a picture, though not painted yet.
func turn_in():
    settle()
    if sketch:works.append({name=sketch.name,skill=skill(),paints=paints,open=sketch.open})
    sketch={}

func finish():
    if at_desk:
        at_desk=false
        player.eyes.fov=wide
        board.hide()
        hold("")
    turn_in()
    catch_up()

# Paint what is only a sketch yet. If the game is left before that, the next load does it.
func catch_up():
    for i in works.size():
        var w=works[i]
        if not w.has("open") or Picture.blind or not lay(w):continue
        picture.brush.show()
        picture.hand(w.skill,w.paints)
        dry(i,await picture.finished())
        close_sheet()

# The painting is done: a file of its own instead of the sketch, and its place on the wall.
func dry(i,img):
    var w=works[i]
    w.erase("open")
    pending.erase(scribble(w.name))
    gone.append(scribble(w.name))
    pending[w.name+".webp"]=img.save_webp_to_buffer(true,.92)
    gallery.show_work(i,img)
