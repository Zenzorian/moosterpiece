extends "res://tests/milking_views.gd"
# --resolution 1440x810 -s res://tests/gauge_views.gd -- [folder]
# The pails in the corners in the game itself: washing, milking, a pail in the hand in the yard, the feed in the barn, a dirty and an empty one, and the
# two edges of a wide screen. The pictures go to previews/gauges, or to the folder in it.
var folder="res://previews/gauges/"

func save(label):
    if not label:return
    # The hints and the pails come to rest.
    for i in 75:farm._process(1./60.)
    await super(folder.trim_prefix("res://previews/")+label)

func yard(label,item,at,turn):
    var player=farm.player
    player.position=at
    player.rotation.y=turn
    farm.carry(item)
    for i in 40:
        player.travel(Vector3.FORWARD.rotated(Vector3.UP,turn)*.02,1./60.)
        await physics_frame
        farm._process(1./60.)
        milking.show_state(1./60.)
        milking.hands._process(1./60.)
    await save(label)
    farm.carry(null)

func render():
    for a in OS.get_cmdline_user_args():folder+=a+"/"
    DirAccess.make_dir_recursive_absolute(folder)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.player
    player.set_physics_process(false)
    player.boots.set_process(false)
    player.set_process_unhandled_input(false)
    herd=farm.herd
    milking=farm.milking
    herd.set_process(false)
    await process_frame
    farm.set_process(false)
    farm.daylight(.5)
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 15:herd.advance(.05,false)
    herd.pose(0.)
    for n in [milking,milking.hands,farm.machines]:n.set_process(false)
    farm.machines.show_state(0.)
    farm.money=130
    # The hints are there only while the game has the mouse.
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    farm.set_level(farm.Fill.FRESH)
    milking.pail=6.4
    await yard("YardWater",farm.pail,Vector3(-6.2,.03,4.6),PI-.1)
    await yard("YardMilk",farm.milk_pail,Vector3(-11.6,.03,6.2),PI*.72)
    farm.set_level(farm.Fill.MUDDY)
    await yard("YardMud",farm.pail,Vector3(-6.2,.03,4.6),PI-.1)
    for kind in 3:
        farm.feeding.kind=kind
        farm.feeding.scoops=3-kind
        farm.feeding.show_state()
        await yard("Feed%d"%kind,farm.feeding.pail,Vector3(4.6,.03,-5.6),-PI*.5)
    player.rotation.y=0.
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    farm.moves.finish()
    milking.pail=0.
    milking.dirt[0]=1.
    farm.set_level(farm.Fill.EMPTY)
    await seated("Empty")
    farm.set_level(farm.Fill.FRESH)
    farm.interact(true)
    farm.moves.finish()
    await seated("Washing",0.,true)
    farm.cloud(2./milking.dips)
    milking.dirt[0]=0.
    milking.cloth=0.
    milking.milk[0]=[.25,.75,1.,1.]
    milking.pail=4.5
    await seated("Milking",.7)
    root.size=Vector2i(1440,617)
    await seated("Wide",.7)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    print("Gauge views saved")
    quit()
