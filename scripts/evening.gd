extends CanvasLayer
# The end of a day: the game goes on for a moment, it gets dark, the view comes down on the farm from above, flies backwards through the
# lit barn, where the cows rest in the stalls, and on to the window of the house. The girl sits at the desk by the lamp, then comes the
# card of the next day and the morning on the porch. SCENARIO.md, "Вечер". If there is a letter, letter.gd comes before the painting.
# Whoever leaves the game before the morning finds it when the game loads, or this evening once more if the letter is not answered yet,
# see fill() in saves.gd. On the day the father is at home there is a supper instead of the flight and the last picture instead of the desk.

const Saves=preload("res://scripts/saves.gd")
# Seconds of darkening and of getting light again, and how long each of the steps lasts.
const DIM=1.4
const LASTS=[2.5,DIM,25.,4.8,2.,DIM]
enum {WAIT,DUSK,FLIGHT,DESK,CARD,MORNING}
# The way of the eyes, a point for each equal share of the time, and where they look: degrees to the left from north, up, and how far the
# head leans. Half a spiral round the farm, always to the right: the look goes round the horizon with it, passes the lit door of the barn
# and turns its back to it. Then backwards through the barn and round to the window. tests/evening.gd measures how near it comes to anything.
const WAY=[Vector3(-3.,14.7,27.2),Vector3(-10.5,13.4,24.5),Vector3(-17.5,11.7,18.8),Vector3(-22.3,9.8,10.8),Vector3(-23.5,8.,2.8),Vector3(-20.8,6.3,-3.2),
    Vector3(-15.6,4.9,-5.7),Vector3(-10.,3.7,-5.75),Vector3(-5.,2.75,-5.75),Vector3(-.4,1.9,-5.75),Vector3(3.2,1.55,-5.75),Vector3(6.6,1.45,-5.75),
    Vector3(10.,1.45,-5.75),Vector3(13.4,1.55,-5.72),Vector3(15.7,1.75,-5.5),Vector3(16.6,2.1,-4.2),Vector3(16.3,2.4,-1.6),Vector3(13.,2.35,2.3),
    Vector3(9.,2.05,5.4),Vector3(7.55,1.9,6.2),Vector3(7.5,1.88,6.5)]
const GAZE=[Vector3(-4.,-8.,0.),Vector3(-20.,-13.,-2.),Vector3(-42.,-17.,-4.),Vector3(-70.,-17.,-4.),Vector3(-104.,-13.,-4.),Vector3(-144.,-8.,-4.),
    Vector3(-186.,-5.,-3.),Vector3(-225.,-4.,-2.),Vector3(-253.,-3.5,0.),Vector3(-270.,-1.26,0.),Vector3(-270.,-1.09,0.),Vector3(-270.,-.91,0.),
    Vector3(-270.,-.72,0.),Vector3(-270.15,-.75,0.),Vector3(-271.48,-1.48,0.),Vector3(-276.43,-4.,0.),Vector3(-235.81,-7.12,0.),Vector3(-219.91,-5.97,0.),
    Vector3(-209.86,-10.91,0.),Vector3(-184.51,-14.7,0.),Vector3(-183.58,-18.29,0.)]
# The part of the way on which the east doors shut before her eyes, and how far a leaf slides.
const SHUT=[12.7,14.9]
const SLIDE=1.218
# The chair at the desk, the sheet between the hands on it, and where the morning begins, places of tools/cottage.gd.
const CHAIR=Vector3(7.6,.13,8.42)
const SHEET=Vector3(7.62,.8695,7.99)
const PORCH=Vector3(.3,.35,9.65)

