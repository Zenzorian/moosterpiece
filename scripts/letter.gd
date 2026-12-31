extends Control
# The post of the evening: a folded letter clipped to a postcard lies on the desk. Both hands lift it, R takes the letter off the card
# and unfolds it, and the text stands on the paper in letters as sharp as those of the menu. Nothing gets past it but R, and the answers
# under it if it asks. What came is in story.gd, evening.gd calls advance().
const Paper=preload("res://scripts/paper_button.gd")
const INK=Color("2c3f63")
const SHEET=Color("f3e9d2")
# In metres: the card and the envelope, half the sheet of A4, folded along or across, and how thin all of them are.
const CARD=Vector2(.18,.1272)
const ENVELOPE=Vector2(.229,.1618)
const SHEET_=Vector2(.21,.297)
const THIN=.0004
# Before the eyes the paper has its back to the lamp: so much brighter it is there.
const BRIGHT=1.35
# Where the card and the open sheet are held, seen from the eyes, and how far the view closes in on them.
const SEEN=Vector3(0.,.006,-.32)
const HELD=Vector3(0.,.0176,-.435)
const CLOSE=40.
# On the desk: the card goes to the left of the sheet.
const ASIDE=Vector3(-.27,.001,-.05)
# The halves never lie quite flat again, in radians.
const FOLD=.045
# Seconds: the look goes down to the desk, the hands take the card, the letter comes off it, opens, goes back.
const LOOK=[1.,2.6]
const TAKE=1.2
const APART=1.7
const OPEN=1.1
const DOWN=1.1
# So long nobody can go on: whoever still presses R from the flight has not looked at it.
const LEAST=1.6
const EASE=.5
# The text on the sheet, shares of its size, and the letters, as large as they fit.
const MARGIN=Vector2(.09,.07)
const LARGE=36
const SMALL=18
const GAP=16
const LINE=56.
enum {LIES,TAKEN,CARD_,LOOSE,OPENS,READ,ANSWER,BACK,REST}

var evening
var game
var player
var hands
# See post() in story.gd.
var post
# From the fold to the half that stays, and that half: along the long side for the father, across it for the school.
var out=Vector3.RIGHT
var half=Vector3(SHEET_.x*.5,SHEET_.y,THIN)
var step=LIES
var t=0.
# 0..1: how far the card is lifted, the letter is off it, before the eyes, and open.
var up=0.
var loose=0.
var near=0.
var open=0.
var card=MeshInstance3D.new()
var halves=[]
var wide=0.
var text=Label.new()
var sign_=Label.new()
var row=HBoxContainer.new()
var remark=preload("res://scripts/voice.gd").new()
var hint=""
# The hands lie on the desk again and evening.gd may go on.
var done=false

func _ready():
    evening=get_parent()
    game=evening.game
    player=game.player
    hands=game.milking.hands
    post=game.story.post()
    wide=player.eyes.fov
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    mouse_filter=MOUSE_FILTER_IGNORE
    var quad=QuadMesh.new()
    quad.size=CARD if post.clip else ENVELOPE
    add_thing(card,quad,Color.WHITE)
    if post.picture:card.material_override.set_shader_parameter("picture",load(post.picture))
    if post.clip:
        var clip=MeshInstance3D.new()
        add_thing(clip,wire(),Color("5f6b7a"))
        clip.reparent(card,false)
        clip.position=Vector3(-.055,CARD.y*.5-.006,.0008)
    else:
        out=Vector3.DOWN
        half=Vector3(SHEET_.x,SHEET_.y*.5,THIN)
    for i in 2:
        var n=MeshInstance3D.new()
        var box=BoxMesh.new()
        box.size=half
        add_thing(n,box,SHEET*(1.-.02*i))
        halves.append(n)
    text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    text.add_theme_constant_override("paragraph_spacing",GAP)
    text.add_theme_constant_override("line_spacing",0)
    text.text=post.text
    sign_.text=post.sign_
    sign_.visible=post.sign_!=""
    sign_.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    for l in [text,sign_]:
        l.add_theme_color_override("font_color",INK)
        l.mouse_filter=MOUSE_FILTER_IGNORE
        l.modulate.a=0.
        add_child(l)
    row.add_theme_constant_override("separation",36)
    row.alignment=BoxContainer.ALIGNMENT_CENTER
    add_child(row)
    row.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
    row.grow_vertical=GROW_DIRECTION_BEGIN
    row.offset_bottom=-12.
    row.hide()
    for way in post.replies:
        var b=Paper.new()
        b.text=post.replies[way]
        b.add_theme_font_size_override("font_size",32)
        b.add_theme_color_override("font_focus_color",Color("ae3924"))
        b.pressed.connect(answer.bind(way))
        row.add_child(b)
    add_child(remark)
    remark.low()
    advance(0.)

