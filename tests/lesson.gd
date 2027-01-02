extends SceneTree
# The drawn lessons beside the udder, scripts/lesson.gd: each comes when the hand has something new to do, goes once the player has done
# it and stays away after loading, shows the button the player milks with, and lies on nothing the player needs.
const Settings=preload("res://scripts/settings.gd")
const Bindings=preload("res://scripts/bindings.gd")
const Saves=preload("res://scripts/saves.gd")
var farm
var herd
var m
var lesson
var failures=[]

func _initialize():
    run.call_deferred()

func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)

# The player holds the button or not, and moves the mouse by so much in every frame.
func play(seconds,down=false,motion=Vector2.ZERO):
    for i in roundi(seconds*60.):
        herd.advance(1./60.,false)
        m.down=down
        if down and motion:m.work(motion)
        m.work_on(1./60.)
        farm.machines.advance(1./60.)
        farm._process(1./60.)

# The lesson in sight, "" for none.
func seen():
    play(.6)
    return lesson.shown if lesson.visible else ""

func fill_up():
    m.dirt[herd.at_stool]=0.
    m.milk[herd.at_stool]=[m.quota,m.quota,m.quota,m.quota]
    m.pail=0.

func buy(keys):
    for k in keys:farm.upgrades.level[k]=1
    farm.upgrades.apply()

func stroke():
    play(.7,true,Vector2(0.,12.))
    play(.5)

func stages():
    check(seen()=="" and m.hint().begins_with("Ведро пустое"),"Nothing to do with the mouse while the cloth is dry: "+m.hint())
    farm.set_level(farm.Fill.FRESH)
    farm.dip()
    play(.5)
    check(not lesson.visible,"Not while the hands wring the cloth")
    play(m.SOAK)
    check(seen()=="wash" and m.hint()=="ЛКМ   Мыть вымя","First the udder is washed: %s, %s"%[seen(),m.hint()])
    play(1.,true)
    check(farm.learned.get("wash",0.)==0.,"A held button alone is no washing")
    for i in 60:
        play(.2,true,Vector2(14. if i%2 else -14.,1.5))
        if farm.learned.wash==1.:break
    # The cloth on the edge of the udder next to the sheet.
    play(.5,true,Vector2(30.,0.))
    for i in 60:m.hands._process(1./60.)
    var cam=farm.player.eyes
    for p in [herd.get_child(0).to_global(m.swab)]+m.hands.rigs.map(func(h):return h.global_position):
        check(not lesson.get_global_rect().grow(50.).has_point(cam.unproject_position(p)),"The sheet is off the cloth and the hands: %s, %s"%[lesson.get_global_rect(),cam.unproject_position(p)])
    check(farm.learned.wash==1. and m.dirt[0]>0. and seen()=="","The player has rubbed: %s"%[farm.learned])
    farm.dip()
    play(m.SOAK)
    check(seen()=="","It does not come again with the next dip")
    # The first milking.
    fill_up()
    play(.3)
    check(not lesson.visible,"Not before the pail is under the udder")
    play(2.)
    check(seen()=="pull" and m.hint()=="ЛКМ   Доить","Then she pulls down: %s, %s"%[seen(),m.hint()])
    play(3.,true)
    check(farm.learned.get("pull",0.)==0. and seen()=="pull","The button alone gives no milk, the lesson stays")
    stroke()
    check(seen()=="pull","One stroke is not enough")
    farm.show_hints=false
    check(seen()=="","Hidden with the hints")
    farm.show_hints=true
    check(seen()=="pull","And back with them")
    farm.upgrades.menu.show()
    farm._process(0.)
    check(not lesson.visible,"The sheet of the skills hides it at once")
    farm.upgrades.menu.hide()
    m.pail=m.capacity
    check(seen()=="" and m.hint()!="ЛКМ   Доить","Nothing to milk into: "+m.hint())
    m.pail=0.
    for i in 3:stroke()
    check(farm.learned.pull==1. and seen()=="","Three strokes, and she knows: %s"%[farm.learned])
    # The skills: only what the hand does anew has a lesson.
    fill_up()
    buy(["quick1","quick2"])
    check(seen()=="","A quick hand does the same")
    buy(["pull"])
    check(seen()=="press" and m.hint()=="ЛКМ   Доить","No pulling any more: %s, %s"%[seen(),m.hint()])
    for i in 5:
        play(.6,true)
        play(.5)
    check(farm.learned.press==1. and seen()=="","Pressed: %s"%[farm.learned])
    fill_up()
    buy(["both"])
    check(seen()=="","Two hands follow the same press")
    buy(["steady"])
    check(seen()=="hold" and m.hint()=="ЛКМ   Доить","Now the button stays down: %s, %s"%[seen(),m.hint()])
    play(5.,true)
    check(farm.learned.hold==1. and seen()=="","Held: %s"%[farm.learned])
    # Whoever buys the machine before that learns it there.
    fill_up()
    buy(["rig"])
    check(seen()=="","The machine is held the same way")
    farm.learned.erase("hold")
    check(seen()=="","Without the cups there is nothing to hold")
    play(1.)
    farm.interact(true)
    farm.moves.finish()
    check(seen()=="hold" and m.hint()=="ЛКМ   Доить","The pump: %s, %s"%[seen(),m.hint()])
    play(2.,true)
    check(farm.learned.hold==1.,"Pumped: %s"%[farm.learned])
    farm.learned={}
    farm.machines.cups[0]=[]
    m.dirt[0]=1.
    buy(["washer"])
    check(seen()=="","The autowasher needs no hand")

