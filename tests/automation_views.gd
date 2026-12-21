extends "res://tests/views.gd"

# Machines on the deck by stages, the menu, and the stool carried to the barn corner.
var farm
var herd
var m

func step(n):
    for i in n:
        herd.advance(.05)
        m.advance(.05)

func buy(key,to):
    while farm.upgrades.level[key]<to:if not farm.upgrades.buy(key):return

func shot(cam,label,eye,aim,fov=57):
    herd.pose(herd.clock)
    m.show_state(0.)
    farm.milking._process(0.)
    await view(cam,label,eye,aim,fov)

func render():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    herd=farm.herd
    m=farm.machines
    var cam=farm.player.eyes
    farm.player.set_physics_process(false)
    farm.player.set_process_input(false)
    for n in [herd,farm,m,farm.milking]:n.set_process(false)
    farm.hints.text=""
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    farm.money=100000
    await process_frame
    farm.daylight(.5)
    farm.set_level(farm.Fill.FRESH)
    # Autowasher on the hand slot, slots 2..4 still closed.
    buy("wash",4)
    while herd.at_stool<0:step(1)
    step(25)
    await shot(cam,"AutoWasher",Vector3(-8.73,1.14,-4.62),Vector3(-8.83,.75,-5.88))
    # Slots open: cups by hand, the tray.
    for key in ["wash","milk","collect","swap"]:buy(key,3)
    await shot(cam,"SlotsOpen",Vector3(-4.6,1.61,-1.6),Vector3(-4.6,1.1,-6.),70)
    buy("milk",4)
    buy("collect",4)
    herd.release(0)
    while herd.held.any(func(j):return j<0):step(1)
    farm.set_level(farm.Fill.FRESH)
    step(200)
    farm.set_level(farm.Fill.FRESH)
    step(200)
    for k in [2,3]:for i in 4:m.attach(k,true)
    m.attach(1,true)
    m.attach(1,true)
    farm.milking.pail=0.
    step(120)
    farm.milking.pail=22.
    await shot(cam,"MachineBays",Vector3(-4.2,1.75,-1.4),Vector3(-4.7,1.1,-6.),72)
    await shot(cam,"MilkingCups",Vector3(-6.2,1.1,-4.75),Vector3(-6.35,.72,-5.9),50)
    await shot(cam,"Tray",Vector3(-9.2,1.6,-2.6),Vector3(-10.1,.4,-4.7),60)
    farm.upgrades.toggle()
    await process_frame
    await shot(cam,"MachineMenu",Vector3(-4.2,1.75,-1.4),Vector3(-4.7,1.1,-6.),72)
    farm.upgrades.toggle()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    # Everything automatic.
    for b in farm.upgrades.BRANCHES:buy(b.key,b.stages.size()*3)
    step(12)
    await shot(cam,"FullAutomatic",Vector3(-7.4,1.75,-1.9),Vector3(-5.2,1.1,-6.),70)
    await shot(cam,"MachinesNorth",Vector3(-2.3,2.1,-8.7),Vector3(-5.,1.,-6.3),65)
    # The stool.
    cam.transform=Transform3D(Basis.IDENTITY,Vector3(0.,1.61,0.))
    cam.fov=57
    farm.player.global_position=Vector3(-9.4,.03,-3.5)
    farm.player.rotation.y=-.6
    farm.stow()
    var scene=farm.scene
    scene.set_process(false)
    for a in [["Stool1",.9],["Stool2",1.9],["Stool3",2.6],["Stool4",4.1],["Stool5",6.4],["Stool6",9.1]]:
        while scene.t<a[1]-.001:
            scene.advance(.05)
            step(1)
        herd.pose(herd.clock)
        m.show_state(0.)
        await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://previews/"+a[0]+".png")
    quit()
