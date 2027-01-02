extends "res://tests/figure.gd"
# Every action of scripts/moves.gd in real time: the game changes at its end, the player stands up again, the view goes smoothly,
# and the hands are never farther from the shoulders of the figure than an arm.

# How much a wrist may miss: a floating hand has no arm, a few centimetres show nowhere.
# From the stool the player does not bend all the way to the udder, or the cow would fill the view.
const SPARE=.07

func run():
    await load_farm()
    figure.hide()
    var m=farm.milking
    var shown={}
    farm.effects.child_entered_tree.connect(func(n):shown[str(n.name).rstrip("0123456789")]=true)
    var heard={}
    farm.sound.heard.connect(func(n,_at):heard[n]=heard.get(n,0)+1)
    for n in [farm.milking,hands,farm.machines,farm.herd]:n.set_process(true)
    player.set_physics_process(true)
    var fill=farm.Fill
    await stage(Vector3(-7.6,.03,-3.9),.3)
    await act("Take the wash pail",func():farm.interact(true),func():return farm.carried==farm.pail)
    await stage(Vector3(-5.1,.03,10.3),PI)
    await act("Scoop from the trough",func():farm.interact(true),func():return farm.contents==fill.FRESH)
    farm.set_level(fill.MUDDY)
    await stage(Vector3(-.14,.03,8.11),-PI/2.)
    await act("Water the flowers",func():farm.interact(true),func():return farm.wet[0]>0. and farm.contents==fill.EMPTY)
    check(farm.since.x>farm.since.y and farm.spread[0]>0. and farm.left==1.,"The water ran out over the rim and wets the soil")
    await stage(Vector3(-7.6,.03,-3.9),.3)
    await act("Put the wash pail down",func():farm.interact(true),func():return farm.carried==null and farm.pail.global_position.is_equal_approx(farm.rack))
    # Another action begins while the pail is still on its way to the hand: it arrives all the same.
    farm.interact(true)
    while farm.moves.busy():await wait(1)
    await wait(10)
    check(farm.down>.5,"The pail is on its way: %.2f"%farm.down)
    farm.askew=.5
    farm.moves.from.askew=.5
    farm.moves.beat.to.askew=0.
    await act("Turn round at once",func():farm.moves.play([{time=.4,back=true}]),func():return farm.down==0. and farm.askew==0. and farm.pail.global_position.distance_to(player.global_position)<.8)
    farm.carry(null)
    farm.set_level(fill.FRESH)
    await stage(Vector3(-8.2,.03,-3.9),.2)
    await act("Sit down",player.toggle_seat,func():return player.seated and player.eyes.global_position.distance_to(player.LEAN)<.02)
    # Neither hand goes through the deck before the stool.
    var sunk=[0.]
    var watch_deck=func():
        for h in 2:
            var rig=hands.rigs[h]
            for b in rig.get_bone_count():
                var p=rig.global_transform*rig.get_bone_global_pose(b).origin
                if p.z< -5.3:sunk[0]=maxf(sunk[0],.56-p.y)
    process_frame.connect(watch_deck)
    await act("Rinse the cloth",func():farm.interact(true),func():return m.cloth==1. and m.soak==0. and m.rag)
    process_frame.disconnect(watch_deck)
    check(sunk[0]<.005,"The hands stay out of the deck: %.3f"%sunk[0])
    m.dirt[0]=0.
    await act("The milk pail goes under the udder",func():pass,func():return farm.herd.tray==1. and farm.milk_pail.position.is_equal_approx(farm.UNDER),2.2,.3)
    m.milk[0]=[0.,0.,0.,0.]
    m.pail=5.
    var late=[]
    farm.herd.tray_moved.connect(func(_share):if farm.herd.at_stool<0:late.append(farm.herd.tray))
    await act("The milk pail comes back, then a pat",player.send,func():return farm.herd.at_stool<0 and farm.milk_pail.position.is_equal_approx(farm.PARKED),0.,.3)
    check(late.is_empty(),"The pail is away before the cow goes")
    check(player.seated and not player.fixed(),"The look is free while no cow is at the stool")
    m.cloth=0.
    player.rotation.y+=1.2
    player.eyes.rotation.x=.2
    while farm.herd.at_stool<0:await physics_frame
    var aside=player.udder().distance_to(Vector2(player.rotation.y,player.eyes.rotation.x))
    await act("The look goes back to the udder when the next cow has come",func():pass,func():return player.fixed() and player.udder().distance_to(Vector2(player.rotation.y,player.eyes.rotation.x))<.003,1.,.3)
    check(aside>1.,"Until then it stays where the player looks: %.2f"%aside)
    await act("Get up",player.toggle_seat,func():return not player.seated and not player.get_node("Capsule").disabled)
    # From a milked cow the player gets up only after letting her go, however full the pail is. One that still has milk stays.
    await stage(Vector3(-8.2,.03,-3.9),.2)
    await act("Sit down again",player.toggle_seat,func():return player.seated)
    var j=farm.herd.at_stool
    m.dirt[j]=0.
    await act("The milk pail goes under the next udder",func():pass,func():return farm.herd.tray==1.,2.2,.3)
    # E beside a cow that still has milk: the hands put the pail down, then the player gets up. Sitting down brings it back.
    m.pail=m.capacity
    var seat=InputEventAction.new()
    seat.action="seat"
    seat.pressed=true
    check(not player.parting(),"A full pail alone does not let her go")
    await act("Put the pail down and get up",player.press.bind(seat),func():return not player.seated and farm.herd.at_stool==j and m.pail==m.capacity and farm.milk_pail.position.is_equal_approx(farm.PARKED),2.,.3)
    await act("Sit down, the pail comes back",player.toggle_seat,func():return player.seated and farm.herd.tray==1. and farm.milk_pail.position.is_equal_approx(farm.UNDER),3.,.3)
    m.pail=5.
    m.milk[j]=[0.,0.,0.,0.]
    late.clear()
    await act("Let the cow go and get up",player.press.bind(seat),func():return farm.herd.done[j] and not player.seated and m.pail==5. and farm.milk_pail.position.is_equal_approx(farm.PARKED),4.5,.3)
    check(late.is_empty(),"The pail is away before the cow goes, also when the player gets up")
    await stage(Vector3(-9.3,.03,-4.1),0.)
    await act("Take the milk pail",func():farm.interact(true),func():return farm.carried==farm.milk_pail)
    await stage(Vector3(-15.2,.03,9.),2.8)
    await act("Pour the milk into the tank",func():farm.interact(true),func():return m.pail==0. and farm.money==25)
    await stage(Vector3(-9.3,.03,-4.1),0.)
    await act("Put the milk pail down",func():farm.interact(true),func():return farm.carried==null)
    await stage(player.bench.to_global(Vector3(0.,.03,.94)),player.bench.global_rotation.y)
    await act("Sit down on the bench",player.toggle_seat,func():return player.resting)
    await turns("bench")
    # The things on the bench, from the seat and standing before it: each is taken, comes back to its place and may be taken again.
    var treats=farm.picnic
    check(treats.apples.size()==10,"Ten apples in the basket: %d"%treats.apples.size())
    for sits in [true,false]:
        if not sits:await act("Get up from the bench",player.toggle_seat,func():return not player.resting)
        for what in ["Отпить из кружки","Взять яблоко","Открыть книгу"]:
            if not sits:await stage(player.bench.to_global(Vector3(0.,.03,.94)),player.bench.global_rotation.y)
            var thing=treats.mug if what=="Отпить из кружки" else treats.book if what=="Открыть книгу" else treats.apples[treats.eaten]
            var was=thing.global_transform
            var eaten=treats.eaten
            check(farm.interact(false)=="","Nothing is on offer before she looks at it: "+farm.interact(false))
            # As far as she can turn on the bench. The eyes move with the turn.
            var to
            for i in 4:
                to=thing.global_position-player.eyes.global_position
                player.rotation.y=player.within(atan2(-to.x,-to.z))
                player.sight()
            player.eyes.rotation.x=atan2(to.y,Vector2(to.x,to.z).length())
            player.sight()
            await wait(40)
            check(farm.interact(false)=="R   "+what,"She looks at it: %s, not %s"%[farm.interact(false),what])
            var key=InputEventAction.new()
            key.action="use"
            key.pressed=true
            await act(what+(", sitting" if sits else ", standing"),player.press.bind(key),func():return thing.global_transform.is_equal_approx(was) and treats.cover.rotation.length()<.001 and player.resting==sits and treats.eaten==eaten+int(what=="Взять яблоко") and thing.visible==(what!="Взять яблоко"))
            player.eyes.rotation.x=.3
            player.sight()
    farm.day+=1
    await wait(2)
    check(treats.eaten==0 and treats.apples.all(func(a):return a.visible),"The next day the basket is full")
    farm.day-=1
    await wait(2)
    # At noon she sits down on the grass with a sheet and draws, scripts/sketch.gd. The arms reach every corner of it.
    farm.day=2
    farm.herd.noon=true
    farm.noon_deed="sketch"
    # A cat that happens to pass would take the key E for itself.
    for c in farm.cats:
        c.set_process(false)
        c.global_position=Vector3(0.,0.,-60.)
    await stage(Vector3(-9.6,.03,3.6),-1.)
    check(farm.interact(false)=="E   Сесть и рисовать","Nothing else is on offer there: "+farm.interact(false))
    await act("Sit down to draw",func():farm.interact(true),func():return farm.scene and player.resting and player.eyes.global_position.y<1.)
    var sketch=farm.scene
    await act("Take the view",sketch.take,func():return sketch.ready_to_draw(),1.2)
    var worst=0.
    for to in [Vector2(0.,0.),Vector2(1.,0.),Vector2(1.,1.),Vector2(0.,1.)]:
        sketch.move((to-sketch.at)*sketch.ACROSS*Vector2(1.,.667),true)
        await wait(3)
        worst=maxf(worst,figure.pose(player,hands,player.bow).slice(0,2).max())
        await frame("Draw",0)
    print("Over the sheet the wrists miss %.3f"%worst)
    check(worst<SPARE,"The arms reach the corners of the sheet: %.3f"%worst)
    await act("Get up from the sketch",sketch.leave,func():return farm.scene==null and not player.resting and player.enabled and farm.noon_deed=="sketch")
    farm.herd.noon=false
    # Three metres behind the fence the player stops and turns to the middle of the yard, on every side, also with a pail.
    for side in [Vector3(-19.5,.03,-6.2),Vector3(-19.5,.03,5.),Vector3(-5.,.03,14.5),Vector3(19.5,.03,2.),Vector3(-5.,.03,-11.)]:
        var middle=player.YARD.get_center()
        var away=Vector3(side.x-middle.x,0.,0.).normalized() if absf(side.x)>17.5 else Vector3(0.,0.,side.z-middle.y).normalized()
        if side.z==5.:farm.carry(farm.pail)
        await stage(side,atan2(-away.x,-away.z))
        player.set_physics_process(false)
        var n=0
        while not farm.moves.beat and n<200:
            player.walk(away*player.pace(),1./60.)
            await wait(1)
            n+=1
        player.set_physics_process(true)
        var edge=player.outside(player.global_position)
        check(n>10 and edge>2.9 and edge<3.01,"Stopped %.2f m behind the fence at %s"%[edge,side])
        var breaths=[]
        var facing=player.rotation.y
        var early=[]
        var watch=func():
            breaths.append(player.breath)
            if breaths.min()> -.95 and absf(angle_difference(facing,player.rotation.y))>.01:early.append(player.breath)
        process_frame.connect(watch)
        await act("Sigh and turn back to the yard",func():pass,func():return breaths.max()>.95 and breaths.min()< -.95 and early.is_empty() and player.breath==0. and player.outside(player.global_position)<3.01 and (-player.global_basis.z).dot((Vector3(middle.x,player.global_position.y,middle.y)-player.global_position).normalized())>.999)
        process_frame.disconnect(watch)
        player.walk(-player.global_basis.z*2.65,1./60.)
        check(not farm.moves.beat,"The way back is free")
        if farm.carried:farm.carry(null)
    # With the pipes an intake comes under the udder by itself, the player only sits there. It goes when the player gets up or pats the cow.
    farm.money=1000000
    var up=farm.upgrades
    for key in ["sprint","pail16","pail24","pipes"]:up.buy(key)
    await stage(Vector3(-8.2,.03,-3.9),.2)
    await act("Sit down with the pipes",player.toggle_seat,func():return player.seated)
    farm.herd.release(0)
    while farm.herd.at_stool<0 or not farm.machines.standing(farm.herd.at_stool):await physics_frame
    j=farm.herd.at_stool
    await wait(60)
    m.dirt[j]=0.
    await act("The intake goes under the udder",func():pass,func():return farm.herd.tray==1. and farm.machines.intake.visible and player.stoop==0.,1.6,.3)
    await act("Get up, the intake goes away",player.toggle_seat,func():return not player.seated and farm.herd.at_stool==j,0.,.3)
    await wait(30)
    check(farm.herd.tray==0.,"The intake is away: %.2f"%farm.herd.tray)
    await act("Sit down, it comes back",player.toggle_seat,func():return player.seated)
    await wait(60)
    check(farm.herd.tray==1.,"The intake is back: %.2f"%farm.herd.tray)
    var early=[]
    farm.herd.tray_moved.connect(func(_share):if farm.herd.distance[j]>0.:early.append(farm.herd.tray))
    m.milk[j]=[0.,0.,0.,0.]
    await act("The intake goes during the pat, then the player gets up",player.press.bind(seat),func():return farm.herd.at_stool<0 and farm.herd.tray==0. and not player.seated,0.,.3)
    await wait(20)
    check(farm.herd.distance[j]>0. and early.is_empty(),"It is away before her first step")
    # The milking machine at the stool: the cups go on and come off in one go, the right hand works the pump.
    for key in ["water4","water6","basin","dip2","dip1","washer","quick1","quick2","pull","both","steady","rhythm1","rhythm2","rig"]:up.buy(key)
    await stage(Vector3(-8.2,.03,-3.9),.2)
    await act("Sit down at the machine",player.toggle_seat,func():return player.seated)
    farm.herd.release(0)
    while farm.herd.at_stool<0 or not farm.machines.standing(farm.herd.at_stool):await physics_frame
    j=farm.herd.at_stool
    m.dirt[j]=0.
    await wait(60)
    # Like on the teats the hand is farther than the arm: a lean that would close the gap fills the view with the udder.
    await act("Put on the cups",func():farm.interact(true),func():return farm.machines.cups[0].size()==4 and farm.machines.carried==1.,0.,.42)
    # The button is held: the hand goes with the handle.
    var off=0.
    for i in 150:
        await wait(1)
        farm.machines.pump(1./60.)
        if i>50:off=maxf(off,hands.model(1).global_position.distance_to(farm.machines.hold()))
        await frame("Pump",i)
    check(hands.job[1]==hands.Job.PUMP and off<.14,"The right hand works the pump, %.3f m from the grip"%off)
    m.milk[j]=[0.,0.,0.,0.]
    await act("The cups come off, a pat, then the player gets up",player.press.bind(seat),func():return farm.herd.at_stool<0 and not player.seated and farm.machines.cups[0].is_empty() and farm.machines.carried==0.,0.,.42)
    for i in 2:for key in up.SKILLS:if not key.begins_with("herd"):up.buy(key)
    farm.story.letters=2
    for way in ["seat","next"]:
        farm.story.choices={}
        farm.apron.hang()
        await stage(Vector3(4.1,.03,-4.2),1.2)
        var press=InputEventAction.new()
        press.action=way
        press.pressed=true
        await act("The apron, "+way,player.press.bind(press),func():return farm.story.choices.apron==("farm" if way=="seat" else "self") and not farm.apron.visible)
    await stage(Vector3(-8.1,.03,-3.8),.2)
    await act("Take the stool to the corner",func():farm.interact(true),func():return farm.retired and farm.scene==null and player.enabled,10.,.2)
    # The effects of the actions, see scripts/effects.gd, and none stays behind.
    for kind in ["splash","wave","plop","patter","dust"]:check(shown.has(kind),"Effect shown: "+kind)
    # The sounds of the actions, see DEEDS in scripts/sound.gd.
    print("Heard: ",heard)
    for n in ["Draw","Scoop","PailTake","PailPut","StoolSit","StoolRise","BenchSit","BenchRise","Dip","Wring","Tray","Intake","CupOn","CupOff","Pump","Puff","Creak","Snort","Pat","Hum","Coins","Slosh","Build","StoolLift","StoolPut","HoofWood","Cloth","Spill","Lamp"]:check(heard.has(n),"Heard: "+n)
    for n in ["Tank","Watering"]:check(farm.sound.said.has(n) and farm.sound.pours[n].volume_linear==0.,"Heard and over: "+n)
    for n in [farm.machines,farm.milking,farm.herd]:n.set_process(false)
    await wait(130)
    check(farm.effects.get_child_count()==0,"The effects are gone: %d"%farm.effects.get_child_count())
    print("\nChecked the moves. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)

func wait(frames,_dir=Vector3.ZERO):
    for i in frames:
        await physics_frame
        await process_frame

func stage(at,yaw):
    player.global_position=at
    player.rotation.y=yaw
    player.eyes.rotation.x=-.45
    player.sight()
    await wait(40)

# Begin an action, follow it to its end and a little longer.
func act(label,begin,done,seconds=0.,spare=SPARE):
    var eye=player.eyes.global_position
    var look=player.eyes.global_basis.get_rotation_quaternion()
    var far=[0.,0.]
    var when=[0.,0.]
    var jump=0.
    var spin=0.
    var cross=0.
    var length=0
    begin.call()
    check(seconds>0. or farm.moves.beat,"%s: begins"%label)
    for i in 700:
        await wait(1)
        if farm.moves.beat or i<seconds*60.:length=i+1
        elif i>length+20:break
        var miss=figure.pose(player,hands,player.bow)
        for k in 2:
            # The arm behind a hand on the milk pail runs beside the body, not across it.
            if hands.job[k]==hands.Job.TRAY and hands.reached[k]==1.:cross=maxf(cross,-(hands.model(k).global_basis.z.normalized().dot(player.global_basis.x))*(k*2.-1.))
            # On the udder the hands are farther than the arms, see DECISIONS.md.
            if hands.job[k]==hands.Job.MILK or hands.job[k]==hands.Job.WASH and farm.milking.soak<.3 and farm.milking.rag:continue
            if miss[k]>far[k]:
                far[k]=miss[k]
                when[k]=i/60.
        # The stool scene leaps to the barn in the dark.
        if not (farm.scene and farm.scene.get("shade") and farm.scene.shade.color.a>.99):
            jump=maxf(jump,eye.distance_to(player.eyes.global_position))
            spin=maxf(spin,look.angle_to(player.eyes.global_basis.get_rotation_quaternion()))
        eye=player.eyes.global_position
        look=player.eyes.global_basis.get_rotation_quaternion()
        await frame(label,i)
    print("%-36s %.2f s, wrists miss %.3f at %.2f, %.3f at %.2f, the eyes go %.1f m/s and turn %d degrees/s"%[label,length/60.,far[0],when[0],far[1],when[1],jump*60.,rad_to_deg(spin)*60.])
    check(done.call(),"%s: done"%label)
    check(rad_to_deg(spin)*60.<360. and jump*60.<6.,"%s: a calm view"%label)
    check(maxf(far[0],far[1])<spare,"%s: the arms reach: %.3f, %.3f"%[label,far[0],far[1]])
    check(cross<.2,"%s: the elbows stay out: %.2f"%[label,cross])
    check(hands.tray() or player.stoop<.01 and player.crouch<.01,"%s: upright again: %.2f"%[label,player.stoop])

# She turns only the trunk, a quarter of a turn to either side: the hips and the boots stay, and the eyes go with the trunk.
func turns(seat):
    await wait(40)
    var feet=[0,1].map(func(i):return player.boots.get_child(i).global_position)
    var hips=player.to_global(player.hips)
    for way in [1.,-1.]:
        for i in 60:
            player.rotation.y=player.within(player.rotation.y+way*.06)
            player.sight()
            await wait(1)
        check(absf(angle_difference(player.facing,player.rotation.y)-way*PI/2.)<.001,"On the %s she turns a quarter: %.2f"%[seat,angle_difference(player.facing,player.rotation.y)])
        check(range(2).all(func(i):return player.boots.get_child(i).global_position.distance_to(feet[i])<.01) and player.to_global(player.hips).distance_to(hips)<.005,"On the %s the legs stay"%seat)
    player.rotation.y=player.facing
    player.sight()

# For the films.
func frame(_label,_i):
    pass
