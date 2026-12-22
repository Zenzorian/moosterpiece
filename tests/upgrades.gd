extends SceneTree

# Upgrade tree: prices and stage locks, hand stage effects, care bonuses seen in the herd, the Tab menu.
var failures=[]
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)
# Dips of the cloth until fresh wash water turns muddy.
func dips(farm):
    farm.set_level(farm.Fill.FRESH)
    var n=0
    while farm.contents==farm.Fill.FRESH and n<20:
        farm.dip()
        n+=1
    return n
# Mud that a stroke of the wet cloth takes off a dirty udder.
func rubbed(milking):
    milking.refresh(0)
    milking.dirt[0]=1.
    milking.cloth=1.
    milking.soak=0.
    milking.swab=Vector3.ZERO
    # The cloth touches the cow where she is drawn.
    milking.herd.pose(0.)
    # Short enough to leave some mud under the cloth.
    milking.work(0,Vector2(6,0))
    var gone=0.
    for i in range(0,milking.soil[0].size(),2):gone+=1.-milking.soil[0][i]
    return gone
# How far a hind hoof moves while the herd is posed over ten seconds.
func shuffle(herd,rig):
    var ys=[]
    for i in 40:
        herd.pose(i*.25)
        ys.append(rig.get_bone_pose_position(rig.find_bone("HindL")).y)
    return ys.max()-ys.min()
