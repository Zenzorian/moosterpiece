extends "res://tests/milking_views.gd"
# --resolution 1440x810 -s res://tests/lesson_views.gd -- [film] [Wash Pull Press Hold Rig Key Tall]
# The drawn lessons beside the udder, scripts/lesson.gd, each in the game while the player does what it shows. Three pictures of each go
# to previews/lesson, with film a whole loop, twelve a second. Key is a key of the keyboard instead of the button, Tall a screen of 16:10.
const FOLDER="res://previews/lesson/"
const Bindings=preload("res://scripts/bindings.gd")
var args=Array(OS.get_cmdline_user_args())

func step(down,motion=Vector2.ZERO):
    herd.advance(1./60.,false)
    milking.down=down
    if down and motion:milking.work(motion)
    milking.work_on(1./60.)
    farm.machines.advance(1./60.)
    farm.machines.show_state(1./60.)
    milking.show_state(1./60.)
    milking.hands._process(1./60.)
    farm._process(1./60.)
    # The game shows its hints only while it has the mouse, which stays with whoever works at this computer.
    farm.hints.text=milking.hint()+"\nE   Встать     F   Следующая корова"

func film(label):
    if args.any(func(a):return a!="film") and not label in args:return
    var lesson=farm.lesson
    farm.learned={}
    for i in 60:step(false)
    while lesson.time>.02:step(false)
    var l=lesson.LESSONS[lesson.shown]
    var frames=int(l[1]*60.)
    for i in frames:
        # The hand does what the sheet shows, and the lesson stays although it is learned.
        farm.learned={}
        var was=lesson.mouse.position
        step(lesson.time>l[2] and lesson.time<l[3],(lesson.mouse.position-was)*(4. if lesson.shown=="pull" else 3.))
        if i%(5 if "film" in args else frames/3)==0:await save("lesson/%s%03d"%[label,i])

func render():
    DirAccess.make_dir_recursive_absolute(FOLDER)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var player=farm.player
    player.set_physics_process(false)
    player.boots.set_process(false)
    player.set_process_unhandled_input(false)
    herd=farm.herd
    milking=farm.milking
    herd.set_process(false)
    await process_frame
    farm.set_process(false)
    farm.daylight(.3)
    while herd.at_stool<0:herd.advance(.05,false)
    for i in 15:herd.advance(.05,false)
    herd.pose(0.)
    for n in [milking,milking.hands,farm.machines]:n.set_process(false)
    farm.set_level(farm.Fill.FRESH)
    player.position=Vector3(-8.7,.03,-4.)
    player.toggle_seat()
    farm.moves.finish()
    milking.dirt[0]=1.
    farm.dip()
    for i in 210:step(false)
    await film("Wash")
    milking.dirt[0]=0.
    await film("Pull")
    Bindings.swap("milk",0,KEY_SPACE)
    Bindings.apply()
    await film("Key")
    Bindings.restore()
    root.size=Vector2i(1280,800)
    await film("Tall")
    root.size=Vector2i(1440,810)
    for k in ["pull","both"]:farm.upgrades.level[k]=1
    farm.upgrades.apply()
    await film("Press")
    farm.upgrades.level.steady=1
    farm.upgrades.apply()
    await film("Hold")
    farm.upgrades.level.rig=1
    farm.upgrades.apply()
    for i in 120:step(false)
    farm.interact(true)
    farm.moves.finish()
    await film("Rig")
    print("Lesson views saved")
    quit()
