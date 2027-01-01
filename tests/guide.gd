extends SceneTree
# The arrows over the next thing, scripts/guide.gd: a player who knows nothing and only goes where the arrow points and presses the key
# that is ringed in red gets through three rounds of water and milk. After them no arrow comes until a new game, nor after loading, nor at noon, in the evening, while she is busy or without hints.
const Saves=preload("res://scripts/saves.gd")
const DT=1./30.
const KEYS={"":"","E":"seat","R":"use","F":"next"}
const FILE="user://guide_test.save"
var farm
var herd
var milking
var guide
var steps=[]
var failures=[]

func _initialize():
    run.call_deferred()

func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)

func start():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    herd=farm.herd
    milking=farm.milking
    guide=farm.guide
    for n in [farm,herd,milking,farm.machines,farm.cat]:n.set_process(false)
    farm.player.set_physics_process(false)

func play(seconds):
    for i in ceili(seconds/DT):
        herd.advance(DT,false)
        milking.advance(DT)
        farm.machines.advance(DT)
        farm._process(DT)

# What stands under the arrow, "" without one.
func under():
    if guide.goal()==null:return ""
    if guide.goal() is Control:
        check(farm.player.seated,"The drawn pails are for the stool")
        return "milk" if guide.goal().kind=="milk" else "pail"
    check(not farm.player.seated,"On the stool nothing hangs before the udder")
    var things={pail=farm.rack,milk=farm.spot,trough=farm.trough.global_position,hopper=farm.machines.HOPPER,stool=farm.player.seat.global_position,
        bed0=farm.beds[0].global_position,bed1=farm.beds[1].global_position,bed2=farm.beds[2].global_position}
    var near=things.keys()
    var off=func(k):return ((things[k]-guide.goal())*Vector3(1.,0.,1.)).length()
    near.sort_custom(func(a,b):return off.call(a)<off.call(b))
    check(off.call(near[0])<.01 and guide.goal().y>things[near[0]].y,"The arrow hangs over the middle of %s"%near[0])
    return String(near[0])

# The sheets of the hints as the game shows them, and the key of the one that is ringed.
func ringed():
    var text=farm.sitting(farm.interact(false)) if farm.player.seated else guide.says(farm.standing(farm.interact(false)))
    farm.hints.show()
    farm.hints.due=guide.wants()
    farm.hints.text=text
    var on=farm.hints.get_children().filter(func(s):return s.visible and s.drawing and s.drawing.visible and s.drawing.due)
    check(on.size()<=1 and on.all(func(s):return s.drawing.ring.visible and s.drawing.ring.size==s.drawing.size+Vector2.ONE*14.),"One ring at most, round its key: «%s», %s"%[text,on.map(func(s):return s.text)])
    if not on:return ""
    # The key is pressed and let go by itself, and so is the one that takes its place.
    var key=on[0].drawing
    var far=[0.,1.,9.,0.]
    for i in 30:
        key._process(key.TAP/30.)
        far=[maxf(far[0],key.press),minf(far[1],key.press),minf(far[2],key.ring.scale.x),maxf(far[3],key.ring.scale.x)]
    check(far[0]>.95 and far[1]<.01 and far[2]<.97 and far[3]>1.07,"The key goes down and up, the ring swells: %s"%[far])
    return on[0].key

func press(action):
    var e=InputEventAction.new()
    e.action=action
    e.pressed=true
    farm.player.press(e)
    farm.moves.finish()

