extends SceneTree
# A whole summer in one go: the game's own nodes run, the bot goes to things, presses keys, buys, answers, draws, leaves and comes back.
#   --headless --fixed-fps 60 -s res://tests/whole_summer.gd -- cows 1      two to four minutes, not in tests/all.sh
# cows chooses the farm everywhere, show herself, lazy buys nothing. The number is the seed: when it leaves.
# Washing and milking are done at once, everything else goes the way of the hints. It says what every day brought and what went wrong.
const Saves=preload("res://scripts/saves.gd")
var f
var way="cows"
var self_="farm"
var tag=""
# Every note it was shown and the day of the first time.
var seen={}
var bad={}
var clock=0.
var day_clock=0.
var last_day=0
var bought=[]
var washed=0
var locked=0.
var loads=0
var strokes=0
var ended=false
func _initialize():run.call_deferred()
func fail(t):
    if not bad.has(t):print("BAD day %d %.0f s: %s"%[f.day,day_clock,t])
    bad[t]=bad.get(t,0)+1
func press(k):
    var e=InputEventAction.new();e.action=k;e.pressed=true
    f.player.press(e)
func go(p,to=null):
    f.player.global_position=Vector3(p.x,.03 if p.y<.5 else p.y,p.z)
    if to!=null:f.player.rotation.y=atan2(p.x-to.x,p.z-to.z)
    f.player.eyes.rotation.x=-.3
func hint():return f.interact(false)
func ask(what,key="use"):
    # Press only what the hint offers.
    var h=hint()
    if what in h:
        press(key)
        return true
    fail("wanted «%s», the hint says «%s» at %s"%[what,h.replace("\n"," / "),f.player.global_position.snapped(Vector3.ONE*.1)])
    return false
func reload(why):
    if f.father.signing:return
    var was=[f.day,f.money,f.herd.lap,f.herd.noon,f.story.letters,f.painter.works.size(),f.upgrades.level.values().count(1),f.noon_deed]
    if not Saves.write(f):fail("not saved")
    change_scene_to_file("res://farm.tscn")
    for i in 4:await process_frame
    f=current_scene
    loads+=1
    var now=[f.day,f.money,f.herd.lap,f.herd.noon,f.story.letters,f.painter.works.size(),f.upgrades.level.values().count(1),f.noon_deed]
    if was!=now and why!="evening":fail("after a load (%s): %s became %s"%[why,was,now])
func shop():
    var up=f.upgrades
    while true:
        var open=up.SKILLS.keys().filter(func(q):return up.price(q)>0 and up.open(q) and up.price(q)<=f.money)
        if not open:return
        open.sort_custom(func(a,b):return up.price(a)<up.price(b))
        up.buy(open[0])
        bought.append("%s@%d"%[open[0],f.day])
        if f.money<0:fail("money below zero")
func scene():
    var s=f.scene
    if s==f.midday:
        # cows feeds every other day, show draws then, lazy draws a line and is done. With the feeder they rest every other day.
        var i=1 if way=="lazy" or (f.day%2==0)==(way=="show") else 0
        if s.shown==1.:print("  day %d: at noon she chooses «%s»"%[f.day,s.deeds[i]])
        s.choose(i)
        return
    if s.get("letter"):
        var l=s.letter
        if l.step==l.ANSWER:
            var a=way if l.post.replies.has(way) else self_ if l.post.replies.has(self_) else l.post.replies.keys()[randi()%2]
            print("  day %d: letter answered «%s»"%[f.day,l.post.replies[a]])
            l.answer(a)
        elif l.step==l.CARD_ or l.step==l.READ:l.next()
    elif s.get_script().resource_path.ends_with("sketch.gd"):
        if not s.drawing:s.take()
        elif s.ready_to_draw() and strokes<40:
            for i in 12:s.move(Vector2(randf_range(-260.,260.),randf_range(-170.,170.)),true)
            strokes+=12
        elif s.ready_to_draw() and not s.leaving:
            s.leave()
