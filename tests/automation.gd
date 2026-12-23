extends "res://tests/herd.gd"

# Machines: every stage and level bought and measured, slots 2..4, a whole day on machines, the end of the hand slot.
var player
var milking
var up
var m

func farm_with(money):
    if farm:
        farm.queue_free()
        await process_frame
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.player
    herd=farm.herd
    milking=farm.milking
    up=farm.upgrades
    m=farm.machines
    player.set_physics_process(false)
    for n in [herd,farm,m,milking]:n.set_process(false)
    farm.money=money
    await process_frame

func buy(key,n=1):
    for i in n:check(up.buy(key),"Buy %s level %d"%[key,up.level[key]+1])

func step(n=1):
    for i in n:
        herd.advance(.05)
        m.advance(.05)

# Seconds the machines need until done() while the herd stands still.
func seconds(done):
    var n=0
    while not done.call() and n<1200:
        m.advance(.05)
        n+=1
    return n*.05

func dirty(j):
    milking.dirt[j]=1.

func full(j):
    milking.dirt[j]=0.
    milking.milk[j]=[milking.quota,milking.quota,milking.quota,milking.quota]

func run():
    await stages()
    await cloth_at_bay()
    await day()
    print("Automation checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)

func stages():
    await farm_with(100000)
    check(herd.halt==[true,false,false,false] and m.bays.all(func(b):return b.mesh==null),"No machines at the start")
    while herd.at_stool<0:step()
    step(1200)
    # Washing: works on the hand slot as soon as it is bought, takes water from the wash pail.
    buy("wash",3)
    check(m.wash==1 and m.bays[0].mesh!=null and m.bays[1].mesh==null,"Autowasher stands on slot 1 while the others are closed")
    dirty(0)
    farm.set_level(farm.Fill.MUDDY)
    m.advance(2.)
    check(milking.dirt[0]==1. and m.state(0)[0]==2,"Autowasher waits for clean water")
    var reach=.4
    for level in 3:
        if level:buy("wash")
        farm.set_level(farm.Fill.FRESH)
        dirty(0)
        var t=seconds(func():return milking.dirt[0]==0.)
        check(absf(t-reach-up.WASH[0][level])<.11,"Autowasher level %d washes in %.2f s"%[level+1,t-reach])
        var cows=1
        while farm.contents==farm.Fill.FRESH and cows<20:
            dirty(0)
            seconds(func():return milking.dirt[0]==0.)
            cows+=1
        check(cows==up.WATER[level],"Autowasher level %d: a pail lasts %d cows"%[level+1,cows])
        seconds(func():return m.brush[0]==0.)
    for level in 3:
        buy("wash")
        dirty(0)
        var t=seconds(func():return milking.dirt[0]==0.)
        check(farm.contents==farm.Fill.MUDDY and absf(t-reach-up.WASH[1][level])<.11,"Automatic washer level %d needs no pail, %.2f s"%[level+1,t-reach])
        seconds(func():return m.brush[0]==0.)
    check(up.price("wash")==-1,"Washing branch is complete")
    # Slots 2..4 open with the whole hand stage.
    buy("milk",2)
    buy("collect",2)
    check(not up.slots_open() and up.locked("milk") and not up.buy("milk"),"Milking machine waits while cow changing is at level 1")
    up.refresh()
    check(up.rows.get_child(7).text=="Нужны слоты 2–4 · 300" and up.rows.get_child(7).disabled,"The menu says what the machine waits for")
    buy("swap",2)
    check(up.slots_open() and m.bays[3].mesh!=null and herd.halt==[true,false,false,false],"All hand labour at level 3 opens slots 2..4, cows stop there once there are machines")
    buy("milk")
    check(herd.halt==[true,true,true,true],"Milking machines on slots 2..4")
    # Distribution: the far slots fill first.
    herd.release(0)
    step(700)
    check(herd.held==[4,3,2,1],"Cows take slots 4, 3, 2, 1 in the order they come: %s"%[herd.held])
    # Cups by hand on slot 2.
    full(3)
    player.position=Vector3(-6.35,.03,-4.5)
    check(milking.slot()==1 and farm.interact(false).begins_with("R   Надеть стакан"),"Cups on offer in front of slot 2")
    seconds(func():return m.claw[1]==1.)
    m.advance(1.)
    check(milking.left(3)==5.,"No cups, no milk")
    farm.interact(true)
    farm.moves.finish()
    m.advance(1.)
    check(milking.milk[3][0]<1.25 and milking.milk[3][1]==1.25,"One cup milks one quarter")
    for i in 3:
        farm.interact(true)
        farm.moves.finish()
    check(m.cups[1].size()==4 and m.bare(1)==-1,"Four cups on")
    milking.pail=0.
    for level in 3:
        if level:buy("milk")
        full(3)
        milking.pail=0.
        m.cups[1]=[0,1,2,3]
        m.claw[1]=1.
        var t=seconds(func():return m.served(3))
        check(absf(t-up.SUCK[0][level])<.11 and is_equal_approx(milking.pail,5.),"Milking machine level %d: %.2f s"%[level+1,t])
    check(m.state(1)==[2,"Корова подоена · F отпустить"],"Without the sensor the cow waits for F")
    full(2)
    full(3)
    milking.pail=milking.capacity
    m.cups[1]=[0,1,2,3]
    m.advance(1.)
    check(milking.left(3)==5. and m.state(1)==[2,milking.full()],"Machines wait for a full pail")
    for level in 3:
        buy("milk")
        full(3)
        milking.pail=0.
        m.cups[1]=[]
        m.claw[1]=1.
        var t=seconds(func():return m.served(3))
        check(absf(t-up.SUCK[1][level])<.11,"Machine puts the cups on itself, level %d: %.2f s"%[level+1,t])
    buy("yields",2)
    full(3)
    milking.pail=0.
    m.claw[1]=1.
    var rich=seconds(func():return m.served(3))
    check(absf(rich-up.SUCK[1][2])<.11 and is_equal_approx(milking.pail,12.),"The machine empties a 12 l cow in the same time: %.2f s"%rich)
    # Collecting.
    var purse=farm.money
    for level in 3:
        purse-=up.price("collect")
        buy("collect")
        check(milking.capacity==up.TRAY[level],"Tray level %d holds %d l"%[level+1,milking.capacity])
    milking.pail=70.
    player.position=Vector3(-10.,.03,-3.6)
    check(farm.interact(false)=="R   Слить лоток в резервуар   +350","Tray in reach: "+farm.interact(false))
    farm.interact(true)
    farm.moves.finish()
    check(farm.money==purse+350 and milking.pail==0.,"The tray empties into the tank and pays at once")
    for level in 3:
        purse=farm.money-up.price("collect")
        buy("collect")
        milking.pail=8.
        var t=seconds(func():return milking.pail==0.)
        check(absf(t-8./up.FLOW[level])<.11 and absi(farm.money-purse-40)<=1,"Milk drains by itself, level %d: %.2f s, +%d"%[level+1,t,farm.money-purse])
    # Sensor.
    for level in 3:
        buy("swap")
        milking.dirt[4]=0.
        milking.milk[4]=[0.,0.,0.,0.]
        herd.held[0]=4
        m.last[0]=-1
        var t=seconds(func():return herd.held[0]<0)
        check(absf(t-maxf(.05,up.SENSE[level]))<.11,"Sensor level %d lets the cow go after %.2f s"%[level+1,t])
    up.refresh()
    check(up.BRANCHES.all(func(b):return up.price(b.key)==-1) and up.rows.get_child(2).text=="Всё куплено","The whole tree is bought")

# Milking machine without an autowasher: the player washes with the cloth in front of the slot, the wash pail in hand.
func cloth_at_bay():
    await farm_with(100000)
    for key in ["wash","milk","collect","swap"]:buy(key,2)
    buy("milk")
    while herd.held[3]<0:step()
    step(40)
    # The cloth touches the cow where she is drawn.
    herd.pose(0.)
    var j=herd.held[3]
    dirty(j)
    farm.set_level(farm.Fill.FRESH)
    player.position=Vector3(-1.35,.03,-4.5)
    check(not milking.scrubbing(),"Dry cloth")
    farm.carry(farm.pail)
    check(farm.interact(true)=="R   Смочить тряпку" and milking.scrubbing(),"Dip the cloth in the carried pail")
    milking.advance(milking.SOAK)
    for i in 400:
        if milking.dirt[j]==0.:break
        if milking.cloth==0.:
            farm.set_level(farm.Fill.FRESH)
            farm.interact(true)
            farm.moves.finish()
            milking.advance(milking.SOAK)
        # Rows from end to end, up and down.
        milking.work(Vector2(20 if i/20%2==0 else -20,-3 if i/80%2 else 3))
    check(milking.dirt[j]==0.,"Udder washed at slot 4")
    for i in 60:milking.hold(1./60.)
    check(milking.left(j)==5.,"No hand milking at a machine slot")
    farm.carry(null)
    herd.release(3)
    check(herd.held[3]<0 and herd.done[j],"F lets the cow go from the machine slot")

# A slow player on half automatic machines: changes the water, puts on the cups once every slot is taken or after a long wait,
# empties the tray, milks the hand slot with the held button and lets the cows go with F.
var sales=0
func tend(waited):
    if farm.contents!=farm.Fill.FRESH:farm.set_level(farm.Fill.FRESH)
    if milking.pail>30.:
        farm.sell()
        sales+=1
    if waited>25. or herd.held.all(func(j):return j>=0):
        for k in range(1,4):
            while m.bare(k)>=0:m.attach(k,true)
        milking.hold(.05)
        milking.advance(.05)
    for k in 4:
        if herd.held[k]>=0 and m.standing(herd.held[k]) and m.served(herd.held[k]) and m.claw[k]==0.:herd.release(k)

func day():
    await farm_with(100000)
    # Hand labour first: the milking machine waits for the slots.
    for b in up.BRANCHES:buy(b.key,2)
    for key in ["wash","milk","collect"]:buy(key)
    check(not up.automatic() and not farm.hands_free(),"Half automatic: the stool is still needed")
    farm.money=0
    sales=0
    var n=herd.get_child_count()
    var used=[0,0,0,0]
    var visits=[]
    for j in n:visits.append(0)
    var was=herd.held.duplicate()
    var worst=INF
    var unserved=0
    var by_hand=-1
    var lap_end=[]
    var waited=0.
    var t=0.
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    farm.moves.finish()
    while not herd.day_over and t<3000.:
        if not farm.retired:
            waited=waited+.05 if herd.held.any(func(j):return j>=0) else 0.
            tend(waited)
        for k in 4:
            if herd.held[k]!=was[k]:
                if was[k]>=0 and not m.served(was[k]):unserved+=1
                was[k]=herd.held[k]
                waited=0.
        step()
        t+=.05
        for k in 4:
            if herd.held[k]!=was[k]:
                if was[k]>=0 and not m.served(was[k]):unserved+=1
                if herd.held[k]>=0:
                    used[k]+=1
                    visits[herd.held[k]]+=1
                was[k]=herd.held[k]
        if herd.lap>lap_end.size():lap_end.append(t)
        # Second lap: the last stages are bought while a cow waits at the stool, and the stool is put away.
        if herd.lap==1 and not farm.retired and herd.at_stool>=0 and not m.served(herd.at_stool):
            print("Slots used with the player's help: ",used)
            check(used.all(func(u):return u>0),"Every slot worked: %s"%[used])
            by_hand=used[0]
            var purse=farm.money
            farm.money=100000
            for b in up.BRANCHES:buy(b.key,(b.stages.size()-1)*3+1-up.level[b.key])
            farm.money=purse
            check(up.automatic() and farm.hands_free(),"Every branch at its last stage")
            # She goes on to a machine, so this stop does not count.
            visits[was[0]]-=1
            was[0]=-1
            retire()
        if roundi(t*20.)%5==0:
            herd.pose(t)
            worst=minf(worst,closest()[0])
    print("Laps end at %s s, slots used %s, closest %.2f m, money %d"%[lap_end,used,worst,farm.money])
    check(farm.retired,"The stool was put away during the day")
    check(herd.day_over and herd.lap==3,"Three laps on machines")
    check(visits.all(func(v):return v==3),"Every cow served once a lap: %s"%[visits])
    check(unserved==0,"No cow leaves unserved: %d"%unserved)
    check(used[0]==by_hand,"Nobody stops at slot 1 after the stool is gone")
    check(absf(farm.money-n*3*25)<=1.+sales*.5,"All milk of the day is paid: %d of %d"%[farm.money,n*3*25])
    check(worst>.6,"Cows never overlap: %.2f m"%worst)

func retire():
    var j=herd.at_stool
    player.toggle_seat()
    farm.moves.finish()
    # The capsule comes back at the end of the frame.
    player.position=Vector3(-9.3,.03,-3.9)
    check(farm.interact(false)=="R   Убрать табурет в угол","Stool on offer once everything is automatic: "+farm.interact(false))
    farm.interact(true)
    farm.moves.finish()
    var scene=farm.scene
    scene.set_process(false)
    check(farm.retired and scene!=null and not player.enabled and herd.at_stool<0 and not herd.done[j],"The scene starts, the waiting cow walks on unmilked")
    check(not farm.milk_pail.visible and m.bays[0].mesh==null and m.bays[1].mesh!=null,"Slot 1 is cleared")
    var stool=player.seat
    var lifted=0.
    var eye=Vector3.ZERO
    for i in 200:
        if farm.scene==null:break
        if scene.t<scene.DARK:lifted=maxf(lifted,stool.global_position.y)
        eye=player.eyes.global_position
        scene.advance(.05)
    check(lifted>.4,"Stool lifted in the hands: %.2f m"%lifted)
    check(farm.scene==null and player.enabled,"The scene ends and gives control back")
    check(eye.distance_to(player.eyes.global_position)<.01,"The view does not jump at the end of the scene: %.3f m"%eye.distance_to(player.eyes.global_position))
    check(stool.global_position.distance_to(Vector3(3.15,0.,-3.25))<.01 and scene.CORNER.is_equal_approx(stool.global_transform),"Stool in the barn corner")
    check(player.global_position.distance_to(scene.STAND)<.01 and absf(player.eyes.rotation.z)<.001,"Player stands in the barn")
    player.global_position=stool.global_position+Vector3(.9,.03,0.)
    player.toggle_seat()
    farm.moves.finish()
    check(not player.seated and not farm.hands_free() and farm.interact(false)=="","The stool stays in its corner")
