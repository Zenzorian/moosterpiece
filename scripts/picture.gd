extends Node
# One picture of the girl: what she sees at noon, the pencil sketch of it and the painting she makes of it in the evening.
# The strokes are laid by the video card, pencil.gdshader and brush.gdshader, along what study.gdshader finds in the frame.
const FRAME=Vector2i(960,640)
const SIZE=Vector2i(1200,800)
# How high the sheet stands in the view, in degrees.
const FOV=46.
# The layer of the quad that finds the outlines. No other camera may see it.
const LAYER=1<<19
# The map of where the hand has been, and half of the width of its way in cells.
const MAP=Vector2i(96,64)
const PALM=7.
const PENCIL=46000
const BRUSH=40700
const PAPER=Color("f4ecdb")
# The finished painting on the wall and in its file.
const PRINT=Vector2i(768,512)
# In the evening the brush goes over the sheet in so many rows for each size of its strokes, SOFT is how long a stroke needs to come out,
# in shares of one round over the sheet.
const ROWS=[3,4,5,6]
const SOFT=.08
# Without a window nothing is drawn, a view is an empty sheet then.
static var blind=DisplayServer.get_name()=="headless"
# The frame and its outlines, kept for the evening.
var frame:Image
var lines:Image
# Where the pencil has been, and the brush.
var open=PackedByteArray()
var opened=map()
var wet=PackedByteArray()
var wetted=map()
# The frame is here and the strokes can be drawn.
var here=false
var study=board(FRAME)
var sheet=board(SIZE)
var pencil=strokes(PENCIL,preload("res://shaders/pencil.gdshader"))
var brush=strokes(BRUSH,preload("res://shaders/brush.gdshader"))

static func map():
    return ImageTexture.create_from_image(Image.create_empty(MAP.x,MAP.y,false,Image.FORMAT_R8))

static func board(size):
    var v=SubViewport.new()
    v.size=size
    v.disable_3d=true
    v.render_target_update_mode=SubViewport.UPDATE_DISABLED
    return v

static func painted(shader):
    var mat=ShaderMaterial.new()
    mat.shader=shader
    mat.set_shader_parameter("bristle",preload("res://art/Gouache.png"))
    return mat

# So many strips, the shader puts each in its place.
static func strokes(count,shader):
    var n=MultiMeshInstance2D.new()
    n.multimesh=MultiMesh.new()
    n.multimesh.mesh=QuadMesh.new()
    n.multimesh.mesh.subdivide_width=9
    n.multimesh.instance_count=count
    n.material=painted(shader)
    RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(),true,Rect2(Vector2.ZERO,SIZE))
    return n

func _init():
    for v in [study,sheet]:add_child(v)
    var look=ColorRect.new()
    look.size=FRAME
    look.material=painted(preload("res://shaders/study.gdshader"))
    study.add_child(look)
    var paper=ColorRect.new()
    paper.size=SIZE
    paper.color=PAPER
    sheet.msaa_2d=Viewport.MSAA_4X
    sheet.add_child(paper)
    for n in [brush,pencil]:sheet.add_child(n)
    brush.hide()
    pencil.material.set_shader_parameter("opened",opened)
    brush.material.set_shader_parameter("opened",wetted)
    open.resize(MAP.x*MAP.y)
    wet.resize(MAP.x*MAP.y)

# What the camera sees now without the layers of own: two small frames, the second for the outlines. They come from the video card some
# frames later, the game does not wait for them.
func capture(eyes,own=0):
    var v=board(FRAME)
    v.disable_3d=false
    v.msaa_3d=Viewport.MSAA_4X
    var cam=Camera3D.new()
    var quad=MeshInstance3D.new()
    quad.mesh=QuadMesh.new()
    quad.mesh.size=Vector2(2.,2.)
    quad.material_override=ShaderMaterial.new()
    quad.material_override.shader=preload("res://shaders/outline.gdshader")
    quad.extra_cull_margin=16384.
    quad.layers=LAYER
    eyes.cull_mask&=~LAYER
    cam.fov=FOV
    cam.near=eyes.near
    cam.far=eyes.far
    cam.cull_mask=eyes.cull_mask&~own
    add_child(v)
    v.add_child(cam)
    cam.add_child(quad)
    cam.global_transform=eyes.global_transform
    cam.current=true
    await shoot(v,"frame")
    # Numbers instead of a view: no sky, no glow, no tone of the film.
    cam.environment=Environment.new()
    cam.environment.background_mode=Environment.BG_COLOR
    cam.cull_mask|=LAYER
    await shoot(v,"lines")
    while not frame or not lines:await get_tree().process_frame
    v.queue_free()
    var task=WorkerThreadPool.add_task(func():for img in [frame,lines]:img.generate_mipmaps())
    while not WorkerThreadPool.is_task_completed(task):await get_tree().process_frame
    WorkerThreadPool.wait_for_task_completion(task)
    begin()

