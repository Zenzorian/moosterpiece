extends SceneTree
# Run at 1920x1080 with the project's Forward+ renderer. Let TAA settle after each cut.
var farm

func _initialize():
    shoot.call_deferred()

func photo(label,eye,aim,fov):
    var cam=farm.player.eyes
    cam.global_position=eye
    cam.look_at(aim)
    cam.fov=fov
    for i in 16:await RenderingServer.frame_post_draw
    var picture=root.get_texture().get_image()
    var error=picture.save_webp("res://art/menu/"+label+".webp",true,.96)
    if error!=OK:
        push_error("Could not save "+label)
        quit(1)

func shoot():
    root.content_scale_size=Vector2i(1920,1080)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.player.set_physics_process(false)
    farm.player.set_process_input(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    for part in ["Milking/Hands","Player/Boots"]:farm.get_node(part).hide()
    for n in [farm,farm.herd]:n.set_process(false)
    farm.hints.get_parent().hide()
    farm.daylight(.08)
    farm.herd.pose(3.)
    await photo("Pasture",Vector3(-17.7,1.48,-8.65),Vector3(-21.,1.55,-10.4),58)
    farm.daylight(.46)
    var herd=farm.herd
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 1200:herd.advance(.05,false)
    herd.pose(60.)
    # Leave the lane clear behind the menu column.
    for cow in herd.get_children():cow.visible=cow.get_index()==herd.at_stool
    await photo("Portrait",Vector3(-5.85,1.72,-4.12),Vector3(-7.74,1.67,-5.39),33)
    for cow in herd.get_children():cow.show()
    await photo("Barn",Vector3(-10.46,1.64,3.22),Vector3(2.3,2.64,-2.76),52)
    await photo("Meadow",Vector3(-19.9,1.62,-5.56),Vector3(-26,2.9,1.5),60)
    farm.daylight(.73)
    await photo("Garden",Vector3(-1.71,1.6,4.17),Vector3(4.82,2.5,6.1),60)
    quit()
