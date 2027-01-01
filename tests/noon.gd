extends "res://tests/check.gd"
# The day of two milkings with a noon between them that waits for the bell, one deed for each noon that takes the afternoon, and Rowan comes
# first every morning. Then the machines: each takes a third of the cows from the hands, with three none is left at the stool.
# The hands at the rope of the bell are in tests/moves.gd.
# A part of it runs with: -- day, or -- 10 20 for the milkings of herds of 10 and 20 cows
const SKILLS=["step15","step2","sensor","washer","brush1","brush2","spring","rig","pump1","pump2","pipes"]
var m

func stage(day,keys=[]):
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.day=day
    player=farm.player
    herd=farm.herd
    m=farm.machines
    for n in [farm,herd,farm.milking,m,farm.moves,player,farm.sound]:
        n.set_process(false)
        n.set_physics_process(false)
    herd.day_ended.disconnect(farm.night)
    for k in keys:farm.upgrades.level[k]=1
    farm.upgrades.apply()

func drop():
    root.remove_child(farm)
    farm.free()

# Every cow that waits is milked and let go, until done.
func until(done):
    for i in 40000:
        if done.call():return true
        herd.advance(.1)
        for k in 4:if m.standing(herd.held[k]) and i%20==0:herd.release(k)
    return false

func hint():
    farm._process(.01)
    return farm.hints.text

func days():
    stage(1)
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    for day in [1,2,3]:
        farm.day=day
        if day>1:herd.dawn()
        var first=[-1]
        check(until(func():
            if first[0]<0:first[0]=herd.phase.find(herd.IN)
            return herd.noon) and first[0]==0,"Rowan comes first on day %d: cow %d"%[day,first[0]])
        check(farm.noon_free() and herd.lap==1,"A free noon on day %d"%day)
        # Nothing happens however long it lasts.
        for i in 6000:herd.advance(.1)
        check(herd.noon and herd.phase.all(func(p):return p==herd.MEADOW) and is_equal_approx(herd.progress(),.5) and herd.held==[-1,-1,-1,-1],"The herd grazes until the bell")
        player.global_position=Vector3(-3.,.03,3.)
        check(not "колокол" in farm.interact(false) and (DisplayServer.get_name()=="headless" or "колокол" in hint()),"Away from the bell: "+hint())
        farm.noon_deed="sketch" if day==2 else "feed"
        check(herd.noon and not farm.noon_free(),"One deed a noon")
        # The sketch takes the afternoon at once, the feeding with every tub. Nobody who does nothing loses it.
        if day!=2:
            check(is_equal_approx(herd.hour(),.5),"The feeding has not begun: %.2f"%herd.hour())
            for s in 3:farm.feeding.tubs[s]=1.
            check(is_equal_approx(herd.hour(),.5+herd.AFTERNOON/3.),"A third of the tubs: %.2f"%herd.hour())
            farm.feeding.tubs.fill(1.)
        check(is_equal_approx(herd.hour(),.5+herd.AFTERNOON) and is_equal_approx(herd.progress(),.5),"After the deed it is late in the afternoon: %.2f"%herd.hour())
        check("клонится" in hint() or DisplayServer.get_name()=="headless","The hint names the hour: "+hint())
        player.global_position=farm.bell.grip()*Vector3(1.,0.,1.)+Vector3(0.,.03,.9)
        farm.carry(farm.pail)
        check(farm.interact(false)!="E   Позвонить в колокол","Not with a pail in the hand")
        farm.carry(null)
        check(farm.interact(true)=="E   Позвонить в колокол" and farm.moves.busy() and herd.noon,"The bell: "+farm.interact(false))
        farm.moves.finish()
        check(not herd.noon and not farm.noon_free(),"The bell ends the noon")
        # The evening comes when the last cow is in the barn, with a pail in the hand it waits until they are all home.
        if day==3:farm.carry(farm.pail)
        var hours=[herd.hour()]
        check(until(func():
            hours.append(herd.hour())
            return herd.day_over) and herd.lap==2 and not herd.noon and not herd.phase.has(herd.IN) and is_equal_approx(herd.hour(),1.),"Two milkings on day %d"%day)
        # It falls back a little when a cow learns which stall is hers, the sun does not follow that.
        check(range(1,hours.size()).all(func(i):return hours[i]>=hours[i-1]-.01 and hours[i]<hours[i-1]+.02),"The evening goes on from there without a leap on day %d"%day)
        check(herd.phase.all(func(p):return p==herd.MEADOW)==(day==3),"The end of day %d: %s"%[day,herd.phase])
        if farm.carried:farm.carry(null)
    # Cows bought on such an evening wait for the morning.
    herd.day_over=false
    herd.grow(15)
    check(until(func():return herd.day_over) and not herd.phase.has(herd.IN) and herd.done.slice(10).count(true)==0,"New cows do not make the evening longer")
    herd.dawn()
    check(herd.went.count(true)==0,"In the morning they are milked with the others")
    check(farm.noon_deed=="" and not herd.noon and herd.spot[0]==herd.spot.min(),"The new day forgets the deed, Rowan has the first place")
    drop()

