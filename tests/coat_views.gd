extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/coat_views.gd -- before
# Cows of one colour in previews/coats/<name>: from the side, the face, from behind and from the stool, then the herd on the meadow,
# the first cow, which has patches, and the stalls at night. The same places and seconds every time, to compare two versions.
# With names after the folder only those cows: -- try tan black
const COWS={3:"tan",7:"chestnut",1:"black",10:"dun",12:"brown",15:"dark",18:"bay",0:"patches"}
var farm
var cam
var folder
func _initialize():
    run.call_deferred()

func shot(label,eye,aim,fov):
    cam.global_position=eye
    cam.look_at(aim)
    cam.fov=fov
    for i in 9:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(folder+"/"+label+".png")

func run():
    var args=OS.get_cmdline_user_args()
    folder="res://previews/coats/"+("current" if args.is_empty() else args[0].validate_filename())
    DirAccess.make_dir_recursive_absolute(folder)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var herd=farm.herd
    var player=farm.player
    cam=player.eyes
    for n in [herd,farm,farm.milking,farm.machines]:n.set_process(false)
    player.set_physics_process(false)
    player.set_process(false)
    player.set_process_unhandled_input(false)
    for n in [farm.milking.hands,player.boots,farm.hints.get_parent()]:n.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.daylight(.5)
    herd.grow(20)
    herd.pose(0.)
    await shot("meadow",Vector3(-17.,1.87,-8.25),Vector3(-26.,.6,-11.4),52)
    var order=COWS.keys()
    order.sort()
    if args.size()>1:order=order.filter(func(j):return COWS[j] in args)
    for j in order:
        for i in 90000:
            if herd.at_stool==j:break
            herd.advance(.05,herd.at_stool>=0)
        for i in 30:herd.advance(.05,false)
        farm.milking.dirt[j]=0.
        farm.milking.film[j]=0.
        # The pose keeps the hooves of the last call: let it settle.
        for i in 60:herd.pose(i/60.)
        farm.milking.show_state(1./60.)
        print(j," ",COWS[j]," at the stool: ",herd.at_stool)
        await shot(COWS[j]+"-side",Vector3(-8.2,1.75,-2.2),Vector3(-8.2,1.32,-5.9),47)
        await shot(COWS[j]+"-face",Vector3(-5.75,1.95,-4.75),Vector3(-7.05,1.80,-5.85),36)
        if j in [1,3,7]:
            await shot(COWS[j]+"-behind",Vector3(-11.2,1.9,-4.3),Vector3(-9.1,1.25,-5.9),45)
            await shot(COWS[j]+"-stool",player.LEAN,player.UDDER,57)
            farm.milking.dirt[j]=1.
            farm.milking.film[j]=1.
            farm.milking.show_state(1./60.)
            await shot(COWS[j]+"-dirty",player.LEAN,player.UDDER,57)
    if args.size()>1:
        quit()
        return
    farm.daylight(.95)
    await shot("evening",Vector3(-10.4,1.9,-3.2),Vector3(-7.6,1.35,-5.9),55)
    herd.asleep=true
    herd.pose(2.)
    farm.daylight(1.)
    await shot("night",Vector3(9.6,1.7,-5.75),Vector3(2,1.,-5.75),68)
    quit()
