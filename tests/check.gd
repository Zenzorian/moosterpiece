extends SceneTree

var farm
var player
var herd
var failures=[]
func _initialize():
    check_all.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)
func walk(x,z):
    var target=Vector3(x,0,z)
    var start=player.position
    for j in 600:
        var delta=target-player.position
        delta.y=0
        if delta.length()<.055:return
        player.travel(delta.normalized()*2.65,1./60.)
        await physics_frame
    check(false,"Blocked from %s toward %s at %s"%[start,target,player.position])
func place(pos):
    player.global_position=pos
    player.velocity=Vector3.ZERO
    for i in 12:
        player.travel(Vector3.ZERO,1./60.)
        await physics_frame
func check_all():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.get_node("Player")
    herd=farm.get_node("Herd")
    player.set_physics_process(false)
    herd.set_process(false)
    farm.set_process(false)
    await physics_frame
    await physics_frame
    var end=farm.get_node("Platform/Barn ramp").position.x+herd.RAMP
    check(absf(end-2.5)<.002,"Ramp at doorway")
    check(herd.get_child_count()==7 and herd.rigs[0].get_bone_count()==24,"Herd rig")
    await walk(-7.86,-3.88)
    farm.interact(true)
    check(farm.carried,"Pick up bucket")
    player.toggle_seat()
    check(player.seated,"Sit")
    player.toggle_seat()
    await physics_frame
    await walk(-5.,.35)
    await walk(-.14,3.11)
    farm.interact(true)
    check(farm.wet[0]>0 and farm.contents==0,"Water west")
    await walk(-4.92,5.23)
    farm.interact(true)
    check(farm.contents==1,"Fresh water")
    await walk(-7.84,-3.91)
    player.toggle_seat()
    for i in 3:farm.interact(true)
    check(farm.contents==2 and farm.milking.cloth==1.,"Dip cloth until the water is muddy")
    player.toggle_seat()
    await physics_frame
    await walk(-3.6,-.62)
    await walk(6.61,-.286)
    farm.interact(true)
    check(farm.wet[1]>0,"Water north")
    await walk(-1.23,-.58)
    await walk(-1.23,4.65)
    await walk(1.28,4.65)
    check(player.position.y>.28,"Porch height")
    await walk(3.95,4.65)
    await walk(-1.12,4.65)
    check(player.position.y<.05,"Back in yard")
    await walk(-6.71,4.88)
    farm.interact(true)
    check(farm.contents==1,"Pump")
    await walk(-.25,6.48)
    farm.set_level(2)
    farm.interact(true)
    check(farm.wet[2]>0,"Water south")
    await walk(-7.86,-3.85)
    farm.interact(true)
    check(not farm.carried,"Return bucket")
    print("Walking tools and porch complete")
    await walk(-5.63,.34)
    await walk(-5.62,4.31)
    await walk(-4.16,4.31)
    var before=player.position
    player.toggle_seat()
    await physics_frame
    check(player.resting and not player.seated,"Bench is independent of milking")
    check(absf(player.eyes.global_position.y-1.18)<.02,"Bench eye level")
    player.toggle_seat()
    await physics_frame
    check(not player.resting and player.position.is_equal_approx(before) and not player.get_node("Capsule").disabled,"Return to path")
    print("Apple bench complete")
    await place(Vector3(-14,.03,-6.2))
    await walk(-11.92,-6.04)
    await walk(-8.39,-5.9)
    check(absf(player.position.y-.428)<.033,"Field ramp")
    await walk(-.9,-5.9)
    check(absf(player.position.y-.428)<.033,"Level deck")
    await walk(2.86,-5.75)
    check(player.position.y<.036,"Ground at entrance")
    await walk(11.72,-5.75)
    await walk(-1.4,-5.9)
    check(absf(player.position.y-.428)<.033,"Barn ramp")
    await walk(-12.12,-6.12)
    check(player.position.y<.04,"Ramp toward gate")
    print("Both ramps, gate and full aisle complete")
    for i in 250:herd.advance(.05,false)
    check(herd.at_stool==0,"Hold first cow")
    herd.advance(.05,true)
    for i in 150:herd.advance(.05,false)
    check(herd.at_stool==1,"Call next cow")
    for k in 2700:
        herd.advance(.05,herd.at_stool>=0)
        if k%5==0:herd.pose(k*.05)
    herd.pose(145.)
    for i in 7:
        var cow=herd.get_child(i)
        check(herd.parked(i) and cow.position.distance_to(herd.stalls[i])<.002,"Stall "+str(i))
        check(cow.basis.x.normalized().dot(Vector3.BACK*signf(herd.AISLE-cow.position.z))>.996,"Aisle orientation "+str(i))
    print("Checked seven cows. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
