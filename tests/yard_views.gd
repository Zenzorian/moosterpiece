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
    cam.projection=Camera3D.PROJECTION_ORTHOGONAL
    cam.size=25
    await view(cam,"Plan",Vector3(0,33,1.75),Vector3(0,0,1.74),48)
    cam.projection=Camera3D.PROJECTION_PERSPECTIVE
    await view(cam,"Porch",Vector3(.57,1.92,9.91),Vector3(-7,1.42,4.18),68)
    await view(cam,"Yard",Vector3(-11.75,1.61,-3.16),Vector3(-1.72,1.87,.71),61)
    await view(cam,"Stones",Vector3(-7.87,1.63,-2.87),Vector3(-1.39,1.,3.77),64)
    await view(cam,"Homestead",Vector3(-10.46,1.64,3.22),Vector3(2.3,2.64,-2.76),52)
    await view(cam,"Garden",Vector3(-1.71,1.6,4.17),Vector3(4.82,1.8,8.41),61)
    await view(cam,"Pump",Vector3(-7.57,1.61,8.2),Vector3(-5.97,.89,11.38),62)
    await view(cam,"Shed",Vector3(8.5,1.6,-.29),Vector3(2.6,1.62,-1.71),63)
    await view(cam,"Welcome",Vector3(-4.78,1.53,9.43),Vector3(2.71,1.97,9.31),55)
    await view(cam,"South",Vector3(-3.5,1.59,9.79),Vector3(-3.,2.68,17.),61)
    await view(cam,"Platform",Vector3(-1.4,1.66,-4.),Vector3(-8.41,1.39,-4.46),61)
    await view(cam,"Corner",Vector3(1.78,1.67,-2.68),Vector3(-5.2,1.3,3.86),61)
    var bench=scene.player.bench
    await view(cam,"Bench",bench.to_global(Vector3(1.17,1.46,2.17)),bench.to_global(Vector3(-.16,.958,-.09)),52)
    await view(cam,"Apple",Vector3(-10.87,1.63,-.52),Vector3(-3.04,2.14,2.37),62)
    await view(cam,"Bicycle",Vector3(-1.18,1.37,9.88),Vector3(-2.26,.79,12.12),46)
    await view(cam,"Shade",bench.to_global(Vector3(0,1.18,.074)),scene.herd.pasture(3)+Vector3.UP,62)
    await view(cam,"Dairy",Vector3(-12.75,1.56,7.68),Vector3(-16.38,1.05,11.04),42)
    await view(cam,"Hay",Vector3(-1.38,1.61,-1.635),Vector3(2.57,1.21,-3.368),58)
    quit()
