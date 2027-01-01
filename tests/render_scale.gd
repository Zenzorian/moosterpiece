extends SceneTree
# The size the farm is drawn at follows the speed of the computer. A made-up card takes `still` ms for every frame and `pixels` ms more
# for a whole picture; the monitor shows a frame at its next turn or, without sync, at once.
const Settings=preload("res://scripts/settings.gd")
const Scale=preload("res://scripts/render_scale.gd")
var failures=[]
var node
var moves=0

func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)

# Plays so many seconds, returns the share of the frames that were late.
func play(seconds,still,pixels,cpu=0.,turn=1000./60.):
    var late=0
    var all=0
    var at=0.
    var owed=0.
    while at<seconds*1e3:
        var gpu=still+pixels*pow(root.scaling_3d_scale,2.)
        var need=maxf(gpu,cpu)
        # The time over the last turn is carried on, as with three buffers.
        var ms=need
        if turn:
            owed=maxf(0.,owed+need-turn)
            ms=turn
            if owed>=turn:
                ms=2.*turn
                owed-=turn
            while need>ms+turn:ms+=turn
        var was=Settings.auto
        node.feed(ms,gpu)
        if Settings.auto!=was:moves+=1
        at+=ms
        all+=1
        if ms>1000./60.*1.02:late+=1
    return float(late)/all

func fresh():
    Settings.put("adaptive",true)
    node=Scale.new()
    moves=0

func run():
    root.size=Vector2i(1920,1080)
    Settings.begin("")
    check(Settings.values.adaptive and Settings.says("scale")=="100%","It is on at first, at 100")
    fresh()
    play(60,4.,8.)
    check(Settings.auto==100 and moves==0,"A fast card draws all of it: %d"%Settings.auto)
    # 22 ms at 100: 77 percent is the first that fits.
    fresh()
    play(10,6.,16.)
    check(Settings.auto==77 and moves==2,"A slow one settles at 77: %d after %d"%[Settings.auto,moves])
    moves=0
    var late=play(300,6.,16.)
    check(Settings.auto==77 and moves<=12 and late<.02,"And seldom tries more: %d moves in five minutes, late %.3f"%[moves,late])
    # A light place, then the heavy one again.
    play(200,4.,8.)
    check(Settings.auto==100,"It comes back where there is less to draw: %d"%Settings.auto)
    play(5,6.,16.)
    check(Settings.auto==77,"And goes down at once: %d"%Settings.auto)
    fresh()
    play(8,10.,60.)
    check(Settings.auto==50 and root.scaling_3d_scale==.5 and root.scaling_3d_mode==Viewport.SCALING_3D_MODE_FSR,"Not below 50: %d"%Settings.auto)
    # Without sync the spare time is seen, so it does not wait.
    Settings.put("sync",0)
    Settings.auto=50
    Settings.scale()
    play(20,2.,6.,0.,0.)
    check(Settings.auto==100,"Without sync it comes back soon: %d"%Settings.auto)
    Settings.put("sync",2)
    # The scripts are late, not the card.
    fresh()
    play(30,3.,5.,25.)
    check(moves==0,"A smaller picture does not help the scripts: %d"%Settings.auto)
    # A long frame every second.
    fresh()
    play(5,4.,8.)
    for i in 5:
        node.feed(400.,15.)
        play(1,4.,8.)
    check(moves==0 and Settings.auto==100,"A hitch is no reason")
    # The limit of 30.
    Settings.put("fps",30)
    fresh()
    play(30,10.,18.,0.,1000./30.)
    check(Settings.auto==100 and is_equal_approx(node.target(),1000./30.),"At 30 frames there is time for all of it: %d"%Settings.auto)
    Settings.put("fps",120)
    # A small window keeps its lines.
    root.size=Vector2i(1280,720)
    fresh()
    play(20,10.,60.)
    check(Settings.auto==77,"A small window stops at 554 lines: %d"%Settings.auto)
    root.size=Vector2i(960,540)
    play(2,10.,60.)
    check(Settings.auto==100,"The smallest one is never drawn smaller: %d"%Settings.auto)
    # By hand.
    root.size=Vector2i(1920,1080)
    Settings.put("adaptive",false)
    check(root.scaling_3d_scale==1. and root.scaling_3d_mode==Viewport.SCALING_3D_MODE_BILINEAR,"Switched off it gives the whole picture back")
    Settings.put("scale",67)
    check(is_equal_approx(root.scaling_3d_scale,.67) and Settings.says("scale")=="67%","And the player chooses: %s"%root.scaling_3d_scale)
    Settings.put("adaptive",true)
    check(root.scaling_3d_scale==1.,"On again it begins at 100")
    node.free()
    Settings.restore()
    print("Render scale checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
