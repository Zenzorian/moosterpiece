extends "res://tests/check.gd"
# The day of two milkings with a noon between them, where scripts/noon.gd asks what she does: one deed for each noon that takes the
# afternoon, then the evening milking begins by itself. Rowan comes first every morning. Then the machines: each takes a third of the cows from the hands, with three none is left at the stool.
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
        check(herd.noon and herd.phase.all(func(p):return p==herd.MEADOW) and is_equal_approx(herd.progress(),.5) and herd.held==[-1,-1,-1,-1],"The herd grazes all through the noon")
        var deed=asks(day)
        # The sketch takes the afternoon once it is done, the feeding with every tub. Nobody who does nothing loses it.
        check(is_equal_approx(herd.hour(),.5) and farm.midday.done()==(deed=="rest"),"The deed has not begun: %.2f"%herd.hour())
        if deed=="feed":
            for s in 3:farm.feeding.tubs[s]=1.
            check(is_equal_approx(herd.hour(),.5+herd.AFTERNOON/3.),"A third of the tubs: %.2f"%herd.hour())
            farm.feeding.tubs.fill(1.)
            farm.carry(farm.feeding.pail)
            pass_(3.)
            check(herd.noon,"The pail is still in the hand")
            farm.carry(null)
        elif deed=="sketch":farm.painter.sketch={name="test",open=null}
        check(is_equal_approx(herd.hour(),.5+(0. if deed=="rest" else herd.AFTERNOON)) and is_equal_approx(herd.progress(),.5),"After the deed it is late in the afternoon: %.2f"%herd.hour())
        pass_(.1)
        check(not herd.noon and not farm.noon_free() and farm.midday.call_.visible and farm.learned[deed]==.5,"The evening milking begins by itself and is called")
        pass_(farm.midday.STAYS+.5)
        check(not farm.midday.call_.visible,"The call goes away")
        farm.painter.sketch={}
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

func pass_(seconds):
    for i in ceili(seconds*20.):farm.midday.advance(.05)

# The question of the noon: it waits for her hands, takes them away, the arrow goes from side to side until one is chosen.
func asks(day):
    var q=farm.midday
    # On the second day she still sits at the stool, on the third the feeder is there.
    if day==2:
        player.global_position=player.seat.global_position+Vector3(0.,0.,1.)
        player.toggle_seat()
        pass_(3.)
        check(not q.asking,"Not while she sits down")
        farm.moves.finish()
    if day==3:
        farm.feeding.feeder=true
        farm.upgrades.toggle()
        pass_(3.)
        check(not q.asking,"Not over the sheet of the skills")
        farm.upgrades.toggle()
    pass_(q.WAIT*.5)
    check(not q.asking and player.enabled,"A moment to look up")
    pass_(q.WAIT*.5+.1)
    check(q.asking and not player.enabled and farm.scene==q,"Then the question, and the player has to choose")
    q.choose(0)
    check(q.asking,"Not before the sheets are there")
    pass_(1.)
    check(q.deeds==(["rest","sketch"] if day==3 else ["feed","sketch"]),"Two deeds on day %d: %s"%[day,q.deeds])
    # One arrow with two heads: it swings to both sides without a leap and is there all the time.
    var middle=q.size.x*.5-q.arrow.size.x*.5
    var spots=[]
    for i in 60:
        spots.append(q.arrow.position.x-middle)
        pass_(.05)
    check(q.side()==-1 and spots.min()<-5. and spots.max()>5. and range(59).all(func(i):return absf(spots[i+1]-spots[i])<2.),"The arrow swings to one and to the other: %s"%[[spots.min(),spots.max()]])
    check(q.arrow.visible and q.arrow.modulate.a==1. and q.arrow.press==1.,"The arrow does not fade")
    var wide=root.get_visible_rect().size
    for b in q.buttons:check(Rect2(Vector2.ZERO,wide).encloses(Rect2(b.position,b.size)) and b.position.y>wide.y*.6,"At the lower edge: %s"%b.position)
    check(q.buttons[0].get_child(1).text==("Дойка начнётся сразу" if day==3 else "Молока больше: 6 л вместо 4"),"What comes of it: "+q.buttons[0].get_child(1).text)
    var i=1 if day==2 else 0
    var key=InputEventAction.new()
    key.pressed=true
    key.action="seat"
    q._input(key)
    check(q.asking,"Nothing is chosen yet, the key does nothing")
    key.action=["left","right"][i]
    q._input(key)
    check(q.side()==i and q.buttons[i].has_focus(),"The keys choose a side")
    if day==3:
        # The mouse does the same.
        q.buttons[1-i].grab_focus()
        var at=q.buttons[i].get_global_rect().get_center()
        var over=InputEventMouseMotion.new()
        over.position=at
        root.push_input(over,true)
        check(q.side()==i,"The arrow follows the mouse")
        for down in [true,false]:
            var click=InputEventMouseButton.new()
            click.position=at
            click.button_index=MOUSE_BUTTON_LEFT
            click.pressed=down
            root.push_input(click,true)
    else:
        key.action="seat"
        q._input(key)
    check(not q.asking and player.enabled and farm.scene==null and farm.noon_deed==q.deeds[i],"E takes it: "+farm.noon_deed)
    farm.moves.finish()
    check(not player.seated,"She has got up")
    player.global_position=Vector3(2.,.03,2.)
    check((farm.painter.offer(false)!="")==(farm.noon_deed=="sketch") and (farm.feeding.offer()!=[])==(farm.noon_deed=="feed"),"One deed a noon: "+farm.noon_deed)
    return farm.noon_deed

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
        if herd.noon:herd.resume()
    print("%d cows, %d machines, %d s: %s"%[n,bays,t,rounds])
    check(herd.day_over and rounds.size()==2 and rounds.all(func(r):
        return r[0]+r[1]+r[2]+r[3]==n and absf(r[0]-n*(3-bays)/3.)<=1. and range(1,bays+1).all(func(k):return absf(r[k]-n/3.)<=1.)),
        "Every machine takes a third of %d cows: %s"%[n,rounds])
    drop()

func check_all():
    var args=OS.get_cmdline_user_args()
    if not args or "day" in args:
        days()
    for n in [10,15,20]:
        if not args or str(n) in args:for bays in 4:thirds(n,bays)
    print("Noon checks. Failures: ",failures.size())
    quit(mini(failures.size(),1))
