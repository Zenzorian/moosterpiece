extends "res://tests/views.gd"

# The machines as they are bought: the basin, the milking machine at the stool, the stations, the tank, and the stool carried to the barn corner.
var farm
var herd
var m

func step(n):
    for i in n:
        # Water and an empty pail, so that the machines never wait.
        farm.set_level(farm.Fill.FRESH)
        farm.milking.pail=0.
        herd.advance(.05)
        m.advance(.05)

func buy(keys):
    for key in keys:
        if farm.upgrades.has(key):continue
        buy(farm.upgrades.needs[key])
        farm.upgrades.buy(key)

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
    for floating in ["Milking/Hands","Player/Boots"]:farm.get_node(floating).hide()
    var cam=farm.player.eyes
    farm.player.set_physics_process(false)
    farm.player.set_process_unhandled_input(false)
    for n in [herd,farm,m,farm.milking]:n.set_process(false)
    farm.hints.text=""
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    farm.money=1000000
    await process_frame
    farm.daylight(.5)
    buy(["basin","dip2","dip1"])
    while herd.at_stool<0:step(1)
    step(25)
    await shot(cam,"Basin",Vector3(-6.6,1.5,-3.4),Vector3(-8.1,.3,-5.2),50)
    buy(["washer","pull","both","steady","rig"])
    await shot(cam,"MilkingMachine",Vector3(-7.4,1.5,-4.1),Vector3(-8.7,.8,-5.6),50)
    buy(["pump1","pump2","bay2","bay3","bay4"])
    step(1150)
    await shot(cam,"MachineBays",Vector3(-1.2,1.9,-2.4),Vector3(-4.6,.9,-5.9),65)
    buy(farm.upgrades.SKILLS)
    step(40)
    await shot(cam,"Pipes",Vector3(-9.9,1.9,-2.6),Vector3(-8.6,.4,-5.6),60)
    await shot(cam,"Tank",Vector3(-14.2,2.1,7.2),Vector3(-16.4,.9,11.),50)
    await shot(cam,"FullAutomatic",Vector3(-7.4,1.75,-1.9),Vector3(-5.2,1.1,-6.),70)
    await shot(cam,"MachinesNorth",Vector3(-2.3,2.1,-8.7),Vector3(-5.,1.,-6.3),65)
    farm.get_node("Milking/Hands").show()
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
