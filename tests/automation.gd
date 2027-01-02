extends SceneTree

# Machines: the autowasher, the milking machine at the stool, the machines on slots 2..4, the pipes and the sensor, each bought and
# measured, then a day in which every litre is counted, and the end of the hand slot.
var failures=[]
var farm
var herd
var player
var milking
var up
var m
var heard={}
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)

func farm_with(money):
    if farm:
        farm.queue_free()
        await process_frame
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.sound.heard.connect(func(n,_at):heard[n]=true)
    player=farm.player
    herd=farm.herd
    milking=farm.milking
    up=farm.upgrades
    m=farm.machines
    player.set_physics_process(false)
    for n in [herd,farm,m,milking]:n.set_process(false)
    farm.money=money
    await process_frame

# Buy a skill with everything it grows from.
func buy(key):
    if up.has(key):return
    up.needs[key].map(buy)
    check(up.buy(key),"Buy "+key)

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

func full(j):
    milking.dirt[j]=0.
    milking.milk[j]=[milking.quota,milking.quota,milking.quota,milking.quota]

func sit():
    player.position=Vector3(-8.2,.03,-3.9)
    player.toggle_seat()
    farm.moves.finish()

func run():
    await stool()
    await intake()
    await sold()
    await bays()
    await day()
    # The sounds of the machines, see scripts/sound.gd.
    for n in ["CupOn","CupOff","Sensor","Funnel"]:check(heard.has(n),"Heard: "+n)
    for n in ["Washer","Milker","Hose"]:check(farm.sound.said.has(n),"Heard: "+n)
    print("Automation checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)

func stool():
    await farm_with(100000)
    check(herd.halt==[true,false,false,false] and m.stands.all(func(b):return b.mesh==null) and m.line.mesh==null,"No machines at the start")
    sit()
    while herd.at_stool<0:step()
    step(100)
    # Washing: takes water from the wash pail.
    buy("washer")
    # The bigger water pails came with it, here they are measured one by one.
    for key in ["water4","water6"]:up.level[key]=0
    up.apply()
    check(m.wash and m.stands[0].mesh!=null and m.stands[1].mesh==null,"The autowasher stands at the stool")
    milking.dirt[0]=1.
    farm.set_level(farm.Fill.MUDDY)
    m.advance(2.)
    check(milking.dirt[0]==1. and m.state(0)[0]==2,"The autowasher waits for clean water")
    for level in 3:
        if level:
            buy(["brush1","brush2"][level-1])
            buy(["water4","water6"][level-1])
        farm.set_level(farm.Fill.FRESH)
        milking.dirt[0]=1.
        var t=seconds(func():return milking.dirt[0]==0.)
        check(absf(t-.4-up.WASH[level])<.11,"Autowasher level %d washes in %.2f s"%[level+1,t-.4])
        var cows=1
        while farm.contents==farm.Fill.FRESH and cows<20:
            milking.dirt[0]=1.
            seconds(func():return milking.dirt[0]==0.)
            cows+=1
        check(cows==up.WATER[level],"Water pail level %d lasts for %d cows"%[level+1,cows])
        seconds(func():return m.brush[0]==0.)
    buy("spring")
    milking.dirt[0]=1.
    seconds(func():return milking.dirt[0]==0.)
    check(farm.contents==farm.Fill.MUDDY and milking.dirt[0]==0.,"Own water needs no pail")
    seconds(func():return m.brush[0]==0.)
    # The milking machine at the stool: the cups go on in one go, the held button pumps, any yield in the same time.
    herd.advance(1.)
    herd.advance(1.)
    var under=herd.tray
    buy("rig")
    for i in 40:herd.advance(.05)
    check(under==1. and herd.tray==0. and m.handle.visible,"With the machine the pail stays beside the stool")
    full(0)
    milking.pail=0.
    # A stroke for the cat that was not over yet does not hold the button of the machine.
    milking.treat=true
    milking.hold(1.)
    check(not milking.treat,"The machine does not work by itself")
    check(milking.pail==0. and farm.interact(false)=="R   Надеть стаканы","Without the cups no milk: "+farm.interact(false))
    farm.interact(true)
    farm.moves.finish()
    check(m.cups[0].size()==4 and m.carried==1. and farm.interact(false)=="" and milking.hint()=="ЛКМ   Доить","All four cups in one go: "+milking.hint())
    m.show_state(0.)
    for q in 4:check(m.cup_meshes[0][q].position.distance_to(milking.tip(0,q))<.01,"Cup %d is on its teat"%q)
    for level in 3:
        if level:buy(["pump1","pump2"][level-1])
        for litres in ["","milk8","milk12"] if level==2 else [""]:
            if litres:buy(litres)
            full(0)
            milking.pail=0.
            milking.capacity=99.
            var n=0
            while milking.left(0)>.001 and n<1000:
                milking.hold(.05)
                n+=1
            check(absf(n*.05-up.PUMP[level])<.11 and is_equal_approx(milking.pail,milking.quota*4.),"Pump level %d: %.1f l in %.2f s"%[level+1,milking.pail,n*.05])
    up.apply()
    full(0)
    milking.pail=milking.capacity-1.
    for i in 60:milking.hold(.05)
    check(is_equal_approx(milking.pail,milking.capacity) and is_equal_approx(milking.left(0),milking.quota*4.-1.) and "полное" in milking.hint(),"The pump stops at a full pail: %.2f"%milking.left(0))
    # The player pats her: the cups come off first.
    full(0)
    milking.milk[0]=[0.,0.,0.,0.]
    player.send()
    farm.moves.finish()
    check(herd.at_stool<0 and herd.done[0] and m.cups[0].is_empty() and m.carried==0.,"The cups come off before the cow goes")

# How many edges of the intake go through a thing, a mesh at rest in the frame of its node.
func through(tree,node):
    var into=node.global_transform.affine_inverse()*m.intake.global_transform
    var f=m.intake.mesh.get_faces()
    var n=0
    for i in range(0,f.size(),3):for k in 3:n+=int(not tree.intersect_segment(into*f[i+k],into*f[i+(k+1)%3]).is_empty())
    return n

# Seconds until the pail or the intake is at one end of its way.
func ride(goal):
    var n=0
    while herd.tray!=goal and n<200:
        step()
        n+=1
    return n*.05

# With the pipes an intake comes from behind the deck in place of the milk pail, and only for a player on the stool.
func intake():
    await farm_with(100000)
    check(not m.intake.visible,"No intake before the pipes")
    sit()
    while herd.at_stool<0:step()
    step(40)
    var j=herd.at_stool
    full(j)
    ride(1.)
    check(farm.milk_pail.visible and farm.milk_pail.position.is_equal_approx(farm.UNDER),"Without the pipes the pail goes under the udder")
    # Bought while the pail with some milk is there.
    milking.pail=3.
    buy("pail24")
    buy("sprint")
    var purse=farm.money
    buy("pipes")
    check(farm.money==purse-1200 and not farm.milk_pail.visible and m.intake.visible and herd.tray==0.,"The pail is gone, the intake is still behind the deck")
    step()
    check(farm.money==purse-1200+15 and milking.pail==0.,"The milk in the pail is paid: %d"%[farm.money-purse+1200])
    check(farm.milk_pail.get_node("Solid/Box").disabled==false,"The pail is solid until the end of the frame")
    await physics_frame
    check(farm.milk_pail.get_node("Solid/Box").disabled,"Nobody runs into the pail that is gone")
    milking.work(Vector2(0.,milking.PULL))
    milking.hold(1.)
    check(milking.left(j)==milking.quota*4.,"No milk before the intake is there")
    check(not milking.hands.tray() and milking.hands.wanted()==[null,null],"The hands leave the intake alone")
    var planks=farm.get_node("Platform/Larch planks")
    var wood=planks.mesh.generate_triangle_mesh()
    var top=m.intake.mesh.get_aabb().end.y
    m.reach(0.)
    check(m.intake.position.y+top<.45,"Away it is lower than the deck: %.2f"%(m.intake.position.y+top))
    herd.pose(0.)
    var hits=0
    for i in 27:
        m.reach(i/26.)
        hits+=through(milking.body,herd.get_child(j))+through(wood,planks)
    check(hits==0,"On its way it passes the cow, the boards, the posts and the rails: %d"%hits)
    var t=ride(1.)
    m.show_state(0.)
    var mouth=m.pool.global_position
    check(t<herd.TURN+.06 and Vector2(mouth.x-farm.UNDER.x,mouth.z-farm.UNDER.z).length()<.01,"After %.2f s its funnel is under the udder, %s"%[t,mouth])
    # Strokes until the near pair has given something: the milk falls into the funnel and is paid.
    purse=farm.money
    var wet=0.
    var off=0.
    for k in 4:
        milking.release()
        milking.advance(1.)
        for i in 40:
            milking.down=true
            milking.work(Vector2(0.,20.))
            milking.hands._process(.02)
            milking.hold(.02)
            milking.advance(.02)
            milking.show_state(.02)
            m.advance(.02)
            m.show_state(.02)
            wet=maxf(wet,m.fed)
            for q in 4:
                var s=milking.streams[q]
                if not s.visible:continue
                var end=s.global_transform*Vector3(0.,-.5,0.)-m.pool.global_position
                if end.y<.021:off=maxf(off,Vector2(end.x,end.z).length())
    milking.down=false
    milking.release()
    var given=milking.quota*4.-milking.left(j)
    check(given>.7 and milking.pail==0. and absf(farm.money+farm.due-purse-given*5.)<.01,"Every stroke is paid at once: %.2f l, %.2f"%[given,farm.money+farm.due-purse])
    check(wet>.2 and off>0. and off<.07,"The streams fall into the funnel: %.2f, %.3f"%[wet,off])
    # Up and down again beside a cow that still has milk.
    player.toggle_seat()
    farm.moves.finish()
    t=ride(0.)
    step(40)
    check(t<herd.TURN+.06 and herd.tray==0. and herd.at_stool==j,"It goes away when the player gets up, the cow stays")
    sit()
    ride(1.)
    check(herd.tray==1. and herd.at_stool==j,"It comes back when the player sits down again")
    # She goes only after it is away.
    milking.milk[j]=[0.,0.,0.,0.]
    check(player.parting(),"The pipes need no pail to let her go")
    player.send()
    check(farm.moves.queue.size()==2 and not farm.moves.queue.any(func(b):return b.has("follow")),"No beat for the pail before the pat")
    step()
    check(herd.tray<1. and herd.at_stool==j,"It leaves during the pat")
    farm.moves.finish()
    check(herd.at_stool<0 and not herd.clearing,"The cow is let go")
    while herd.tray>0.:
        check(herd.distance[j]==0.,"She waits for the intake")
        step()
    step(4)
    check(herd.distance[j]>0.,"Then she goes")
    while herd.at_stool<0:step()
    step(100)
    check(herd.tray==0. and milking.dirt[herd.at_stool]>0.,"For a dirty udder it stays away")
    # The milking machine at the stool has its own hose to the pipe.
    full(herd.at_stool)
    ride(1.)
    buy("rig")
    check(not m.intake.visible and m.handle.visible,"The milking machine needs no intake")
    step(60)
    farm.interact(true)
    farm.moves.finish()
    purse=farm.money
    var due=farm.due
    for i in 130:
        milking.hold(.05)
        m.advance(.05)
    check(milking.left(herd.at_stool)==0. and absf(farm.money+farm.due-due-purse-20.)<.01,"The pump sends the milk into the pipe")

# The pipes are bought while the player does something with the milk pail: nothing is lost and nothing is paid twice.
func sold():
    for when in ["take","carry","pour","put"]:
        await farm_with(1200)
        for key in ["sprint","pail16","pail24"]:up.level[key]=1
        up.apply()
        milking.pail=6.
        player.position=Vector3(-9.4,.03,-4.4)
        if when!="take":farm.carry(farm.milk_pail)
        if when=="pour":player.position=Vector3(-14.8,.03,9.6)
        if when!="carry":
            farm.interact(true)
            for i in 4:farm.moves.advance(.1)
            check(farm.moves.busy(),"The player is about to %s the pail"%when)
        buy("pipes")
        m.advance(.05)
        for i in 60:farm.moves.advance(.05)
        check(farm.carried==null and not farm.milk_pail.visible and farm.money==30 and milking.pail==0.,"Bought at %s: the pail is gone, its milk is paid: %d"%[when,farm.money])
        check(farm.moves.beat.is_empty() and not farm.pouring and farm.tip==0.,"Bought at %s: nothing goes on without the pail"%when)

func bays():
    await farm_with(100000)
    buy("bay2")
    check(herd.halt==[true,true,false,false] and m.stands[1].mesh!=null and m.stands[2].mesh==null and m.line.mesh!=null,"One machine, on slot 2")
    buy("bay3")
    check(herd.halt==[true,true,true,false],"Machines on slots 2 and 3")
    # A farm from before the rule of the side shoots may have machines without own water.
    up.level.spring=0
    up.apply()
    # Nobody sits at the stool. The far slots fill first, a cow stays at slot 1 only as long as the others are taken.
    farm.set_level(farm.Fill.MUDDY)
    step(3000)
    check(herd.held==[2,1,0,-1],"Cows take slots 3, 2, 1 in the order they come: %s"%[herd.held])
    herd.release(1)
    step(100)
    check(herd.held==[2,-1,0,-1],"She waits while the cow on slot 3 is in the way of the others: %s"%[herd.held])
    herd.release(2)
    step(700)
    check(herd.held==[4,3,2,-1] and not herd.done[2],"The cow at the empty stool goes on to the free machine: %s"%[herd.held])
    for k in [1,2]:check(m.state(k)==[2,"Автомойка ждёт чистую воду"],"Slot %d waits for water"%[k+1])
    farm.set_level(farm.Fill.FRESH)
    var j=herd.held[2]
    milking.pail=0.
    milking.capacity=99.
    milking.dirt[j]=0.
    var t=seconds(func():return m.served(j))
    check(absf(t-.4-m.AUTO)<.15,"A machine milks a cow in %.2f s"%t)
    seconds(func():return m.claw[2]==0.)
    check(m.state(2)==[2,"Корова подоена     F   Отпустить"] and herd.held[2]==j,"Without the sensor the cow waits for F")
    var kept=herd.held[0]
    herd.held[0]=-1
    check(milking.hint()=="У станка ждёт корова · подойдите к ней","At the empty stool one learns why nobody comes: "+milking.hint())
    herd.held[0]=kept
    player.position=Vector3(-3.4,.03,-4.5)
    herd.pose(0.)
    player.send()
    farm.moves.finish()
    check(herd.held[2]<0 and herd.done[j],"F lets the cow go from the machine")
    # The pail fills up and the machines wait.
    j=herd.held[1]
    full(j)
    up.apply()
    milking.pail=milking.capacity
    m.advance(1.)
    check(is_equal_approx(milking.left(j),milking.quota*4.) and m.state(1)==[2,milking.full()],"The machines wait for the full pail")
    var purse=farm.money
    var litres=milking.pail
    buy("pail24")
    buy("sprint")
    purse=farm.money
    buy("pipes")
    m.advance(.05)
    check(milking.pail<1. and absi(farm.money-purse+1200-roundi(litres*5.))<=2,"The pipes take the milk to the tank, it is paid at once: %d"%[farm.money-purse+1200])
    player.position=farm.spot+Vector3(-.3,0.,.9)
    check(not "молока" in farm.interact(false),"Nobody has to carry the milk any more: "+farm.interact(false))
    buy("sensor")
    j=herd.held[1]
    milking.dirt[j]=0.
    milking.milk[j]=[0.,0.,0.,0.]
    t=seconds(func():return herd.held[1]<0)
    check(t<1.,"The sensor lets the cow go after %.2f s"%t)
    # The third machine leaves nobody to the hands: the cow at the stool goes on, the next one waits before it.
    herd.retire()
    buy("bay4")
    check(herd.halt==[false,true,true,true],"Machines on slots 2..4")
    for k in [1,2]:herd.release(k)
    for i in 1600:herd.advance(.05)
    check(herd.held[0]<0 and herd.held.slice(1).min()>=0 and range(herd.get_child_count()).any(func(i):return herd.phase[i]==herd.IN and is_equal_approx(herd.distance[i],-herd.SPACE)),
        "Every cow goes to a machine: %s"%[herd.held])

# A player who changes the water, empties the pail and lets the cows go, then everything is bought and the stool is put away.
func day():
    await farm_with(100000)
    farm.day=2
    buy("bay3")
    buy("herd15")
    check(not up.automatic() and not farm.hands_free(),"The stool is still needed")
    farm.money=0
    var n=herd.get_child_count()
    var visits=herd.phase.map(func(_p):return 0)
    var was=herd.held.duplicate()
    var unserved=0
    var sales=0
    var t=0.
    while not herd.day_over and t<3000.:
        if farm.contents!=farm.Fill.FRESH:farm.set_level(farm.Fill.FRESH)
        if milking.pail>0. and not milking.ready_pail():
            farm.sell()
            sales+=1
        if not m.sensor:for k in range(1,4):if herd.held[k]>=0 and m.standing(herd.held[k]) and m.served(herd.held[k]) and m.claw[k]==0.:herd.release(k)
        step()
        t+=.05
        for k in 4:
            if herd.held[k]!=was[k]:
                if k and was[k]>=0 and not m.served(was[k]):unserved+=1
                if k and herd.held[k]>=0:visits[herd.held[k]]+=1
                was[k]=herd.held[k]
        # At noon the rest is bought and the stool is put away.
        if herd.noon:
            var purse=farm.money
            farm.money=100000
            for key in up.SKILLS:if not key in ["herd20","milk8","milk12","feeder"]+up.CARE:buy(key)
            farm.money=purse
            check(up.automatic() and farm.hands_free(),"Everything works by itself")
            retire()
            herd.resume()
            was=herd.held.duplicate()
    farm.sell()
    print("Day of %d cows %.0f s, money %d"%[n,t,farm.money])
    check(farm.retired and herd.day_over and herd.lap==2,"Two milkings on machines, the stool is put away")
    check(visits.all(func(v):return v==2),"Every cow served once a round: %s"%[visits])
    check(unserved==0,"No cow leaves a machine unserved: %d"%unserved)
    check(absf(farm.money-n*2*20)<=2.+sales*.5,"All milk of the day is paid: %d of %d"%[farm.money,n*2*20])

func retire():
    player.toggle_seat()
    farm.moves.finish()
    # The capsule comes back at the end of the frame.
    player.position=Vector3(-8.5,.03,-3.9)
    check(farm.interact(false)=="E   Убрать табурет в угол     F   Отнести к мольберту","Stool on offer once everything is automatic: "+farm.interact(false))
    farm.interact(true)
    farm.moves.finish()
    var scene=farm.scene
    scene.set_process(false)
    check(farm.retired and scene!=null and not player.enabled and herd.at_stool<0,"The scene starts")
    check(not farm.milk_pail.visible and m.stands[0].mesh==null and m.stands[1].mesh!=null and not m.handle.visible,"Slot 1 is cleared")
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
    check(stool.global_position.distance_to(Vector3(3.15,0.,-3.25))<.01 and scene.corner.is_equal_approx(stool.global_transform),"Stool in the barn corner")
    check(player.global_position.distance_to(scene.door)<.01 and absf(player.eyes.rotation.z)<.001,"Player stands in the barn")
    player.global_position=stool.global_position+Vector3(.9,.03,0.)
    player.toggle_seat()
    farm.moves.finish()
    farm.noon_deed="feed"
    check(not player.seated and not farm.hands_free() and farm.interact(false)=="R   Взять ведро для корма","The stool stays in its corner, the pail for the feed is beside it: "+farm.interact(false))