func _exit_tree():
    for n in [card]+halves:n.queue_free()
    if player:player.eyes.fov=wide
    leave_mouse()

# In her hands, so the pictures she paints do not have it.
func add_thing(n,mesh,colour):
    n.mesh=mesh
    n.material_override=game.painter.finish_of(colour)
    n.material_override.set_shader_parameter("glare",game.painter.LAMP)
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    n.layers=game.painter.OWN
    game.add_child(n)

# A paper clip: a flat wire along two bends.
func wire():
    var way=[]
    for bend in [[0.,.0035,0.,PI],[-.02,.0035,PI,TAU],[-.003,.0022,0.,PI]]:
        for i in 7:way.append(Vector2.from_angle(lerpf(bend[2],bend[3],i/6.))*bend[1]+Vector2(0. if way.size()<14 else -.0013,bend[0]))
    way.append(way[-1]+Vector2(0.,-.012))
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    tool.set_normal(Vector3.BACK)
    tool.set_color(Color.WHITE)
    for i in way.size()-1:
        var side=(way[i+1]-way[i]).orthogonal().normalized()*.0007
        for p in [way[i]-side,way[i]+side,way[i+1]+side,way[i]-side,way[i+1]+side,way[i+1]-side]:tool.add_vertex(Vector3(p.x,p.y,0.))
    return tool.commit()

# Where the card is: on the desk where a sheet lies, before the eyes, aside.
func card_at():
    var desk=Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),evening.SHEET+Vector3(0.,.004,0.))
    var aside=Transform3D(desk.basis.rotated(Vector3.UP,.2),evening.SHEET+ASIDE)
    var eyes=player.eyes.global_transform*Transform3D(Basis.IDENTITY,SEEN)
    return desk.interpolate_with(eyes,smoothstep(0.,1.,up)).interpolate_with(aside,smoothstep(0.,1.,near))

# Where the letter is, folded: its long side lies along the card behind it, off that it stands upright before the eyes.
func letter_at():
    var behind=card_at()*Transform3D(Basis(Vector3.BACK,PI*.5 if post.clip else 0.),Vector3(.3*smoothstep(0.,1.,loose),0.,-.0008))
    var eyes=player.eyes.global_transform*Transform3D(Basis.IDENTITY,HELD)
    var desk=Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),evening.SHEET+Vector3(0.,.004,.03))
    var goal=desk.interpolate_with(eyes,smoothstep(0.,1.,up)) if step>LOOSE else eyes
    return behind.interpolate_with(goal,smoothstep(0.,1.,near))

func place():
    card.global_transform=card_at()
    card.material_override.set_shader_parameter("tint",tone(Color.WHITE,1.-near))
    var at=letter_at()
    var o=smoothstep(0.,1.,open)
    # The fold is in the middle of the open sheet, folded the first half lies on the second one.
    var far=out*half*.5
    at=at.translated_local(-far*(1.-o))
    for i in 2:
        var turn=lerpf(PI-.004,FOLD,o) if i==0 else -FOLD*o
        halves[i].material_override.set_shader_parameter("tint",tone(SHEET))
        halves[i].global_transform=at*Transform3D(Basis(out.cross(Vector3.FORWARD),turn),Vector3.ZERO)*Transform3D(Basis.IDENTITY,far*(i*2.-1.))

func tone(colour,share=1.):
    return Vector3(colour.r,colour.g,colour.b)*lerpf(1.,BRIGHT,up*share)

# Both hands go over to this.
func take(what):
    game.moves.grip=[what,what]
    for i in 2:game.moves.turn[i]+=1

# From behind, only the thumbs look out: the left hand has the card, the right one the end of the letter that sticks out.
func both(hand):
    if hand==0:
        var b=card.global_basis
        hands.palm(0,card.to_global(Vector3(-.105 if post.clip else -.128,-.03,-.018)),-b.z,b.x+b.y*.6)
    else:sheet(1)

