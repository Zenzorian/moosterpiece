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
    await view(cam,"AppleBark",Vector3(-5.12,1.53,1.64),Vector3(-3.99,1.21,2.69),52)
    await view(cam,"Wood",Vector3(-4.54,1.61,1.87),Vector3(-4.1,1.38,2.72),43)
    await view(cam,"OrchardBark",Vector3(-6.78,1.54,-10.87),Vector3(-5.62,1.14,-12.25),57)
    await view(cam,"Trunk",Vector3(-1.01,1.62,-12.67),Vector3(-.29,1.29,-12.21),52)
    await view(cam,"Fork",Vector3(-2.6,1.6,2.87),Vector3(-4.3,1.863,2.6),60)
    await view(cam,"Sunlit",Vector3(-4.87,1.61,4.52),Vector3(-4.15,1.44,2.71),61)
    quit()
