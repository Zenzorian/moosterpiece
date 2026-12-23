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
    for i in roundi(time*60.):
        milking.hold(1./60.)
        milking.advance(1./60.)
    milking.release()
    milking.advance(milking.OPEN)
# Rows of the cloth past both rims of the udder as it looks from LEAN, up and down, until it is dry or the udder is clean.
func sweep(milking,j,pixels=20.):
    milking.advance(milking.SOAK)
    var way=0.
    while milking.cloth>0. and milking.dirt[j]>0. and way<20000.:
        milking.work(Vector2(pixels if int(way/480.)%2 else -pixels,(2. if int(way/2400.)%2 else -2.)*pixels/20.))
        way+=pixels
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
    farm.moves.finish()
    # The cloth touches the cow where she is drawn.
    herd.pose(0.)
    check(player.seated,"Seated")
    check(farm.contents==farm.Fill.EMPTY and farm.interact(false)=="" and "зачерпните воду" in milking.hint(),"The wash pail starts empty")
    farm.set_level(farm.Fill.MUDDY)
    check(farm.interact(false)=="","No dip in muddy water")
    farm.set_level(farm.Fill.FRESH)
    milking.dirt[0]=1.
    farm.interact(true)
    farm.moves.finish()
    check(milking.cloth==1. and farm.murk>0.,"Dip clouds the water")
    milking.work(Vector2(0,200))
    check(milking.muddy(0)==milking.muddy(0,true) and farm.interact(false)=="","The cloth is still in the pail")
    milking.advance(milking.SOAK)
    var hands=milking.hands
    for i in 20:hands._process(.05)
    check(milking.rag and hands.cloth.visible and hands.model(1).visible and farm.pail.mesh==farm.bare,"The hand holds the cloth, the rim of the pail is bare")
    var on_skin=hands.cloth.global_position.distance_to(herd.get_child(0).to_global(milking.swab))
    check(on_skin<.08,"The cloth is at the udder, %.3f m off"%on_skin)
    # Rubbing one place cleans that place only.
    for i in 30:milking.work(Vector2(6 if i%2 else -6,0))
    var under=milking.place(milking.swab)
    check(milking.soil[0][(under.x+under.y*milking.MAP.x)*2]<.05,"Clean under the cloth")
    check(milking.ways[0][under.x+under.y*milking.MAP.x].length()>.9,"The streaks know the way of the cloth")
    check(milking.dirt[0]==1. and milking.muddy(0)>milking.muddy(0,true)*.5,"Mud stays where the cloth has not been")
    check(milking.pail==0.,"No milk from a dirty udder")
    press(milking,2.)
    check(milking.pail==0. and milking.dirt[0]==1.,"Holding neither milks nor washes a dirty udder")
    var dips=1
    for k in 400:
        if milking.dirt[0]==0.:break
        if milking.cloth==0.:
            if farm.contents!=farm.Fill.FRESH:farm.set_level(farm.Fill.FRESH)
            farm.interact(true)
            farm.moves.finish()
            dips+=1
        sweep(milking,0)
    check(milking.dirt[0]==0. and milking.cloth==0.,"Udder washed, the cloth is spent")
    milking.advance(.01)
    for i in 20:hands._process(.05)
    check(not milking.rag and not hands.cloth.visible and farm.pail.mesh==farm.draped,"The cloth goes back on the rim of the pail")
    check(dips==3,"Washing takes three dips, took %d"%dips)
    check(farm.milk_pail.position==farm.PARKED,"The pail waits by the stool while the udder is dirty")
    var clear=true
    for i in 41:
        farm.move_tray(i/40.)
        clear=clear and (farm.spot.z>-5.09 or farm.spot.y>=.56)
    check(clear and farm.spot.is_equal_approx(farm.UNDER),"The pail goes over the edge of the deck, not through it")
    milking.release()
    milking.hold(.1)
    check(milking.pail==0. and milking.drag==[0.,0.],"No milking before the pail is there")
    # The button is still held from washing when the pail arrives.
    milking.spent=true
    for i in 30:herd.advance(.05,false)
    check(farm.milk_pail.position.is_equal_approx(farm.UNDER),"The pail stands under the washed udder")
    for i in 60:milking.hold(1./60.)
    check(milking.pail==0. and milking.pull[0]==0.,"The button held since washing does not milk")
    milking.release()
    milking.work(Vector2(0,200))
    check(milking.pail==0. and milking.pull[0]==0.,"Mouse motion does not milk")
    for i in 14:milking.hold(1./60.)
    check(is_equal_approx(milking.pail,.125) and is_equal_approx(milking.pull[0],.5) and milking.jet[0]>0.,"Milk runs while the hand moves down")
    milking.release()
    milking.advance(milking.OPEN)
    check(is_equal_approx(milking.pail,.125) and milking.pull[0]==0.,"An early release keeps the milk and lets the teat go")
    milking.milk[0][0]=1.25
    milking.pail=0.
    var low=milking.tip(0,0).y
    for i in 180:
        milking.hold(1./60.)
        milking.advance(1./60.)
    check(is_equal_approx(milking.pail,.25) and is_equal_approx(milking.milk[0][0],1.) and milking.milk[0][1]==1.25,"One press gives one stroke, however long it is held: %.3f l"%milking.pail)
    milking.release()
    press(milking,.75)
    check(milking.active==1 and is_equal_approx(milking.milk[0][1],1.),"The next press takes the other teat with the other hand")
    var presses=2
    for k in 200:
        if milking.left(0)==0.:break
        press(milking,1.2)
        presses+=1
        if presses==10:
            check(milking.milk[0][0]+milking.milk[0][1]==0. and milking.at==[2,3],"Near pair empty, both hands move to the far pair")
            check(milking.tip(0,0).y>low+.01,"The empty quarter draws its teat up")
    check(milking.left(0)==0. and is_equal_approx(milking.pail,5.) and milking.capacity==10. and presses==20,"One cow fills half the pail in %d presses"%presses)
    herd.pose(0.)
    milking.pull[2]=1.
    milking.show_state(.03)
    check(milking.sway[2]>0. and milking.streams[2].visible,"The bag gives way and the stream falls")
    for i in 90:
        milking.advance(1./60.)
        milking.show_state(1./60.)
    check(absf(milking.sway[2])<.01 and milking.slosh.length()<.05 and milking.head==[0.,0.,0.,0.],"The bag settles, the streams end")
    player.toggle_seat()
    farm.moves.finish()
    player.position=Vector3(-9.4,.03,-5.)
    check(farm.interact(false)=="R   Взять ведро для молока","Milk pail is nearer than the wash pail")
    farm.interact(true)
    farm.moves.finish()
    check(farm.carried==farm.milk_pail,"Carry milk pail")
    player.position=Vector3(-14.3,.03,11.)
    check(farm.interact(false).begins_with("R   Вылить молоко"),"Tank in reach")
    farm.interact(true)
    farm.moves.finish()
    check(farm.money==25 and milking.pail==0.,"Paid on pouring: %d"%farm.money)
    player.position=Vector3(-9.4,.03,-5.)
    farm.interact(true)
    farm.moves.finish()
    check(farm.carried==null and farm.milk_pail.position==farm.spot,"Pail back under the cow")
    milking.pail=milking.capacity
    check(milking.squeeze(1,0)==0.,"Full pail stops milking")
    milking.pail=0.
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    farm.moves.finish()
    herd.advance(0.,true)
    check(herd.at_stool==-1,"Cow released")
    for i in 300:herd.advance(.05,false)
    check(herd.at_stool==1 and milking.dirt[1]>0 and milking.left(1)==5.,"Next cow arrives dirty and full")
    for i in 200:
        milking.refresh(1)
        check(milking.dirt[1]>=.55 and milking.dirt[1]<=1.,"Dirt on arrival %.2f"%milking.dirt[1])
    herd.pose(0.)
    # One pail of water for two cows, the cleanest and the dirtiest, with slow and fast mouse motion.
    for motion in [4.,20.,160.]:
        for pair in [[.55,1.],[1.,.55]]:
            farm.set_level(farm.Fill.FRESH)
            for dirt in pair:
                milking.refresh(1)
                milking.dirt[1]=dirt
                dips=0
                while milking.dirt[1]>0. and farm.contents==farm.Fill.FRESH:
                    farm.interact(true)
                    farm.moves.finish()
                    dips+=1
                    sweep(milking,1,motion)
                check(milking.dirt[1]==0. and dips==3,"Dirt %.2f, motion %d: three dips, took %d"%[dirt,motion,dips])
            check(farm.contents==farm.Fill.MUDDY,"The water is muddy after two cows")
    print("Milking checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