# What the loop shows, by its seconds.
func loops():
    var at=func(what,t):
        lesson.begin(what)
        lesson.time=t
        lesson.modulate.a=1.
        farm.learned={}
        lesson.follow(0.)
    for what in lesson.LESSONS:
        var l=lesson.LESSONS[what]
        at.call(what,0.)
        var key=lesson.cap if lesson.cap.visible else lesson.mouse
        check(key.press==0. and lesson.mouse.position==lesson.home and lesson.arrows.all(func(a):return a.modulate.a==0.),what+": first the mouse lies still")
        at.call(what,l[2]+.5)
        check(key.press==1. and lesson.mouse.position==lesson.home,what+": then its button is down")
        check(lesson.arrows.map(func(a):return a.visible and a.press==1.)==[lesson.like in ["wash","pull"],lesson.like=="wash"],what+": the arrows are there before it moves")
        check(l[3]+.15<l[1],what+": the button comes up within the loop")
    var rect=func(a):return a.get_transform()*Rect2(Vector2.ZERO,a.size)
    at.call("pull",1.)
    var mouse=rect.call(lesson.mouse)
    var arrow=rect.call(lesson.arrows[0])
    check(arrow.position.y>mouse.position.y and arrow.position.y<mouse.end.y and arrow.end.y>mouse.end.y+40. and absf(arrow.get_center().x-mouse.get_center().x)<.1,"The arrow comes out below the mouse: %s, %s"%[arrow,mouse])
    at.call("pull",1.9)
    check(rect.call(lesson.mouse).encloses(arrow) and lesson.mouse.get_index()>lesson.arrows[0].get_index(),"The mouse goes down and covers it: %s"%[rect.call(lesson.mouse)])
    for k in 2:
        at.call("wash",[1.45,2.1][k])
        check(rect.call(lesson.mouse).encloses(rect.call(lesson.arrows[k])),"The cloth goes over arrow %d: %s, %s"%[k,rect.call(lesson.mouse),rect.call(lesson.arrows[k])])

# The button is the one the player has chosen.
func keys():
    farm.learned={}
    lesson.begin("pull")
    check(lesson.mouse.mouse==1 and not lesson.cap.visible,"The left button")
    Bindings.swap("milk",0,-MOUSE_BUTTON_RIGHT)
    Bindings.apply()
    lesson.begin("pull")
    check(lesson.mouse.mouse==2 and not lesson.cap.visible,"The right one")
    Bindings.swap("milk",0,KEY_SPACE)
    Bindings.apply()
    for what in lesson.LESSONS:
        if what=="skills":continue
        lesson.begin(what)
        check(lesson.cap.visible and lesson.cap.letters.text=="Space" and lesson.mouse.mouse==6 and lesson.mouse.visible==(lesson.like in ["wash","pull"]),what+": a key, and the mouse only where it has to move")
    Bindings.restore()