func feed():
    # The hand feeding, tub by tub.
    var fd=f.feeding
    if f.carried!=fd.pail:
        go(fd.PLACE+Vector3(.0,0.,.8),fd.PLACE)
        if fd.full():return true
        ask("Взять ведро для корма")
    elif fd.scoops==0 and not fd.full():
        go(fd.STORE+Vector3.FORWARD*.56,fd.STORE)
        ask("Набрать корм")
    elif not fd.full():
        var s=fd.tubs.find(0.)
        if s<0:s=range(9).filter(func(i):return fd.tubs[i]<1.)[0]
        go(fd.before(s)[0],fd.tub(s))
        if fd.busy(s):return false
        ask("Насыпать корм")
    else:
        go(fd.PLACE+Vector3(.0,0.,.8),fd.PLACE)
        ask("Поставить ведро")
    return false
func act():
    var h=f.herd
    var m=f.milking
    if way!="lazy":shop()
    var p=f.player
    if p.seated:
        var j=h.at_stool
        if j>=0 and f.machines.standing(j):
            if h.tray<1. and not f.machines.pipes and not f.machines.rig and m.dirt[j]==0. and m.left(j)>.001:return
            if m.dirt[j]>0. and not f.machines.wash:
                if f.contents!=f.Fill.FRESH:
                    press("seat");return
                m.dirt[j]=0.
                washed+=1
                if washed%3==0:f.set_level(f.Fill.MUDDY)
                return
            if m.dirt[j]>0.:
                if f.contents!=f.Fill.FRESH and not f.machines.spring:press("seat")
                return
            if f.machines.rig and f.machines.cups[0].is_empty() and m.left(j)>.001:
                if "Надеть" in hint():press("use")
                return
            var room=m.capacity-m.pail
            var much=m.left(j)
            if much>.001:
                var take=minf(much,99. if f.machines.pipes else room)
                var k=1.-take/much
                m.milk[j]=m.milk[j].map(func(q):return q*k)
                if f.machines.pipes:f.earn(take)
                else:m.pail+=take
                if m.left(j)>.001:press("seat")
                return
            press("next")
            return
        if f.hands_free() or h.noon or f.contents!=f.Fill.FRESH and not f.machines.spring or m.pail>=m.capacity-.01:press("seat")
        return
    if p.resting:press("seat");return
    # On her feet.
    if f.carried==f.feeding.pail:
        feed();return
    if f.carried==f.milk_pail:
        if m.pail>0.:
            var hop=f.machines.HOPPER
            go(hop+(hop-f.tank.position).slide(Vector3.UP).normalized()*1.,hop)
            ask("Вылить молоко")
        else:
            go(f.spot+Vector3(.1,0.,.9),f.spot)
            ask("Поставить ведро")
        return
    if f.carried==f.pail:
        if f.contents==f.Fill.MUDDY or f.contents==f.Fill.FRESH and f.machines.spring:
            var i=f.bloom.find(f.bloom.min())
            go([Vector3(.1,.03,8.1),Vector3(6.,.03,4.9),Vector3(.1,.03,11.5)][i])
            p.rotation.y=PI if i==1 else -PI*.5
            await physics_frame
            ask("Полить цветы")
        elif f.contents==f.Fill.EMPTY and not f.machines.spring:
            go(f.trough.position+Vector3(0.,0.,-1.),f.trough.position)
            ask("Зачерпнуть")
        else:
            go(f.rack+Vector3(.3,0.,.9),f.rack)
            ask("Поставить ведро")
        return
    if f.story.apron() and way!="lazy":
        go(f.apron.NAIL+Vector3(0.,0.,.7) if f.sound.within(f.apron.NAIL+Vector3(0.,0.,.7)) else f.apron.NAIL-Vector3(0.,0.,.7),f.apron.NAIL)
        ask("фартук","seat" if self_=="farm" else "next")
        print("  day %d: the apron: %s"%[f.day,self_])
        return
    if f.father.offer() and f.story.over:
        if f.hands_free() and not f.retired:
            go(p.seat.global_position+Vector3(0.,0.,1.),p.seat.global_position)
            ask("мольберту" if self_=="self" else "Убрать табурет",("seat" if f.upgrades.automatic() else "use") if self_=="farm" else "next")
            return
        go(f.father.STAND)
        print("  day %d: she signs, lean %d, ending %d"%[f.day,f.story.lean(),f.story.ending()])
        ask("Подписать","seat")
        ended=true
        return
    if h.noon:
        if h.phase.any(func(q):return q==h.OUT):return
        # The game asks by itself, see scene().
        if f.noon_deed=="sketch" and not f.painter.sketch:
            strokes=0
            go(Vector3(2.,.03,2.),Vector3(0.,0.,-6.))
            ask("Сесть и рисовать","seat")
        elif f.noon_deed=="feed" and not f.feeding.feeder:feed()
        if randi()%40==0 and loads<f.day:await reload("noon")
        return
    if f.hands_free() and not f.retired and f.story.over:
        go(p.seat.global_position+Vector3(0.,0.,1.),p.seat.global_position)
        ask("Убрать табурет","seat" if f.upgrades.automatic() else "use");return
    if h.day_over:return
    if m.pail>=m.capacity-.01 or m.pail>0. and f.hands_free():
        go(f.spot+Vector3(.1,0.,.9),f.spot)
        ask("Взять ведро для молока");return
    if f.contents!=f.Fill.FRESH and not f.machines.spring and not f.retired:
        go(f.rack+Vector3(.3,0.,.9),f.rack)
        ask("Взять ведро");return
    if not f.hands_free():
        go(p.seat.global_position+Vector3(.15,0.,.95),p.seat.global_position)
        press("seat")
