extends SceneTree

# One cow through the hand loop: wash, milk both pairs, carry to the tank, get paid, call the next cow.
var failures=[]
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)
# The left button pressed, held for the given seconds and released. The mouse goes so many pixels down in the first frames.
func press(milking,time,way=0.):
    for i in roundi(time*60.):
        if way and i<10:milking.work(Vector2(3.,way*.1))
        milking.hold(1./60.)
        milking.advance(1./60.)
    milking.release()
    milking.advance(milking.OPEN*milking.brisk)
# Rows of the cloth past both rims of the udder as it looks from LEAN, up and down, until it is dry or the udder is clean.
func sweep(milking,j,pixels=20.):
    milking.advance(milking.SOAK)
    var way=0.
    while milking.cloth>0. and milking.dirt[j]>0. and way<20000.:
        milking.work(Vector2(pixels if int(way/480.)%2 else -pixels,(2. if int(way/2400.)%2 else -2.)*pixels/20.))
        way+=pixels
# The key E.
func rise(farm):
    var e=InputEventAction.new()
    e.action="seat"
    e.pressed=true
    farm.player.press(e)
    farm.moves.finish()
    # The player gets up at the end of the frame.
    await process_frame
    farm.moves.finish()
func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.get_node("Player")
    var herd=farm.get_node("Herd")
    var milking=farm.milking
    player.set_physics_process(false)
    herd.set_process(false)
    await process_frame
    var heard={}
    farm.sound.heard.connect(func(n,_at):heard[n]=true)
    # Before the first frame nothing is heard, see play() in scripts/sound.gd.
    farm.sound.clock=1.
    # Cows start on the meadow: bring the first one to the stool and let the queue fill behind her.
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 1200:herd.advance(.05,false)
    check(herd.at_stool==0 and milking.dirt[0]>0 and milking.left(0)==4.,"Dirty full cow at the stool")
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
    check(milking.rag and hands.cloth.visible and hands.model(1).visible and not farm.pail.get_node("Cloth").visible,"The hand holds the cloth, the rim of the pail is bare")
    var on_skin=hands.cloth.global_position.distance_to(herd.get_child(0).to_global(milking.swab))
    check(on_skin<.08,"The cloth is at the udder, %.3f m off"%on_skin)
    # Led to the hind leg it lies in front of it instead of running into it.
    var cow=herd.get_child(0)
    var eye=cow.to_local(player.eyes.global_position)
    for high in [.68,.62,.57,.52,.46]:
        milking.lead=Vector2(milking.REACH.position.x,high)
        milking.follow(eye)
        for i in 60:hands._process(1./60.)
        var sheet=cow.global_transform.affine_inverse()*hands.cloth.global_transform
        var deep=0.
        for x in [-.1,0.,.1]:for z in [-.115,0.,.115]:
            var p=sheet*Vector3(x,.015,z)
            var hit=milking.leg.intersect_ray(p+Vector3(.3,0.,0.),Vector3.LEFT)
            if hit:deep=maxf(deep,hit.position.x-p.x)
        check(hands.ahead>.02 and deep<.015 and cow.to_local(hands.at).distance_to(milking.swab)<.13,"The cloth at the leg, height %.2f: %.3f in front, %.3f too deep"%[high,hands.ahead,deep])
    milking.aim(eye)
    for i in 60:hands._process(1./60.)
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
    # The last mud does not vanish at once: the cloth stays a moment, the mud fades.
    milking.film[0]=1.
    milking.advance(.01)
    check(milking.rag,"The cloth is still on the clean udder")
    for i in 45:milking.show_state(1./60.)
    check(milking.film[0]>.3 and milking.film[0]<.7,"Half of the last mud is gone: %.2f"%milking.film[0])
    for i in 60:milking.show_state(1./60.)
    check(milking.film[0]==0.,"And then all of it: %.2f"%milking.film[0])
    milking.advance(milking.STAYS)
    for i in 20:hands._process(.05)
    check(not milking.rag and not hands.cloth.visible and farm.pail.get_node("Cloth").visible,"The cloth goes back on the rim of the pail")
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
    # Level 1: the button closes the hand, the mouse pulls it down.
    press(milking,1.)
    for i in 60:press(milking,.05)
    check(milking.pail==0. and milking.pull[0]==0.,"Neither holding nor clicking milks without a pull")
    milking.work(Vector2(0.,milking.PULL*.5))
    for i in 30:milking.hold(1./60.)
    check(is_equal_approx(milking.pail,.125) and is_equal_approx(milking.pull[0],.5) and milking.jet[0]>0.,"Half the way of the mouse is half a stroke")
    milking.work(Vector2(0.,-milking.PULL*.4))
    for i in 30:milking.hold(1./60.)
    milking.work(Vector2(0.,milking.PULL*.4))
    for i in 30:milking.hold(1./60.)
    check(is_equal_approx(milking.pail,.125) and is_equal_approx(milking.pull[0],.5),"Up and down again on the same way gives no milk")
    milking.release()
    milking.advance(milking.OPEN*milking.brisk)
    check(is_equal_approx(milking.pail,.125) and milking.pull[0]==0.,"An early release keeps the milk and lets the teat go")
    milking.milk[0][0]=1.
    milking.pail=0.
    var low=milking.tip(0,0).y
    # A flick of the mouse does not make the hand faster than it is.
    milking.work(Vector2(0.,5000.))
    var pulled=0
    while milking.drag[0]<1. and pulled<100:
        milking.hold(1./60.)
        milking.advance(1./60.)
        pulled+=1
    check(milking.brisk==1.5 and absf(pulled/60.-(milking.QUICK+milking.SHUT)*1.5)<.03,"A stroke takes %.2f s at least"%(pulled/60.))
    for i in 120:
        milking.work(Vector2(0.,20.))
        milking.hold(1./60.)
        milking.advance(1./60.)
    check(is_equal_approx(milking.pail,.25) and is_equal_approx(milking.milk[0][0],.75) and milking.milk[0][1]==1. and milking.pull[0]==1.,"At the bottom the milk stops until the button is let go: %.3f l"%milking.pail)
    # The hand shuts the teat off at its base, pulls it down, opens and goes back up.
    check(milking.clasp[0]==1. and is_equal_approx(milking.fist(0,0,0).y,milking.BASE-milking.WAY+.0188*.25),"The fist is at the end of the teat")
    milking.release()
    for i in 12:milking.advance(1./60.)
    var half=milking.fist(0,0,0).y
    check(milking.clasp[0]==0. and milking.pull[0]==0. and half>milking.BASE-milking.WAY*.8 and half<milking.BASE,"The open hand is on its way back up: %.3f"%half)
    milking.advance(milking.OPEN*milking.brisk)
    press(milking,.75,milking.PULL)
    check(milking.active==0 and is_equal_approx(milking.milk[0][0],.5) and milking.milk[0][1]==1.,"The next press takes the same teat again")
    # Getting up in the middle puts the pail down, the cow waits with the rest of her milk, and the pail comes back to a player who sits.
    var given=milking.pail
    for litres in [given,milking.capacity]:
        milking.pail=litres
        await rise(farm)
        check(not player.seated and herd.tray==0. and farm.milk_pail.position.is_equal_approx(farm.PARKED),"The pail goes down when the player gets up")
        for i in 1200:herd.advance(.05,false)
        check(herd.at_stool==0 and not herd.clearing and herd.tray==0. and is_equal_approx(milking.left(0),3.5) and milking.pail==litres,"The cow stays with her milk, and the pail with its own: %.2f, %.2f"%[milking.left(0),milking.pail])
        player.toggle_seat()
        farm.moves.finish()
        for i in 40:herd.advance(.05,false)
        check(herd.tray==1. and farm.milk_pail.position.is_equal_approx(farm.UNDER) and milking.pail==litres,"It is back under the washed udder")
    milking.pail=given
    var presses=2
    for k in 200:
        if milking.left(0)==0.:break
        press(milking,1.2,milking.PULL)
        presses+=1
        if presses==4:check(milking.milk[0][0]==0. and milking.milk[0][1]==1.,"One teat empty, now the other hand works")
        if presses==8:
            check(milking.milk[0][0]+milking.milk[0][1]==0. and milking.at==[2,3],"Near pair empty, both hands move to the far pair")
            check(milking.tip(0,0).y>low+.01,"The empty quarter draws its teat up")
    check(milking.left(0)==0. and is_equal_approx(milking.pail,4.) and milking.capacity==12. and presses==16,"One cow fills a third of the pail in %d presses"%presses)
    herd.pose(0.)
    milking.pull[2]=1.
    milking.show_state(.03)
    check(milking.sway[2]>0. and milking.streams[2].visible,"The bag gives way and the stream falls")
    for i in 90:
        milking.advance(1./60.)
        milking.show_state(1./60.)
    check(absf(milking.sway[2])<.01 and milking.slosh.length()<.05 and milking.head==[0.,0.,0.,0.],"The bag settles, the streams end")
    await rise(farm)
    player.position=Vector3(-9.4,.03,-5.)
    check(farm.interact(false)=="R   Взять ведро для молока","Milk pail is nearer than the wash pail")
    farm.interact(true)
    farm.moves.finish()
    check(farm.carried==farm.milk_pail,"Carry milk pail")
    player.position=Vector3(-14.3,.03,11.)
    check(farm.interact(false).begins_with("R   Вылить молоко"),"Tank in reach")
    farm.interact(true)
    farm.moves.finish()
    check(farm.money==20 and milking.pail==0.,"Paid on pouring: %d"%farm.money)
    player.position=Vector3(-9.4,.03,-5.)
    farm.interact(true)
    farm.moves.finish()
    check(farm.carried==null and farm.milk_pail.position==farm.PARKED,"Pail back beside the stool")
    milking.pail=milking.capacity
    check(milking.squeeze(1,0)==0.,"Full pail stops milking")
    milking.pail=0.
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    farm.moves.finish()
    herd.advance(0.,true)
    check(herd.at_stool==-1,"Cow released")
    for i in 300:herd.advance(.05,false)
    check(herd.at_stool==1 and milking.dirt[1]>0 and milking.left(1)==4.,"Next cow arrives dirty and full")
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
    # The same hands give the same milk on a slow and on a fast computer.
    var flow=[]
    milking.brisk=.5
    milking.pulled=false
    milking.both=true
    milking.steady=true
    herd.tray=1.
    for fps in [20,60,300]:
        milking.down=false
        milking.work_on(1.)
        milking.milk[1]=[50.,50.,50.,50.]
        milking.pail=0.
        milking.capacity=100.
        milking.down=true
        for i in 10*fps:
            milking.work_on(1./fps)
            hands._process(1./fps)
        flow.append(milking.pail)
    check(flow.min()>5. and flow.max()-flow.min()<=.25,"Milk in 10 s at 20, 60 and 300 frames a second: %s"%[flow])
    for n in ["Squeeze","LastDrops","SquirtFull"]:check(heard.has(n),"Heard: "+n)
    for n in ["Wipe","WipeDry"]:check(farm.sound.said.has(n),"Heard: "+n)
    # Only the current cow should move with a pull. New cows duplicate an existing material.
    var slot=milking.slot()
    herd.held[slot]=0
    milking.sway[0]=.4
    milking.show_state(0.)
    var first=herd.get_child(0).get_node("Rig/Hide").material_override
    check(is_equal_approx(first.get_shader_parameter("pull").x,.4),"The current cow receives the pull")
    herd.grow(15)
    herd.held[slot]=-1
    milking.milk[0][0]=milking.quota*.25
    milking.show_state(0.)
    check(first.get_shader_parameter("pull")==Vector4.ZERO and first.get_shader_parameter("milk").x==.25,"The previous cow releases and her milk still updates")
    var bought=herd.get_child(14).get_node("Rig/Hide").material_override
    check(bought.get_shader_parameter("pull")==Vector4.ZERO and bought.get_shader_parameter("milk")==Vector4.ONE,"A new cow starts full without inheriting a pull")
    print("Milking checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
