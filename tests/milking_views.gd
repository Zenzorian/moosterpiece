extends SceneTree

# Seated shots of the udder: dirty, half washed, full, both pairs being milked and empty, and the milk pail.
var farm
var herd
var milking
func _initialize():
    render.call_deferred()

func shot(cam,label,eye,aim,fov=57):
    cam.global_position=eye
    cam.look_at(aim)
    cam.fov=fov
    await save(label)

# The hand of the fuller teat is part way through a stroke.
func seated(label,stroke=0.,washing=false):
    milking.release()
    milking.hold(0.)
    for i in 90:
        herd.advance(1./60.,false)
        milking.grasp=[0.,0.]
        if stroke>0.:milking.grasp[milking.active]=1.
        milking.advance(1./60.)
        if i>=90-roundi(stroke*28.):milking.hold(1./60.)
        milking.show_state(1./60.)
        milking.down=washing
        milking.hands._process(1./60.)
    farm._process(0.)
    await save(label)

func save(label):
    for i in 3:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://previews/"+label+".png")

func render():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.get_node("Player")
    player.set_physics_process(false)
    player.set_process_input(false)
    farm.get_node("Herd").set_process(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    var cam=farm.get_node("Player/Eyes")
    milking=farm.milking
    await process_frame
    # Cows start on the meadow: bring the first one to the stool.
    herd=farm.get_node("Herd")
    farm.set_process(false)
    farm.daylight(.5)
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 15:herd.advance(.05,false)
    herd.pose(0.)
    # The view of the seated player. The state is advanced by hand, half a second for each shot.
    for n in [milking,milking.hands,farm.machines]:n.set_process(false)
    farm.machines.show_state(0.)
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    farm.moves.finish()
    milking.dirt[0]=1.
    await seated("MilkingDirty")
    # The hind quarter is washed from the top half way down.
    farm.set_level(farm.Fill.FRESH)
    farm.interact(true)
    farm.moves.finish()
    milking.advance(milking.SOAK)
    milking.work(Vector2(.1,0.))
    milking.lead=Vector2(-.74,.70)
    for k in 60:
        milking.down=true
        milking.work(Vector2(12 if k/10%2==0 else -12,1.4))
        milking.show_state(1./60.)
    await seated("MilkingWashing",0.,true)
    milking.dirt[0]=0.
    await seated("MilkingFull")
    milking.milk[0]=[.25,1.,1.25,1.25]
    milking.pail=3.
    await seated("MilkingHalf",.7)
    milking.milk[0]=[0.,0.,.75,1.1]
    await seated("MilkingFar",.7)
    milking.milk[0]=[0.,0.,0.,0.]
    await seated("MilkingEmpty")
    await shot(cam,"MilkPail",Vector3(-9.6,1.4,-4.6),Vector3(-8.92,.6,-5.92),50)
    quit()