func run():
    var a=OS.get_cmdline_user_args()
    way=a[0]
    self_="farm" if way=="cows" else "self"
    seed(int(a[1]))
    process_frame.connect(func():Input.mouse_mode=Input.MOUSE_MODE_CAPTURED)
    tag=a[1]
    Saves.path="user://zz_bot%s.save"%tag
    for n in DirAccess.get_files_at("user://"):if n.begins_with("zz_bot"+tag):DirAccess.remove_absolute("user://"+n)
    change_scene_to_file("res://farm.tscn")
    for i in 4:await process_frame
    f=current_scene
    Engine.time_scale=4.
    var frame=0
    while true:
        await process_frame
        if not is_instance_valid(f) or current_scene!=f:
            for i in 4:await process_frame
            f=current_scene
            print("  the farm loads again: day %d, over %s"%[f.day,f.story.over])
            if ended:break
        frame+=1
        clock+=4./60.
        day_clock+=4./60.
        if f.day!=last_day:
            if last_day:print("day %d: %.0f min, %d coins, %d skills, %d cows, %d works, letters %d, noons %d, left %d times"%[last_day,day_clock/60.,f.money,bought.size(),f.herd.get_child_count(),f.painter.works.size(),f.story.letters,f.story.noons,loads])
            last_day=f.day
            day_clock=0.
        if frame%4:continue
        for n in hint().replace("\n","     ").split("     "):if n and not seen.has(n):seen[n]=f.day
        if day_clock>3600.:
            fail("the day does not end: held %s, phase %s, noon %s, carried %s, seated %s, scene %s, hint %s"%[f.herd.held,f.herd.phase,f.herd.noon,f.carried,f.player.seated,f.scene,hint()])
            break
        if f.day>20:break
        if f.moves.busy():continue
        if f.scene:
            locked=0.
            scene()
            if randi()%2000==0 and not ended and not f.father.signing and f.scene.get_script().resource_path.ends_with("evening.gd"):
                print("  leaves in the evening, step ",f.scene.step)
                await reload("evening")
            continue
        if not f.player.enabled:
            locked+=4./15.
            if locked>5.:
                fail("locked without a scene");break
            continue
        locked=0.
        await act()
    print("END %s seed %s: day %d, %.0f min of play, %d coins, bad %d kinds"%[way,tag,f.day,clock/60.,f.money,bad.size()])
    print("skills: "," ".join(bought))
    print("hints: ");for n in seen:print("   %d  %s"%[seen[n],n])
    for n in bad:print("  %d × %s"%[bad[n],n])
    for n in DirAccess.get_files_at("user://"):if n.begins_with("zz_bot"+tag):DirAccess.remove_absolute("user://"+n)
    quit(0 if bad.is_empty() and ended else 1)
