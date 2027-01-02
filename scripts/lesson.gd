extends "res://scripts/paper_button.gd"
# A drawn lesson beside the udder: what the hand with the mouse has to do now, over and over, until the player has done it. What that
# is says gesture() of milking.gd, and every time it is something new the next lesson comes. The mouse, the key and the arrows are
# those of scripts/key.gd, only bigger, and they show the button the player milks with.
const Key=preload("res://scripts/key.gd")
const Bindings=preload("res://scripts/bindings.gd")
# The size of the sheet, the seconds of a loop, and when in it the button goes down and comes up.
const LESSONS={
    wash=[Vector2(218.,146.),4.,.5,3.4],
    pull=[Vector2(138.,216.),3.,.5,2.],
    press=[Vector2(138.,146.),1.9,.5,1.15],
    hold=[Vector2(138.,172.),4.4,.5,3.7],
    # The key of the skills under the money, when there is enough for the first one.
    skills=[Vector2(138.,146.),1.9,.5,1.15],
    # On the grass at noon, see lesson() of sketch.gd: take the view, then lead the pencil.
    view=[Vector2(138.,146.),1.9,.5,1.15],
    draw=[Vector2(218.,146.),4.,.5,3.4]}
# Which of the others the hand does the same as in.
const LIKE={view="press",draw="wash"}
# How much of it is enough to know it: three strokes of milk in litres, for the washing half of a wet cloth.
const ENOUGH={wash=.5,pull=.75,press=.75,hold=.75}
# From the middle of a screen 810 high, where the udder is: between it and the pail of water, over the meadow.
const AT=Vector2(286.,-132.)
# Beside the sheet on her knees.
const BESIDE=Vector2(430.,-20.)
# From the side of the screen.
const EDGE=28.
# The drawing of the mouse and of a key, pixels for one of theirs, and how wide a key may be.
const ZOOM=3.
const KEYS=2.4
const WIDE=140.
# The upper edge of the mouse on the sheet, how far it goes down or to a side, and how far an arrow begins under it.
const TOP=28.
const WAY=70.
const ASIDE=48.
const UNDER=18.
# Seconds to come or go, to press and for an arrow to grow.
const FADE=.25
const CLICK=.12
const GROW=.35
var game
# The lesson on the sheet, the second of its loop, the keys it was drawn with, and the last look at the work: which, and what was left.
var shown=""
var like=""
var time=0.
var stamp=0
var last=["",0.]
var arrows=[Key.new(),Key.new()]
var bar=Key.new()
var mouse=Key.new()
var cap=Key.new()
# Where the mouse lies.
var home=Vector2.ZERO

func _init(farm):
    super()
    game=farm
    focus_mode=FOCUS_NONE
    mouse_filter=MOUSE_FILTER_IGNORE
    # The mouse goes over the arrows.
    layout_direction=LAYOUT_DIRECTION_LTR
    modulate.a=0.
    for n in arrows+[bar,mouse,cap]:add_child(n)

func ramp(from,to):
    return smoothstep(from,to,time)

# With a key of the keyboard the mouse only shows the way, if there is one.
func begin(what):
    shown=what
    like=LIKE.get(what,what)
    stamp=Bindings.stamp
    time=0.
    var key=Bindings.key("skills" if what=="skills" else "milk")
    var typed=not key in Key.MICE.values()
    var moves=like in ["wash","pull"]
    mouse.draw_key("" if typed else key,ZOOM)
    cap.draw_key(key if typed else "",KEYS)
    if cap.size.x>WIDE:cap.draw_key(key,KEYS*WIDE/cap.size.x)
    mouse.visible=moves or not typed
    cap.visible=typed
    size=LESSONS[what][0]
    if typed and not moves:size.x=maxf(size.x,cap.size.x+2.*TOP)
    home=Vector2((size.x-mouse.size.x)*.5,TOP)
    cap.position=home+(mouse.size-cap.size)*.5
    if typed and moves:
        cap.position.x=TOP
        home.x+=cap.size.x+TOP*.5
        size.x+=cap.size.x+TOP*.5
    for i in 2:
        var a=arrows[i]
        a.visible=like=="wash" or like=="pull" and i==0
        a.draw_shape(-1,Vector2(12.,(UNDER+(WAY if like=="pull" else ASIDE)-6.)/ZOOM),ZOOM)
        # Down, or one to the left and one to the right.
        a.rotation=0. if like=="pull" else PI*(.5-i)
        a.position=home+(Vector2((mouse.size.x-a.size.x)*.5,mouse.size.y-UNDER) if like=="pull" else
            Vector2(mouse.size.x-UNDER if i else UNDER,mouse.size.y*.5+a.size.x*(i-.5)))
    bar.visible=like=="hold"
    bar.draw_shape(-2,Vector2(28.,5.),ZOOM)
    bar.position=Vector2((size.x-bar.size.x)*.5,home.y+mouse.size.y+14.)

# The work itself tells what the player has learned: milk that left the udder, or mud on the cloth.
func practise(now):
    var left=0.
    if now:left=game.milking.cloth if now=="wash" else game.milking.left(game.herd.at_stool)
    if now and now==last[0]:game.learned[now]=minf(1.,game.learned.get(now,0.)+maxf(0.,last[1]-left)/ENOUGH[now])
    last=[now,left]

func follow(dt):
    var now=game.milking.gesture()
    practise(now)
    if game.scene and game.scene.has_method("lesson"):now=game.scene.lesson()
    if game.learned.get(now,0.)>=1.:now=""
    if not now and game.upgrades.calls():now="skills"
    if not game.show_hints:now=""
    if now and (modulate.a==0. or now==shown and stamp!=Bindings.stamp):begin(now)
    modulate.a=move_toward(modulate.a,1. if now and now==shown else 0.,dt/FADE)
    visible=modulate.a>0. and (game.purse.visible or shown in LIKE)
    if not visible:return
    var middle=get_parent_area_size()*.5
    position=middle+(BESIDE if shown=="draw" else AT)*middle.y/405.
    if shown=="skills":
        # Under its sheet in the corner, in some languages that is the left one.
        var sheet=game.purse.get_child(1).get_global_rect()
        position=Vector2(sheet.get_center().x-size.x*.5,sheet.end.y+12.)
    position.x=clampf(position.x,EDGE,middle.x*2.-size.x-EDGE)
    var l=LESSONS[shown]
    time=fmod(time+dt,l[1])
    (cap if cap.visible else mouse).press=ramp(l[2],l[2]+CLICK)-ramp(l[3],l[3]+CLICK)
    bar.press=clampf((time-l[2]-CLICK)/(l[3]-l[2]-CLICK),0.,1.)
    bar.modulate.a=ramp(l[2],l[2]+CLICK)-ramp(l[3]+.1,l[3]+.4)
    for a in arrows:
        a.press=ramp(l[2]+CLICK,l[2]+CLICK+GROW)
        a.modulate.a=ramp(l[2]+CLICK,l[2]+CLICK+.05)-ramp(l[3],l[3]+.2)
    # The mouse goes down over its arrow, or to the left, to the right, to the left and back. Let go, it comes up again.
    mouse.position=home+(Vector2(0.,WAY*(ramp(1.05,1.75)-ramp(2.25,2.8))) if like=="pull" else
        Vector2(ASIDE*(-ramp(1.05,1.4)+2.*ramp(1.5,2.05)-2.*ramp(2.15,2.7)+ramp(2.8,3.15)),0.) if like=="wash" else Vector2.ZERO)
