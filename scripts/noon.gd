extends Control
# Noon. When the last cow of the morning is let go the game takes the hands of the player away and asks what she does until the evening
# milking: two sheets at the lower edge of the screen and a red arrow with two heads between them. After the choice
# scripts/guide.gd and lesson.gd show the way, and when the deed is done the herd comes by itself, see resume() in herd.gd. This is the
# scene of game.gd while it asks.
const Paper=preload("res://scripts/paper_button.gd")
const Key=preload("res://scripts/key.gd")
const ASK="Полдень. Чем заняться до вечерней дойки?"
const CALL="Время вечерней дойки. Коровы идут к помосту"
# What the sheets say. With the feeder nobody has to feed the herd, and she may just rest.
const DEEDS={
    feed=["Покормить коров","Молока больше: %s л вместо %s"],
    sketch=["Сесть и рисовать","Вечером будет новая картина"],
    rest=["Отдохнуть","Дойка начнётся сразу"]}
# Seconds from the last cow to the question, to slide in or out, and how long the call for the evening stays.
const WAIT=1.
const SLIDE=.45
const STAYS=7.
# A sheet, the room for the arrow between the two, how far they are from the lower edge, and the question over them.
const SHEET=Vector2(410.,104.)
const GAP=190.
const LOW=40.
const OVER=22.
const ARROW=Vector2(15.,50.)
const ZOOM=3.2
# Seconds the arrow takes to swing there and back, and how far it goes: to both sides, or beside the sheet that is chosen.
const TURNS=2.4
const BOB=7.
# After so many noons with a deed the player knows it.
const KNOWN=2.
const INK=Color("452e24")
const RED=Color("ae3924")
var game
var row=Control.new()
var question=Paper.new()
var call_=Paper.new()
var buttons=[]
var arrow=Key.new()
# Where the arrow leans, -1 to the left and 1 to the right.
var lean=0.
# What each sheet stands for, how far they are in, how long the player has nothing to do, and the seconds since the arrow came and since the call.
var deeds=[]
var shown=0.
var still=0.
var time=0.
var called=INF
var asking=false
# For game.gd, as in evening.gd.
var hint=""
var away=false

func _init(farm):
    game=farm
    layout_direction=LAYOUT_DIRECTION_LTR
    mouse_filter=MOUSE_FILTER_IGNORE
    row.mouse_filter=MOUSE_FILTER_IGNORE
    add_child(row)
    for n in [question,call_]:
        n.focus_mode=FOCUS_NONE
        n.mouse_filter=MOUSE_FILTER_IGNORE
    row.add_child(question)
    question.text=ASK
    add_child(call_)
    call_.text=CALL
    for i in 2:
        var b=Paper.new()
        b.custom_minimum_size=SHEET
        for size_ in [34,25]:
            var l=Label.new()
            l.mouse_filter=MOUSE_FILTER_IGNORE
            l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
            l.add_theme_font_size_override("font_size",size_)
            l.add_theme_color_override("font_color",INK)
            b.add_child(l)
        b.get_child(1).auto_translate_mode=AUTO_TRANSLATE_MODE_DISABLED
        b.mouse_entered.connect(b.grab_focus)
        b.pressed.connect(choose.bind(i))
        row.add_child(b)
        buttons.append(b)
    arrow.draw_shape(-4,ARROW,ZOOM)
    arrow.press=1.
    arrow.pivot_offset=arrow.size*.5
    arrow.rotation=PI*.5
    row.add_child(arrow)
    row.hide()
    call_.hide()

func _ready():
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)

# For hands.gd: only stool.gd puts them on the stool.
func held():
    return false

# It is time to ask, and the hands of the player are free for it.
func due():
    return game.noon_free() and not game.herd.grazing_only and game.scene in [null,self] and not game.moves.busy() and game.herd.tray==0. and not game.upgrades.menu.visible

func ask():
    asking=true
    time=0.
    game.scene=self
    game.player.enabled=false
    game.player.velocity=Vector3.ZERO
    mouse_filter=MOUSE_FILTER_STOP
    row.show()
    deeds=["rest" if game.feeding.feeder else "feed","sketch"]
    for i in 2:
        buttons[i].release_focus()
        buttons[i].get_child(0).text=DEEDS[deeds[i]][0]
    words()
    game.sound.cue("SheetOpen")

