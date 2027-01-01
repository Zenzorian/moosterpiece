extends SceneTree
# The pails in the lower corners, scripts/gauge.gd: when they are there, what they say, that the liquid follows the pails of the
# game, and that no hint and no money lies on them in any language.
const Settings=preload("res://scripts/settings.gd")
var farm
var player
var milk
var water
var feed
var failures=[]

func _initialize():
    run.call_deferred()

func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)

func pass_time(seconds):
    for i in roundi(seconds*60.):farm._process(1./60.)

func shown():
    pass_time(.5)
    check(feed.visible==(farm.carried==farm.feeding.pail) and not (feed.visible and water.visible),"The feed is there with its pail alone")
    return [milk.visible,water.visible]

func painted(gauge,what):
    return gauge.picture.material.get_shader_parameter(what)

func run():
    root.size=Vector2i(1440,810)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.player
    var herd=farm.herd
    var m=farm.milking
    var w=farm.machines
    var fill=farm.Fill
    milk=farm.gauges[0]
    water=farm.gauges[1]
    feed=farm.gauges[2]
    player.set_physics_process(false)
    for n in [herd,farm,m,w,m.hands,farm.moves]:n.set_process(false)
    await physics_frame
    while herd.at_stool<0:herd.advance(.05,false)
    for g in farm.gauges:check(painted(g,"bristle")!=null,"The strokes of the farm lie on the pail")
    # When they are there.
    player.global_position=Vector3(-3.,.03,4.)
    check(shown()==[false,false],"Nothing in the yard with empty hands")
    farm.carry(farm.pail)
    check(shown()==[false,true],"The wash pail in the hand")
    farm.carry(null)
    farm.carry(farm.milk_pail)
    check(shown()==[true,false],"The milk pail in the hand")
    m.pail=4.5
    check(not RegEx.create_from_string("\\d").search(farm.interact(false)),"The litres stand on the pail, not in the hint: "+farm.interact(false))
    m.pail=0.
    farm.carry(null)
    player.global_position=Vector3(-8.2,.03,-3.9)
    player.toggle_seat()
    farm.moves.finish()
    check(player.seated and shown()==[true,true],"Both at the stool")
    farm.upgrades.menu.show()
    farm._process(0.)
    check(not milk.visible and not water.visible,"The sheet of the skills hides them at once")
    farm.upgrades.menu.hide()
    # Milk.
    check(milk.says()=="0/12" and milk.level==0.,"An empty milk pail: "+milk.says())
    m.pail=4.5
    farm._process(.1)
    check(milk.level>0. and milk.level<.375,"The milk rises, it does not jump: %.2f"%milk.level)
    pass_time(1.)
    check(milk.says()=="4,5/12" and is_equal_approx(painted(milk,"level"),.375),"Milk: %s, %s"%[milk.says(),painted(milk,"level")])
    m.pail=m.capacity
    pass_time(1.)
    check(milk.says()=="12/12" and milk.level==1.,"A full milk pail: "+milk.says())
    # Water: the dips that are left, the level stays, its colour turns.
    pass_time(1.)
    check(water.says()=="" and water.level==0.,"No water, no number: "+water.says())
    farm.set_level(fill.FRESH)
    pass_time(1.)
    check(water.says()=="6/6" and water.level==1. and painted(water,"dirt")==0.,"Clean water: "+water.says())
    for all in [6,3,18,4]:
        m.dips=all
        farm.set_level(fill.FRESH)
        pass_time(1.)
        for i in all:
            check(water.says()=="%d/%d"%[all-i,all],"Dip %d of %d: %s"%[i,all,water.says()])
            var was=water.dirt
            farm.cloud(1./m.dips)
            pass_time(.7)
            check(water.dirt>was and water.level==1.,"Dip %d of %d makes it dirtier"%[i+1,all])
        check(farm.contents==fill.MUDDY and water.says()=="0/%d"%all and water.dirt==1.,"Dirty: "+water.says())
        farm.set_level(fill.EMPTY)
        pass_time(.3)
        check(water.level>0. and water.level<1. and water.dirt==1.,"The mud runs out as mud")
        pass_time(1.)
        farm.set_level(fill.FRESH)
        pass_time(.1)
        check(water.level>0. and water.level<1. and water.dirt==0.,"New water is clean at once")
    # A skill bought in between: the number never says the water is used up while it is clean.
    m.dips=2
    farm.murk=.9
    check(water.says()=="1/2","Clouded, but still good: "+water.says())
    # In every language: the corners, the hints and the money.
    m.dips=18
    farm.murk=11./18.
    m.capacity=48.
    m.pail=47.5
    for code in Settings.LANGUAGES:
        Settings.put("language",code)
        for text in ["ЛКМ   Доить     Молоко уходит в резервуар\nE   Встать     F   Следующая корова","Вода грязная · вылейте на клумбу и наберите чистую\nE   Встать и отпустить корову     F   Следующая корова","ЛКМ   Мыть вымя\nE   Встать     F   Следующая корова     R   Смочить тряпку"]:
            pass_time(.1)
            farm.hints.text=text
            for i in 3:await process_frame
            var a=milk.get_global_rect()
            var b=water.get_global_rect()
            check(a==Rect2(28.,610.,138.,172.) and b==Rect2(1274.,610.,138.,172.),"%s: the lower corners: %s, %s"%[code,a,b])
            for sheet in farm.hints.get_children()+farm.purse.get_children():
                var r=sheet.get_global_rect()
                check(not sheet.visible or not r.intersects(a) and not r.intersects(b),"%s: \"%s\" lies on a pail: %s"%[code,sheet.text,r])
        for g in [milk,water]:
            var z=g.number.get_theme_font_size("font_size")
            check(g.number.get_theme_font("font").get_string_size(g.number.text,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x<=g.WIDE and z>20,"%s: \"%s\" fits at %d"%[code,g.number.text,z])
        check(milk.number.text==("47,5/48" if code in ["ru","uk","es"] else "47.5/48") and water.number.text=="7/18","%s: %s, %s"%[code,milk.number.text,water.number.text])
    Settings.put("language","ru")
    # Machines use the pails without the player.
    player.toggle_seat()
    farm.moves.finish()
    player.global_position=Vector3(-3.,.03,4.)
    w.wash=true
    w.water=4
    w.bays=1
    farm.murk=.25
    check(shown()==[false,false] and water.says()=="3/4","The autowasher counts cows: "+water.says())
    farm.set_level(fill.MUDDY)
    m.pail=m.capacity
    check(shown()==[true,true],"A full and a dirty pail call from everywhere")
    # The feed takes the corner of the water, even of dirty water that calls.
    var f=farm.feeding
    for scoops in [0,3,2,1]:
        f.scoops=scoops
        farm.carry(f.pail)
        check(shown()==[true,false] and feed.get_global_rect()==Rect2(1274.,610.,138.,172.),"The feed pail in the hand")
        pass_time(1.)
        check(feed.says()=="%d/3"%scoops and feed.number.text==feed.says() and is_equal_approx(painted(feed,"level"),scoops/3.),"Feed for %d tubs: %s, %s"%[scoops,feed.says(),painted(feed,"level")])
    for kind in 3:
        f.kind=kind
        pass_time(.1)
        check(painted(feed,"crop")==f.FEEDS[kind].dust and painted(feed,"apples")==(kind==2),"The feed on the sheet is that of the tubs: %d"%kind)
    farm.carry(null)
    check(shown()==[true,true],"The dirty water is back")
    w.pipes=true
    w.spring=true
    check(shown()==[false,false],"Neither with the pipes and water of their own")
    print("Gauge checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
