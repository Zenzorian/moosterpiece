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
func square():
    return (-player.global_basis.z).dot(player.bench.global_basis.z)>.9999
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
    # Cows start on the meadow: the walk below washes at the stool, so bring the first cow there.
    while herd.at_stool<0:herd.advance(.05,false)
    check(farm.tank.position.is_equal_approx(Vector3(-16.25,0,11.25)),"Southwest tank offset")
    for n in farm.find_children("*","CollisionShape3D",true,false):
        check(n.global_basis.get_scale().is_equal_approx(Vector3.ONE),"No shape of the physics is scaled: %s"%farm.get_path_to(n))
    var pump=farm.get_node("Details/Hand pump and stone basin")
    check(pump.position.is_equal_approx(Vector3(-6.7,0,11.5)),"Pump by south fence")
    check(is_equal_approx(pump.position.z,farm.trough.position.z),"Water line")
    check(farm.get_node("Cottage/Cottage · timberwork").global_position.is_equal_approx(Vector3(7.5,0,10)),"South house")
    var end=farm.get_node("Platform/Barn ramp").position.x+herd.RAMP
    check(absf(end-2.5)<.002,"Ramp at doorway")
    check(herd.get_child_count()==10 and herd.rigs[0].get_bone_count()==24,"Herd rig")
    await walk(-7.86,-3.88)
    farm.interact(true)
    farm.moves.finish()
    check(farm.carried and farm.contents==farm.Fill.EMPTY,"Pick up bucket, empty at first")
    # A pail that is not worth a walk stays where it is, and the hint says why.
    farm.carry(null)
    farm.set_level(farm.Fill.FRESH)
    check(farm.interact(true)=="Вода в ведре чистая, менять не нужно" and not farm.moves.beat,"Clean water stays")
    farm.milking.pail=1.
    check(farm.interact(false)=="R   Взять ведро для молока","Milk can be taken beside clean water")
    farm.hints.text="ЛКМ   Доить     R   Полить цветы     Вода чистая"
    await process_frame
    await process_frame
    for i in 2:
        var sheet=farm.hints.get_child(i)
        var d=sheet.drawing
        check(d.visible and d.position.x==d.position.y and is_equal_approx(d.position.y*2.+d.size.y,sheet.size.y) and sheet.get_theme_stylebox("normal").content_margin_left>d.position.x+d.size.x,"The key has the same air on the left, above and below, the text is beside it")
    check(farm.hints.get_child(1).text=="Полить цветы" and farm.hints.get_child(2).key=="" and farm.hints.get_child(2).text=="Вода чистая","The key is not in the text")
    farm.hints.text=""
    farm.milking.pail=0.
    var here=player.position
    player.position=farm.spot+Vector3(-.3,0.,.9)
    check(farm.interact(true)=="Ведро для молока пустое, нести нечего" and not farm.moves.beat,"The empty milk pail stays")
    player.position=here
    farm.carry(farm.pail)
    farm.set_level(farm.Fill.MUDDY)
    player.toggle_seat()
    check(player.global_position.distance_to(player.seat.global_position)<1.6 and not player.seated and not farm.moves.beat,"No sitting down with a pail")
    await walk(-5.,.35)
    await walk(-1.,3.1)
    await walk(-.14,8.11)
    farm.interact(true)
    farm.moves.finish()
    check(farm.wet[0]>0 and farm.contents==0,"Water west")
    await walk(-3.09,4.78)
    await walk(-5.05,10.55)
    farm.interact(true)
    farm.moves.finish()
    check(farm.contents==1,"Fresh water")
    var hand=player.eyes.to_local(farm.milking.hands.model(0).global_position)
    check(hand.x<-.1 and hand.z<-.2,"The free hand floats before the eyes")
    for boot in player.boots.get_children():check(boot.global_position.distance_to(player.global_position)<.6,"Boots keep up with the player")
    await walk(-7.84,-3.91)
    farm.interact(true)
    farm.moves.finish()
    player.toggle_seat()
    farm.moves.finish()
    check(player.seated and not farm.carried,"Sit down once the pail is back")
    # Whatever has turned the look, after an action it is back on the udder.
    player.rotation.y+=.3
    player.eyes.rotation.x-=.3
    farm.moves.play([{time=.1,back=true}])
    while farm.moves.beat:farm.moves.advance(1./60.)
    check(Vector2(player.rotation.y,player.eyes.rotation.x).distance_to(player.udder())<.001,"On the stool the look comes back to the udder")
    for i in 6:
        farm.interact(true)
        farm.moves.finish()
        farm.milking.soak=0.
    check(farm.contents==2 and farm.milking.cloth==1.,"Dip cloth until the water is muddy")
    player.toggle_seat()
    farm.moves.finish()
    farm.interact(true)
    farm.moves.finish()
    check(farm.carried==farm.pail,"Take the muddy water away")
    await physics_frame
    await walk(-3.6,-.62)
    await walk(6.61,4.714)
    farm.interact(true)
    farm.moves.finish()
    check(farm.wet[1]>0,"Water north")
    await walk(-1.23,-.58)
    await walk(-1.23,9.65)
    await walk(1.28,9.65)
    check(player.position.y>.28,"Porch height")
    await walk(3.95,9.65)
    await walk(-1.12,9.65)
    check(player.position.y<.05,"Back in yard")
    # Over the porch at an angle, past a post of the rail that used to stop the player dead.
    var yard_side=player.global_position
    player.global_position=Vector3(3.6,.15,9.9)
    for i in 150:player.travel(Vector3.LEFT.rotated(Vector3.UP,.13)*2.65,1./60.)
    check(player.global_position.x< -1.,"Slides past the post: %s"%player.global_position)
    # With fewer ticks of the physics than frames she is still shown on her way in every frame.
    Engine.physics_ticks_per_second=15
    player.global_position=Vector3(-3.,.03,3.)
    player.set_physics_process(true)
    farm.moves.play([{time=2.,stand=Vector3(-6.,.03,3.)}])
    var stops=0
    for i in 40:
        var last=player.global_position
        await process_frame
        if i>4 and player.global_position.distance_to(last)<.01:stops+=1
    check(stops==0,"The walk is smooth between the ticks: %d of 35 frames stand"%stops)
    farm.moves.finish()
    player.set_physics_process(false)
    Engine.physics_ticks_per_second=60
    player.global_position=yard_side
    await walk(-3.12,4.63)
    await walk(-6.9,10.51)
    check(farm.interact(false).begins_with("Пустое"),"No water from the pump")
    await walk(-5.3,10.51)
    farm.interact(true)
    farm.moves.finish()
    check(farm.contents==1,"Trough")
    await walk(-3.12,4.63)
    await walk(-.25,11.48)
    farm.set_level(2)
    farm.interact(true)
    farm.moves.finish()
    check(farm.wet[2]>0,"Water south")
    await walk(-1.17,1.17)
    await walk(-7.86,-3.85)
    farm.interact(true)
    farm.moves.finish()
    check(not farm.carried,"Return bucket")
    print("Walking tools and porch complete")
    await walk(-5.63,.34)
    var path=player.bench.to_global(Vector3(0.,0.,.94))
    await walk(path.x,path.z)
    var before=player.position
    player.toggle_seat()
    farm.moves.finish()
    await physics_frame
    check(player.resting and not player.seated,"Bench is independent of milking")
    check(square(),"Sits square to the bench")
    player.rotation.y+=1.
    check(absf(player.eyes.global_position.y-1.2)<.02,"Bench eye level")
    player.toggle_seat()
    farm.moves.finish()
    await physics_frame
    check(not player.resting and player.position.distance_to(player.bench.to_global(Vector3(0.,before.y,.55)))<.03 and not player.get_node("Capsule").disabled,"Return to path")
    check(square(),"Gets up square to the bench")
    print("Apple bench complete")
    await place(Vector3(-25,.12,-9.35))
    await walk(-25.,-3.85)
    await place(Vector3(-30,.03,-6.2))
    await walk(-19.,-6.2)
    await walk(-16.,-6.2)
    await walk(-11.92,-6.04)
    await walk(-8.39,-5.9)
    check(absf(player.position.y-.56)<.033,"Field ramp")
    await walk(-.9,-5.9)
    check(absf(player.position.y-.56)<.033,"Level deck")
    var wood=farm.get_node("Platform/Larch planks").mesh
    for i in wood.get_surface_count():check(preload("res://tools/corners.gd").holes(wood.surface_get_arrays(i)).is_empty(),"The planks have all their corners")
    check(farm.get_node("Milking/Hands").rigs.all(func(r):return r.find_children("*","MeshInstance3D",true,false).all(func(m):return m.cast_shadow==0)),"The hands throw no shadow")
    await walk(2.86,-5.75)
    check(player.position.y<.036,"Ground at entrance")
    await walk(11.72,-5.75)
    await walk(13.5,-5.75)
    await walk(15.,-8.25)
    await walk(15.,-12.34)
    await walk(12.48,-14.86)
    await walk(-8.,-14.86)
    await walk(-19.,-14.86)
    print("East exit, north opening and orchard path complete")
    await place(Vector3(14.,.03,-5.75))
    await walk(-1.4,-5.9)
    check(absf(player.position.y-.56)<.033,"Barn ramp")
    await walk(-12.12,-6.12)
    check(player.position.y<.04,"Ramp toward gate")
    print("Both ramps, gate and full aisle complete")
    # The first cow waits at the stool while the rest come down the chute one by one and queue behind her.
    for i in 4000:herd.advance(.05,false)
    check(herd.at_stool==0,"Hold first cow")
    herd.pose(60.)
    var first=herd.get_child(0).position
    check(herd.at_stool==0 and first.distance_to(Vector3(-8.39,first.y,-5.9))<.01,"First cow still waits at slot 1: %s"%first)
    for j in range(1,7):
        var gap=herd.get_child(j-1).position.x-herd.get_child(j).position.x
        check(herd.phase[j]==herd.IN and absf(gap-herd.SPACE)<.01,"Cow %d queues %.2f m behind cow %d"%[j,gap,j-1])
    herd.advance(.05,true)
    for i in 150:herd.advance(.05,false)
    check(herd.at_stool==1,"Call next cow")
    # Stage 4 parameter: with slot 1 open and a stop on slot 2, the next cow walks past the stool and waits on slot 2,
    # the one behind stays before the closed slot 1.
    herd.halt=[false,true,false,false]
    herd.advance(.05,true)
    for i in 250:herd.advance(.05,false)
    check(herd.held[1]==2 and absf(herd.distance[2]-herd.SLOTS[1])<.001 and absf(herd.distance[3]+herd.SPACE)<.001 and herd.at_stool<0,"Slot 2 holds cow 2, cow 3 waits before slot 1")
    herd.release(1)
    for i in 100:herd.advance(.05,false)
    check(herd.held[1]<0 and herd.distance[2]>herd.SLOTS[1]+1.,"Released from slot 2, cow 2 walks on")
    print("Checked the walk and the queue. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