# On every screen and with the longest key it lies on no teat, no hand and no other sheet.
func places():
    farm.upgrades.level={}
    for k in farm.upgrades.SKILLS:farm.upgrades.level[k]=0
    farm.upgrades.apply()
    fill_up()
    play(3.)
    farm.hints.text=m.hint()+"\nE   Встать     F   Следующая корова"
    for size in [Vector2i(1440,810),Vector2i(1280,800),Vector2i(1024,768),Vector2i(2560,1080)]:
        root.size=size
        for i in 3:await process_frame
        for key in [-MOUSE_BUTTON_LEFT,KEY_SPACE,KEY_KP_ENTER,KEY_BACKSPACE]:
            Bindings.restore()
            Bindings.swap("milk",0,key)
            Bindings.apply()
            for what in lesson.LESSONS:
                if what=="skills":continue
                lesson.begin(what)
                lesson.modulate.a=1.
                lesson.visible=true
                farm.learned={}
                lesson.follow(0.)
                farm.hints.text=m.hint()+"\nE   Встать     F   Следующая корова"
                var r=lesson.get_global_rect()
                var name="%s, %s, %s"%[size,Bindings.key("milk"),what]
                check(root.get_visible_rect().grow(-10.).encloses(r),"%s: on the screen, %s"%[name,r])
                for c in farm.gauges+farm.hints.get_children()+farm.purse.get_children():check(not c.visible or not r.grow(6.).intersects(c.get_global_rect()),"%s: off the other sheets, %s"%[name,c.get_global_rect()])
                var cam=farm.player.eyes
                for q in 4:check(not r.grow(40.).has_point(cam.unproject_position(m.tip(0,q))),"%s: off teat %d"%[name,q])
                for hand in m.hands.rigs:check(not r.grow(20.).has_point(cam.unproject_position(hand.global_position)),"%s: off the hands"%name)
                for c in lesson.get_children():
                    if c.visible:check(Rect2(Vector2.ZERO,lesson.size).grow(-14.).encloses(c.get_transform()*Rect2(Vector2.ZERO,c.size)),"%s: the drawing is on its sheet"%name)
    Bindings.restore()
    root.size=Vector2i(1440,810)

# With the first money for a skill the key of the skills is ringed and its lesson stands under it, until the sheet was open once.
func skills():
    var up=farm.upgrades
    for k in up.SKILLS:up.level[k]=0
    up.apply()
    farm.learned={wash=1.,pull=1.,press=1.,hold=1.}
    var least=up.SKILLS.keys().filter(up.open).map(func(k):return up.price(k)).filter(func(p):return p>0).min()
    farm.money=least-1
    check(seen()=="" and farm.purse.due=="","Not enough money yet: "+seen())
    farm.money=least
    check(seen()=="skills" and farm.purse.due!="","Enough for the first skill: %s, %s"%[seen(),farm.purse.due])
    check(lesson.cap.visible and lesson.cap.letters.text==Bindings.key("skills"),"It shows the key of the skills: "+lesson.cap.letters.text)
    for language in [Settings.LANGUAGES.keys()[0]]+Settings.LANGUAGES.keys():
        TranslationServer.set_locale(language)
        for size in [Vector2i(1440,810),Vector2i(1024,768),Vector2i(2560,1080)]:
            root.size=size
            for i in 3:await process_frame
            farm._process(0.)
            lesson.follow(0.)
            var r=lesson.get_global_rect()
            check(root.get_visible_rect().grow(-10.).encloses(r),"%s, %s: on the screen, %s"%[language,size,r])
            for c in farm.gauges+farm.hints.get_children()+farm.purse.get_children():check(not c.visible or not r.intersects(c.get_global_rect()),"%s, %s: off the other sheets, %s"%[language,size,c.get_global_rect()])
    TranslationServer.set_locale("ru")
    root.size=Vector2i(1440,810)
    up.toggle()
    up.toggle()
    check(farm.learned.skills==1. and seen()=="" and farm.purse.due=="","Once open it does not come again")
    farm.learned={wash=1.,pull=1.,press=1.,hold=1.}
    up.level[up.SKILLS.keys().filter(func(k):return up.SKILLS[k].cost>0)[0]]=1
    check(seen()=="" and farm.purse.due=="","Whoever has bought something knows the key")
    farm.money=0

func saved():
    farm.learned={wash=1.,pull=.5}
    var d=bytes_to_var(var_to_bytes(Saves.collect(farm)))
    farm.learned={}
    Saves.fill(farm,d)
    check(farm.learned=={wash=1.,pull=.5},"Loading brings back what she knows: %s"%[farm.learned])
    d["."].erase("learned")
    farm.learned={}
    Saves.fill(farm,d)
    check(farm.learned=={},"An older file has no lessons yet")

func run():
    root.size=Vector2i(1440,810)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    herd=farm.herd
    m=farm.milking
    lesson=farm.lesson
    farm.player.set_physics_process(false)
    for n in [herd,farm,m,m.hands,farm.machines,farm.moves]:n.set_process(false)
    await physics_frame
    while herd.at_stool<0:herd.advance(.05,false)
    farm.player.global_position=Vector3(-8.2,.03,-3.9)
    check(seen()=="","Nothing before she sits")
    farm.player.toggle_seat()
    farm.moves.finish()
    for i in 30:herd.advance(.05,false)
    herd.pose(0.)
    m.dirt[0]=1.
    stages()
    loops()
    keys()
    await places()
    await skills()
    saved()
    print("Lesson checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
