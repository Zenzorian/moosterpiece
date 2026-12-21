extends SceneTree

# One cow through the hand loop: wash, milk both pairs, carry to the tank, get paid, call the next cow.
var failures=[]
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)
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
    check(herd.at_stool==0 and milking.dirt[0]>0 and milking.left(0)==8.,"Dirty full cow at the stool")
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    check(player.seated,"Seated")
    check(farm.interact(false)=="","No dip in muddy water")
    farm.set_level(farm.Fill.FRESH)
    milking.dirt[0]=1.
    farm.interact(true)
    check(milking.cloth==1. and farm.murk>0.,"Dip clouds the water")
    milking.work(0,Vector2(0,200))
    check(milking.pail==0.,"No milk from a dirty udder")
    var dips=1
    for k in 400:
        if milking.dirt[0]==0.:break
        if milking.cloth==0.:
            if farm.contents!=farm.Fill.FRESH:farm.set_level(farm.Fill.FRESH)
            farm.interact(true)
            dips+=1
        milking.work(k%2,Vector2(14,6))
    check(milking.dirt[0]==0.,"Udder washed")
    check(dips>=2,"Washing needs more than one dip, took %d"%dips)
    milking.work(0,Vector2(0,40))
    milking.work(0,Vector2(0,-40))
    milking.work(0,Vector2(0,40))
    check(milking.pail==0. and milking.pull[0]>0.,"Teat stretches, upward motion restarts the stroke")
    milking.work(0,Vector2(0,40))
    check(milking.pail==.25 and milking.milk[0][0]==1.75 and milking.pull[0]==0.,"One stroke squeezes the near rear teat")
    for k in 200:
        if milking.left(0)==0.:break
        if k==16:check(milking.milk[0][0]+milking.milk[0][1]==0. and milking.quarter(0,1)==3,"Near pair empty, hands move to the far pair")
        milking.work(k%2,Vector2(0,80))
    check(milking.left(0)==0. and milking.pail==8.,"Whole cow into the pail")
    player.toggle_seat()
    player.position=Vector3(-9.4,.03,-5.)
    check(farm.interact(false)=="R   Взять ведро для молока","Milk pail is nearer than the wash pail")
    farm.interact(true)
    check(farm.carried==farm.milk_pail,"Carry milk pail")
    player.position=Vector3(-14.3,.03,11.)
    check(farm.interact(false).begins_with("R   Вылить молоко"),"Tank in reach")
    farm.interact(true)
    check(farm.money==24 and milking.pail==0.,"Paid on pouring: %d"%farm.money)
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
    check(herd.at_stool==1 and milking.dirt[1]>0 and milking.left(1)==8.,"Next cow arrives dirty and full")
    print("Milking checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