# The lower corners of the letter.
func sheet(hand):
    var at=letter_at()
    var side=hand*2.-1.
    var x=lerpf(lerpf(-.045,.01,near),.092,smoothstep(0.,1.,open))
    # Behind the card the letter lies on its side, but the hand comes from below there too.
    var along=(at.basis.x+at.basis.y*1.2).lerp(at.basis.y-at.basis.x*side*lerpf(.1,.7,open),near)
    hands.palm(hand,at*Vector3(side*x,-.105,-.018),-at.basis.z,along)

# Where the paper has room for the text in the window, above the line with the name.
func room():
    var at=letter_at()
    var a=player.eyes.unproject_position(at*Vector3(-SHEET_.x*.5,SHEET_.y*.5,0.))
    var z=player.eyes.unproject_position(at*Vector3(SHEET_.x*.5,-SHEET_.y*.5,0.))
    return Rect2(a+(z-a)*MARGIN,(z-a)*(Vector2.ONE-MARGIN*2.)-Vector2(0.,LINE if sign_.visible else 0.))

func fit():
    var r=room()
    var size_=letters(r.size)
    for l in [text,sign_]:l.add_theme_font_size_override("font_size",size_)
    text.position=r.position
    text.size=r.size
    sign_.position=r.position+Vector2(0.,r.size.y)
    sign_.size=Vector2(r.size.x-12.,LINE)

# The largest letters with which the text has room.
func letters(place_):
    var font=get_theme_default_font()
    var parts=tr(text.text).split("\n")
    var size_=LARGE
    while size_>SMALL:
        var high=GAP*(parts.size()-1)
        for p in parts:high+=font.get_multiline_string_size(p,HORIZONTAL_ALIGNMENT_LEFT,place_.x,size_).y
        if high<=place_.y:break
        size_-=1
    return size_

# R: the letter off the card, or the read one back on the desk.
func next():
    if t<LEAST or not step in [CARD_,READ]:return
    game.sound.cue("SheetClose")
    begin(LOOSE if step==CARD_ else BACK)
    if step==BACK:game.story.read()

func answer(way):
    if step!=ANSWER:return
    game.story.read(way)
    leave_mouse()
    row.hide()
    begin(BACK)

func leave_mouse():
    if row.visible and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func begin(to):
    step=to
    t=0.

func advance(dt):
    t+=dt
    var ink=0.
    match step:
        LIES:
            player.eyes.rotation.x=lerpf(-.16,-.62,smoothstep(LOOK[0],LOOK[1],t))
            if t>=LOOK[1]+.3:
                take(both)
                game.sound.cue("SheetOpen")
                begin(TAKEN)
        TAKEN:
            # First the hands come to it, then it rises.
            up=smoothstep(.3,1.,t/TAKE)
            player.eyes.rotation.x=lerpf(-.62,-.3,up)
            if t>=TAKE:begin(CARD_)
        LOOSE:
            loose=smoothstep(0.,.5,t/APART)
            near=smoothstep(.35,1.,t/APART)
            if t>=APART:
                # The left hand leaves the card on the desk.
                game.moves.grip=[sheet,sheet]
                game.moves.turn[0]+=1
                game.sound.cue("SheetOpen")
                begin(OPENS)
        OPENS:
            open=t/OPEN
            if t>=OPEN:begin(READ)
        READ:
            ink=smoothstep(0.,EASE,t)
            # The answers come when there was time to read.
            if post.replies and t>=LEAST:begin(ANSWER)
        ANSWER:ink=1.
        BACK:
            ink=1.-smoothstep(0.,EASE*.5,t)
            up=1.-smoothstep(.1,1.,t/DOWN)
            player.eyes.rotation.x=lerpf(-.62,-.3,up)
            if t>=DOWN:
                take(evening.lay)
                begin(REST)
        REST:
            if post.say:
                remark.text=post.say
                var end=remark.long(remark.text)
                remark.modulate.a=smoothstep(.2,.9,t)*(1.-smoothstep(end,end+.5,t))
                done=t>=end
            else:done=t>=.4
    open=minf(open,1.)
    player.eyes.fov=lerpf(wide,CLOSE,up)
    player.sight()
    place()
    fit()
    text.modulate.a=ink
    sign_.modulate.a=ink
    row.visible=step==ANSWER
    # The menu on Esc takes the mouse away again.
    if step==ANSWER and not get_tree().paused:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    mouse_filter=MOUSE_FILTER_STOP if step==ANSWER else MOUSE_FILTER_IGNORE
    hint="R   "+("Отложить письмо" if step==READ else "Отсоединить письмо" if post.clip else "Достать письмо") if t>=LEAST and step in [CARD_,READ] else ""
