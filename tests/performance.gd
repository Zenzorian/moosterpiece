extends SceneTree
# Milliseconds of a frame without vertical sync: the graphics card, the scripts and the whole frame, medians of FRAMES.
# "-- machines" measures the farm with the whole upgrade tree bought, "-- menu" the opening view.
const FRAMES=240
func _initialize():
    run.call_deferred()
func middle(list):
    list.sort()
    return list[list.size()/2]
func measure(label):
    var id=root.get_viewport_rid()
    for j in 40:await process_frame
    var gpu=[]
    var scripts=[]
    var whole=[]
    # From the start of a frame to the start of its drawing.
    var began=[Time.get_ticks_usec()]
    var begin=func():
        whole.append((Time.get_ticks_usec()-began[0])/1e3)
        began[0]=Time.get_ticks_usec()
    var drawn=func():scripts.append((Time.get_ticks_usec()-began[0])/1e3)
    process_frame.connect(begin)
    RenderingServer.frame_pre_draw.connect(drawn)
    for j in FRAMES:
        await process_frame
        gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
    process_frame.disconnect(begin)
    RenderingServer.frame_pre_draw.disconnect(drawn)
    print("%-6s  GPU %.2f ms  scripts %.2f ms  frame %.2f ms  draw calls %d  triangles %.2f M"%[label,middle(gpu),middle(scripts),middle(whole),
        Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1e6])
func run():
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps=0
    RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
    var menu="menu" in OS.get_cmdline_user_args()
    var t=Time.get_ticks_msec()
    var scene=load("res://menu.tscn" if menu else "res://farm.tscn").instantiate()
    root.add_child(scene)
    await RenderingServer.frame_post_draw
    print("Loaded in ",Time.get_ticks_msec()-t," ms, ",root.size)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if menu:
        await measure("menu")
        quit()
        return
    if "machines" in OS.get_cmdline_user_args():
        scene.money=100000
        scene.story.opened=4
        for i in 3:for key in scene.upgrades.SKILLS:scene.upgrades.buy(key)
    print("Cows ",scene.herd.get_child_count())
    var player=scene.player
    player.set_physics_process(false)
    var cam=player.eyes
    await measure("deck")
    cam.global_position=Vector3(-11.7,1.6,0.)
    cam.look_at(Vector3(-22.,2.,2.))
    await measure("meadow")
    cam.global_position=Vector3(-10.46,1.64,3.22)
    cam.look_at(Vector3(2.3,2.64,-2.76))
    await measure("yard")
    # The player on the stool, a cow before her and the others queued.
    for i in 6000:
        if scene.herd.at_stool>=0:break
        scene.herd.advance(.05,false)
    for i in 1200:scene.herd.advance(.05,false)
    player.global_position=player.seat.global_position+Vector3(0.,0.,.6)
    player.toggle_seat()
    scene.moves.finish()
    await measure("stool")
    quit()
