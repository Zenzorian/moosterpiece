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
# Dips the cow at the stool takes from the given dirt to a clean udder.
func scrub(farm,dirt):
    farm.milking.refresh(0)
    farm.milking.dirt[0]=dirt
    var n=0
    while farm.milking.dirt[0]>0. and n<20:
        farm.milking.dip()
        n+=1
        sweep(farm.milking,0)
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
    milking.work(Vector2(6,0))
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
# The left button pressed, held for the given seconds and released.
func press(milking,time,way=0.):
    for i in roundi(time*60.):
        if way and i<10:milking.work(Vector2(0.,way*.1))
        milking.hold(1./60.)
        milking.advance(1./60.)
    milking.release()
    milking.advance(milking.OPEN)
# Rows of the cloth over the udder, up and down, until it is dry or the udder is clean.
func sweep(milking,j,pixels=20.):
    milking.advance(milking.SOAK)
    var way=0.
    while milking.cloth>0. and milking.dirt[j]>0. and way<20000.:
        milking.work(Vector2(pixels if int(way/320.)%2 else -pixels,(2. if int(way/1600.)%2 else -2.)*pixels/20.))
        way+=pixels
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
    check(up.level.milk==1 and up.level.hands==0 and up.price("wash")==40 and farm.price()==5.,"Hand stage level 1 owned, nothing bought")
    check(not up.buy("wash") and up.level.wash==1,"No money, no upgrade")
    check(dips(farm)==6,"Base wash water turns muddy on the sixth dip")
    var base=rubbed(milking)
    farm.money=1000
    check(up.buy("wash") and farm.money==960 and up.level.wash==2,"Buy washing level 2")
    check(base>1. and absf(rubbed(milking)/base-1.5)<.01,"Washing level 2 rubs 1.5 times faster")
    check(dips(farm)==6 and scrub(farm,.55)==2 and scrub(farm,1.)==2,"Washing level 2: two dips a cow, three cows a pail")
    check(up.buy("wash") and dips(farm)==4 and scrub(farm,.55)==1 and scrub(farm,1.)==1,"Washing level 3: one dip a cow, four cows a pail")
    check(up.price("wash")==300 and up.can_buy("wash"),"Autowasher opens at 300 after washing level 3")
    milking.dirt[0]=0.
    # The pail goes under the clean udder.
    for i in 15:herd.advance(.05,false)
    press(milking,2.,milking.PULL)
    check(is_equal_approx(milking.milk[0][0],1.) and milking.milk[0][1]==1.25 and is_equal_approx(milking.pail,.25),"Level 1: one teat per press")
    up.buy("milk")
    for i in 16:milking.hold(1./60.)
    check(absf(milking.pull[0]-.5)<.05 and milking.pull[1]==milking.pull[0],"Level 2 pulls both teats of the pair")
    press(milking,2.)
    check(is_equal_approx(milking.milk[0][0],.75) and is_equal_approx(milking.milk[0][1],1.) and is_equal_approx(milking.pail,.75),"Level 2: one press milks both near teats once")
    # Clicks of any length give no more than whole strokes in the same time.
    var had=milking.milk.duplicate(true)
    var whole=milking.SQUIRT*2./(1./milking.HOLD)
    for frames in [1,2,4,9]:
        milking.milk[0]=[99.,99.,0.,0.]
        milking.pail=0.
        milking.capacity=99.
        for i in 600:
            if i%(frames+1)<frames:milking.hold(1./60.)
            else:milking.release()
            milking.advance(1./60.)
        check(milking.pail<=whole*10.*1.02,"Clicks of %d frames: %.2f l in 10 s, whole strokes give %.2f"%[frames,milking.pail,whole*10.])
        milking.release()
        milking.advance(milking.OPEN)
    milking.milk=had
    milking.pail=.75
    milking.capacity=10.
    up.buy("milk")
    milking.dirt[0]=.5
    press(milking,1.)
    check(milking.dirt[0]==.5 and is_equal_approx(milking.pail,.75),"Holding does not wash")
    milking.dirt[0]=0.
    press(milking,1.25)
    check(is_equal_approx(milking.pail,1.75) and is_equal_approx(milking.milk[0][0],.25),"Level 3: a held button strokes again by itself, %.2f l"%milking.pail)
    check(not up.can_buy("milk") and up.price("milk")==300,"Milking machine waits for slots 2..4")
    check(milking.capacity==10.,"Base pail 10 l")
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
    check(up.menu.visible and not player.enabled and up.rows.get_child_count()==28,"Tab menu: four branches, two bonuses and the yield")
    check(up.rows.get_child(3).text=="Купить · 300" and not up.rows.get_child(3).disabled,"Autowasher on sale in the menu")
    check(up.rows.get_child(1).text=="Руками · ур. 3" and up.rows.get_child(2).text=="Новый этап · Автомойка, воду меняете сами","Washing row shows level and next stage")
    var font=up.title.get_theme_font("font")
    check(font.get_font_name()=="Marck Script" and up.rows.get_children().all(func(c):return Array(c.text.split("")).all(func(x):return font.has_char(x.unicode_at(0)))),"The menu is set in Marck Script and no letter is missing")
    up.rows.get_child(19).pressed.emit()
    check(up.level.hands==1 and up.rows.get_child(19).text=="Куплено" and farm.money==330,"Buy warm hands from the menu")
    check(herd.warm and is_equal_approx(farm.price(),5.5),"Warm hands: +10% milk price")
    check(shuffle(herd,rig)<.00001,"Warm hands: the cow stands still")
    up.buy("classic")
    check(herd.music and is_equal_approx(farm.price(),6.) and farm.money==130,"Music: another +10%")
    herd.pose(.5)
    check(rig.get_bone_pose_rotation(rig.find_bone("Head")).angle_to(head)>.05,"Music: heads sway")
    up.toggle()
    check(not up.menu.visible and player.enabled,"Tab closes the menu")
    milking.pail=8.
    player.position=Vector3(-9.4,.03,-5.)
    farm.interact(true)
    farm.moves.finish()
    player.position=Vector3(-14.3,.03,11.)
    farm.interact(true)
    farm.moves.finish()
    check(farm.money==178,"8 l paid at 6: %d"%farm.money)
    # Yield: 5, 8 and 12 l, a half milked udder keeps its share.
    farm.money=550
    up.refresh()
    check(up.rows.get_child(25).text=="5 л с коровы" and up.rows.get_child(27).text=="Купить · 150","Yield on sale in the menu")
    milking.refresh(5)
    milking.milk[5][0]=.625
    check(up.buy("yields") and is_equal_approx(milking.milk[5][0],1.) and is_equal_approx(milking.left(5),7.),"Yield level 2: the udder keeps its share")
    milking.refresh(5)
    check(milking.left(5)==8.,"Yield level 2: 8 l")
    check(up.buy("yields") and farm.money==0 and up.price("yields")==-1,"Yield level 3 is the last")
    milking.refresh(5)
    up.refresh()
    check(milking.left(5)==12. and up.rows.get_child(25).text=="12 л с коровы" and up.rows.get_child(27).text=="Куплено","Yield level 3: 12 l")
    print("Upgrade checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
