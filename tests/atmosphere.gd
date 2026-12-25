extends "res://tests/views.gd"

func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for floating in ["Milking/Hands","Player/Boots"]:farm.get_node(floating).hide()
    var cam=farm.get_node("Player/Eyes")
    farm.get_node("Player").set_physics_process(false)
    farm.get_node("Player").set_process_unhandled_input(false)
    farm.get_node("Herd").set_process(false)
    farm.set_process(false)
    farm.hints.text=""
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.daylight(.45)
    await process_frame
    await view(cam,"BlueSky",Vector3(-16.9,1.64,2.12),Vector3(-27.,5.27,3.2),67)
    await view(cam,"Air",Vector3(-16.94,1.62,-5.8),Vector3(-38.,3.48,-7.),50)
    await view(cam,"OrchardBend",Vector3(15.,3.64,-10.85),Vector3(14.1,0.,-14.85),67)
    await view(cam,"Footpath",Vector3(-5.34,1.64,5.81),Vector3(-2.8,.23,7.05),63)
    await view(cam,"Forest",Vector3(-23.,7.,4.),Vector3(-41.,8.,-6.),51)
    await view(cam,"Ridge",Vector3(-15.1,1.64,10.78),Vector3(-17.,3.12,23.1),55)
    await view(cam,"Cloudscape",Vector3(-16.21,1.61,3.66),Vector3(-26.,11.12,5.),71)
    await view(cam,"Drive",Vector3(17.,5.7,7.1),Vector3(19.,0.,14.),58)
    await view(cam,"SummerLight",Vector3(-10.46,1.64,3.22),Vector3(2.3,3.2,-2.76),57)
    await view(cam,"Hill",Vector3(-10.,8.,-16.),Vector3(3.,9.,-45.),48)
    quit()
