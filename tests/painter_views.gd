extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/painter_views.gd [-- low|wall]
# The painter's day as the player sees it, in previews/painter: she sits down in the yard, takes a view, draws it, paints it at the desk,
# and in the morning it hangs on the wall. low is the low quality, wall hangs up a whole summer.
const Evening=preload("res://scripts/evening.gd")
const FOLDER="res://previews/painter/"
var farm
var player

func _initialize():
    run.call_deferred()

func shot(label):
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(FOLDER+label+".png")

func frames(n):
    for i in n:await process_frame

func run():
    # A window behind others does not draw, and whoever waits for its frame would wait for good.
    process_frame.connect(func():if not DisplayServer.window_can_draw():RenderingServer.force_draw(false))
    DirAccess.make_dir_recursive_absolute(FOLDER)
    var only=OS.get_cmdline_user_args()
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.player
    var herd=farm.herd
    herd.set_process(false)
    while herd.at_stool<0:herd.advance(.05)
    for i in 900:herd.advance(.05,false)
    herd.pose(herd.clock)
    farm.day=maxi(farm.day,2)
    # No letters on the desk, tests/story_views.gd has them.
    farm.story.letters=5
    farm.story.choices.school="farm"
    herd.noon=true
    farm.noon_deed="sketch"
    farm.daylight(.5)
    farm.daylight_cycle.phase=.5
    if "low" in only:farm.daylight_cycle.quality(0)
    player.set_physics_process(false)
    await frames(3)
    await farm.painter.warm()
    if "wall" in only:return await wall()
    player.global_position=Vector3(-9.6,.03,3.6)
    player.rotation.y=atan2(-11.9,6.5)
    player.sight()
    await frames(20)
    print("offer: ",farm.interact(true))
    var scene=farm.scene
    scene.set_process_unhandled_input(false)
    await frames(45)
    await shot("1-down")
    while farm.moves.busy():await process_frame
    await frames(5)
    await shot("2-look")
    # The longest frame from the press to the first stroke, with the vertical blank off.
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    await frames(30)
    var usual=0.
    var worst=0.
    var last=Time.get_ticks_usec()
    for i in 30:
        await process_frame
        usual=maxf(usual,Time.get_ticks_usec()-last)
        last=Time.get_ticks_usec()
    scene.take()
    while not scene.ready_to_draw():
        await process_frame
        worst=maxf(worst,Time.get_ticks_usec()-last)
        last=Time.get_ticks_usec()
    print("the longest frame: before %.1f ms, while the view is taken %.1f ms"%[usual/1000.,worst/1000.])
    await frames(10)
    await shot("3-sheet")
    # Sweeps of a hand, about as fast as a real one.
    scene.set_process(false)
    last=Time.get_ticks_usec()
    worst=0.
    for k in 260:
        var a=k*.21
        scene.move(Vector2(sin(a)*330.,cos(a*1.3)*26.+(4. if k%60<30 else -3.)),true)
        scene.advance(1./60.,true)
        await process_frame
        worst=maxf(worst,Time.get_ticks_usec()-last)
        if k==60:await shot("4-lines")
        last=Time.get_ticks_usec()
    print("the longest frame while she draws %.1f ms"%(worst/1000.))
    await shot("5-sketch")
    scene.set_process(true)
    farm.show_hints=true
    scene.leave()
    while farm.scene:await process_frame
    print("sketch: ",farm.painter.sketch.name," deed ",farm.noon_deed," again: '",farm.interact(false),"'")
    var start=Time.get_ticks_usec()
    farm.painter.settle()
    print("packed %.0f KB, waited %.1f ms"%[farm.painter.pending.values()[0].size()/1024.,(Time.get_ticks_usec()-start)/1000.])
    # As if the game had been left: the sketch comes back from its file.
    farm.painter.close_sheet()
    # The evening, straight to the desk.
    herd.day_over=true
    farm.night()
    var evening=farm.get_child(-1)
    evening.set_process(false)
    while evening.step!=Evening.DESK:
        evening.advance(.25)
        await process_frame
    worst=0.
    for t in [2.,4.2,6.6,9.4,13.,14.2]:
        last=Time.get_ticks_usec()
        while evening.t<t:
            evening.advance(1./60.)
            await process_frame
            worst=maxf(worst,Time.get_ticks_usec()-last)
            last=Time.get_ticks_usec()
        await shot("6-desk-%02d"%int(t*10.))
    print("the longest frame at the desk %.1f ms"%(worst/1000.))
    while evening.step!=Evening.MORNING:
        evening.advance(1./60.)
        await process_frame
    print("works: ",farm.painter.works.map(func(w):return w.keys())," on the wall ",farm.painter.gallery.hung.keys()," KB ",farm.painter.pending.values().map(func(b):return b.size()/1024))
    evening.advance(3.)
    evening.advance(3.)
    farm.daylight(.1)
    player.eyes.look_at_from_position(Vector3(9.9,1.62,8.4),Vector3(10.6,1.6,10.04))
    farm.milking.hands.hide()
    player.boots.hide()
    await frames(10)
    await shot("7-wall")
    quit()

# A whole summer on the wall: fourteen views, each painted a little better than the one before, a new paint with every third.
const VIEWS=[[Vector3(-11.6,.8,-1.9),Vector3(-7.6,1.3,-6.4)],[Vector3(-9.6,.8,3.6),Vector3(2.3,2.6,-2.9)],[Vector3(-3.,.8,9.),Vector3(-6.,.8,12.)],[Vector3(-13.,.8,7.),Vector3(-16.5,1.2,11.5)],
    [Vector3(-14.,.8,2.),Vector3(2.,2.5,-5.)],[Vector3(-1.,.8,5.5),Vector3(8.,2.,8.)],[Vector3(-16.,.8,-3.),Vector3(-22.,1.2,-5.)]]
func wall():
    var painter=farm.painter
    farm.milking.hands.hide()
    player.boots.hide()
    farm.hints.get_parent().hide()
    var from=[Vector3(8.0,1.62,7.75),Vector3(9.0,1.45,10.04)]
    RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
    for full in 2:
        if full:for i in 14:
            painter.open_sheet()
            player.eyes.look_at_from_position(VIEWS[i%7][0],VIEWS[i%7][1])
            await frames(3)
            await painter.picture.capture(player.eyes,painter.OWN)
            painter.picture.open.fill(255)
            painter.picture.show_map(painter.picture.opened,painter.picture.open)
            painter.picture.brush.show()
            painter.picture.hand(i/13.,mini(4,(i+1)/3))
            painter.gallery.show_work(i,await painter.picture.finished())
        painter.close_sheet()
        player.eyes.look_at_from_position(from[0],from[1])
        await frames(40)
        var ms=0.
        for i in 60:
            await process_frame
            ms+=RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())/60.
        print("%s pictures: %.2f ms of the video card"%[["no","14"][full],ms])
    await shot("8-summer")
    player.eyes.look_at_from_position(Vector3(8.6,1.62,8.6),Vector3(8.6,1.6,10.04))
    await frames(10)
    await shot("9-near")
    quit()
