extends SceneTree
# --resolution 1440x810 --fixed-fps 60 -s res://tests/story_views.gd [-- letters|skills [language]]
# The story as the player sees it, in previews/story: the letters on the desk with the answers, the cards of the days, the skill sheet.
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
    quit()

# From the evening to the point where the letter does this.
func until(evening,step,t):
    while not evening.letter or evening.letter.step!=step or evening.letter.t<t:evening.advance(1./30.)
    # The hands need a moment to come along.
    await frames(20)

func letters():
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    for n in 5:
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
            for t in [.5,1.,1.4]:
                await until(evening,letter.LOOSE,t)
                await shot("letter1-loose%d"%(t*10))
            for t in [.3,.6]:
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