@onready var game=get_parent()
@onready var player=game.player
@onready var hands=game.milking.hands
var shade=ColorRect.new()
var card=Label.new()
# What the old painter says under it, a key of VOICE in story.gd.
var words=preload("res://scripts/voice.gd").new()
var said=""
var letter
# See supper.gd, and what is said after it before the easel.
var supper
var asked
var step=WAIT
# Seconds of this step and when it ends.
var t=0.
var until=LASTS[WAIT]
var way=curve(WAY)
var gaze=curve(GAZE)
# For game.gd: the player is not on the farm, and what she can do now.
var away=false
var hint=""
var bus=AudioServer.get_bus_index("Farm")
var loud=AudioServer.get_bus_volume_db(bus)
# How much the walls of the house keep out, 0..1.
var walls=0.
# How far the doors of the barn are shut, 0..1.
var shut=0.
# Only for the flight.
var truck
@onready var leaves=[game.get_node("Parcel/East door north"),game.get_node("Parcel/East door south")]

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
    card.text=tr("Лето кончилось") if game.day==game.story.home else tr("День %d")%(game.day+1)
    card.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    card.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    card.add_theme_font_size_override("font_size",64)
    card.add_theme_color_override("font_color",Color("fff0c8"))
    card.modulate.a=0.
    add_child(card)
    add_child(words)
    for n in [shade,card,words]:n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    words.offset_left=220.
    words.offset_right=-220.
    words.offset_top=170.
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
        # After the letter she sits down once more if she has something to paint.
        if not (step==DESK and letter and game.painter.sketch):step+=1
        if letter:letter.queue_free()
        letter=null
        t=0.
        until=LASTS[step]
        [dusk,fly,sit,show_card,dawn][step-1].call()
    var dark=1. if step==CARD else 0.
    if step in [DUSK,FLIGHT,DESK]:dark=smoothstep(until-DIM,until,t)
    if step in [FLIGHT,DESK,MORNING]:dark=maxf(dark,1.-smoothstep(0.,DIM,t))
    shade.color.a=dark
    card.modulate.a=smoothstep(0.,.5,t) if step==CARD else dark if step==MORNING else 0.
    words.modulate.a=card.modulate.a*float(step==CARD)*smoothstep(.4,1.2,t)
    hint=letter.hint if letter else "E   Дальше" if away and dark==0. else ""
    if supper:supper.advance(dt)
    elif step==FLIGHT:
        var at=t/LASTS[FLIGHT]*(WAY.size()-1)
        watch(at)
        doors(smoothstep(SHUT[0],SHUT[1],at))
        truck.drive(t)
    elif step==DESK and letter:
        letter.advance(dt)
        if letter.done:until=minf(until,t+DIM)
    elif step==DESK and asked:
        asked.modulate.a=smoothstep(1.6,2.3,t)*(1.-smoothstep(until-DIM-.6,until-DIM,t))
    elif step==DESK:
        # Out of the window first, then down to the sheet.
        var busy=game.painter.at_desk
        player.eyes.rotation.x=lerpf(-.16,-.82 if busy else -.45,smoothstep(1.,3.2,t))
        if busy:
            # She bends over it, or the far side of the sheet is out of reach, and sits up again to look at the whole.
            var bent=smoothstep(1.4,3.,t)-smoothstep(game.painter.BUSY[1],game.painter.BUSY[1]+1.2,t)
            player.lean=.12+.14*bent
            player.eyes.rotation.x-=.17*bent
            game.painter.paint(t)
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
    game.herd.home()
    for c in game.cats:c.sleep()
    if game.day==game.story.home:
        game.father.paint()
        supper=preload("res://scripts/supper.gd").new()
        game.add_child(supper)
        until=supper.LASTS
        return
    game.herd.asleep=true
    # While she flies the sketch of the noon comes from its file.
    game.painter.lay(game.painter.sketch)
    truck=preload("res://scripts/truck.gd").new()
    truck.way=curve(truck.ROAD)
    game.add_child(truck)

func bodiless(on):
    player.get_node("Capsule").set_deferred("disabled",on)
    player.boots.visible=not on
    player.boots.set_physics_process(not on)

func watch(at):
    var to=gaze.samplef(at)*PI/180.
    player.rotation.y=to.x
    player.eyes.rotation=Vector3(to.y,0.,to.z)
    player.sight()
    player.global_position+=way.samplef(at)-player.eyes.global_position

# They roll on their rail and meet with a knock.
func doors(share):
    if share>0. and shut==0.:game.sound.play("Tray",leaves[0].global_position,8.,.55)
    if share==1. and shut<1.:game.sound.play("StoolPut",leaves[0].global_position,4.,.6)
    for i in 2:leaves[i].position.z+=(share-shut)*SLIDE*(1.-i*2.)
    shut=share

func sit():
    player.eyes.rotation.z=0.
    hands.show()
    if supper:
        supper.free()
        supper=null
        game.father.stand()
        asked=words.get_script().new().low()
        asked.text=game.story.FATHER.ask
        add_child(asked)
        until=LASTS[DESK]+1.6
        return
    game.herd.asleep=false
    # After a letter she sits down a second time, to paint.
    if truck:truck.queue_free()
    truck=null
    doors(0.)
    player.global_position=CHAIR
    player.rotation.y=0.
    player.base=Vector3(0.,.45+player.Body.SITTING,-player.Body.EYES.z)
    player.lean=.12
    game.moves.grip=[lay,lay]
    if game.story.post():
        # As long as she likes.
        until=1e9
        letter=preload("res://scripts/letter.gd").new()
        add_child(letter)
    # With a sketch she stays to paint it.
    elif game.painter.sit(SHEET):
        until=game.painter.EVENING
        game.moves.grip[1]=func(hand):hands.pen(hand,game.painter.dab(t),Vector3.UP)
    for i in 2:game.moves.turn[i]+=1

# A hand on the desk beside the sheet.
func lay(hand):
    var side=hand*2.-1.
    hands.palm(hand,SHEET+Vector3.UP*.012+Vector3.RIGHT*(.24 if game.painter.at_desk else .2)*side,Vector3.UP,Vector3(-.35*side,0.,-1.))

func show_card():
    away=false
    # In the dark the painting is finished and goes to the wall.
    said=game.story.line()
    if said:
        words.text=game.story.VOICE[said]
        until+=words.long(words.text)
    game.painter.finish()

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
    if said:game.story.said.append(said)
    game.story.wake()
    game.sound.cue("Morning")
    game.pause.kept=Saves.write(game)

# For hands.gd: only stool.gd puts them on the stool.
func held():
    return false

func _process(dt):
    advance(dt)

func _unhandled_input(event):
    if event.is_action_pressed("seat"):
        if letter:letter.next()
        else:skip()
