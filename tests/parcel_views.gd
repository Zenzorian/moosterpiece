extends "res://tests/views.gd"
func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for floating in ["Milking/Hands","Player/Boots"]:farm.get_node(floating).hide()
    var cam=farm.get_node("Player/Eyes")
    farm.get_node("Player").set_physics_process(false)
    farm.get_node("Player").set_process_unhandled_input(false)
    var herd=farm.get_node("Herd")
    herd.set_process(false)
    farm.set_process(false)
    farm.hints.text=""
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.daylight(.44)
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 1200:herd.advance(.05,false)
    herd.pose(60.)
    await process_frame
    cam.projection=Camera3D.PROJECTION_ORTHOGONAL
    cam.size=34.
    await view(cam,"Plot",Vector3(0,38,-1.66),Vector3(0,0,-1.661),48)
    cam.projection=Camera3D.PROJECTION_PERSPECTIVE
    await view(cam,"Farm",Vector3(-28,22,12.1),Vector3(-1.8,0.,2.88),57)
    await view(cam,"Village",Vector3(-16.24,1.65,-3.74),Vector3(2.99,2.19,2.54),55)
    await view(cam,"Water",Vector3(-8.94,1.63,8.58),Vector3(-5.95,.84,11.66),59)
    await view(cam,"WaterLine",Vector3(-5.79,1.61,8.33),Vector3(-5.84,.85,11.48),58)
    await view(cam,"NewPorch",Vector3(.48,1.92,9.63),Vector3(-6.9,1.35,4.53),65)
    await view(cam,"NewGarden",Vector3(-2.99,1.61,3.24),Vector3(3.68,2.04,8.53),57)
    await view(cam,"Tank",Vector3(-10.,1.62,7.43),Vector3(-16.,1.27,11.09),55)
    await view(cam,"BlueSky",Vector3(-16.9,1.64,2.12),Vector3(-27.,5.27,3.2),67)
    await view(cam,"OrchardTurn",Vector3(14.65,4.85,-16.64),Vector3(14.8,0.,-6.16),61)
    await view(cam,"RightSide",Vector3(16.29,1.63,5.08),Vector3(13.65,1.77,-4.11),54)
    quit()
