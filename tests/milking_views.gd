extends SceneTree

# Seated shots of the udder: dirty, half washed, half milked with a stretched teat, and the milk pail.
func _initialize():
    render.call_deferred()

func shot(cam,label,eye,aim,fov=57):
    cam.global_position=eye
    cam.look_at(aim)
    cam.fov=fov
    for i in 3:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://previews/"+label+".png")

func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.get_node("Player").set_physics_process(false)
    farm.get_node("Player").set_process_input(false)
    farm.get_node("Herd").set_process(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    var cam=farm.get_node("Player/Eyes")
    var milking=farm.milking
    await process_frame
    # Cows start on the meadow: bring the first one to the stool.
    var herd=farm.get_node("Herd")
    farm.set_process(false)
    farm.daylight(.5)
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 15:herd.advance(.05,false)
    herd.pose(0.)
    var eye=Vector3(-8.73,1.14,-4.62)
    var aim=Vector3(-8.83,.75,-5.88)
    milking.dirt[0]=1.
    await shot(cam,"MilkingDirty",eye,aim,40)
    milking.dirt[0]=.45
    await shot(cam,"MilkingWashing",eye,aim,40)
    milking.dirt[0]=0.
    milking.milk[0]=[.25,1.,1.25,1.25]
    milking.pull[0]=1.
    milking.pail=3.
    await shot(cam,"MilkingHalf",eye,aim,40)
    milking.pull[0]=0.
    milking.milk[0]=[0.,0.,0.,0.]
    await shot(cam,"MilkingEmpty",eye,aim,40)
    await shot(cam,"MilkPail",Vector3(-9.6,1.4,-4.6),Vector3(-8.92,.6,-5.92),50)
    quit()
