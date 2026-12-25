extends "res://tests/views.gd"
var farm
var h
var cam
var hold=0.
var frame=0
func shot(t,label,eye,aim,fov=50):
    while frame<=roundi(t*20):
        hold=hold+.05 if h.at_stool>=0 else 0.
        h.advance(.05,hold>3.)
        if hold>3.:hold=0.
        frame+=1
    h.pose(t)
    await view(cam,"repaired/"+label,eye,aim,fov)
func render():
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://previews/repaired"))
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for floating in ["Milking/Hands","Player/Boots"]:farm.get_node(floating).hide()
    cam=farm.get_node("Player/Eyes")
    farm.player.set_physics_process(false)
    farm.player.set_process_unhandled_input(false)
    h=farm.herd
    h.set_process(false)
    farm.set_process(false)
    farm.hints.text=""
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.daylight(.48)
    await shot(0.,"Water",Vector3(-5.67,.96,10.49),Vector3(-4.97,.17,11.41))
    await shot(0.,"Bike",Vector3(-1.44,.75,10.36),Vector3(-2.28,.47,12.01))
    await shot(0.,"Crate",Vector3(.85,1.47,-4.74),Vector3(2.22,.61,-3.4))
    await shot(0.,"CrateTop",Vector3(1.94,1.96,-3.87),Vector3(2.26,.42,-3.45))
    await shot(0.,"House",Vector3(9.92,.94,6.14),Vector3(9.16,.17,7.46))
    var bench=farm.player.bench
    await shot(0.,"Bench",bench.to_global(Vector3(.64,.91,.79)),bench.to_global(Vector3(.014,.45,.044)))
    await shot(0.,"Bicycle",Vector3(-2.16,.85,9.76),Vector3(-2.16,.594,12.08),37)
    await shot(45.6,"Fence",Vector3(-16.23,1.39,-7.45),Vector3(-14.78,.86,-9.18),49)
    await shot(49.,"Passing",Vector3(-8.27,1.17,-4.46),Vector3(-8.84,.79,-5.78),44)
    await shot(51.8,"Milking",Vector3(-8.27,1.17,-4.46),Vector3(-8.84,.79,-5.78),44)
    await shot(53.8,"Leaving",Vector3(-8.27,1.17,-4.46),Vector3(-8.84,.79,-5.78),44)
    await shot(63.8,"Rail",Vector3(-3.42,1.2,-7.31),Vector3(-2.81,1.04,-6.39),35)
    await shot(94.2,"Stall",Vector3(8.67,1.31,-6.18),Vector3(9.8,1.,-7.5),54)
    await shot(94.2,"Tail",Vector3(10.58,1.27,-8.51),Vector3(9.8,.86,-8.52),65)
    await shot(199.,"Aisle",Vector3(5.2,1.65,-5.11),Vector3(6.22,.95,-6.38),66)
    await shot(203.8,"Road",Vector3(-24.76,1.12,-15.87),Vector3(-24.42,.79,-15.03),53)
    await shot(203.8,"RoadWide",Vector3(-25.54,1.57,-15.79),Vector3(-24.41,1.,-14.94),58)
    await shot(205.,"Slope",Vector3(-23.28,1.64,-14.84),Vector3(-24.84,.99,-14.51),58)
    await shot(335.,"Grazing",Vector3(-17.4,2.62,-8.31),Vector3(-26.44,.79,-11.3),46)
    quit()
