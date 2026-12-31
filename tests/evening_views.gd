extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/evening_views.gd [-- low]
# The evening of evening.gd as the player sees it, two pictures a second in previews/evening. With low on the low quality.
# To watch it with the sound, without pictures: -s res://tests/evening_views.gd -- play
func _initialize():
    run.call_deferred()

func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    farm.herd.set_process(false)
    var low="low" in OS.get_cmdline_user_args()
    if low:farm.daylight_cycle.quality(true)
    var folder="res://previews/evening/"+("low" if low else "high")
    DirAccess.make_dir_recursive_absolute(folder)
    farm.daylight_cycle.phase=1.
    # With a pail in the hand.
    farm.player.global_position=Vector3(-8.,.03,-3.6)
    farm.carry(farm.pail)
    for i in 20:await process_frame
    farm.herd.day_over=true
    farm.herd.set_process(true)
    farm.night()
    var frame=0
    while farm.get_children().any(func(n):return n is CanvasLayer and n.get_script()==preload("res://scripts/evening.gd")):
        if frame%30==0 and not "play" in OS.get_cmdline_user_args():
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_jpg(folder+"/%03d.jpg"%(frame/6),.9)
        await process_frame
        # The letter of the first evening waits for the player, who is there only with play.
        var letter=farm.scene.letter if farm.scene else null
        if letter and not "play" in OS.get_cmdline_user_args():
            if letter.step==letter.ANSWER and letter.t>1.:letter.answer("show")
            elif letter.t>2.5:letter.next()
        frame+=1
    print("Frames: ",frame)
    quit()
