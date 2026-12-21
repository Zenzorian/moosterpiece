extends "res://tests/views.gd"
func render():
    var scene=load("res://farm.tscn").instantiate()
    root.add_child(scene)
    var cam=scene.get_node("Player/Eyes")
    scene.get_node("Player").set_physics_process(false)
    scene.get_node("Herd").set_process(false)
    scene.show_hints=false
    scene.get_node("Player").set_process_input(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    await process_frame
    cam.projection=Camera3D.PROJECTION_ORTHOGONAL
    cam.size=18
    await view(cam,"Plan",Vector3(0,28,-.75),Vector3(0,0,-.76),48)
    cam.projection=Camera3D.PROJECTION_PERSPECTIVE
    await view(cam,"Porch",Vector3(.57,1.92,4.91),Vector3(-7,1.42,-.82),68)
    await view(cam,"Yard",Vector3(-11.75,1.61,-3.16),Vector3(-1.72,1.87,.71),61)
    await view(cam,"Stones",Vector3(-7.87,1.63,-2.87),Vector3(-1.39,1.,3.77),64)
    await view(cam,"Homestead",Vector3(-10.46,1.64,3.22),Vector3(2.3,2.64,-2.76),52)
    await view(cam,"Garden",Vector3(-1.71,1.6,-.83),Vector3(4.82,1.8,3.41),61)
    await view(cam,"Pump",Vector3(-5.54,1.61,2.02),Vector3(-9.94,1.29,6.07),62)
    await view(cam,"Shed",Vector3(8.5,1.6,-.29),Vector3(2.6,1.62,-1.71),63)
    await view(cam,"Welcome",Vector3(-4.78,1.53,4.43),Vector3(2.71,1.97,4.31),55)
    await view(cam,"South",Vector3(-3.5,1.59,4.79),Vector3(-3.,2.68,17.),61)
    await view(cam,"Platform",Vector3(-1.4,1.66,-4.),Vector3(-8.41,1.39,-4.46),61)
    await view(cam,"Corner",Vector3(1.78,1.67,-2.68),Vector3(-5.2,1.3,3.86),61)
    await view(cam,"Bench",Vector3(-2.98,1.46,5.54),Vector3(-4.32,.958,3.28),52)
    await view(cam,"Apple",Vector3(-10.87,1.63,-.52),Vector3(-3.04,2.14,2.37),62)
    await view(cam,"Bicycle",Vector3(-1.18,1.37,4.88),Vector3(-2.26,.79,7.12),46)
    await view(cam,"Shade",Vector3(-4.154,1.18,3.44),Vector3(-1.08,.89,9.84),62)
    await view(cam,"Dairy",Vector3(-7.75,1.56,2.68),Vector3(-11.38,1.05,6.04),42)
    await view(cam,"Hay",Vector3(-1.38,1.61,-1.635),Vector3(2.57,1.21,-3.368),58)
    quit()
