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
# The frame and its outlines, kept for the evening.
var frame:Image
var lines:Image
var open=PackedByteArray()
var opened=ImageTexture.create_from_image(Image.create_empty(MAP.x,MAP.y,false,Image.FORMAT_R8))
var study=board(FRAME)
var sheet=board(SIZE)
var pencil=strokes(PENCIL,preload("res://shaders/pencil.gdshader"))
var brush=strokes(BRUSH,preload("res://shaders/brush.gdshader"))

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

# What the camera sees now, without hands: two small frames, the second for the outlines.
func capture(eyes):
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
    cam.cull_mask=eyes.cull_mask
    add_child(v)
    v.add_child(cam)
    cam.add_child(quad)
    cam.global_transform=eyes.global_transform
    cam.current=true
    v.render_target_update_mode=SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    frame=v.get_texture().get_image()
    # Numbers instead of a view: no sky, no glow, no tone of the film.
    cam.environment=Environment.new()
    cam.environment.background_mode=Environment.BG_COLOR
    cam.cull_mask|=LAYER
    v.render_target_update_mode=SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    lines=v.get_texture().get_image()
    v.queue_free()
    begin()

func clear():
    open.resize(MAP.x*MAP.y)
    open.fill(0)
    show_open()

func show_open():
    opened.update(Image.create_from_data(MAP.x,MAP.y,false,Image.FORMAT_R8,open))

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
    show_open()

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
    study.render_target_update_mode=SubViewport.UPDATE_ONCE
