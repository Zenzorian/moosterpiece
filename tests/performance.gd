extends SceneTree
func _initialize():
    run.call_deferred()
func run():
    var scene=load("res://farm.tscn").instantiate()
    root.add_child(scene)
    # "-- machines" measures the farm with the whole upgrade tree bought.
    if "machines" in OS.get_cmdline_user_args():
        scene.money=100000
        for i in 9:for b in scene.upgrades.BRANCHES:scene.upgrades.buy(b.key)
    scene.get_node("Player").set_physics_process(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    var cam=scene.get_node("Player/Eyes")
    for i in 3:
        if i==1:
            cam.global_position=Vector3(-11.7,1.6,0.)
            cam.look_at(Vector3(-22.,2.,2.))
        if i==2:
            cam.global_position=Vector3(-10.46,1.64,3.22)
            cam.look_at(Vector3(2.3,2.64,-2.76))
        for j in 22:await process_frame
        var t=Time.get_ticks_msec()
        for j in 100:await process_frame
        print("View ",i," FPS ",100000./(Time.get_ticks_msec()-t)," draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    quit()