func shoot(v,name):
    var got=func(data):set(name,Image.create_from_data(FRAME.x,FRAME.y,false,Image.FORMAT_RGBA8,data))
    if blind:
        set(name,Image.create_empty(FRAME.x,FRAME.y,false,Image.FORMAT_RGBA8))
        return
    v.render_target_update_mode=SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    var device=RenderingServer.get_rendering_device()
    if device and device.texture_get_data_async(RenderingServer.texture_get_rd_texture(v.get_texture().get_rid()),0,got)==OK:return
    var img=v.get_texture().get_image()
    img.convert(Image.FORMAT_RGBA8)
    set(name,img)

# Both frames in one file, without loss: the evening needs the thin lines. For a thread, it takes a while.
func pack():
    var both=Image.create_empty(FRAME.x,FRAME.y*2,false,Image.FORMAT_RGB8)
    for i in 2:
        var img=[frame,lines][i].duplicate()
        img.clear_mipmaps()
        img.convert(Image.FORMAT_RGB8)
        both.blit_rect(img,Rect2i(Vector2i.ZERO,FRAME),Vector2i(0,i*FRAME.y))
    return both.save_webp_to_buffer()

# Returns whether there were two frames in it.
func unpack(bytes):
    var both=Image.new()
    if bytes.is_empty() or both.load_webp_from_buffer(bytes)!=OK or both.get_size()!=Vector2i(FRAME.x,FRAME.y*2):return false
    frame=both.get_region(Rect2i(Vector2i.ZERO,FRAME))
    lines=both.get_region(Rect2i(Vector2i(0,FRAME.y),FRAME))
    begin()
    return true

func clear():
    open.fill(0)
    show_map(opened,open)

static func show_map(texture,map):
    texture.update(Image.create_from_data(MAP.x,MAP.y,false,Image.FORMAT_R8,map))

func draw():
    if not blind:sheet.render_target_update_mode=SubViewport.UPDATE_ONCE

# The hand goes from one place of the sheet to another, 0..1 across it. Once over a place gives the outlines, more often the shades.
func rub(from,to,force=.5):
    var way=(to-from)*Vector2(MAP)
    var n=maxi(1,ceili(way.length()/2.))
    for k in n:
        var at=from.lerp(to,float(k+1)/n)*Vector2(MAP)
        for y in range(maxi(0,int(at.y-PALM)),mini(MAP.y,int(at.y+PALM)+1)):
            for x in range(maxi(0,int(at.x-PALM)),mini(MAP.x,int(at.x+PALM)+1)):
                var far=Vector2(x+.5,y+.5).distance_to(at)/PALM
                if far<1.:open[y*MAP.x+x]=mini(255,open[y*MAP.x+x]+roundi(255.*force*(1.-far*far)*way.length()/n/PALM))
    show_map(opened,open)
    draw()

# The evening, u goes from 0 to 1: the brush covers the sheet row by row, broad strokes first. Where it is on the sheet, 0..1.
static func where(u):
    var layer=mini(3,int(u*4.))
    var at=minf((u*4.-layer)*(1.+SOFT),.9999)*ROWS[layer]
    return Vector2(at-int(at) if int(at)%2==0 else 1.-at+int(at),(int(at)+.5)/ROWS[layer])

func paint(u):
    var layer=mini(3,int(u*4.))
    var rows=ROWS[layer]
    var s=(u*4.-layer)*(1.+SOFT)
    for y in MAP.y:for x in MAP.x:
        var row=clampi(int((y+3.*sin(x*.21+layer*2.))*rows/MAP.y),0,rows-1)
        var along=(x+.5)/MAP.x
        wet[y*MAP.x+x]=int(255.*(layer+clampf((s-(row+(along if row%2==0 else 1.-along))/rows)/SOFT,0.,1.))/4.)
    show_map(wetted,wet)
    draw()

# The finished painting, or null without a window.
func finished():
    if blind:return null
    # First what the strokes follow, then the strokes.
    await RenderingServer.frame_post_draw
    brush.show()
    wet.fill(255)
    show_map(wetted,wet)
    draw()
    await RenderingServer.frame_post_draw
    var img=sheet.get_texture().get_image()
    img.convert(Image.FORMAT_RGB8)
    img.resize(PRINT.x,PRINT.y,Image.INTERPOLATE_LANCZOS)
    return img

# How well she paints, 0..1, and how many of the paints of her father she has.
func hand(skill,paints):
    for n in [pencil,brush]:n.material.set_shader_parameter("skill",skill)
    brush.material.set_shader_parameter("paints",paints)
    # Thin paint lets the lines through, later there is nothing to hold on to.
    pencil.material.set_shader_parameter("through",.62*(1.-smoothstep(.1,.7,skill)) if brush.visible else 1.)

# From a frame just taken or kept since noon.
func begin():
    var given={"study":study.get_texture()}
    for k in ["frame","lines"]:
        var img=get(k)
        if not img.has_mipmaps():img.generate_mipmaps()
        given[k]=ImageTexture.create_from_image(img)
    for n in [study.get_child(0),pencil,brush]:
        for k in given:if n!=study.get_child(0) or k!="study":n.material.set_shader_parameter(k,given[k])
    if not blind:study.render_target_update_mode=SubViewport.UPDATE_ONCE
    here=true
