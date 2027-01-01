extends SceneTree
# Check the daylight clock independently of the GPU.
var failed=false
func _initialize():
    run.call_deferred()

func check(ok,message):
    if not ok:
        failed=true
        push_error(message)

func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var light=farm.daylight_cycle
    var herd=farm.herd
    var sun=farm.sun
    # A distant cow keeps her previous skeleton on alternating frames, but her hoof still settles.
    var cow_id=Engine.get_process_frames()%2
    var rig=herd.rigs[cow_id]
    var ear=rig.find_bone("EarL")
    var before=rig.get_bone_pose_rotation(ear)
    var hoof=herd.hooves[cow_id][0]
    hoof.start=1.
    herd.pose(1.,1./60.)
    check(rig.get_bone_pose_rotation(ear).is_equal_approx(before) and hoof.start==0.,"Grazing pose is held while hooves still advance")
    var start=farm.player.global_position
    farm.player.global_position=herd.get_child(cow_id).global_position+Vector3.RIGHT*3.
    var look=farm.player.eyes.transform
    farm.player.eyes.look_at(herd.get_child(cow_id).global_position+Vector3.UP)
    herd.pose(1.,1./60.)
    check(not rig.get_bone_pose_rotation(ear).is_equal_approx(before),"A nearby cow always has a fresh pose")
    farm.player.global_position=start
    farm.player.eyes.transform=look
    herd.pose(0.)
    check(rig.get_bone_pose_rotation(ear).is_equal_approx(before),"An explicit pose immediately resets a distant cow")
    await seen(farm)
    var prev=sun.basis.z
    for i in 1001:
        var t=i*.001
        farm.daylight(t)
        check(sun.basis.z.angle_to(prev)<.01,"Jump in solar path at %s"%t)
        check(sun.basis.z.y>0. and sun.light_energy>0.,"No daylight")
        prev=sun.basis.z
    check(light.local_air.flies.visible and not light.local_air.dust.visible and not light.local_air.beams[0].visible,"Dusk")
    farm.daylight(.5)
    check(not light.local_air.flies.visible and light.local_air.dust.visible,"Noon")
    check(light.local_air.beams.all(func(b):return b.visible),"Sunbeams at noon")
    # A cow walks over the trail next to the player: one puff, and not another at once.
    var trail=Vector3(-13.6,0.,-6.2)
    farm.player.global_position=trail+Vector3(2.,0.,2.)
    herd.walk[0]=1.
    var puffs=[0]
    farm.effects.child_entered_tree.connect(func(n):if str(n.name).begins_with("hoof"):puffs[0]+=1)
    light.local_air.hoof(0,trail)
    light.local_air.hoof(0,trail)
    check(puffs[0]==1,"Dust under a hoof: %d"%puffs[0])
    var air=light.local_air
    air.active=true
    for f in air.flocks:
        var counts=[]
        for i in 12:
            f.rest=0.
            air.fly(f,.01)
            counts.append(f.node.multimesh.visible_instance_count)
            check(f.node.visible and f.node.position.y>10.,"Birds in the sky")
            for j in 42:
                if f.node.visible:air.fly(f,1.)
            check(not f.node.visible and f.rest>=f.kind.rest[0],"The sky rests after the birds")
        check(counts.min()>=f.kind.birds[0] and counts.max()<=f.kind.birds[1],"The size of a flock: %s"%[counts])
        check(f.kind.birds[1]==1 or counts.max()-counts.min()>3,"Wedges of different sizes: %s"%[counts])
    check(sun.directional_shadow_blend_splits,"A hard border of the shadow cascades on the trees")
    check(light.valley.get_shader_parameter("mist_amount")==0.,"Midday mist")
    farm.daylight(0.)
    check(light.valley.get_shader_parameter("mist_amount")>.0,"Dawn mist")
    # The second day: the first one has no noon.
    farm.day=2
    light.update(.01)
    herd.trips.fill(1.)
    light.update(70.)
    var earlier=light.phase
    check(is_equal_approx(earlier,.5),"The sun is at its middle after the morning milking")
    herd.grow(15)
    light.update(.1)
    check(light.phase>=earlier,"Backwards after growth")
    herd.trips.fill(2.)
    light.update(.05)
    check(light.phase-earlier<.001,"Jump after growth")
    light.update(130.)
    check(is_equal_approx(light.phase,1.),"End of day")
    herd.dawn()
    var turn=light.sky.get_shader_parameter("day_turn")
    farm.day+=1
    light.update(.01)
    check(not is_equal_approx(light.sky.get_shader_parameter("day_turn"),turn),"The same clouds the next day")
    check(light.phase==0. and light.last_day==3,"Return to morning")
    # More cows in the middle of the morning: the noon is still the noon.
    herd.trips.fill(.6)
    light.update(60.)
    herd.grow(20)
    light.update(.01)
    var noon=light.phase
    herd.trips.fill(.9)
    light.update(60.)
    check(light.phase>noon and light.phase<.5,"The sun goes on after growth: %.2f, %.2f"%[noon,light.phase])
    herd.trips.fill(1.)
    light.update(60.)
    check(is_equal_approx(light.phase,.5),"The sun waits at its middle after growth: %.3f"%light.phase)
    # The deed of the noon takes the afternoon, the evening milking goes on from there.
    farm.noon_deed="sketch"
    light.update(.05)
    check(light.phase<.501,"The sun glides, it does not leap: %.3f"%light.phase)
    light.update(60.)
    check(is_equal_approx(light.phase,.8),"Late in the afternoon after the deed: %.3f"%light.phase)
    herd.trips.fill(1.5)
    light.update(60.)
    check(is_equal_approx(light.phase,.9),"Half of the evening milking: %.3f"%light.phase)
    herd.trips.fill(2.)
    light.update(60.)
    check(is_equal_approx(light.phase,1.),"The end of the day after a deed: %.3f"%light.phase)
    farm.free()
    print("Daylight checks: ","FAILED" if failed else "OK")
    quit(1 if failed else 0)

