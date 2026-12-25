extends "res://tests/performance.gd"
# Visual and performance experiments. Settings are applied to this process only.
func photo(label):
    for i in 12:await process_frame
    await RenderingServer.frame_post_draw
    var file="res://previews/daylight/options/"+label+".jpg"
    if root.get_texture().get_image().save_jpg(file,.97)!=OK:push_error(file)

func run():
    DirAccess.make_dir_recursive_absolute("res://previews/daylight/options")
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps=0
    RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.set_process(false)
    farm.player.set_physics_process(false)
    farm.hints.get_parent().hide()
    farm.milking.hands.hide()
    farm.player.boots.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    var cam=farm.player.eyes
    cam.global_position=Vector3(-10.46,1.64,3.22)
    cam.look_at(Vector3(2.3,2.64,-2.76))
    cam.fov=52
    var env=farm.get_node("Summer").environment
    for t in [.5,.9]:
        farm.daylight(t)
        for mode in [Environment.TONE_MAPPER_LINEAR,Environment.TONE_MAPPER_FILMIC,Environment.TONE_MAPPER_ACES,Environment.TONE_MAPPER_AGX]:
            env.tonemap_mode=mode
            await photo("tone%d-%d"%[mode,t*100])
    env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    farm.daylight(0.)
    env.fog_enabled=true
    env.fog_density=.002
    env.fog_height=1.
    env.fog_height_density=.15
    await photo("fog")
    env.fog_enabled=false
    farm.daylight(.50)
    await photo("current")
    await measure("now")
    root.msaa_3d=Viewport.MSAA_2X
    await photo("msaa")
    await measure("MSAA2")
    root.msaa_3d=Viewport.MSAA_DISABLED
    RenderingServer.directional_shadow_atlas_set_size(2048,true)
    await photo("shadows")
    await measure("2048")
    root.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR
    root.scaling_3d_scale=.77
    await photo("both")
    await measure("both")
    RenderingServer.directional_shadow_atlas_set_size(4096,true)
    await photo("fsr")
    await measure("FSR77")
    quit()
