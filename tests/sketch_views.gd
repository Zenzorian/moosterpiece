extends SceneTree
# --resolution 1440x810 -s res://tests/sketch_views.gd [-- again|house]
# The trial of the painter: what she sees, the sketch half done and done, the same view painted at four stages of her skill.
# The pictures go to previews/sketch. With again it takes the frames of the last run instead of loading the farm,
# with house it only hangs the paintings of the last run in the house.
const Picture=preload("res://scripts/picture.gd")
const FOLDER="res://previews/sketch/"
# Eyes of a girl who sits on the grass.
const SHOTS={
    "Deck":[Vector3(-11.6,1.05,-1.9),Vector3(-7.6,1.5,-6.4)],
    "Yard":[Vector3(-9.6,1.05,3.6),Vector3(2.3,2.6,-2.9)],
    "Pasture":[Vector3(-19.9,1.1,-5.56),Vector3(-26.,1.7,1.5)],
}
# How well she paints and how many paints she has.
const STAGES=[[0.,0],[.33,1],[.66,3],[1.,4],[1.,0]]
func _initialize():
    run.call_deferred()

func save(picture,label):
    picture.sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    picture.sheet.get_texture().get_image().save_png(FOLDER+label+".png")

func run():
    # A window behind others does not draw, and whoever waits for its frame would wait for good.
    process_frame.connect(func():if not DisplayServer.window_can_draw():RenderingServer.force_draw(false))
    DirAccess.make_dir_recursive_absolute(FOLDER)
    if "house" in OS.get_cmdline_user_args():
        await house(await noon())
        quit()
        return
    var picture=Picture.new()
    root.add_child(picture)
    var again="again" in OS.get_cmdline_user_args()
    var farm
    if not again:farm=await noon()
    for label in SHOTS:
        if again:
            for k in ["frame","lines"]:picture.set(k,Image.load_from_file(ProjectSettings.globalize_path(FOLDER+label+"-"+k+".png")))
            picture.begin()
        else:
            farm.player.eyes.look_at_from_position(SHOTS[label][0],SHOTS[label][1])
            for i in 9:await process_frame
            # The longest frame while it is taken, the first one also builds the shaders.
            var worst=0
            var last=Time.get_ticks_usec()
            var done=[false]
            var watch=func():
                await picture.capture(farm.player.eyes)
                done[0]=true
            watch.call()
            while not done[0]:
                await process_frame
                worst=maxi(worst,Time.get_ticks_usec()-last)
                last=Time.get_ticks_usec()
            print("%s: the longest frame of the capture %.1f ms"%[label,worst/1000.])
            for k in ["frame","lines"]:picture.get(k).save_png(FOLDER+label+"-"+k+".png")
        await RenderingServer.frame_post_draw
        picture.study.get_texture().get_image().save_png(FOLDER+label+"-study.png")
        picture.brush.hide()
        picture.hand(1.,0)
        # Half way: down the left side in sweeps, the middle more than once.
        picture.clear()
        picture.pencil.material.set_shader_parameter("opened",picture.opened)
        for sweep in [[.02,.62,7],[.18,.55,8],[.22,.46,9]]:
            var last=Vector2(sweep[0],.05)
            for k in sweep[2]:
                var next=Vector2(sweep[1-k%2],lerpf(.05,.95,(k+1.)/sweep[2]))
                if k%2==0:next.x+=.09*sin(k*2.1+sweep[2])
                picture.rub(last,next)
                last=next
        await save(picture,label+"-half")
        picture.pencil.material.set_shader_parameter("opened",null)
        await save(picture,label+"-sketch")
        picture.brush.show()
        picture.brush.material.set_shader_parameter("opened",null)
        for s in STAGES:
            picture.hand(s[0],s[1])
            await save(picture,label+"-paint-%d-%d"%[s[0]*100,s[1]])
    quit()

# The four stages on the south wall of her room, by day and in the evening.
func house(farm):
    var gallery=preload("res://scripts/gallery.gd").new()
    farm.add_child(gallery)
    for i in 4:
        var img=Image.load_from_file(ProjectSettings.globalize_path(FOLDER+"%s-paint-%d-%d.png"%[["Yard","Deck","Pasture","Deck"][i],STAGES[i][0]*100,STAGES[i][1]]))
        img.resize(768,512,Image.INTERPOLATE_LANCZOS)
        img.generate_mipmaps()
        gallery.hang(ImageTexture.create_from_image(img),Vector3(9.55-i*.66,1.62,10.04),Vector3.FORWARD)
    for v in [["Wall",Vector3(8.35,1.6,8.2),Vector3(8.45,1.45,10.04),57],["Near",Vector3(8.4,1.62,9.35),Vector3(8.23,1.6,10.04),50]]:
        farm.player.eyes.look_at_from_position(v[1],v[2])
        farm.player.eyes.fov=v[3]
        for t in [.5,1.]:
            farm.daylight(t)
            for i in 12:await process_frame
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(FOLDER+v[0]+("-day" if t<1. else "-evening")+".png")

func noon():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var herd=farm.herd
    for n in [herd,farm,farm.milking,farm.machines]:n.set_process(false)
    farm.player.set_physics_process(false)
    farm.player.set_process_unhandled_input(false)
    farm.hints.get_parent().hide()
    farm.milking.hands.hide()
    farm.player.boots.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    while herd.at_stool<0:herd.advance(.05)
    for i in 1200:herd.advance(.05,false)
    herd.pose(herd.clock)
    farm.machines.show_state(0.)
    farm.milking.show_state(0.)
    farm.daylight(.5)
    return farm
