extends SceneTree

# The skill tree: prices and what grows from what, the skills of the hands, the care bonuses seen in the herd, the yield and the pails.
var failures=[]
func _initialize():
    run.call_deferred()
func tap(key):
    for down in [true,false]:
        var e=InputEventKey.new()
        e.physical_keycode=key
        e.pressed=down
        root.push_input(e)
        await process_frame
func click(at):
    for down in [true,false]:
        var e=InputEventMouseButton.new()
        e.position=at
        e.global_position=at
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=down
        root.push_input(e,true)
        await process_frame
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
# Times the hand rinses the cloth by itself while the cow at the stool is washed.
func rinses(farm):
    farm.milking.refresh(0)
    farm.milking.dirt[0]=1.
    farm.milking.cloth=0.
    farm.set_level(farm.Fill.FRESH)
    var n=0
    while farm.milking.dirt[0]>0. and n<20:
        farm.milking.advance(.05)
        if not farm.moves.busy():return -1
        farm.moves.finish()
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
    milking.advance(milking.OPEN*milking.brisk)
# Rows of the cloth over the udder, up and down, until it is dry or the udder is clean.
func sweep(milking,j,pixels=20.):
    milking.advance(milking.SOAK)
    var way=0.
    while milking.cloth>0. and milking.dirt[j]>0. and way<20000.:
        milking.work(Vector2(pixels if int(way/480.)%2 else -pixels,(2. if int(way/2400.)%2 else -2.)*pixels/20.))
        way+=pixels
func buy(up,key):
    check(up.buy(key),"Buy "+key)
# Seconds until an udder with so much in every quarter is empty, the button held for down seconds and up for the rest of a beat.
func empty(milking,down,up,litres=.5):
    milking.milk[0]=[litres,litres,litres,litres]
    milking.release()
    milking.advance(1.)
    milking.pail=0.
    var n=0
    var beat=down+up
    while milking.left(0)>.001 and n<6000:
        if up==0. or fmod(n/60.,beat)<down:milking.hold(1./60.)
        else:milking.release()
        milking.advance(1./60.)
        n+=1
    return n/60.
