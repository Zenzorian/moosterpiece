extends "res://tests/views.gd"
# --resolution 1440x810 --fixed-fps 60 -s res://tests/feeding_views.gd
# The feeding of the herd at noon as the player sees it, the three feeds, the feeder and its cell on the sheet, into previews/feeding.
var farm
var player
var cam

func stage(at,look):
    player.global_position=at
    player.look_at(Vector3(look.x,at.y,look.z))
    var eye=player.eyes.global_position
    player.eyes.rotation.x=atan2(look.y-eye.y,Vector2(look.x-eye.x,look.z-eye.z).length())
    player.sight()
    await frames(40)

func frames(n):
    for i in n:await process_frame

func shot(label):
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://previews/feeding/"+label+".png")

func rest():
    while farm.moves.beat:await process_frame

func render():
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    DirAccess.make_dir_recursive_absolute("res://previews/feeding")
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.player
    cam=player.eyes
    farm.day=2
    var herd=farm.herd
    var f=farm.feeding
    var up=farm.upgrades
    player.set_process_unhandled_input(false)
    for i in 40000:
        if herd.noon:break
        herd.advance(.1)
        for k in 4:if farm.machines.standing(herd.held[k]) and i%20==0:herd.release(k)
    farm.noon_deed="feed"
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    await stage(Vector3(4.2,.03,-4.7),f.STORE)
    await shot("1 Box")
    farm.interact(true)
    await rest()
    await stage(Vector3(4.05,.03,-4.4),f.STORE)
    farm.interact(true)
    await frames(45)
    await shot("2 Scoop")
    await rest()
    await stage(Vector3(3.2,.03,-5.6),Vector3(4.35,.1,-5.5))
    await shot("3 Pail")
    # The next tub, and then a full one with a cow at it.
    var tub=f.tub(7)
    await stage(Vector3(tub.x-.25,.03,-5.75),tub+Vector3.UP*.3)
    farm.interact(true)
    await frames(62)
    await shot("4 Strew")
    await rest()
    player.global_position=Vector3(0.,.03,3.)
    var s=-1
    for i in 3600:
        for j in herd.get_child_count():if herd.phase[j]==herd.STALL and herd.stall[j]>=0 and herd.feed[j]>.9:s=herd.stall[j]
        if s>=0:break
        await process_frame
    print("A cow eats in the stall ",s)
    tub=f.tub(s)
    f.tubs[s]=1.
    await stage(Vector3(tub.x-1.1,.03,-5.75-signf(tub.z+5.75)*.4),tub+Vector3.UP*.6)
    await shot("5 Cow")
    f.scoops=2
    var other=f.tub(5)
    f.tubs.fill(1.)
    farm.money=100000
    for i in 3:
        if i:up.buy(f.SKILLS[i-1])
        await stage(other+Vector3(-.35,.03,-.62),other+Vector3.UP*.25)
        await shot("6 Feed %d"%i)
        await stage(Vector3(4.1,.03,-4.3),f.STORE+Vector3.UP*.1)
        await shot("7 Box %d"%i)
    f.tubs.fill(0.)
    for key in ["warm","feeder"]:up.buy(key)
    await stage(Vector3(3.,.03,-5.75),Vector3(8.,1.75,-5.6))
    await frames(50)
    await shot("8 Feeder")
    await stage(Vector3(4.6,.03,-6.),f.STORE+Vector3.UP*.9)
    await shot("9 Hopper")
    farm.money=1200
    up.toggle()
    up.menu.choose("feeder")
    await frames(200)
    await shot("10 Sheet")
    quit()