# Outside the noon the bell calls the next cow before her turn. It is there for whoever looks at it, also when the milk pail is nearer.
func calls():
    var left=[]
    for rung in [false,true]:
        stage(1)
        until(func():return herd.last>=0 and herd.distance[herd.last]>-20.)
        var first=herd.last
        if rung:
            player.global_position=farm.bell.grip()*Vector3(1.,0.,1.)+Vector3(0.,.03,.9)
            check(farm.interact(true)=="E   Позвонить в колокол","The bell in the morning: "+farm.interact(false))
            farm.moves.finish()
            check(herd.lap==0 and not herd.noon and herd.went.count(true)==1,"It does not begin another milking")
        var t=herd.clock
        until(func():return herd.last!=first)
        left.append(herd.clock-t)
        if not rung:drop()
    check(left[1]<1. and left[0]>left[1]+5.,"The next cow comes %.1f s after the bell, %.1f s without it"%[left[1],left[0]])
    # Once the last cow is on her way there is nobody to call, and the noon comes as ever.
    check(until(func():
        if herd.noon:return true
        herd.ring()
        return false) and herd.noon and herd.lap==1 and herd.went.count(true)==10,"A milking with the bell all the time: lap %d, %s"%[herd.lap,herd.went])
    drop()
    stage(2)
    farm.milking.pail=5.
    var g=farm.bell.grip()
    var missed=[]
    for r in [.6,1.,1.5]:for a in range(0,360,15):
        player.global_position=Vector3(g.x,.03,g.z)+Vector3(sin(deg_to_rad(a)),0.,cos(deg_to_rad(a)))*r
        player.rotation.y=deg_to_rad(a)
        # Where the pail stands she cannot.
        if farm.spot.distance_to(player.global_position)<.45:continue
        if farm.interact(false)!="E   Позвонить в колокол":missed.append([r,a])
    check(missed.is_empty(),"She looks at the bell, and the hint is another one: %s"%[missed])
    player.global_position=farm.spot+Vector3(0.,.03,.9)
    player.rotation.y=0.
    check(farm.interact(false)=="R   Взять ведро для молока","She looks at the milk pail: "+farm.interact(false))
    drop()

# A day of so many cows with so many machines, the player sits at the stool, pumps and has the sensor: who milks how many cows of a round.
func thirds(n,bays):
    stage(2,SKILLS+["bay2","bay3","bay4"].slice(0,bays)+["herd15","herd20"].slice(0,n/5-2))
    player.seated=true
    var by=[0,0,0,0]
    var rounds=[]
    var was=herd.held.duplicate()
    var cups=0.
    var t=0.
    while not herd.day_over and t<2000.:
        t+=.05
        if m.ready_for_cups():
            cups+=.05
            if cups>1.25:
                m.cups[0]=[0,1,2,3]
                m.carried=1.
                cups=0.
        elif m.pumping():m.pump(.05)
        for move in [m.advance,herd.advance]:
            move.call(.05)
            for k in 4:
                if was[k]>=0 and was[k]!=herd.held[k] and herd.done[was[k]]:by[k]+=1
            was=herd.held.duplicate()
        if rounds.size()<herd.lap:
            rounds.append(by)
            by=[0,0,0,0]
        if herd.noon:herd.ring()
    print("%d cows, %d machines, %d s: %s"%[n,bays,t,rounds])
    check(herd.day_over and rounds.size()==2 and rounds.all(func(r):
        return r[0]+r[1]+r[2]+r[3]==n and absf(r[0]-n*(3-bays)/3.)<=1. and range(1,bays+1).all(func(k):return absf(r[k]-n/3.)<=1.)),
        "Every machine takes a third of %d cows: %s"%[n,rounds])
    drop()

func check_all():
    var args=OS.get_cmdline_user_args()
    if not args or "day" in args:
        days()
        calls()
    for n in [10,15,20]:
        if not args or str(n) in args:for bays in 4:thirds(n,bays)
    print("Noon checks. Failures: ",failures.size())
    quit(mini(failures.size(),1))