# The line under the name of a deed: what comes of it.
func words():
    for i in 2:
        var text=tr(DEEDS[deeds[i]][1])
        if deeds[i]=="feed":
            var l=game.feeding.FEEDS[game.upgrades.count(game.feeding.SKILLS)].litres
            text=text%[game.tenth(l[1]).trim_suffix(tr(",","decimal sign")+"0"),game.tenth(l[0]).trim_suffix(tr(",","decimal sign")+"0")]
        buttons[i].get_child(1).text=text

func choose(i):
    if not asking or shown<1.:return
    asking=false
    mouse_filter=MOUSE_FILTER_IGNORE
    for b in buttons:b.release_focus()
    game.noon_deed=deeds[i]
    game.scene=null
    game.player.enabled=true
    if DisplayServer.get_name()!="headless":Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    # She gets up for it, from the stool or from the bench.
    if game.player.seated or game.player.resting:game.player.toggle_seat()

# The deed of this noon is done and its things are back in their places.
func done():
    if not game.herd.noon or game.scene or game.moves.busy():return false
    match game.noon_deed:
        "feed":return game.feeding.full() and game.carried!=game.feeding.pail
        "sketch":return not game.painter.sketch.is_empty()
        "rest":return true
    return false

func advance(dt):
    still=still+dt if due() else 0.
    if not asking and still>=WAIT:ask()
    # The farm was loaded again or the day went on without an answer.
    if asking and not game.noon_free():
        asking=false
        mouse_filter=MOUSE_FILTER_IGNORE
        game.scene=null
        game.player.enabled=true
    if done():
        game.learned[game.noon_deed]=minf(1.,game.learned.get(game.noon_deed,0.)+1./KNOWN)
        game.herd.resume()
        called=0.
        game.sound.cue("Slip")
    shown=move_toward(shown,float(asking),dt/SLIDE)
    called+=dt
    time+=dt
    lean=move_toward(lean,[-1.,1.,0.][side()],dt/.2)
    place()

# The side that is chosen: that of the sheet under the mouse or the last key, -1 before that.
func side():
    for i in 2:if buttons[i].has_focus():return i
    return -1

func place():
    row.visible=shown>0.
    var wide=size.x
    if row.visible:
        var down=(1.-smoothstep(0.,1.,shown))*(SHEET.y+LOW+OVER+90.)
        var top=size.y-LOW-SHEET.y+down
        question.size=Vector2.ZERO
        question.position=Vector2((wide-question.size.x)*.5,top-OVER-question.size.y)
        for i in 2:
            var b=buttons[i]
            b.size=SHEET
            b.position=Vector2(wide*.5+(GAP*.5 if i else -GAP*.5-SHEET.x),top)
            b.get_child(0).position=Vector2(10.,10.)
            b.get_child(0).size=Vector2(SHEET.x-20.,42.)
            b.get_child(0).add_theme_color_override("font_color",RED if b.has_focus() else INK)
            b.get_child(1).position=Vector2(16.,50.)
            b.get_child(1).size=Vector2(SHEET.x-32.,SHEET.y-62.)
        arrow.position=Vector2(wide*.5+BOB*(lean+(1.-.7*absf(lean))*sin(TAU*time/TURNS)),top+SHEET.y*.5)-arrow.size*.5
    call_.visible=called<STAYS
    if call_.visible:
        call_.size=Vector2.ZERO
        var k=smoothstep(0.,SLIDE,called)*(1.-smoothstep(STAYS-SLIDE,STAYS,called))
        call_.position=Vector2((wide-call_.size.x)*.5,lerpf(size.y+20.,size.y-190.,k))

func _process(dt):
    advance(dt)
    # The menu on Esc takes the mouse away again.
    if asking and DisplayServer.get_name()!="headless":Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

# The keys that walk choose a side, the key of the action takes it. Arrows, Enter and the mouse do the same.
func _input(event):
    if not asking or shown<1.:return
    for i in 2:if event.is_action_pressed(["left","right"][i]) or event.is_action_pressed(["ui_left","ui_right"][i]):
        buttons[i].grab_focus()
        get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("seat"):
        for i in 2:if buttons[i].has_focus():
            get_viewport().set_input_as_handled()
            buttons[i].pressed.emit()
            return

func _notification(what):
    if what==NOTIFICATION_TRANSLATION_CHANGED and deeds:words()
