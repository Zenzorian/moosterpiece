extends SceneTree

# One cow through the hand loop: wash, milk both pairs, carry to the tank, get paid, call the next cow.
var failures=[]
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)
# The left button pressed, held for the given seconds and released.
func press(milking,time):
    for i in roundi(time*60.):milking.hold(1./60.)
    milking.release()
func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.get_node("Player")
    var herd=farm.get_node("Herd")
    var milking=farm.milking
    player.set_physics_process(false)
    herd.set_process(false)
    await process_frame
    # Cows start on the meadow: bring the first one to the stool and let the queue fill behind her.
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 1200:herd.advance(.05,false)
    check(herd.at_stool==0 and milking.dirt[0]>0 and milking.left(0)==5.,"Dirty full cow at the stool")
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    check(player.seated,"Seated")
    check(farm.interact(false)=="","No dip in muddy water")
    farm.set_level(farm.Fill.FRESH)
    milking.dirt[0]=1.
    farm.interact(true)
    check(milking.cloth==1. and farm.murk>0.,"Dip clouds the water")
    press(milking,2.)
    check(milking.pail==0. and milking.dirt[0]==1.,"Holding neither milks nor washes a dirty udder")
    var dips=1
    for k in 400:
        if milking.dirt[0]==0.:break
        if milking.cloth==0.:
            if farm.contents!=farm.Fill.FRESH:farm.set_level(farm.Fill.FRESH)
            farm.interact(true)
            dips+=1
        milking.work(Vector2(14,6))
        milking.hold(1./60.)
    check(milking.dirt[0]==0.,"Udder washed")
    check(dips==3,"Washing takes three dips, took %d"%dips)
    for i in 120:milking.hold(1./60.)
    check(milking.pail==0. and milking.pull[0]==0.,"The button held since washing does not milk")
    milking.release()
    milking.work(Vector2(0,200))
    check(milking.pail==0. and milking.pull[0]==0.,"Mouse motion does not milk")
    for i in 20:milking.hold(1./60.)
    check(milking.pail==0. and is_equal_approx(milking.pull[0],.5),"The teat goes down while the button is held")
    milking.release()
    check(milking.pail==0. and milking.pull[0]==0.,"An early release cancels the stroke")
    for i in 180:milking.hold(1./60.)
    check(milking.pail==.25 and milking.milk[0][0]==1. and milking.pull[0]==1.,"One press gives one stroke, however long it is held")
    milking.release()
    check(milking.quarter(0)==1,"The next press takes the other teat of the pair")
    for k in range(1,200):
        if milking.left(0)==0.:break
        if k==10:check(milking.milk[0][0]+milking.milk[0][1]==0. and milking.quarter(0)==2,"Near pair empty, hands move to the far pair")
        press(milking,.75)
    check(milking.left(0)==0. and milking.pail==5. and milking.capacity==10.,"One cow fills half the pail")
    player.toggle_seat()
    player.position=Vector3(-9.4,.03,-5.)
    check(farm.interact(false)=="R   Взять ведро для молока","Milk pail is nearer than the wash pail")
    farm.interact(true)
    check(farm.carried==farm.milk_pail,"Carry milk pail")
    player.position=Vector3(-14.3,.03,11.)
    check(farm.interact(false).begins_with("R   Вылить молоко"),"Tank in reach")
    farm.interact(true)
    check(farm.money==25 and milking.pail==0.,"Paid on pouring: %d"%farm.money)
    player.position=Vector3(-9.4,.03,-5.)
    farm.interact(true)
    check(farm.carried==null and farm.milk_pail.position==farm.spot,"Pail back under the cow")
    milking.pail=milking.capacity
    check(milking.squeeze(1,0)==0.,"Full pail stops milking")
    milking.pail=0.
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    herd.advance(0.,true)
    check(herd.at_stool==-1,"Cow released")
    for i in 300:herd.advance(.05,false)
    check(herd.at_stool==1 and milking.dirt[1]>0 and milking.left(1)==5.,"Next cow arrives dirty and full")
    for i in 200:
        milking.refresh(1)
        check(milking.dirt[1]>=milking.DIRT and milking.dirt[1]<=1.,"Dirt on arrival %.2f"%milking.dirt[1])
    # One pail of water for two cows, the cleanest and the dirtiest, with slow and fast mouse motion.
    for motion in [3.,60.,700.]:
        for pair in [[milking.DIRT,1.],[1.,milking.DIRT]]:
            farm.set_level(farm.Fill.FRESH)
            for dirt in pair:
                milking.dirt[1]=dirt
                dips=0
                while milking.dirt[1]>0. and farm.contents==farm.Fill.FRESH:
                    farm.interact(true)
                    dips+=1
                    while milking.cloth>0.:milking.work(Vector2(motion,0))
                check(milking.dirt[1]==0. and dips==3,"Dirt %.2f, motion %d: three dips, took %d"%[dirt,motion,dips])
            check(farm.contents==farm.Fill.MUDDY,"The water is muddy after two cows")
    print("Milking checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