func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.get_node("Player")
    var herd=farm.get_node("Herd")
    var milking=farm.milking
    var up=farm.upgrades
    player.set_physics_process(false)
    for n in [herd,farm,milking,farm.machines]:n.set_process(false)
    await process_frame
    # The tree itself: 39 purchases, every need is a skill, and nothing needs itself.
    var all=up.SKILLS.values().filter(func(k):return k.cost>0).size()
    var sum=up.SKILLS.values().reduce(func(s,k):return s+k.cost,0)
    check(all==39 and sum==23420,"39 purchases for 23 420 coins: %d for %d"%[all,sum])
    for key in up.SKILLS:
        var k=up.SKILLS[key]
        check(k.text and k.need.all(func(n):return up.SKILLS.has(n)),"Skill "+key)
        check(k.cost>0 or not key in up.TRIM and up.has(key) and not up.can_buy(key),"There from the start: "+key)
    check(up.TRIM.all(func(key):return up.SKILLS.has(key)) and up.SKILLS.keys().filter(func(key):return up.SKILLS[key].cost==0).size()==5,"Five stems, each begins with a skill of its own")
    # The first full pail pays for one skill, never for two at once.
    var first=up.SKILLS.keys().filter(func(k):return up.price(k)>0 and up.open(k)).map(up.price)
    first.sort()
    var pail=up.PAIL[0]*farm.price()
    check(first[0]<=pail and first[0]+first[1]>pail,"One skill for the first pail: %d coins, the cheapest are %d and %d"%[pail,first[0],first[1]])
    # What waits for a letter: four kinds of care, and nothing else is behind them.
    var shut=up.SKILLS.keys().filter(up.waits).map(func(k):return String(k))
    check(shut==["music","filter","cool","label"],"The letters hold back %s"%[shut])
    check(up.SKILLS.keys().all(func(k):return up.waits(k) or not up.needs[k].any(up.waits)),"No other skill needs one of them")
    farm.story.opened=4
    # Everything can be bought one after the other as soon as it is open.
    var left=up.SKILLS.keys().filter(func(k):return not up.has(k))
    while left:
        var next=left.filter(up.open)
        check(next.size()>0,"Closed for ever: %s"%[left])
        if next.is_empty():break
        # A closed skill always names one that is open.
        for k in left:check(up.missing(k)=="" if k in next else up.missing(k) in next,"%s names %s"%[k,up.missing(k)])
        for k in next:
            up.level[k]=1
            left.erase(k)
    for k in up.level:up.level[k]=0
    # A skill on a stem opens after every side shoot of the one before it, a side shoot only after its own need.
    var gates={both=["pull","quick1","quick2"],rig=["steady","rhythm1","rhythm2"],bay2=["pump1","pump2","washer","brush1","brush2","spring"],bay3=["bay2"],bay4=["bay3"],
        basin=["water4","water6"],washer=["dip2","dip1"],pipes=["sprint","pail16","pail24"],herd15=["step15","step2","sensor"],herd20=["herd15"],music=["milk8","milk12","warm"],filter=["music"],feeder=["milk8","milk12","warm"]}
    check(up.SKILLS.keys().filter(func(k):return up.SKILLS[k].cost>0 and not k in up.TRIM).all(func(k):return gates.has(k)),"A gate for every skill on a stem")
    for key in gates:
        var asked=up.needs[key].filter(func(k):return up.SKILLS[k].cost>0)
        check(asked.size()==gates[key].size() and gates[key].all(asked.has),"%s needs %s"%[key,asked])
    for k in ["milk8","milk12","warm"]:up.level[k]=1
    check(up.open("feeder") and up.missing("feeder")=="" and not up.has("music") and not up.open("filter"),"The feeder can be bought without the music")
    for k in up.level:up.level[k]=0
    check(up.TRIM.all(func(k):return up.needs[k]==up.SKILLS[k].need or not up.SKILLS[k].need and up.open(k)),"The rule leaves the side shoots alone")
    # Cows start on the meadow: bring the first one to the stool and let the queue fill behind her.
    player.position=Vector3(-8.2,.03,-3.9)
    player.toggle_seat()
    farm.moves.finish()
    check(player.seated,"On the stool")
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 1200:herd.advance(.05,false)
    # The look goes to the udder as it does in the game once the cow stands.
    player.rotation.y=player.udder().x
    player.eyes.rotation.x=player.udder().y
    player.sight()
    check(herd.at_stool==0 and herd.get_child_count()==10 and up.level.values().all(func(l):return l==0) and farm.price()==5.,"Ten cows, nothing bought")
    check(not up.buy("quick1") and up.level.quick1==0,"No money, no skill")
    # Washing.
    check(dips(farm)==6,"Water for two cows, three dips each")
    var base=rubbed(milking)
    # The bigger water pails come before the basin.
    farm.money=1000
    check(not up.buy("basin") and up.missing("basin")=="water4","No basin before the water")
    buy(up,"water4")
    check(dips(farm)==12 and up.price("water4")==-1 and up.price("water6")==100,"The bigger water pail lasts for four cows")
    buy(up,"water6")
    check(dips(farm)==18,"And for six")
    farm.money=1000
    # The hand rinses the cloth by itself, but it needs water. The dips grow from that.
    check(not up.buy("dip2") and up.missing("dip2")=="basin" and up.missing("dip1")=="basin","Two dips grow from the basin, one dip from two")
    check(up.buy("basin") and farm.money==940 and up.level.basin==1,"Buy the basin")
    milking.refresh(0)
    milking.cloth=0.
    milking.soak=0.
    farm.set_level(farm.Fill.EMPTY)
    milking.rag=false
    milking.advance(.05)
    check(farm.machines.basin and milking.cloth==0. and not milking.rag and not farm.moves.busy(),"No water, no wet cloth")
    check(rinses(farm)==3,"The hand rinses the cloth by itself, three times a cow")
    buy(up,"dip2")
    check(base>1. and absf(rubbed(milking)/base-1.5)<.01,"Two dips rub 1.5 times faster")
    check(dips(farm)==12 and scrub(farm,.55)==2 and scrub(farm,1.)==2 and rinses(farm)==2,"Two dips a cow, still six cows a pail")
    buy(up,"dip1")
    check(dips(farm)==6 and scrub(farm,.55)==1 and scrub(farm,1.)==1 and rinses(farm)==1,"One dip a cow, still six cows a pail")
    farm.money=10000
    # Milking: the mouse pulls one hand.
    milking.dirt[0]=0.
    # The pail goes under the clean udder.
    for i in 60:herd.advance(.05,false)
    press(milking,2.,milking.PULL)
    check(is_equal_approx(milking.milk[0][0],.75) and milking.milk[0][1]==1. and is_equal_approx(milking.pail,.25),"At first one teat a press, the mouse pulls")
    press(milking,2.)
    check(is_equal_approx(milking.pail,.25),"Without the mouse no milk")
    buy(up,"pull")
    press(milking,2.)
    check(is_equal_approx(milking.milk[0][0],.5) and milking.milk[0][1]==1. and is_equal_approx(milking.pail,.5),"The hand goes down by itself, once a press")
    milking.capacity=99.
    var one=empty(milking,.8,.22)
    buy(up,"quick1")
    buy(up,"quick2")
    var quick=empty(milking,.4,.05)
    check(absf(one-8.*.67*1.5)<1.2 and quick<one*.6,"A quick hand: %.1f s instead of %.1f s"%[quick,one])
    # Two hands: one press leads the left, then the right hand, on both near teats.
    buy(up,"both")
    milking.milk[0]=[1.,1.,1.,1.]
    milking.pail=0.
    milking.release()
    milking.active=0
    milking.advance(1.)
    press(milking,3.)
    check(is_equal_approx(milking.milk[0][milking.at[0]],.75) and is_equal_approx(milking.milk[0][milking.at[1]],.75) and is_equal_approx(milking.pail,.5),"One press, two hands: %s"%[milking.milk[0]])
    # Clicks of any length give no more than whole strokes in the same time.
    var whole=milking.SQUIRT*10./((milking.SHUT+milking.TURNS)*milking.brisk)
    for frames in [1,2,4,9,30]:
        milking.release()
        milking.advance(1.)
        milking.milk[0]=[99.,99.,0.,0.]
        milking.pail=0.
        for i in 600:
            if i%(frames+1)<frames:milking.hold(1./60.)
            else:milking.release()
            milking.advance(1./60.)
        check(milking.pail<=whole*1.03,"Clicks of %d frames: %.2f l in 10 s, whole strokes give %.2f"%[frames,milking.pail,whole])
    var clicks=empty(milking,1.02,.12)
    buy(up,"steady")
    var steady=empty(milking,1.,0.)
    check(absf(steady-8.*(milking.SHUT+milking.TURNS)*milking.brisk)<1.5 and steady<clicks,"A held button is enough: %.1f s instead of %.1f s"%[steady,clicks])
    buy(up,"rhythm1")
    buy(up,"rhythm2")
    var beat=empty(milking,1.,0.)
    check(absf(beat/steady-.7)<.08,"With the rhythm the hands take turns faster: %.1f s"%beat)
    milking.dirt[0]=.5
    milking.pail=0.
    press(milking,1.)
    check(milking.dirt[0]==.5 and milking.pail==0.,"Holding does not wash")
    milking.dirt[0]=0.
    # The pail.
    up.apply()
    check(milking.capacity==12.,"Base pail 12 l")
    buy(up,"pail16")
    check(milking.capacity==24.,"24 l pail")
    buy(up,"pail24")
    milking.milk[0]=[1.,1.,1.,1.]
    milking.pail=47.9
    check(milking.capacity==48. and is_equal_approx(milking.squeeze(0,1),.1) and not milking.ready_pail(),"48 l pail fills up")
    milking.pail=0.
    # A pail holds whole cows, fed or not, of the yield it is bought for and of those before it.
    for i in 3:for k in i+1:for l in farm.feeding.FEEDS[k].litres:
        check(is_zero_approx(fmod(up.PAIL[i],l)),"%d l hold %.2f cows of %d l"%[up.PAIL[i],up.PAIL[i]/l,l])
    # Cows: they walk faster to the stool.
    var slow=0
    herd.advance(0.,true)
    while herd.at_stool<0 and slow<400:
        herd.advance(.05,false)
        slow+=1
    buy(up,"step15")
    buy(up,"step2")
    var fast=0
    herd.advance(0.,true)
    while herd.at_stool<0 and fast<400:
        herd.advance(.05,false)
        fast+=1
    check(herd.at_stool==2 and fast<slow*.55,"The next cow comes twice as fast, %d vs %d steps"%[fast,slow])
    buy(up,"sensor")
    for i in 40:herd.advance(.05,false)
    var rig=herd.rigs[2]
    check(shuffle(herd,rig)>.02,"Cold hands: the cow at the stool shifts her hind legs")
    check(shuffle(herd,herd.rigs[5])<.00001,"Cows away from the stool stand still")
    herd.pose(.5)
    var head=rig.get_bone_pose_rotation(rig.find_bone("Head"))
    # Yield: 4, 6 and 8 l, a half milked udder keeps its share.
    farm.money=1090
    milking.refresh(5)
    milking.milk[5][0]=.5
    check(up.buy("milk8") and is_equal_approx(milking.milk[5][0],1.5*.5) and is_equal_approx(milking.left(5),6.*.875),"6 l: the udder keeps its share")
    milking.refresh(5)
    check(milking.left(5)==6.,"6 l of milk")
    check(up.buy("milk12") and farm.money==0 and up.price("milk12")==-1,"8 l")
    milking.refresh(5)
    check(milking.left(5)==8.,"8 l of milk")
    farm.money=5000
    buy(up,"warm")
    check(herd.warm and is_equal_approx(farm.price(),5.5),"Warm hands: +10% milk price")
    check(shuffle(herd,rig)<.00001,"Warm hands: the cow stands still")
    buy(up,"music")
    check(herd.music and is_equal_approx(farm.price(),6.),"Music: another +10%")
    herd.pose(.5)
    check(rig.get_bone_pose_rotation(rig.find_bone("Head")).angle_to(head)>.05,"Music: heads sway")
    check(farm.machines.extras.mesh==null,"Nothing stands at the tank yet")
    buy(up,"filter")
    buy(up,"cool")
    farm.money=5000
    buy(up,"label")
    check(is_equal_approx(farm.price(),7.5) and farm.machines.extras.mesh!=null,"Filter, cooler and label: +50% in all, they stand at the tank")
    player.toggle_seat()
    farm.moves.finish()
    farm.money=100
    milking.pail=8.
    player.position=Vector3(-9.4,.03,-5.)
    farm.interact(true)
    farm.moves.finish()
    player.position=Vector3(-14.3,.03,11.)
    farm.interact(true)
    farm.moves.finish()
    check(farm.money==160,"8 l paid at 7.5: %d"%farm.money)
    # More cows: every one of them with an own coat, dirt and milk, on a place of her own.
    farm.money=2840
    buy(up,"herd15")
    check(herd.get_child_count()==15 and milking.dirt.size()==15 and milking.left(14)==8. and herd.spot.size()==15,"15 cows")
    buy(up,"herd20")
    var coats=herd.get_children().map(func(c):return c.get_node("Rig/Hide").material_override)
    check(herd.get_child_count()==20 and milking.milk.size()==20 and coats.all(func(c):return coats.count(c)==1 and c.get_shader_parameter("grime")!=null),"20 cows, each with her own coat")
    var plain=range(20).filter(func(j):return coats[j].get_shader_parameter("plain"))
    check(plain==herd.PLAIN,"Cows of one colour: %s"%[plain])
    for size in [10,15,20]:
        var share=plain.filter(func(j):return j<size).size()/float(size)
        check(share>.25 and share<.4,"One colour in a herd of %d: %.2f"%[size,share])
    var shift=InputEventKey.new()
    shift.physical_keycode=KEY_SHIFT
    shift.pressed=true
    Input.parse_input_event(shift)
    Input.flush_buffered_events()
    check(player.pace()==2.65,"Shift does nothing before the sprint is bought")
    check(up.buy("sprint") and farm.money==0 and player.pace()==4.5,"The sprint is bought for 40")
    # The painted sheet: the cell of every skill is on the map under its own number, a click on it chooses the skill.
    var map=load("res://art/SkillCells.png").get_image()
    var keys=up.SKILLS.keys()
    check(up.menu.CELLS.size()==keys.size(),"A cell for every skill")
    for i in keys.size():
        var at=up.menu.cell(keys[i])
        check(map.get_pixelv(at).r8==i+1 and up.menu.under(up.menu.corner+at*up.menu.K)==keys[i],"The cell of "+keys[i])
    farm.money=0
    up.level.dip1=0
    up.level.quick2=0
    # Two hands stay closed for the one side shoot that is not bought.
    up.level.both=0
    check(up.menu.state("both")==up.menu.CLOSED and up.missing("both")=="quick2","Closed without the second quick hand")
    up.level.both=1
    # Opened with Tab, a real click on a cell. The headless window is only 64 pixels wide.
    root.size=Vector2i(1440,810)
    await tap(KEY_TAB)
    check(up.menu.visible and not player.enabled,"Tab opens the sheet")
    await click(up.menu.corner+up.menu.cell("quick2")*up.menu.K)
    check(up.menu.chosen=="quick2","A click chooses a skill")
    check(up.menu.states[keys.find("quick1")+1]==up.menu.BOUGHT and up.menu.states[keys.find("quick2")+1]==up.menu.DEAR and up.menu.states[keys.find("hand")+1]==up.menu.BOUGHT,"One stage of two is in bloom, and so is what is there from the start")
    await click(up.menu.corner+up.menu.cell("dip1")*up.menu.K)
    check(up.menu.button.disabled and up.menu.states[keys.find("dip1")+1]==up.menu.DEAR,"No money: a pale cell")
    farm.money=130
    await process_frame
    check(not up.menu.button.disabled and up.menu.states[keys.find("dip1")+1]==up.menu.OPEN,"Money enough: a golden cell")
    await click(up.menu.button.get_global_rect().get_center())
    check(up.has("dip1") and farm.money==0 and up.menu.button.disabled and up.menu.states[keys.find("dip1")+1]==up.menu.BOUGHT,"The button buys the chosen skill")
    check(up.menu.before[keys.find("dip1")+1]==up.menu.OPEN and up.menu.bloom[keys.find("dip1")+1]<.2 and up.menu.bloom[keys.find("hand")+1]==1.,"Only the bought cell blooms")
    for i in 120:await process_frame
    check(up.menu.bloom[keys.find("dip1")+1]==1.,"It is in full bloom two seconds later")
    await tap(KEY_ESCAPE)
    check(not up.menu.visible and player.enabled,"Esc closes the sheet")
    print("Upgrade checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
