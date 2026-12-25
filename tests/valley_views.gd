extends "res://tests/views.gd"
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
    await view(cam,"WestSlope",Vector3(-25,5.8,1.4),Vector3(-52,6.7,4.4),57)
    await view(cam,"FarTrees",Vector3(-37,10,-3),Vector3(-55,8,-17),59)
    await view(cam,"Hills",Vector3(-27,14,9),Vector3(-55,5,12),62)
    await view(cam,"NorthMeadow",Vector3(-7,7,-21),Vector3(-14,3,-52),61)
    await view(cam,"Profile",Vector3(-8.4,1.32,-2.33),Vector3(-8.06,1.35,-5.9),35)
    await view(cam,"Face",Vector3(-5.58,1.69,-5.06),Vector3(-7.196,1.718,-5.65),38)
    await view(cam,"Crown",Vector3(-5.88,1.52,1.28),Vector3(-4.3,2.87,2.49),68)
    await view(cam,"Border",Vector3(1.28,1.52,4.58),Vector3(4.87,.61,6.29),57)
    await view(cam,"Roses",Vector3(7.12,1.47,4.27),Vector3(7.89,.48,6.42),54)
    quit()
