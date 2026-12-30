extends CanvasLayer
# The end of a day: the game goes on for a moment, it gets dark, the view flies over the barn to the lit window of the house, the girl
# sits at the desk by the lamp, then comes the card of the next day and the morning on the porch. SCENARIO.md, "Вечер".
# Whoever leaves the game before the morning finds it when the game loads, see fill() in saves.gd.

const Saves=preload("res://scripts/saves.gd")
# Seconds of darkening and of getting light again, and how long each of the steps lasts.
const DIM=1.4
const LASTS=[2.5,DIM,9.2,4.8,2.,DIM]
enum {WAIT,DUSK,FLIGHT,DESK,CARD,MORNING}
# The way of the eyes and what they look at. It passes the turret on the ridge of the barn, tests/evening.gd measures how near it comes
# to anything.
const WAY=[Vector3(-1.,9.6,-20.),Vector3(2.6,9.6,-10.),Vector3(4.6,8.6,-4.),Vector3(7.3,4.6,2.),Vector3(7.5,1.85,5.7)]
const LOOK=[Vector3(6.,3.,2.),Vector3(7.,2.6,6.),Vector3(7.5,2.,7.5),Vector3(7.5,1.8,7.5),Vector3(7.5,1.75,7.5)]
# The chair at the desk, the sheet between the hands on it, and where the morning begins, places of tools/cottage.gd.
const CHAIR=Vector3(7.6,.13,8.42)
const SHEET=Vector3(7.62,.8735,7.99)
const PORCH=Vector3(.3,.35,9.65)

@onready var game=get_parent()
@onready var player=game.player
@onready var hands=game.milking.hands
var shade=ColorRect.new()
var card=Label.new()
var step=WAIT
# Seconds of this step and when it ends.
var t=0.
var until=LASTS[WAIT]
var way=curve(WAY)
var look=curve(LOOK)
# For game.gd: the player is not on the farm, and what she can do now.
var away=false
var hint=""
var bus=AudioServer.get_bus_index("Farm")
var loud=AudioServer.get_bus_volume_db(bus)
# How much the walls of the house keep out, 0..1.
var walls=0.

static func curve(points):
    var c=Curve3D.new()
    for i in points.size():
        var along=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])/6.
        c.add_point(points[i],-along,along)
    return c

func _ready():
    layer=2
    shade.color=Color("1c120e00")
    shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(shade)
    card.text=tr("День %d")%(game.day+1)
    card.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    card.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    card.add_theme_font_size_override("font_size",64)
    card.add_theme_color_override("font_color",Color("fff0c8"))
    card.modulate.a=0.
    add_child(card)
    for n in [shade,card]:n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.sound.cue("Evening")

# Leaving for the opening menu cuts the evening short.
func _exit_tree():
    AudioServer.set_bus_volume_db(bus,loud)

# The evening does not break into what the player does.
func free_now():
    return not game.scene and not game.moves.busy() and not game.upgrades.menu.visible

func advance(dt):
    t+=dt
    if t>=until and (step!=WAIT or free_now()):
        if step==MORNING:
            queue_free()
            return
        step+=1
        t=0.
        until=LASTS[step]
        [dusk,fly,sit,show_card,dawn][step-1].call()
    var dark=1. if step==CARD else 0.
    if step in [DUSK,FLIGHT,DESK]:dark=smoothstep(until-DIM,until,t)
    if step in [FLIGHT,DESK,MORNING]:dark=maxf(dark,1.-smoothstep(0.,DIM,t))
    shade.color.a=dark
    card.modulate.a=smoothstep(0.,.5,t) if step==CARD else dark if step==MORNING else 0.
    hint="R   Дальше" if away and dark==0. else ""
    if step==FLIGHT:
        # It slows down before the window.
        var u=t/LASTS[FLIGHT]
        watch(lerpf(u,1.-(1.-u)*(1.-u),.4)*(WAY.size()-1))
    elif step==DESK:
        # Out of the window first, then down to the sheet.
        player.eyes.rotation.x=lerpf(-.16,-.45,smoothstep(1.,3.2,t))
        player.breath=.3*sin(t*1.7)
        player.sight()
    walls=move_toward(walls,float(step==DESK),dt/DIM)
    AudioServer.set_bus_volume_db(bus,loud-game.sound.MUFFLE*walls)

# On to the next darkness.
func skip():
    if hint:until=t+DIM

func dusk():
    game.scene=self
    player.enabled=false
    player.velocity=Vector3.ZERO

# Nobody sees how she gets up and puts the pail back with what is in it. The body goes with the eyes: the wind and the listener do too.
func fly():
    game.moves.finish()
    if player.seated or player.resting:
        player.toggle_seat()
        game.moves.finish()
    if game.carried:game.carry(null)
    away=true
    bodiless(true)
    hands.hide()
    # The windows shine, however far the sun has come behind the herd.
    game.daylight_cycle.phase=1.

func bodiless(on):
    player.get_node("Capsule").set_deferred("disabled",on)
    player.boots.visible=not on
    player.boots.set_physics_process(not on)

func watch(at):
    var eye=way.samplef(at)
    var d=look.samplef(at)-eye
    player.rotation.y=atan2(-d.x,-d.z)
    player.eyes.rotation.x=atan2(d.y,Vector2(d.x,d.z).length())
    player.sight()
    player.global_position+=eye-player.eyes.global_position

func sit():
    player.global_position=CHAIR
    player.rotation.y=0.
    player.base=Vector3(0.,.45+player.Body.SITTING,-player.Body.EYES.z)
    player.lean=.12
    hands.show()
    game.moves.grip=[lay,lay]
    for i in 2:game.moves.turn[i]+=1

# A hand on the desk beside the sheet.
func lay(hand):
    var side=hand*2.-1.
    hands.palm(hand,SHEET+Vector3.RIGHT*.2*side,Vector3.UP,Vector3(-.35*side,0.,-1.))

func show_card():
    away=false

func dawn():
    game.moves.grip=[null,null]
    player.global_position=PORCH
    # Down the steps.
    player.rotation.y=PI*.5
    player.base=Vector3(0.,player.UPRIGHT,0.)
    player.lean=0.
    player.breath=0.
    player.eyes.rotation.x=deg_to_rad(-7.)
    player.sight()
    bodiless(false)
    player.enabled=true
    game.scene=null
    game.day+=1
    game.herd.dawn()
    game.sound.cue("Morning")
    game.pause.kept=Saves.write(game)

# For hands.gd: only stool.gd puts them on the stool.
func held():
    return false

func _process(dt):
    advance(dt)

func _unhandled_input(event):
    if event.is_action_pressed("use"):skip()
