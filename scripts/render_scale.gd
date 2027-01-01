extends Node
# Draws the farm smaller while the graphics card is late and larger again once it has time, for the setting "adaptive". It looks at the
# frames themselves: a card that rests between two frames slows down, so its own time says how late it is, but not how much is left.
const Settings=preload("res://scripts/settings.gd")
# Frames a second it keeps, or the limit or the monitor if they give fewer. For more than that it does not blur the picture.
const RATE=60.
# Frames one decision looks at. A long one counts as two at most: saving the game or a new shader is no reason, one late frame in ten is.
const COUNT=30
# How much longer than it should be a frame may be, and the part of it the card must be busy for a smaller picture to help.
const LATE=1.05
const BUSY=.6
# Seconds without a late frame before it tries a larger picture. Every time that was too much it waits twice as long.
const CALM=10.
const LONGEST=160.
# A try that has held this long was right, and so long it waits when the frame is surely short enough.
const HELD=2.
# Fewer lines than this are a smear.
const LINES=540.
var id
var last=0
# Frames still to pass over: the farm has just opened or the size has just changed.
var skip=45
var frames=[]
var card=0.
var calm=0.
var wait=CALM
var tried=false

func _ready():
    process_mode=PROCESS_MODE_ALWAYS
    id=get_viewport().get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(id,true)

func _process(_dt):
    var now=Time.get_ticks_usec()
    # A test has no file of settings, and its pictures must not depend on the speed of the computer.
    if Settings.values.adaptive and Settings.path:feed((now-last)/1e3,RenderingServer.viewport_get_measured_render_time_gpu(id))
    last=now

# Milliseconds a frame should take.
func target():
    var rate=RATE
    if Engine.max_fps>0:rate=minf(rate,Engine.max_fps)
    var turns=DisplayServer.screen_get_refresh_rate()
    if Settings.values.sync and turns>0.:rate=minf(rate,turns)
    return 1e3/rate

# One frame: how long it took and how long the card worked on it, in milliseconds.
func feed(ms,gpu):
    if skip>0:
        skip-=1
        return
    frames.append(ms)
    card+=gpu
    if frames.size()<COUNT:return
    var went=frames.reduce(func(a,b):return a+b)/1e3
    var most=target()*2.
    decide(frames.reduce(func(a,b):return a+minf(b,most),0.)/COUNT,card/COUNT,went)
    frames.clear()
    card=0.

func decide(mean,gpu,went):
    var goal=target()
    var list=Settings.SCALES.filter(func(s):return s==100 or Settings.lines()*s/100.>=LINES)
    var i=list.find(Settings.auto)
    if i<0:return go(list[0])
    if mean>goal*LATE:
        calm=0.
        if gpu<goal*BUSY or i==0:return
        if tried:wait=minf(wait*2.,LONGEST)
        tried=false
        # Far too late: two steps at once.
        return go(list[maxi(0,i-(2 if mean>goal*1.5 else 1))])
    calm+=went
    if tried and calm>HELD:
        tried=false
        wait=CALM
    if i==list.size()-1:return
    # At worst the whole frame grows with the number of pixels.
    var sure=mean*pow(float(list[i+1])/list[i],2.)<goal*.95
    if calm>(HELD if sure else wait):
        calm=0.
        tried=true
        go(list[i+1])

func go(share):
    Settings.auto=share
    Settings.scale()
    skip=3
