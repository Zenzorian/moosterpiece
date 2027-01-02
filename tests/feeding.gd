extends "res://tests/moves.gd"
# Feeding the herd at noon: the three movements in real time, the whole deed by a player who walks at the usual pace and its seconds,
# what the herd gives in the two milkings after it, the feeder that does it alone, and that a saved farm brings all of it back.
const Saves=preload("res://scripts/saves.gd")
# The order in which a player would fill the tubs, three from each pail.
const ORDER=[8,7,6,5,4,3,2,1,0]
# The deed should take about 45 seconds, 70 at most.
const LONG=60.
var feeding
var near_cow=INF
var noon_farm

func run():
    await load_farm()
    figure.hide()
    feeding=farm.feeding
    farm.herd.day_ended.disconnect(farm.night)
    farm.day=2
    check(not feeding.offer() and litres()==4.,"No feeding in the morning")
    check(until(func():return farm.herd.noon),"It is noon")
    check(feeding.pail.get_node("Solid/Box").shape.size.is_equal_approx(farm.pail.get_node("Solid/Box").shape.size),"The red pail is as wide as the others")
    print("At noon: %d cows in the stalls, %d on the way in, %d on the way out"%[farm.herd.phase.count(farm.herd.STALL),farm.herd.phase.count(farm.herd.IN),farm.herd.phase.count(farm.herd.OUT)])
    for n in [farm.milking,hands,farm.machines,farm.herd]:n.set_process(true)
    player.set_physics_process(true)
    check(not feeding.offer(),"Not before she has chosen it")
    farm.noon_deed="feed"
    noon_farm=copy()
    await actions()
    Saves.fill(farm,noon_farm)
    await deed()
    milk()
    skills()
    await feeder()
    saves()
    print("\nChecked the feeding. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)

func litres():
    return snappedf(farm.milking.quota*4.,.001)

func copy():
    return bytes_to_var(var_to_bytes(Saves.collect(farm)))

# Every cow that waits is milked and let go, until done.
func until(done):
    for i in 40000:
        if done.call():return true
        farm.herd.advance(.1)
        for k in 4:if farm.machines.standing(farm.herd.held[k]) and i%20==0:farm.herd.release(k)
    return false

func hint():
    return farm.interact(false)

func actions():
    await stage(Vector3(4.3,.03,-4.5),PI)
    check(hint()=="R   Взять ведро для корма","The pail: "+hint())
    await act("Take the feed pail",func():farm.interact(true),func():return farm.carried==feeding.pail)
    check(hint()=="R   Набрать корм","The pail is empty: "+hint())
    await act("Fill it with feed",func():farm.interact(true),func():return feeding.scoops==3)
    var spilt=[INF]
    for s in [8,7]:
        await stage(feeding.tub(s)*Vector3(1.,0.,0.)+Vector3(-.2,.03,-5.75),PI*.5*(1.+signf(feeding.tub(s).z+5.75))-.2)
        check(hint()=="R   Насыпать корм в кадку","Tub %d: %s"%[s,hint()])
        # The lip of the pail is over the tub while the feed runs.
        var off=[0.]
        var watch=func():
            if feeding.tubs[s]>.05 and feeding.tubs[s]<.95:
                var lip=feeding.pail.to_global(Vector3(0.,.33,-.12))
                off[0]=maxf(off[0],Vector2(lip.x-feeding.tub(s).x,lip.z-feeding.tub(s).z).length())
                spilt[0]=minf(spilt[0],lip.y)
        process_frame.connect(watch)
        await act("Strew it into tub %d"%s,func():farm.interact(true),func():return feeding.tubs[s]==1.)
        process_frame.disconnect(watch)
        print("The lip is %.2f m off the middle of the tub, %.2f m high"%[off[0],spilt[0]])
        check(off[0]>0. and off[0]<.17 and spilt[0]>.34,"The feed falls into the tub, %.2f m off its middle from %.2f m"%[off[0],spilt[0]])
    check(feeding.scoops==1 and is_equal_approx(farm.spent(),2./9.) and not farm.midday.done(),"Two tubs of nine: %.2f"%farm.spent())
    check(feeding.offer().size()==1,"Which goes on")
    await stage(Vector3(4.3,.03,-4.5),PI)
    check(hint()=="R   Набрать корм","The pail can be filled up: "+hint())
    await stage(Vector3(3.6,.03,-4.8),PI*1.2)
    check(hint()=="R   Поставить ведро","The place of the pail: "+hint())
    feeding.scoops=0
    check(hint()=="R   Набрать корм","An empty pail comes back for more: "+hint())
    feeding.scoops=1
    await act("Put the feed pail down",func():farm.interact(true),func():return farm.carried==null and feeding.pail.global_position.is_equal_approx(feeding.PLACE))
    for n in ["feed"]:check(farm.effects.paints.has(n),"Effect shown: "+n)

# Walk to a place as the keys would do it, looking where the way goes, until there.
func go(to,there):
    player.set_physics_process(false)
    for i in 900:
        if there.call():break
        var off=(to-player.global_position)*Vector3(1.,0.,1.)
        var yaw=atan2(-off.x,-off.z) if off.length()>.15 else player.rotation.y
        player.rotation.y=rotate_toward(player.rotation.y,yaw,4./60.)
        player.travel(off.limit_length(1.)*player.pace() if off.length()>.05 else Vector3.ZERO,1./60.)
        await wait(1)
    player.set_physics_process(true)
    check(there.call(),"The player comes to %s: %s, %s"%[to,player.global_position,hint()])

# How near a cow is to the player who is at work: her body is 2.4 m long and 0.6 m wide.
func beside():
    for j in farm.herd.get_child_count():
        var p=farm.herd.get_child(j).to_local(player.global_position)
        near_cow=minf(near_cow,Vector2(maxf(0.,absf(p.x)-1.2),maxf(0.,absf(p.z)-.3)).length())

func way(places):
    for at in places:await go(at,func():return Vector2(player.global_position.x-at.x,player.global_position.z-at.z).length()<.4)

func turn(to):
    var yaw=atan2(player.global_position.x-to.x,player.global_position.z-to.z)
    while absf(angle_difference(player.rotation.y,yaw))>.1:
        player.rotation.y=rotate_toward(player.rotation.y,yaw,4./60.)
        await wait(1)

func use():
    farm.interact(true)
    while farm.moves.busy():
        await wait(1)
        beside()

func deed():
    # A cow that eats: nobody bends into her, and she comes out once the player has gone.
    var herd=farm.herd
    check(until(func():return herd.phase.has(herd.STALL)),"A cow in a stall at noon")
    var j=herd.phase.find(herd.STALL)
    var tub=feeding.tub(herd.stall[j])
    farm.carry(feeding.pail)
    feeding.scoops=1
    player.global_position=Vector3(tub.x-.25,.03,-5.75)
    player.look_at(Vector3(tub.x,.03,tub.z))
    check(hint()=="Здесь корова · отойдите и пропустите её","Before a cow that eats: "+hint())
    farm.interact(true)
    check(not farm.moves.beat and feeding.tubs.max()==0.,"Nothing is poured over her")
    for i in 600:herd.advance(.1)
    check(herd.phase[j]==herd.STALL,"She does not walk into the player")
    player.global_position=Vector3(-3.,.03,-3.5)
    var gone=0
    while herd.phase[j]==herd.STALL and gone<600:
        herd.advance(.1)
        gone+=1
    print("She comes out after %.1f s"%(gone*.1))
    check(herd.phase[j]==herd.OUT,"She goes when the player has gone")
    farm.carry(null)
    Saves.fill(farm,noon_farm)
    check(feeding.tubs.max()==0. and feeding.scoops==0,"The noon again")
    # From the stool, where the last cow of the morning was milked, to the pail.
    await stage(Vector3(-8.2,.03,-3.9),0.)
    var start=Engine.get_process_frames()
    await way([Vector3(2.,0.,-4.2),Vector3(3.2,0.,-5.2)])
    await go(feeding.PLACE+Vector3.FORWARD*.6,func():return hint()=="R   Взять ведро для корма")
    var taken=Engine.get_process_frames()
    await use()
    var before=feeding.STORE+Vector3.FORWARD*.6
    # Along the aisle and only then round the partition of the tenth stall.
    var aisle=Vector3(4.4,0.,-5.5)
    var tries=0
    while not feeding.full() and tries<150 and failures.size()<5:
        tries+=1
        if feeding.scoops==0:
            await way([aisle])
            await go(before,func():return hint()=="R   Набрать корм")
            await use()
            await way([aisle])
        # A tub before which a cow walks has to wait, the next one is as good.
        var free=ORDER.filter(func(s):return feeding.tubs[s]<1. and not feeding.busy(s))
        if free.is_empty():
            # Out of the way of the cow that is still there.
            await way([Vector3(3.2,0.,-5.5)])
            await wait(30)
            continue
        var s=free[0]
        await go(Vector3(feeding.tub(s).x-.25,0.,-5.75),func():return feeding.busy(s) or player.global_position.distance_to(feeding.tub(s))<1.)
        await turn(feeding.tub(s))
        if feeding.ahead()==s and not feeding.busy(s):await use()
    print("%d ways to a tub"%tries)
    check(hint()=="Ведро для корма · на место к сену","All tubs are full: "+hint())
    await way([aisle])
    await go(feeding.PLACE+Vector3.FORWARD*.6,func():return hint()=="R   Поставить ведро")
    await use()
    var put=Engine.get_process_frames()
    check(feeding.full() and farm.noon_deed=="feed" and feeding.scoops==0,"Nine tubs from three pails: %s"%[feeding.tubs])
    await wait(3)
    check(not farm.herd.noon and farm.midday.call_.visible and not "ведро" in hint() and litres()==6.,"Nothing holds the evening up: "+hint())
    # And back to the stool.
    await way([aisle,Vector3(3.,0.,-5.5),Vector3(1.8,0.,-5.2),Vector3(1.6,0.,-4.),Vector3(-8.2,0.,-3.9)])
    var seconds=(Engine.get_process_frames()-start)/60.
    print("The whole deed: %.1f s, %.1f s of it with the pail. At work no cow is nearer than %.2f m"%[seconds,(put-taken)/60.,near_cow])
    check(near_cow>.2,"No cow stands in the player: %.2f m"%near_cow)
    check(seconds<LONG,"The deed takes %.1f s"%seconds)

# The two milkings after a noon: what the udders hold when a cow is let go.
func milk():
    for n in [farm.milking,hands,farm.machines,farm.herd]:n.set_process(false)
    farm.midday.set_process(false)
    check(litres()==6.,"The herd is fed: %s l"%litres())
    var high=[1.]
    var full=[INF,0.]
    var watch=func():
        var now=feeding.left()
        check(farm.herd.noon or now<=high[0]+.02,"The feed grows less: %.3f after %.3f"%[now,high[0]])
        high[0]=minf(high[0],now)
        for j in farm.herd.held:if j>=0:
            full[0]=minf(full[0],farm.milking.left(j))
            full[1]=maxf(full[1],farm.milking.left(j))
        return farm.herd.day_over
    check(until(watch) and full==[6.,6.] and absf(high[0]-.5)<.02,"The evening: %s l, %.2f of the feed is left"%[full,high[0]])
    farm.day=3
    farm.herd.dawn()
    full[0]=INF
    full[1]=0.
    check(until(func():return watch.call() or farm.herd.noon) and full==[6.,6.],"The next morning: %s l"%[full])
    check(litres()==4. and feeding.tubs.max()==0. and farm.noon_free(),"At the next noon it is eaten up")
    check(range(10).all(func(j):return farm.milking.left(j)<=4.001),"Nobody keeps the milk of the feed")
    # A noon without feeding: the usual milk and no word about it.
    farm.herd.resume()
    check(litres()==4.,"Not fed: %s l"%litres())
    check(until(func():return farm.herd.day_over),"The evening of the third day")
    farm.day=4
    farm.herd.dawn()
    check(until(func():return farm.herd.noon),"The fourth noon")
    # A part of the tubs feeds a part of the herd.
    for s in 3:feeding.tubs[s]=1.
    farm.herd.resume()
    check(litres()==snappedf(14./3.,.001),"Three tubs of nine: %s l"%litres())
    farm.herd.noon=true
    feeding.noon()

# The better feeds, and the place of the feeder in the tree.
func skills():
    var up=farm.upgrades
    farm.money=100000
    for step in [["",0,4.,6.],["milk8",1,6.,8.],["milk12",2,8.,12.]]:
        if step[0]:check(up.buy(step[0]),"Bought: "+step[0])
        feeding.show_state()
        check(feeding.kind==step[1] and feeding.load_.mesh==feeding.shapes[step[1]] and feeding.heaps[0].mesh==feeding.shapes[step[1]],"The feed %d lies in the pail and the tubs"%step[1])
        check(litres()==step[2],"%s: %s l"%[step[0],litres()])
        feeding.tubs.fill(1.)
        farm.herd.resume()
        check(litres()==step[3],"%s, fed: %s l"%[step[0],litres()])
        farm.herd.noon=true
        feeding.noon()
    check(not "feeder" in up.TRIM and up.needs.values().all(func(n):return not "feeder" in n) and up.SKILLS.music.need==["warm"] and up.needs.filter==["music"],"The feeder holds up nothing")
    # It grows from the yield beside the music: a player who never gets the music can still buy it.
    check(not up.open("feeder") and up.missing("feeder")=="warm" and up.buy("warm") and up.open("feeder") and ["music","filter","cool","label"].all(func(k):return not up.has(k)),"The feeder waits for the side shoots of the yield and for nothing else")

func feeder():
    # Bought at noon with the pail in the hand and a part of the tubs filled.
    farm.noon_deed="feed"
    player.global_position=Vector3(4.3,.03,-4.5)
    farm.interact(true)
    farm.moves.finish()
    # The box of a pail in the hand would push the player away, whatever is bought.
    farm.upgrades.apply()
    await physics_frame
    await physics_frame
    check(farm.carried==feeding.pail and feeding.pail.get_node("Solid/Box").disabled,"The pail is in the hand")
    feeding.tubs[4]=1.
    var was=farm.money
    check(farm.upgrades.buy("feeder") and farm.money==was-600,"The feeder costs 600")
    check(farm.carried==null and not feeding.pail.visible and not feeding.crate.visible and feeding.machine.visible and feeding.offer().is_empty(),"It takes the place of the pail")
    var seconds=0.
    while not feeding.full() and seconds<60.:
        feeding.advance(.05)
        seconds+=.05
    check(absf(seconds-8*feeding.FILL)<1.,"The feeder is done after %.1f s"%seconds)
    check(farm.midday.done() and litres()==8.,"The rest of the deed is done for her")
    farm.herd.resume()
    check(litres()==12.,"The herd is fed by it")
    check(until(func():return farm.herd.day_over),"The evening")
    farm.day=5
    farm.herd.dawn()
    check(until(func():return farm.herd.noon) and feeding.tubs.max()==0.,"The next noon")
    farm.noon_deed="sketch"
    feeding.advance(.5)
    check(feeding.tubs[0]>0. and feeding.tubs[1]==0.,"It begins by itself")
    farm.herd.resume()
    check(feeding.full() and litres()==12.,"The evening does not wait for it")
    # Nothing of it is in the way of a cow: the mouths are over every head, the pipes higher.
    var top=0.
    for j in farm.herd.get_child_count():
        for b in farm.herd.rigs[j].get_bone_count():
            var at=farm.herd.rigs[j].global_transform*farm.herd.rigs[j].get_bone_global_pose(b).origin
            top=maxf(top,at.y-farm.herd.ground(at))
    print("The highest joint of a cow: %.2f m, the mouths of the feeder %.2f m"%[top,feeding.SPOUT])
    check(top<feeding.SPOUT-.3,"The mouths are over the heads: %.2f m"%top)

func saves():
    # Half a deed: two tubs and a pail with one heap.
    var first=load("res://farm.tscn").instantiate()
    root.add_child(first)
    first.day=2
    first.herd.noon=true
    first.herd.lap=1
    first.noon_deed="feed"
    first.feeding.tubs[8]=1.
    first.feeding.tubs[7]=1.
    first.feeding.scoops=1
    var d=bytes_to_var(var_to_bytes(Saves.collect(first)))
    Saves.fill(farm,d)
    check(feeding.tubs==first.feeding.tubs and feeding.scoops==1 and farm.noon_deed=="feed","Half a deed comes back")
    # A fed herd in the evening, some of it milked.
    first.herd.resume()
    first.feeding.tubs.fill(1.)
    first.feeding.served()
    first.milking.milk[3]=[1.,.5,0.,0.]
    first.upgrades.level.feeder=1
    first.upgrades.apply()
    d=bytes_to_var(var_to_bytes(Saves.collect(first)))
    var next=load("res://farm.tscn").instantiate()
    root.add_child(next)
    Saves.fill(next,d)
    check(is_equal_approx(next.milking.quota*4.,6.) and is_equal_approx(next.milking.left(0),6.) and next.milking.left(3)==1.5 and next.feeding.full(),"A fed herd comes back: %s l"%next.milking.left(0))
    check(next.feeding.feeder and next.feeding.machine.visible,"So does the feeder")
    # A file from before the feeding: a cow of the skill of 8 litres, which gives 6 now, and nothing in the tubs.
    d.erase("Feeding")
    d.skills=["milk8"]
    for m in d.Milking.milk:m.fill(2.)
    next.free()
    next=load("res://farm.tscn").instantiate()
    root.add_child(next)
    Saves.fill(next,d)
    check(is_equal_approx(next.milking.left(0),6.) and next.feeding.tubs.max()==0. and next.feeding.scoops==0 and not next.feeding.feeder,"An old file: %s l"%next.milking.left(0))
    for f in [first,next]:f.free()