func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.get_node("Player")
    var herd=farm.get_node("Herd")
    var milking=farm.milking
    var up=farm.upgrades
    player.set_physics_process(false)
    herd.set_process(false)
    await process_frame
    # Cows start on the meadow: bring the first one to the stool and let the queue fill behind her.
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 1200:herd.advance(.05,false)
    check(up.level.milk==1 and up.level.hands==0 and up.price("wash")==40 and farm.price()==3.,"Hand stage level 1 owned, nothing bought")
    check(not up.buy("wash") and up.level.wash==1,"No money, no upgrade")
    check(dips(farm)==3,"Base wash water turns muddy on the third dip")
    var base=rubbed(milking)
    farm.money=1000
    check(up.buy("wash") and farm.money==960 and up.level.wash==2,"Buy washing level 2")
    check(base>1. and absf(rubbed(milking)/base-1.5)<.01,"Washing level 2 rubs 1.5 times faster")
    check(dips(farm)==5,"Level 2 wash water lasts five dips")
    check(up.buy("wash") and dips(farm)==6 and milking.rub==2.,"Washing level 3: twice as fast, six dips")
    check(up.price("wash")==300 and up.can_buy("wash"),"Autowasher opens at 300 after washing level 3")
    milking.dirt[0]=0.
    # The pail goes under the clean udder.
    for i in 15:herd.advance(.05,false)
    milking.work(0,Vector2(0,80))
    check(milking.milk[0][0]==1.75 and milking.milk[0][1]==2. and milking.pail==.25,"Level 1: one teat per stroke")
    up.buy("milk")
    milking.advance(milking.OPEN)
    milking.work(0,Vector2(0,40))
    check(milking.pull[0]==.5 and milking.pull[1]==.5,"Level 2 pulls both teats of the pair")
    milking.work(0,Vector2(0,40))
    check(milking.milk[0][0]==1.5 and milking.milk[0][1]==1.75 and milking.pail==.75,"Level 2: one stroke milks both near teats")
    milking.hold(0,1.)
    check(milking.pail==.75,"Level 2: a held button does nothing")
    up.buy("milk")
    milking.dirt[0]=.5
    milking.hold(0,1.)
    check(milking.dirt[0]==.5 and milking.pail==.75,"Holding does not wash")
    milking.dirt[0]=0.
    # One stroke and the opening of the hand take 40 frames.
    milking.advance(milking.OPEN)
    for i in 40:
        milking.hold(0,1./60.)
        milking.advance(1./60.)
    check(is_equal_approx(milking.pail,1.25) and is_equal_approx(milking.milk[0][0],1.25),"Level 3: a held button milks without motion, %.2f l"%milking.pail)
    # Both buttons: the hands take turns, each at its own teat.
    milking.advance(1.)
    milking.milk[0]=[2.,2.,2.,2.]
    milking.pail=0.
    milking.down=[true,true]
    var turns=0
    for i in 80:
        for hand in 2:milking.hold(hand,1./60.)
        if absf(milking.pull[0]-milking.pull[1])>.5:turns+=1
        milking.advance(1./60.)
    check(turns>20 and milking.pail>1.4 and absf(milking.milk[0][0]-milking.milk[0][1])<=.5,"Two held buttons alternate: %d frames apart, %.2f l"%[turns,milking.pail])
    milking.down=[false,false]
    milking.advance(1.)
    check(not up.can_buy("milk") and up.price("milk")==300,"Milking machine waits for slots 2..4")
    check(milking.capacity==12.,"Base pail 12 l")
    up.buy("collect")
    check(milking.capacity==16.,"Collect level 2: 16 l pail")
    up.buy("collect")
    milking.pail=23.9
    check(milking.capacity==24. and is_equal_approx(milking.squeeze(0,1),.1) and not milking.ready_pail(),"Collect level 3: 24 l pail fills up")
    milking.pail=0.
    var slow=0
    herd.advance(0.,true)
    while herd.at_stool<0 and slow<400:
        herd.advance(.05,false)
        slow+=1
    up.buy("swap")
    up.buy("swap")
    var fast=0
    herd.advance(0.,true)
    while herd.at_stool<0 and fast<400:
        herd.advance(.05,false)
        fast+=1
    check(herd.at_stool==2 and fast<slow*.55,"Swap level 3: next cow comes twice as fast, %d vs %d steps"%[fast,slow])
    check(up.can_buy("swap") and up.price("swap")==300 and up.can_buy("milk"),"All hand labour done: cow sensor and milking machine open")
    for i in 40:herd.advance(.05,false)
    var rig=herd.rigs[2]
    check(shuffle(herd,rig)>.02,"Cold hands: the cow at the stool shifts her hind legs")
    check(shuffle(herd,herd.rigs[5])<.00001,"Cows away from the stool stand still")
    herd.pose(.5)
    var head=rig.get_bone_pose_rotation(rig.find_bone("Head"))
    up.toggle()
    check(up.menu.visible and not player.enabled and up.rows.get_child_count()==24,"Tab menu: four branches and two bonuses")
    check(up.rows.get_child(3).text=="Купить · 300" and not up.rows.get_child(3).disabled,"Autowasher on sale in the menu")
    check(up.rows.get_child(1).text=="Руками · ур. 3" and up.rows.get_child(2).text=="Новый этап · Автомойка, воду меняете сами","Washing row shows level and next stage")
    up.rows.get_child(19).pressed.emit()
    check(up.level.hands==1 and up.rows.get_child(19).text=="Куплено" and farm.money==330,"Buy warm hands from the menu")
    check(herd.warm and is_equal_approx(farm.price(),3.3),"Warm hands: +10% milk price")
    check(shuffle(herd,rig)<.00001,"Warm hands: the cow stands still")
    up.buy("classic")
    check(herd.music and is_equal_approx(farm.price(),3.6) and farm.money==130,"Music: another +10%")
    herd.pose(.5)
    check(rig.get_bone_pose_rotation(rig.find_bone("Head")).angle_to(head)>.05,"Music: heads sway")
    up.toggle()
    check(not up.menu.visible and player.enabled,"Tab closes the menu")
    milking.pail=8.
    player.position=Vector3(-9.4,.03,-5.)
    farm.interact(true)
    player.position=Vector3(-14.3,.03,11.)
    farm.interact(true)
    check(farm.money==159,"8 l paid at 3.6: %d"%farm.money)
    print("Upgrade checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
