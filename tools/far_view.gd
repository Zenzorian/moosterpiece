extends SceneTree
# Paints the land and the woods past 143 m into art/FarValley.webp for the low quality, where shaders/sky.gdshader shows them instead
# of 713 thousand triangles. Run it with a window after alpine.gd or after a change of the light in scripts/daylight.gd.
# A row for every one of the seven states of the day, already with the haze and the oil of the valley air, and the last one is white
# where there is land. As wide as the horizon is on a screen of 1080 lines.
const WIDTH=6144
# The numbers of the shader: the middle of the picture, its height in pixels and the tangent of the elevation at its top.
const EYE=Vector3(0.,1.6,1.75)
const HEIGHT=444
const TOP=.34
const SLICES=32
const MARGIN=32
const SETTLE=26
const Daylight=preload("res://scripts/daylight.gd")
const LAND="""shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,shadows_disabled;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
    ALPHA=1.;
    ALBEDO=vec3(step(.0000001,textureLod(depth_map,SCREEN_UV,0.).x));
}"""
var views=[]
var out=Image.create(WIDTH,HEIGHT*(Daylight.HOURS.size()+1),false,Image.FORMAT_RGB8)
func _initialize():run.call_deferred()
func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    await process_frame
    farm.process_mode=Node.PROCESS_MODE_DISABLED
    var air=farm.player.eyes.get_node("Valley air")
    var ground=farm.get_node("Valley/Pastures and bridle paths")
    for n in farm.find_children("*","GeometryInstance3D",true,false):
        n.visible=n==ground or str(n.name).begins_with("Far ")
    for n in farm.find_children("*","CanvasLayer",true,false):n.hide()
    farm.sun.shadow_enabled=false
    var env=farm.get_node("Summer").environment
    env.background_mode=Environment.BG_COLOR
    env.glow_enabled=false
    var scale=WIDTH/TAU
    var tall=2*ceili(TOP*scale)
    var step=WIDTH/SLICES
    var quads=[]
    for k in SLICES:
        var view=SubViewport.new()
        view.size=Vector2i(step+2*MARGIN,tall)
        view.use_taa=true
        view.render_target_update_mode=SubViewport.UPDATE_DISABLED
        root.add_child(view)
        var cam=Camera3D.new()
        cam.fov=rad_to_deg(2.*atan(tall*.5/scale))
        cam.near=1.
        cam.far=6500.
        view.add_child(cam)
        var a=(k+.5)*TAU/SLICES
        cam.look_at_from_position(EYE,EYE+Vector3(cos(a),0.,sin(a)))
        var quad=air.duplicate()
        quad.mesh=air.mesh.duplicate()
        quad.mesh.material=air.mesh.material.duplicate()
        # The blur is maskd in parts of the height of the screen.
        quad.mesh.material.set_shader_parameter("blur_radius",1.2*1080./tall)
        # Each slice of a turn has its own layer, or it would draw the quads of all the others.
        quad.layers=1<<(10+k%8)
        cam.cull_mask=1|quad.layers
        cam.add_child(quad)
        quads.append(quad)
        views.append(view)
    for row in Daylight.HOURS.size()+1:
        var last=row==Daylight.HOURS.size()
        if last:
            env.background_color=Color.BLACK
            var mask=ShaderMaterial.new()
            mask.shader=Shader.new()
            mask.shader.code=LAND
            for q in quads:q.material_override=mask
        else:
            var t=Daylight.HOURS[row]
            farm.daylight(t)
            farm.daylight_cycle.local_air.hide()
            RenderingServer.global_shader_parameter_set("farm_cloud",0.)
            env.background_color=farm.daylight_cycle.horizon.sample(t)
            for q in quads:for p in ["air_color","haze","mist_amount"]:
                q.mesh.material.set_shader_parameter(p,air.mesh.material.get_shader_parameter(p))
        for first in range(0,SLICES,8):
            for k in range(first,first+8):
                quads[k].visible=true
                views[k].render_target_update_mode=SubViewport.UPDATE_ALWAYS
            for i in SETTLE:await process_frame
            await RenderingServer.frame_post_draw
            for k in range(first,first+8):
                var img=views[k].get_texture().get_image()
                img.convert(Image.FORMAT_RGB8)
                out.blit_rect(img,Rect2i(MARGIN,0,step,HEIGHT),Vector2i(k*step,row*HEIGHT))
                views[k].render_target_update_mode=SubViewport.UPDATE_DISABLED
                quads[k].visible=false
    var code=out.save_webp("res://art/FarValley.webp",true,.95)
    print("FAR VIEW ",code," ",out.get_size())
    quit(code)