# One step of somebody who only follows the arrow: go there and press what the hint offers. At the udder the work is done at once.
func step():
    # With the milk pail under the cow she gets up in two actions, one after the other.
    await process_frame
    farm.moves.finish()
    var player=farm.player
    var what=under()
    if what and (not steps or steps[-1]!=what):steps.append(what)
    if player.seated:
        var j=herd.at_stool
        if what:
            play(.3)
            var sheet=guide.place
            check(guide.visible and sheet.visible and absf(guide.position.x+guide.pivot_offset.x-sheet.position.x-sheet.size.x*.5)<1. and
                guide.position.y+guide.size.y<sheet.position.y,"The arrow stands over the drawn %s"%what)
            press(KEYS[ringed()])
        elif j>=0 and farm.machines.standing(j) and milking.soak==0.:
            if milking.dirt[j]>0. or milking.left(j)>.001 and herd.tray==1.:check(ringed()=="ЛКМ","Washing and milking are for the mouse: "+ringed())
            if milking.dirt[j]>0.:
                milking.dirt[j]=0.
                milking.cloth=0.
                farm.cloud(1./milking.dips*2.)
            elif milking.left(j)>.001:
                if herd.tray==1.:
                    milking.pail=minf(milking.capacity,milking.pail+milking.left(j))
                    milking.milk[j]=[0.,0.,0.,0.]
            else:press(KEYS[ringed()])
        return
    if not what:return
    var to=guide.goal()
    # Beds are watered from their edge, the rest from where the hands reach it.
    var side=Vector3(-1.15,0.,0.) if what=="bed0" or what=="bed2" else Vector3(0.,0.,-1.15) if what=="bed1" or what=="trough" else Vector3(1.,0.,.8) if what=="hopper" else Vector3(.3,0.,1.2)
    player.global_position=Vector3(to.x,.03,to.z)+side
    player.rotation.y=atan2(side.x,side.z)
    await physics_frame
    var text=farm.interact(false)
    check(ringed()==("E" if what=="stool" else "R"),"%s: its key is ringed: «%s»"%[what,ringed()])
    if what=="stool":
        check(player.can_sit(),"She can sit down where the arrow points")
        press("seat")
    else:
        check(text.begins_with("R   "),"%s: there is something to do, the hint says «%s»"%[what,text])
        press("use")

func shown():
    play(.5)
    return guide.visible and guide.modulate.a==1.

# The arrow stays over one thing all the time, from the moment it has come.
func steady(what,seconds):
    play(.6)
    for i in ceili(seconds/DT):
        play(DT)
        if under()!=what or guide.modulate.a<1.:
            return false
    return true

func again():
    farm.free()
    start()
    steps=[]

# The next things the arrow leads to, as many as are expected.
func leads(to):
    steps=[]
    for i in 400:
        if steps.size()>=to.size():break
        await step()
        play(.2)
    check(steps.slice(0,to.size()).map(func(w):return w.left(3))==to.map(func(w):return w.left(3)),"%s should be %s"%[steps,to])

# Sit down and have a clean cow with half of her milk left, the rest is in the pail.
func half(pail):
    farm.set_level(farm.Fill.FRESH)
    await step()
    while herd.at_stool<0 or not farm.machines.standing(herd.at_stool):play(DT)
    milking.dirt[herd.at_stool]=0.
    while herd.tray<1.:play(DT)
    milking.milk[herd.at_stool]=milking.milk[herd.at_stool].map(func(q):return q*.5)
    milking.pail=pail
    check(under()==("" if pail<milking.capacity else "milk"),"At the udder the lesson shows what to do")
    press("seat")
    await process_frame
    farm.moves.finish()
    check(not farm.player.seated and herd.at_stool>=0,"She is up and the cow waits")

func cases():
    # The milk pail is full and the water is muddy at once: first the milk, whatever the cows do, then the water.
    again()
    farm.set_level(farm.Fill.MUDDY)
    milking.pail=milking.capacity
    check(herd.at_stool<0 and steady("milk",80.) and herd.at_stool>=0,"Both pails: one arrow that does not jump while a cow comes")
    farm.player.global_position=farm.player.seat.global_position+Vector3(.3,0.,1.2)
    press("seat")
    check(farm.player.seated and steady("milk",5.),"On the stool too")
    await leads(["milk","hopper","milk","pail","bed","trough","pail","stool"])
    # She got up in the middle of the milking.
    for water in [farm.Fill.FRESH,farm.Fill.MUDDY]:
        again()
        await half(2.)
        farm.set_level(water)
        var j=herd.at_stool
        check(steady("stool",10.) and herd.at_stool==j,"The cow waits half milked: back to the stool, water %d"%water)
        await step()
        farm.moves.finish()
        play(3.)
        check(farm.player.seated and under()=="" and milking.gesture()=="pull","There she goes on milking")
    again()
    await half(milking.capacity)
    await leads(["milk","hopper","milk","stool"])

