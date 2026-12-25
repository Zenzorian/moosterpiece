extends SceneTree

func _initialize():
    render.call_deferred()

func view(cam,label,eye,aim,fov):
    cam.global_position=eye
    cam.look_at(aim)
    cam.fov=fov
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://previews/"+label+".png")

func render():
    var scene=load("res://farm.tscn").instantiate()
    root.add_child(scene)
    for floating in ["Milking/Hands","Player/Boots"]:scene.get_node(floating).hide()
    var cam=scene.get_node("Player/Eyes")
    scene.get_node("Player").set_physics_process(false)
    scene.get_node("Herd").set_process(false)
    scene.show_hints=false
    scene.get_node("Player").set_process_unhandled_input(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    await process_frame
    # Midday light, the first cow at the stool and the rest queued behind her.
    scene.set_process(false)
    scene.daylight(.5)
    var herd=scene.get_node("Herd")
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 1200:herd.advance(.05,false)
    herd.pose(60.)
    await view(cam,"Arrival",Vector3(-9.33,1.61,-2.07),Vector3(-8.39,1.42,-5.9),57)
    await view(cam,"Door",Vector3(5.88,1.47,-4.74),Vector3(1,0.67,-5.9),54)
    await view(cam,"Lane",Vector3(-10.6,1.6,-3.7),Vector3(-4.0,1.58,-6),55)
    await view(cam,"Meadow",Vector3(-16.4,1.61,0.18),Vector3(-23,2.97,2.72),62)
    await view(cam,"Pasture",Vector3(-19.9,1.62,-5.56),Vector3(-26,2.21,1.5),60)
    await view(cam,"Homestead",Vector3(-10.46,1.64,3.22),Vector3(2.3,2.64,-2.76),52)
    await view(cam,"Garden",Vector3(-1.71,1.6,4.17),Vector3(4.82,1.8,8.41),61)
    await view(cam,"Portrait",Vector3(-5.85,1.72,-4.12),Vector3(-7.38,1.608,-5.66),29)
    await view(cam,"South",Vector3(-3.5,1.59,9.79),Vector3(-3.,2.68,17.),61)
    await view(cam,"Pump",Vector3(-7.57,1.61,8.2),Vector3(-5.97,.89,11.38),62)
    await view(cam,"Orchard",Vector3(-3.14,1.61,-7.55),Vector3(-4.32,2.7,-20.),61)
    await view(cam,"House",Vector3(5.91,1.7,9.7),Vector3(1.,1.47,9.68),69)
    await view(cam,"Seated",scene.get_node("Player").LEAN,scene.get_node("Player").UDDER,57)
    await view(cam,"Deck",Vector3(-7.7,2.58,1.29),Vector3(-4.55,1.13,-5.82),47)
    if herd.has_method("advance"):
        for i in 38:herd.advance(.05,i==0)
        herd.pose(1.9)
        await view(cam,"FieldRamp",Vector3(-11.28,1.34,-2.45),Vector3(-10.44,1.045,-5.9),46)
        for i in 268:herd.advance(.05,false)
        herd.pose(15.3)
        await view(cam,"BarnRamp",Vector3(6.15,1.49,-4.91),Vector3(1.6,.97,-5.9),52)
        for i in 2500:herd.advance(.05,herd.at_stool>=0)
        herd.pose(120.)
        await view(cam,"Field",Vector3(-17.8,1.63,-6.1),Vector3(-8.75,2.,-5.),55)
        await view(cam,"Barn",Vector3(12.04,1.57,-5.75),Vector3(2,1.2,-5.75),68)
    quit()
