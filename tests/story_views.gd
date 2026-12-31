extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/story_views.gd [-- letters [one]|skills|school|apron|stool|rain [language]]
# The story as the player sees it, in previews/story: the letters on the desk with the answers, the cards of the days, the skill sheet,
# the letter from the school, both ways of the apron and of the stool, the rain.
const Evening=preload("res://scripts/evening.gd")
const FOLDER="res://previews/story/"
var farm
var story

func _initialize():
    run.call_deferred()

func shot(label):
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(FOLDER+label+".png")

func frames(n):
    for i in n:await process_frame

func run():
    process_frame.connect(func():if not DisplayServer.window_can_draw():RenderingServer.force_draw(false))
    DirAccess.make_dir_recursive_absolute(FOLDER)
    var only=OS.get_cmdline_user_args()
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for a in only:if a in preload("res://scripts/settings.gd").LANGUAGES:preload("res://scripts/settings.gd").put("language",a)
    story=farm.story
    farm.herd.set_process(false)
    farm.show_hints=true
    await frames(10)
    if not only or "letters" in only:await letters()
    if not only or "skills" in only:await skills()
    if not only or "school" in only:await school()
    farm.player.set_physics_process(false)
    farm.player.enabled=true
    if not only or "apron" in only:await apron()
    if not only or "stool" in only:await stool()
    if not only or "rain" in only:await rain()
    quit()

# From the evening to the point where the letter does this.
func until(evening,step,t):
    while not evening.letter or evening.letter.step!=step or evening.letter.t<t:
        evening.advance(1./60.)
        # The hands follow by themselves.
        if evening.letter and evening.letter.step==evening.letter.OPENS:await process_frame
    if step!=evening.letter.OPENS:await frames(20)

# The evening of a day, at the desk.
func desk(day):
    farm.day=day
    farm.story.wrote=0
    await frames(2)
    farm.herd.day_over=true
    farm.night()
    var evening=farm.get_child(-1)
    evening.set_process(false)
    while evening.step!=Evening.DESK:
        evening.advance(.5)
        await process_frame
    return evening

func school():
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    story.letters=4
    story.answers=["show","cows","show","cows"]
    story.choices={}
    var evening=await desk(story.EIGHTH)
    var letter=evening.letter
    await until(evening,letter.CARD_,letter.LEAST+.1)
    await shot("school-card")
    letter.next()
    for t in [.4,.7,1.1,1.4,1.7,2.1,2.5,4.7]:
        await until(evening,letter.OPENS,t)
        await shot("school-opens%d"%(t*10))
    await until(evening,letter.ANSWER,.6)
    await shot("school-answers")
    letter.answer("self")
    while is_instance_valid(evening) and not evening.is_queued_for_deletion():
        evening.advance(.2)
        await process_frame

func stand(at,to):
    farm.player.global_position=at
    farm.player.rotation.y=atan2(at.x-to.x,at.z-to.z)
    var d=to-farm.player.eyes.global_position
    farm.player.eyes.rotation.x=atan2(d.y,Vector2(d.x,d.z).length())
    farm.player.sight()

func apron():
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    story.letters=2
    farm.daylight_cycle.phase=.3
    var nail=farm.apron.NAIL
    for way in ["farm","self"]:
        story.choices={}
        farm.apron.hang()
        stand(Vector3(4.,.03,-4.4),nail+Vector3.DOWN*.45)
        await frames(4)
        if way=="farm":await shot("apron-hangs")
        farm.interact(way=="farm",way=="self")
        var now=0
        for n in [42,58,68,78,86]:
            await frames(n-now)
            now=n
            await shot("apron-%s%d"%[way,n])
        await frames(60)

func stool():
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    farm.day=13
    farm.daylight_cycle.phase=.6
    var seat=farm.player.seat.global_transform
    for way in ["farm","self"]:
        farm.retired=false
        farm.player.seat.global_transform=seat
        stand(Vector3(-8.35,.03,-3.7),seat.origin)
        story.over=true
        await frames(4)
        if way=="farm":await shot("stool-offer")
        farm.stow(way)
        var scene=farm.get_child(-1)
        scene.set_process(false)
        for t in [1.6,4.6,6.2,9.]:
            while scene.t<t:scene.advance(1./30.)
            await frames(16)
            await shot("stool-%s%d"%[way,t*10])
        scene.advance(1.)
        await frames(3)

func rain():
    farm.day=farm.rain.DAY
    farm.daylight_cycle.day=farm.day
    farm.daylight_cycle.phase=.2
    farm.daylight(.2)
    farm.set_level(farm.Fill.EMPTY)
    stand(Vector3(-10.,.03,5.),Vector3(-6.,1.4,-6.))
    await frames(90)
    await shot("rain-yard")
    farm.rain.caught=.6
    stand(Vector3(-7.4,.03,-3.9),farm.pail.global_position)
    await frames(60)
    await shot("rain-pail")
    stand(Vector3(7.,.03,-5.7),Vector3(-3.,1.4,-5.6))
    await frames(60)
    await shot("rain-barn")

func letters():
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    for n in 1 if "one" in OS.get_cmdline_user_args() else 5:
        farm.day=story.DAYS[n]
        await frames(2)
        farm.herd.day_over=true
        farm.night()
        var evening=farm.get_child(-1)
        evening.set_process(false)
        while evening.step!=Evening.DESK:
            evening.advance(.5)
            await process_frame
        var letter=evening.letter
        if n==0:
            await until(evening,letter.LIES,2.6)
            await shot("letter1-lies")
            await until(evening,letter.TAKEN,.8)
            await shot("letter1-taken")
        await until(evening,letter.CARD_,letter.LEAST+.1)
        await shot("letter%d-card"%(n+1))
        letter.next()
        if n==0:
            for t in [.4,.9,1.4,1.8,2.2,2.5,2.9,3.2,3.6,4.,4.6,5.2,5.6,6.1,6.6,6.9,7.2,7.4]:
                await until(evening,letter.OPENS,t)
                await shot("letter1-opens%d"%(t*10))
        await until(evening,letter.READ,1.)
        await shot("letter%d-text"%(n+1))
        if letter.post.replies:
            await until(evening,letter.ANSWER,.3)
            await shot("letter%d-answers"%(n+1))
            letter.answer("cows" if n in [1,3] else "show")
        else:
            await until(evening,letter.READ,letter.LEAST+.1)
            letter.next()
        await until(evening,letter.REST,.0 if n else 1.6)
        if n==0:await shot("letter1-rest")
        while evening.step!=Evening.CARD or evening.t<1.6:evening.advance(1./30.)
        await frames(3)
        await shot("card%d"%(farm.day+1))
        while evening.step!=Evening.MORNING:evening.advance(.1)
        for i in 20:if is_instance_valid(evening) and not evening.is_queued_for_deletion():evening.advance(.2)
        await frames(3)

func skills():
    farm.money=5000
    for key in ["milk8","milk12","warm"]:farm.upgrades.level[key]=1
    farm.upgrades.toggle()
    var sheet=farm.upgrades.menu
    for s in [["music",0,0],["filter",1,2],["cool",0,5],["warm",0,0],["music",1,2]]:
        story.opened=s[1]
        story.letters=s[2]
        sheet.choose(s[0])
        await frames(2)
        sheet.bloom.fill(1.)
        await frames(3)
        await shot("skill-%s-%d%d"%s)
    for key in ["rig","both","washer"]:
        farm.upgrades.level[key]=1
        sheet.choose(key)
        await frames(2)
        sheet.bloom.fill(1.)
        await frames(3)
        await shot("skill-"+key)
    farm.upgrades.toggle()
