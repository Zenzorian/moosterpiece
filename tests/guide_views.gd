extends "res://tests/milking_views.gd"
# --resolution 1440x810 -s res://tests/guide_views.gd -- [film] [Near Bed Cloth ...]
# The arrow over the next thing, scripts/guide.gd: near by, across the yard, in the morning and in the evening. The pictures go to
# previews/guide, film gives the near one as it goes up and down, cut to its middle.
# Names take only those.
const FOLDER="res://previews/guide/"

func wanted(label):
    var names=Array(OS.get_cmdline_user_args()).filter(func(a):return a!="film")
    return names.is_empty() or label in names

func sheets():
    farm.hints.due=farm.guide.wants()
    farm.hints.text=farm.sitting(farm.interact(false)) if farm.player.seated else farm.guide.says(farm.standing(farm.interact(false)))

func look(label,item,at,to,hour):
    if not wanted(label):return
    var player=farm.player
    farm.daylight(hour)
    player.position=at
    player.rotation.y=atan2(at.x-to.x,at.z-to.z)
    player.eyes.rotation.x=atan2(to.y-at.y-1.5,Vector2(to.x-at.x,to.z-at.z).length())
    player.sight()
    if item:farm.carry(item)
    for i in 60:
        player.travel(Vector3.FORWARD.rotated(Vector3.UP,player.rotation.y)*.02,1./60.)
        await physics_frame
        farm._process(1./60.)
        milking.show_state(1./60.)
        milking.hands._process(1./60.)
    # The game shows its hints only while it has the mouse, which stays with whoever works at this computer.
    sheets()
    await save("guide/"+label)
    if label=="Near" and "film" in OS.get_cmdline_user_args():
        for i in 16:
            await process_frame
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().get_region(Rect2i(400,150,640,500)).save_png(FOLDER+"film%02d.png"%i)
            farm._process(farm.guide.BEAT/16.)
            sheets()
    if item:farm.carry(null)

func render():
    DirAccess.make_dir_recursive_absolute(FOLDER)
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
    while herd.at_stool<0:herd.advance(.05,false)
    herd.pose(0.)
    for n in [milking,milking.hands,farm.machines]:n.set_process(false)
    farm.machines.show_state(0.)
    var near=Vector3(-7.8,.3,-5.)
    var trough=Vector3(-5.05,.5,11.5)
    var F=farm.Fill
    await look("Near",null,Vector3(-7.4,.03,-1.9),near,.1)
    await look("Evening",null,Vector3(-6.2,.03,.5),near,.93)
    await look("Trough",farm.pail,Vector3(-7.4,.03,-2.6),trough,.1)
    await look("TroughNear",farm.pail,Vector3(-5.4,.03,9.6),trough,.5)
    farm.set_level(F.FRESH)
    await look("Back",farm.pail,Vector3(-7.1,.03,-2.4),near,.3)
    await look("Stool",null,Vector3(-7.4,.03,-2.4),near,.3)
    farm.set_level(F.MUDDY)
    await look("Bed",farm.pail,Vector3(-4.5,.03,1.5),Vector3(1.25,.5,8.1),.5)
    await look("BedNear",farm.pail,Vector3(.1,.03,8.1),Vector3(1.25,.3,8.1),.9)
    farm.set_level(F.FRESH)
    milking.pail=milking.capacity
    await look("Milk",null,Vector3(-7.9,.03,-2.6),Vector3(-8.8,.3,-5.),.7)
    await look("Tank",farm.milk_pail,Vector3(-10.,.03,1.5),farm.machines.HOPPER,.7)
    await look("TankNear",farm.milk_pail,farm.machines.HOPPER*Vector3(1.,0.,1.)+Vector3(.9,.03,-1.1),farm.machines.HOPPER,.93)
    # On the stool: the cloth is dry, the water is muddy, the milk pail is full.
    player.position=Vector3(-7.9,.03,-3.8)
    player.toggle_seat()
    farm.moves.finish()
    for shot in [["Cloth",F.FRESH,0.],["Muddy",F.MUDDY,0.],["Full",F.FRESH,milking.capacity]]:
        farm.set_level(shot[1])
        milking.pail=shot[2]
        if shot[0]=="Full":milking.dirt[herd.at_stool]=0.
        for i in 90:
            await physics_frame
            herd.advance(1./60.,false)
            farm._process(1./60.)
            milking.show_state(1./60.)
            milking.hands._process(1./60.)
        sheets()
        await save("guide/"+shot[0])
    print("Guide views saved")
    quit()