func run():
    start()
    farm._process(DT)
    check(under()=="pail","First of all the pail for the water")
    farm.player.global_position=Vector3(-7.4,.03,-1.9)
    farm.player.rotation.y=0.
    check(shown(),"The arrow is there")
    var tip=guide.position+guide.pivot_offset
    check(tip.distance_to(farm.player.eyes.unproject_position(guide.place))<=guide.BOB+.1,"Its point is at the thing")
    farm.player.rotation.y=PI
    check(not shown(),"Not for what is behind her")
    farm.player.rotation.y=0.
    farm.show_hints=false
    check(not shown(),"H hides it")
    farm.show_hints=true
    check(shown(),"and brings it back")
    farm.scene=farm.cat
    check(not shown(),"Not in a scene")
    farm.scene=null
    herd.noon=true
    check(under()=="","Not at noon")
    herd.noon=false
    herd.day_over=true
    check(under()=="","Not in the evening")
    herd.day_over=false
    farm.machines.pipes=true
    check(under()=="","Not once the milk runs off by itself")
    farm.machines.pipes=false
    # Three rounds.
    var took=0.
    var kept={}
    while farm.rounds.min()<3 and took<1500.:
        if farm.rounds[1]==2 and not kept:kept=bytes_to_var(var_to_bytes(Saves.collect(farm)))
        # A noon in between: the bell.
        if herd.noon:herd.ring()
        await step()
        play(.2)
        took+=.2
    print("%.0f s, water %d, milk %d, day %d: %s"%[took,farm.rounds[0],farm.rounds[1],farm.day," ".join(steps)])
    check(farm.rounds.min()==3,"Only the arrows lead through three rounds: %s"%[farm.rounds])
    for what in ["pail","trough","stool","milk","hopper"]:check(steps.has(what),"There was an arrow over "+what)
    check(steps.any(func(s):return s.begins_with("bed")),"The muddy water goes to a bed")
    check(steps.slice(0,4)==["pail","trough","pail","stool"],"It begins with the water: %s"%[steps.slice(0,4)])
    for state in [farm.Fill.EMPTY,farm.Fill.MUDDY,farm.Fill.FRESH]:
        farm.set_level(state)
        check(under()=="","After them no arrow comes")
    check(not shown(),"None is to be seen")
    saved(kept)
    await cases()
    print("Guide checks. Failures: %d"%failures.size())
    quit(1 if failures else 0)

func saved(kept):
    var done=bytes_to_var(var_to_bytes(Saves.collect(farm)))
    for d in [done,kept]:
        farm.free()
        start()
        Saves.fill(farm,d)
        check(farm.rounds==d["."].get("rounds"),"The rounds are kept: %s"%[farm.rounds])
        farm.set_level(farm.Fill.EMPTY)
        herd.noon=false
        check((under()=="")==(d==done),"After loading it goes on where it was: %s, %s"%[farm.rounds,under()])
    # Files from before the arrows.
    for day in [1,2]:
        kept["."].erase("rounds")
        kept["."].day=day
        farm.free()
        start()
        Saves.fill(farm,kept)
        check((farm.rounds.min()==0)==(day==1),"An old file of day %d: %s"%[day,farm.rounds])
    # The real file, and a new game over it.
    Saves.path=FILE
    farm.rounds=[3,3]
    check(Saves.write(farm),"The file is written")
    again()
    check(farm.rounds==[3,3] and under()=="","The game goes on without arrows: %s"%[farm.rounds])
    Saves.anew=true
    again()
    Saves.anew=false
    Saves.path=""
    check(farm.rounds==[0,0] and under()=="pail","A new game has them again: %s, %s"%[farm.rounds,under()])
    DirAccess.remove_absolute(FILE)
