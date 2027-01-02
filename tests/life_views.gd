extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/life_views.gd -- names
# The hint that names a cow and the barn from inside, with -- cat both cats about the yard and as the player on the stool sees them, with -- beds the flowers, in previews/life.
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

# Both cats: at every place, under the fence, and from the stool, where each begs and gets its squirt.
func cat():
    var herd=farm.herd
    var player=farm.player
    var cats=farm.cats
    var fit=player.eyes.fov
    for i in 9:
        for c in cats:c.advance(.01)
    for i in 2:
        var c=cats[i]
        cats[1-i].hide()
        c.show()
        var clips=["sleep_curl","sit","lie","wash","stretch"]+(["roll_over","ambush","swat"] if i==1 else ["yawn"])
        var n=0
        for place in c.Ways.PLACES:
            if place==cats[1-i].own.bed or place=="milk":continue
            c.settle(place,0 if clips[n] in ["stretch","ambush","swat","roll_over"] else 1)
            if place==c.own.bed:c.settle(place,3)
            else:c.take(clips[n],0.,null,1.3)
            c.until=INF
            c.pose(.1)
            n=(n+1)%clips.size()
            var p=c.global_position
            var from=p+(Vector3(0.,0.,0.)-p).normalized()*Vector3(1.,0.,1.)*2.2+Vector3.UP*1.1
            await shot("cat_%s_%s"%[c.kind,place],from,p+Vector3.UP*.1,48)
        c.route=c.Ways.legs(c.Ways.PLACES.milk,"milk","bench")[0]
        c.gone=3.1 if i==0 else 2.9
        c.walking=true
        c.take("walk",0.)
        c.put()
        c.pose(.1)
        await shot("cat_%s_fence"%c.kind,c.global_position+Vector3(1.6,.5,.9),c.global_position+Vector3.UP*.15,45)
        c.walking=false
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
    var milking=farm.milking
    for i in 2:
        var c=cats[i]
        cats[1-i].settle(cats[1-i].own.bed,3)
        c.settle("milk",1)
        c.mood=90.
        c.beg=.5
        for k in 60:c.advance(1./60.)
        await shot("cat_%s_begs"%c.kind,player.LEAN,player.UDDER,fit)
        await shot("cat_%s_begs_near"%c.kind,Vector3(-7.4,.5,-7.1),c.global_position+Vector3.UP*.15,40)
        milking.hands.show()
        cam.global_position=player.LEAN
        cam.look_at(player.UDDER)
        cam.fov=fit
        herd.tray=1.
        for k in 60:
            milking.show_state(1./60.)
            await process_frame
        milking.give(c)
        for k in 90:
            var before=c.gulp
            milking.down=milking.treat
            milking.work_on(1./60.)
            milking.show_state(1./60.)
            c.advance(1./60.)
            await process_frame
            for at in [[.22,"squirt"],[.42,"catch"]]:
                if before<at[0] and c.gulp>=at[0]:
                    await RenderingServer.frame_post_draw
                    root.get_texture().get_image().save_png("res://previews/life/cat_%s_%s.png"%[c.kind,at[1]])
        milking.hands.hide()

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
    for n in [farm.herd,farm,farm.milking,farm.machines,farm.cats[0],farm.cats[1]]:n.set_process(false)
    player.set_physics_process(false)
    player.set_process(false)
    player.set_process_unhandled_input(false)
    for n in [farm.milking.hands,player.boots,farm.hints.get_parent()]:n.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.daylight(.5)
    await call(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else "names")
    quit()
