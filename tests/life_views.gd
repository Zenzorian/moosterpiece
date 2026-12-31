extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/life_views.gd -- names
# The slates of the barn in previews/life.
var farm
var cam
func _initialize():
    run.call_deferred()

func shot(label,eye,aim,fov):
    cam.global_position=eye
    cam.look_at(aim)
    cam.fov=fov
    for i in 9:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://previews/life/"+label+".png")

func names():
    var herd=farm.herd
    herd.grow(20)
    for i in 90000:
        herd.advance(.05,herd.at_stool>=0)
        if herd.at_stool!=herd.stall.find(0) and herd.stall.has(0) and herd.timer[herd.stall.find(0)]>4.:break
    for i in 60:herd.pose(herd.clock+i/60.)
    # Beside her, with the hint.
    var player=farm.player
    player.global_position=Vector3(10.35,.03,-6.6)
    player.rotation.y=-.72
    player.eyes.rotation.x=-.02
    player.sight()
    for i in 4:await physics_frame
    farm.hints.text=farm.standing("")
    farm.hints.get_parent().show()
    print(farm.hints.text)
    await shot("name_hint",player.eyes.global_position,player.eyes.global_position-player.eyes.global_basis.z,62)
    farm.hints.get_parent().hide()
    herd.asleep=true
    herd.pose(2.)
    await shot("name_night",Vector3(9.9,1.7,-5.),Vector3(9.,1.4,-8.8),70)

func run():
    DirAccess.make_dir_recursive_absolute("res://previews/life")
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.player
    cam=player.eyes
    for n in [farm.herd,farm,farm.milking,farm.machines]:n.set_process(false)
    player.set_physics_process(false)
    player.set_process(false)
    player.set_process_unhandled_input(false)
    for n in [farm.milking.hands,player.boots,farm.hints.get_parent()]:n.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.daylight(.5)
    await names()
    quit()