# A cow may keep her old bones only while neither she nor her shadow is in the view, and never in the last scene, which has its own camera.
func seen(farm):
    var herd=farm.herd
    var eyes=farm.player.eyes
    var look=eyes.transform
    var left=0
    var wrong=0
    for hour in [.3,.97]:
        for v in 24:
            await process_frame
            farm.daylight(hour)
            var ray=-farm.sun.global_basis.z
            eyes.rotation=Vector3(-.12,TAU*v/24.,0.)
            herd.pose(0.)
            var was=herd.rigs.map(func(s):return s.get_bone_pose_rotation(herd.bone["EarL"]))
            herd.pose(1.,1./30.)
            for j in herd.get_child_count():
                if not herd.rigs[j].get_bone_pose_rotation(herd.bone["EarL"]).is_equal_approx(was[j]):continue
                left+=1
                for a in 8:for h in [.1,1.,1.9]:
                    var p=herd.get_child(j).global_position+Vector3(1.5*cos(TAU*a/8.),h,1.5*sin(TAU*a/8.))
                    if eyes.is_position_in_frustum(p) or eyes.is_position_in_frustum(p+ray*(h/maxf(-ray.y,.04))):wrong+=1
    check(left>50 and wrong==0,"Only cows out of the view keep their bones, %d did, %d points of them in the view"%[left,wrong])
    herd.grazing_only=true
    var held=0
    for i in 4:
        await process_frame
        herd.pose(0.)
        var was=herd.rigs.map(func(s):return s.get_bone_pose_rotation(herd.bone["EarL"]))
        herd.pose(1.,1./30.)
        for j in herd.get_child_count():if herd.rigs[j].get_bone_pose_rotation(herd.bone["EarL"]).is_equal_approx(was[j]):held+=1
    check(held==0,"The last scene and the menu move every cow")
    herd.grazing_only=false
    eyes.transform=look
    farm.daylight(0.)
    herd.pose(0.)
