extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/daylight_views.gd -- before
# Cameras are fixed in world space. Wait for the TAA history after each cut.
const SHOTS={
    "Bench":[Vector3(-4.76,1.2,2.506),Vector3(-18,1.68,2.506),57],
    "Yard":[Vector3(-10.46,1.64,3.22),Vector3(2.3,2.64,-2.76),52],
    "Pasture":[Vector3(-17.,1.87,-8.25),Vector3(-21.,.4,-10.4),62],
    "Deck":[Vector3(-9.33,1.61,-2.07),Vector3(-8.39,1.42,-5.9),57],
    "Barn":[Vector3(12.04,1.57,-5.75),Vector3(2,1.2,-5.75),68],
    "Orchard":[Vector3(-6.7,1.68,-14.22),Vector3(.7,1.42,-14.96),58],
    "House":[Vector3(-4.9,1.75,6.4),Vector3(4.85,2.1,9.45),65],
    "Windows":[Vector3(0,1.7,1.1),Vector3(6.4,2.5,7.8),66],
    "Sky":[Vector3(-14.,1.6,3.4),Vector3(-25.,4.15,6.6),65],
}
var farm
var folder
var times=[0.,.5,.9,1.]
func _initialize():
    run.call_deferred()

func shoot(label):
    for t in times:
        farm.daylight(t)
        for i in 9:await process_frame
        await RenderingServer.frame_post_draw
        var path=folder+"/%s-%03d.jpg"%[label,roundi(t*100.)]
        if root.get_texture().get_image().save_jpg(path,.96)!=OK:
            push_error(path)
            quit(1)
            return
    print(label)

func run():
    var args=OS.get_cmdline_user_args()
    folder="res://previews/daylight/"+("current" if args.is_empty() else args[0].validate_filename())
    DirAccess.make_dir_recursive_absolute(folder)
    if "all" in args:times=[0.,.12,.30,.5,.72,.9,1.]
    if "quick" in args:times=[0.,.5,1.]
    farm=load("res://menu.tscn").instantiate()
    root.add_child(farm)
    farm.set_process(false)
    var herd=farm.herd
    herd.set_process(false)
    await process_frame
    await shoot("Menu")
    farm.free()
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.player
    var cam=player.eyes
    herd=farm.herd
    for n in [herd,farm,farm.milking,farm.machines]:n.set_process(false)
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    farm.hints.get_parent().hide()
    farm.milking.hands.hide()
    player.boots.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    while herd.at_stool<0:herd.advance(.05)
    herd.pose(herd.clock)
    farm.machines.show_state(0.)
    farm.milking.show_state(0.)
    for label in SHOTS:
        var v=SHOTS[label]
        cam.global_position=v[0]
        cam.look_at(v[1])
        cam.fov=v[2]
        await shoot(label)
    cam.rotation=Vector3.ZERO
    cam.fov=57
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    farm.moves.finish()
    farm.milking.hands.show()
    farm.milking.dirt[herd.at_stool]=0.
    for i in 120:
        herd.advance(1./60.)
        farm.milking.advance(1./60.)
        farm.milking.show_state(1./60.)
        farm.milking.hands._process(1./60.)
    herd.pose(herd.clock)
    await shoot("Stool")
    farm.free()
    quit()
