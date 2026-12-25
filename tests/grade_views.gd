extends "res://tests/views.gd"
func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for floating in ["Milking/Hands","Player/Boots"]:farm.get_node(floating).hide()
    var cam=farm.get_node("Player/Eyes")
    farm.get_node("Player").set_physics_process(false)
    farm.get_node("Herd").set_process(false)
    farm.show_hints=false
    farm.get_node("Player").set_process_unhandled_input(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    await process_frame
    await view(cam,"Yard",Vector3(-11.75,1.61,-3.16),Vector3(-1.72,1.87,.71),61)
    await view(cam,"Porch",Vector3(.57,1.92,9.91),Vector3(-7,1.42,4.18),68)
    await view(cam,"Garden",Vector3(-1.71,1.6,4.17),Vector3(4.82,1.8,8.41),61)
    await view(cam,"Meadow",Vector3(-11.4,1.61,0.18),Vector3(-23,2.97,2.72),62)
    await view(cam,"Portrait",Vector3(-5.85,1.72,-4.12),Vector3(-7.38,1.608,-5.66),29)
    await view(cam,"AppleBark",Vector3(-5.12,1.53,1.64),Vector3(-3.99,1.21,2.69),52)
    await view(cam,"House",Vector3(5.91,1.7,9.7),Vector3(1.,1.47,9.68),69)
    var herd=farm.get_node("Herd")
    for i in 2500:herd.advance(.05,false)
    herd.pose(120.)
    await view(cam,"Barn",Vector3(12.09,1.59,-5.75),Vector3(2,1.16,-5.75),68)
    quit()
