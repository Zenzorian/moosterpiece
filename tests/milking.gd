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
    check(milking.pail==.125 and milking.pull[0]==.5 and milking.jet[0]>0.,"Milk runs while the hand moves down")
    milking.work(0,Vector2(0,-40))
    check(milking.pail==.125 and milking.pull[0]==0.,"Nothing on the way up")
    milking.work(0,Vector2(0,80))
    check(milking.pail==.375 and milking.milk[0][0]==1.625,"A full stroke squeezes a quarter of a litre")
    milking.work(0,Vector2(0,80))
    check(milking.pail==.375 and milking.pull[0]==1.,"The hand opens before the next stroke")
    milking.advance(milking.OPEN*.5)
    check(is_equal_approx(milking.pull[0],.5),"The teat goes back while the hand opens")
    var low=milking.tip(0,0).y
    for k in 200:
        if milking.left(0)==0.:break
        milking.advance(milking.SHIFT)
        if milking.at[0]==2:
            check(milking.milk[0][0]+milking.milk[0][1]==0. and milking.at[1]==3,"Near pair empty, both hands move to the far pair")
            check(milking.tip(0,0).y>low+.01,"The empty quarter draws its teat up")
            milking.advance(milking.SHIFT)
        milking.work(k%2,Vector2(0,80))
    check(milking.left(0)==0. and is_equal_approx(milking.pail,8.),"Whole cow into the pail")
    herd.pose(0.)
    milking.pull[2]=1.
    milking.show_state(.03)
    check(milking.sway[2]>0. and milking.streams[2].visible,"The bag gives way and the stream falls")
    for i in 90:
        milking.advance(1./60.)
        milking.show_state(1./60.)
    check(absf(milking.sway[2])<.01 and milking.slosh.length()<.05 and milking.head==[0.,0.,0.,0.],"The bag settles, the streams end")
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
