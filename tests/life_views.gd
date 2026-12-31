extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/life_views.gd -- names
# The hint that names a cow and the barn from inside, with -- cat the grey cat as the player on the stool sees him, with -- beds the flowers, in previews/life.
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
    # In the barn beside her, with the hint.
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
    # On the meadow at the neck of the fifth cow.
    var cow=herd.get_child(4)
    for i in 90000:
        if herd.phase[4]==herd.MEADOW and herd.course[4]==Vector2.ZERO:break
        herd.advance(.05,herd.at_stool>=0)
    for i in 60:herd.pose(herd.clock+i/60.)
    player.global_position=cow.to_global(Vector3(.75,0.,1.1))
    player.global_position.y=herd.ground(player.global_position)+.03
    var way=cow.to_global(Vector3(1.3,0.,0.))-player.global_position
    player.rotation.y=atan2(-way.x,-way.z)
    player.eyes.rotation.x=-.2
    player.sight()
    for i in 4:await physics_frame
    farm.hints.text=farm.standing("")
    farm.hints.get_parent().show()
    print(farm.hints.text)
    await shot("name_meadow",player.eyes.global_position,player.eyes.global_position-player.eyes.global_basis.z,62)
    farm.hints.get_parent().hide()
    # Both walls of the barn, with the cows and with nobody.
    for full in [true,false]:
        for c in herd.get_children():c.visible=full
        await shot("barn_north_"+("cows" if full else "empty"),Vector3(11.6,1.7,-4.6),Vector3(7.,1.3,-8.6),72)
        await shot("barn_south_"+("cows" if full else "empty"),Vector3(11.6,1.7,-6.9),Vector3(7.,1.3,-2.9),72)
        await shot("barn_middle_"+("cows" if full else "empty"),Vector3(7.5,1.7,-7.4),Vector3(7.5,1.6,-2.6),72)

# The clip, its second and the turn of the look from the udder: right and down, radians.
const POSES=[["sit",1.,0.,0.],["wash",2.2,0.,0.],["sleep_curl",1.,0.,0.]]
func cat():
    var herd=farm.herd
    var cat=farm.cat
    var player=farm.player
    farm.day=cat.FIRST
    farm.daylight(.4)
    farm.daylight_cycle.phase=.4
    for i in 90000:
        herd.advance(.05)
        if herd.at_stool>=0:break
    farm.milking.dirt[herd.at_stool]=0.
    for i in 60:herd.pose(herd.clock+i/60.)
    player.seated=true
    player.base=player.LEAN
    player.global_position=player.seat.global_position
    for i in 100:herd.advance(.05)
    herd.pose(herd.clock)
    player.eyes.global_position=player.LEAN
    cat.advance(.01)
    cat.advance(1.5)
    var fit=player.eyes.fov
    for p in POSES:
        cat.level=1
        cat.take(p[0],0.,null,p[1])
        cat.gaze=0.
        cat.until=0.
        for i in 50:cat.advance(.02)
        await shot("cat_"+p[0],player.LEAN,player.UDDER,fit)
    # The squirt flies, he catches it.
    var milking=farm.milking
    milking.hands.show()
    cat.level=1
    cat.take("sit",0.)
    cat.until=9.
    cam.global_position=player.LEAN
    cam.look_at(player.UDDER)
    cam.fov=fit
    herd.tray=1.
    for i in 60:
        milking.show_state(1./60.)
        await process_frame
    milking.give()
    for i in 90:
        var before=cat.gulp
        milking.down=milking.treat
        milking.work_on(1./60.)
        milking.show_state(1./60.)
        cat.advance(1./60.)
        await process_frame
        for k in [[.22,"cat_squirt"],[.42,"cat_catch"]]:
            if before<k[0] and cat.gulp>=k[0]:
                await RenderingServer.frame_post_draw
                root.get_texture().get_image().save_png("res://previews/life/"+k[1]+".png")
    milking.hands.hide()
    await shot("cat_near",Vector3(-7.4,.9,-9.4),cat.global_position+Vector3.UP*.15,40)
    for k in [[.75,"cat_comes"],[4.3,"cat_fence"]]:
        cat.path(cat.COMING)
        cat.walking=true
        cat.state=cat.COME
        cat.gone=k[0]
        cat.end=5.8
        cat.take("walk",0.)
        for i in 10:cat.advance(1./60.)
        await shot(k[1],Vector3(-7.2,1.1,-8.2),cat.global_position+Vector3.UP*.15,45)

# The beds on the first day, half way and in full bloom.
func beds():
    for k in 3:
        farm.bloom=[k*.5,k*.5,k*.5]
        farm.blown=farm.bloom.duplicate()
        farm._process(0.)
        farm.daylight(.45)
        farm.gauges.map(func(g):g.hide())
        farm.hints.get_parent().hide()
        await shot("bed_north_%d"%k,Vector3(4.2,1.55,3.6),Vector3(7.,.35,6.3),57)
        await shot("bed_west_%d"%k,Vector3(-.5,1.45,7.1),Vector3(1.2,.3,8.1),57)
        await shot("bed_close_%d"%k,Vector3(5.6,1.3,4.7),Vector3(6.2,.5,6.1),45)

func run():
    DirAccess.make_dir_recursive_absolute("res://previews/life")
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.player
    cam=player.eyes
    for n in [farm.herd,farm,farm.milking,farm.machines,farm.cat]:n.set_process(false)
    player.set_physics_process(false)
    player.set_process(false)
    player.set_process_unhandled_input(false)
    for n in [farm.milking.hands,player.boots,farm.hints.get_parent()]:n.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.daylight(.5)
    await call(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else "names")
    quit()
