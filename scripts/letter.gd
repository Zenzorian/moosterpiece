extends Control
# The post of the evening: a postcard lies on the desk with an envelope clipped behind it, from the school there is only an envelope. Both
# hands lift it. R plays one long movement: the envelope leaves the card, the flap goes up, the letter is drawn out and unfolded, and then
# the text stands on the paper in letters as sharp as those of the menu. Nothing gets past it but R, and the answers under it if it asks.
# What came is in story.gd, evening.gd calls advance().
const Paper=preload("res://scripts/paper_button.gd")
const INK=Color("2c3f63")
const SHEET=Color("f3e9d2")
# The envelope of the father, its inside and the stripes of the air mail, and the one of the school, whose picture is its other side.
const AIR=[Color("d3dfe2"),Color("8ea9b8"),[Color("b8452f"),Color("35608f")]]
const PLAIN=[Color("f1ead2"),Color("cbb591"),[]]
# In metres: the card, the envelope around it and the open sheet. Folded across it is as large as the card.
const CARD=Vector2(.18,.1272)
const ENVELOPE=Vector2(.192,.1357)
const SHEET_=Vector2(.18,.2544)
const HALF=Vector2(SHEET_.x,SHEET_.y*.5)
# From the back of the envelope to the pocket, where the letter lies between them, and how thick a sheet is.
const DEEP=.0018
const THIN=.0002
# How far down the pocket is cut out and the flap reaches, and the angles of the flap: closed, open, on the desk.
const CUT=.05
const FLAP=.076
const HINGE=[-.02,-3.4,-3.09]
# Before the eyes the paper has its back to the lamp: so much brighter it is there.
const BRIGHT=1.35
# Where the card, the envelope and the open sheet are held, seen from the eyes, and how far the view closes in on them.
const SEEN=Vector3(0.,.006,-.32)
const OPENED=Vector3(0.,-.012,-.4)
const HELD=Vector3(0.,.0151,-.373)
const CLOSE=40.
# On the desk: the card goes to the left of the sheet, the envelope before it.
const ASIDE=Transform3D(Basis(Vector3.UP,.2),Vector3(-.29,.001,-.1))
const EMPTY=Transform3D(Basis(Vector3.UP,-.12),Vector3(-.265,.003,.1))
# The halves never lie quite flat again, in radians. The crease: metres from it and how light the paper is there, above and below it.
const FOLD=.06
const CREASE=[[0.,.62,.74],[.0007,.8,1.],[.004,.9,1.],[.016,.965,1.],[HALF.y,1.,1.]]
# Seconds: the look goes down to the desk, the hands take the card, the sheet goes back.
const LOOK=[1.,2.6]
const TAKE=1.2
const DOWN=1.1
# After R, from and to: the envelope slides out from under the clip, turns its flap to her if it is the one of the school, the card goes
# to the desk, the envelope before the eyes, the flap up, the letter out, before the eyes, the empty envelope to the desk, the sheet opens.
const OFF=[0.,1.]
const TURN=[.75,1.85]
const LAID=[.8,2.05]
const NEAR=[.85,2.1]
const LIFT=[2.7,3.65]
const PULL=[4.,5.2]
const FREE=[4.95,6.05]
const GONE=[5.1,6.35]
const OPEN=[6.2,7.5]
# So long nobody can go on: whoever still presses R from the flight has not looked at it.
const LEAST=1.6
const EASE=.5
# The text on the sheet, shares of its size, and the letters, as large as they fit.
const MARGIN=Vector2(.09,.07)
const LARGE=36
const SMALL=18
const GAP=16
const LINE=56.
enum {LIES,TAKEN,CARD_,OPENS,READ,ANSWER,BACK,REST}

var evening
var game
var player
var hands
# See post() in story.gd.
var post
var step=LIES
var t=0.
# 0..1: how far the card is lifted and the movements after R have come.
var up=0.
var off=0.
var turned=0.
var laid=0.
var near=0.
var lift=0.
var pull=0.
var free_=0.
var gone=0.
var open=0.
# The card is null if there is only an envelope.
var card
var envelope=Node3D.new()
var flap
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
    if post.clip:
        card=thing(quad(CARD),game)
        var clip=thing(wire(),card,Color("5f6b7a"))
        clip.position=Vector3(-.055,CARD.y*.5-.006,.0008)
    game.add_child(envelope)
    build()
    # The post has one picture: on the card, or on the back of the envelope.
    if post.picture:
        var side=card if card else thing(quad(ENVELOPE),envelope)
        side.material_override.set_shader_parameter("picture",load(post.picture))
        if not card:side.transform=Transform3D(Basis(Vector3.UP,PI),Vector3(0.,0.,-DEEP-.0003))
    for i in 2:halves.append(thing(half(i),game))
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
    for n in [card,envelope]+halves:if n:n.queue_free()
    if player:player.eyes.fov=wide
    leave_mouse()

# In her hands, so the pictures she paints do not have it.
func thing(mesh,into,colour=Color.WHITE):
    var n=MeshInstance3D.new()
    n.mesh=mesh
    n.material_override=game.painter.finish_of(colour)
    n.material_override.set_shader_parameter("glare",game.painter.LAMP)
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    n.layers=game.painter.OWN
    into.add_child(n)
    return n

func quad(size_):
    var q=QuadMesh.new()
    q.size=size_
    return q

# One colour or one for each corner, seen from +Z or from behind.
func shape(tool,points,colours,z=0.,back=false):
    tool.set_normal(Vector3.FORWARD if back else Vector3.BACK)
    for i in points.size()-2:for k in [0,i+1,i+2]:
        tool.set_color(colours[k] if colours is Array else colours)
        tool.add_vertex(Vector3(points[k].x,points[k].y,z))

func line(tool,a,b,wide_,colour,z):
    var side=(b-a).orthogonal().normalized()*wide_*.5
    shape(tool,[a-side,a+side,b+side,b-side],colour,z)

# The slanting stripes of the air mail inside of an edge.
func stripes(tool,a,b,colours,z):
    if not colours:return
    var along=(b-a).normalized()
    var into=along.orthogonal()*-.0042
    var n=int(a.distance_to(b)/.0085)
    var beat=a.distance_to(b)/n
    for i in n:
        var from=a+along*beat*(i+.05)
        shape(tool,[from,from+along*beat*.52,from+along*beat*.9+into,from+along*beat*.38+into],colours[i%2],z)

func made(paint):
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    paint.call(tool)
    return tool.commit()

# The envelope with its flap towards +Z: the back, the pocket glued of three flaps, and the one that opens.
func build():
    var look=AIR if card else PLAIN
    var w=ENVELOPE.x*.5
    var h=ENVELOPE.y*.5
    var seam=look[0]*Color(.8,.78,.76)
    thing(made(func(tool):
        var all=[Vector2(-w,h),Vector2(-w,-h),Vector2(w,-h),Vector2(w,h)]
        shape(tool,all,look[1],-DEEP)
        shape(tool,all,look[0],-DEEP-.0002,true)
        var low=Vector2(0.,h-CUT)
        shape(tool,[low,Vector2(-w,h),Vector2(-w,-h),Vector2(w,-h),Vector2(w,h)],look[0])
        for x in [-w,w]:
            line(tool,Vector2(x,-h),low-Vector2(0.,.012),.0007,seam,.0001)
            line(tool,Vector2(x,h),low,.0006,seam,.0001)
        for e in [[all[0],all[1]],[all[1],all[2]],[all[2],all[3]]]:stripes(tool,e[0],e[1],look[2],.0002)),envelope)
    flap=thing(made(func(tool):
        var tongue=[Vector2(-w,0.),Vector2(-.016,-FLAP+.004),Vector2(-.007,-FLAP),Vector2(.007,-FLAP),Vector2(.016,-FLAP+.004),Vector2(w,0.)]
        shape(tool,tongue,look[0],.0002)
        shape(tool,tongue,look[1],0.,true)
        for i in 5:line(tool,tongue[i],tongue[i+1],.0011,seam,.0003)
        stripes(tool,tongue[5]-Vector2(.008,0.),tongue[0]+Vector2(.008,0.),look[2],.0003)),envelope)
    flap.position=Vector3(0.,h,.0006)

# The upper or the lower half of the sheet, darker towards the fold: there the paper has been pressed.
func half(i):
    var side=1.-i*2.
    return made(func(tool):
        for k in CREASE.size()-1:
            var rows=[CREASE[k],CREASE[k+1]].map(func(r):return [side*(r[0]-HALF.y*.5),SHEET*Color(r[1+i],r[1+i],r[1+i])])
            var x=HALF.x*.5
            var p=[Vector2(-x,rows[0][0]),Vector2(x,rows[0][0]),Vector2(x,rows[1][0]),Vector2(-x,rows[1][0])]
            var c=[rows[0][1],rows[0][1],rows[1][1],rows[1][1]]
            for back in [false,true]:shape(tool,p,c,THIN*(-.5 if back else .5),back))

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

func desk():
    return Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),evening.SHEET+Vector3(0.,.009,0.))

# Something that lies on the desk beside the sheet.
func beside(where):
    return Transform3D(where.basis*desk().basis,evening.SHEET+where.origin)

func seen(place_):
    return player.eyes.global_transform*Transform3D(Basis.IDENTITY,place_)

# Where the post is as it came: on the desk where a sheet lies, then before the eyes.
func lifted():
    return desk().interpolate_with(seen(SEEN),up if step<BACK else 1.)

# The card goes from there to its place on the desk.
func card_at():
    return lifted().interpolate_with(beside(ASIDE),laid)

# The envelope sits a little askew under the clip, slides out to the right and comes before the eyes, sinks while the letter is drawn
# out of it and goes to the desk. The one of the school comes with its picture to her and turns.
func envelope_at():
    var at=lifted()
    if card:at*=Transform3D(Basis(Vector3.BACK,-.05*(1.-off)),Vector3(.002+.19*off,-.002-.02*off,-.004))
    else:at*=Transform3D(Basis(Vector3.UP,-PI*(1.-turned)),Vector3.ZERO)
    at=at.interpolate_with(seen(OPENED+Vector3(0.,-.07*pull,0.)),near) if card else Transform3D(at.basis,at.origin.lerp(seen(OPENED+Vector3(0.,-.07*pull,0.)).origin,near))
    return at.interpolate_with(beside(EMPTY),gone)

# The middle of the letter, folded or open: in the envelope, before the eyes, and when it is read on the desk.
func letter_at():
    var goal=desk().interpolate_with(seen(HELD),up) if step>=BACK else seen(HELD)
    if free_==1.:return goal
    # While the envelope leaves, the letter stays where it was drawn out.
    var out=envelope_at() if gone==0. else seen(OPENED+Vector3(0.,-.07*pull,0.))
    return (out*Transform3D(Basis.IDENTITY,Vector3(0.,.15*pull,-DEEP*.6))).interpolate_with(goal,free_)

func place():
    if card:
        card.global_transform=card_at()
        card.material_override.set_shader_parameter("tint",tone(1.-laid))
    envelope.global_transform=envelope_at()
    var light=tone(1.-gone)*(1. if card else 1.-.35*sin(PI*turned))
    for n in envelope.get_children():n.material_override.set_shader_parameter("tint",light)
    flap.rotation.x=lerpf(lerpf(HINGE[0],HINGE[1],lift),HINGE[2],gone)
    flap.material_override.set_shader_parameter("tint",light*shy(absf(flap.rotation.x)))
    # The fold is across the middle of the open sheet, folded the upper half lies on the lower one.
    var far=Vector3.DOWN*HALF.y*.5
    var at=letter_at().translated_local(-far*(1.-open))
    for i in 2:
        var turn=lerpf(PI-.004,FOLD,open) if i==0 else -FOLD*open
        halves[i].material_override.set_shader_parameter("tint",tone(1.)*(shy(PI-turn) if i==0 else 1.))
        halves[i].global_transform=at*Transform3D(Basis(Vector3.RIGHT,turn),Vector3.ZERO)*Transform3D(Basis.IDENTITY,far*(i*2.-1.))

# A leaf that turns its face up to the lamp on its way would flash white.
func shy(turn):
    return 1.-.4*sin(turn)**2*smoothstep(PI*.6,PI*.45,turn)

func tone(share):
    return Vector3.ONE*lerpf(1.,BRIGHT,up*share)

# Hands go over to this.
func take(what,which=[0,1]):
    for i in which:
        game.moves.grip[i]=what
        game.moves.turn[i]+=1

# The hands go under the paper, but not under the desk: there they wait beside it, this way from it, and slip in when it has risen.
func clear(way):
    return way.normalized()*.115*(1.-smoothstep(.25,.7,up))+Vector3.UP*.06*(1.-smoothstep(0.,.35,up))

# From behind, only the thumbs look out: the left hand has the card, the right one the lower edge of the envelope.
func both(hand):
    if hand==1:
        carry(1)
        return
    var at=lifted() if not card else card_at()
    hands.palm(0,at*Vector3(-.118,-.03,-.02)+clear(-at.basis.x),-at.basis.z,at.basis.x+at.basis.y*.6)

# A lower corner of the envelope.
func carry(hand):
    var at=envelope_at()
    var side=hand*2.-1.
    var b=at.basis if card or turned==1. else lifted().basis
    hands.palm(hand,at.origin+b*Vector3(side*lerpf(.02,.075,near),-.075,-.02)+clear(-b.y),-b.z,b.y+b.x*side*lerpf(.6,-.35,near))

# The fingertips on the tongue of the flap, on the upper edge of the letter and on the half that swings up.
func pinch(hand,point):
    hands.pen(hand,point,player.eyes.global_basis.z,.03)

# On the way between the back of the paper and its front the hand goes round it.
func round_(hand):
    pinch(hand,seen(Vector3(.2,-.17,-.37)).origin)

# Out of its way below, to come back from behind.
func under(hand):
    var b=player.eyes.global_basis
    var side=hand*2.-1.
    hands.palm(hand,seen(Vector3(side*.09,-.25,-.47)).origin,-b.z,b.y-b.x*side*.35)

# The middle of its upper edge: by that it is turned round.
func top(hand):
    pinch(hand,envelope_at().origin+player.eyes.global_basis*Vector3(0.,ENVELOPE.y*.5-.006,.003))

func tongue(hand):
    pinch(hand,flap.to_global(Vector3(.004,-FLAP+.006,.001)))

func edge(hand):
    pinch(hand,halves[1].to_global(Vector3(.03,HALF.y*.5-.006,.002)))

func leaf(hand):
    pinch(hand,halves[0].to_global(Vector3(.055,HALF.y*.5-.006,-.002)))

# The lower corners of the letter.
func sheet(hand):
    var at=letter_at().translated_local(Vector3.UP*HALF.y*.5*(1.-open))
    var side=hand*2.-1.
    hands.palm(hand,at*Vector3(side*.079,-.09,-.018)+clear(at.basis.x*side),-at.basis.z,at.basis.y-at.basis.x*side*.7)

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

# R: the envelope off the card and open, or the read letter back on the desk.
func next():
    if t<LEAST or not step in [CARD_,READ]:return
    game.sound.cue("SheetClose")
    begin(OPENS if step==CARD_ else BACK)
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

# 0..1 within the seconds of a movement.
func part(span):
    return smoothstep(span[0],span[1],t)

# One movement flows into the next: what the hands do while the envelope is opened. Each hand sets out a little before its part.
func unfold(dt):
    off=part(OFF)
    turned=part(TURN)
    laid=part(LAID)
    near=part(NEAR)
    lift=part(LIFT)
    pull=part(PULL)
    free_=part(FREE)
    gone=part(GONE)
    open=part(OPEN)
    # The view leans in to the envelope, follows the letter up and comes to rest.
    player.eyes.rotation.x=-.3-.05*near+.09*pull-.04*open
    player.eyes.fov=CLOSE-3.*(part([NEAR[0],PULL[0]])-free_)
    for at in ([[LAID[1]-.1,carry,0]] if card else [[0.,round_,1],[.35,top,1],[TURN[0]-.15,under,0],[TURN[1]-.2,carry,0]])+[[LIFT[0]-.75,round_,1],[LIFT[0]-.4,tongue,1],[PULL[0]-.4,edge,1],[OPEN[0]-.4,leaf,1],[GONE[1]-.1,sheet,0],[OPEN[1]-.65,round_,1],[OPEN[1]-.38,under,1],[OPEN[1]-.08,sheet,1]]:
        if t>at[0] and t-dt<=at[0]:take(at[1],[at[2]])
    for at in [[LIFT[0],"SheetOpen"],[PULL[0]+.1,"SheetClose"],[OPEN[0]+.1,"SheetOpen"]]:
        if t>=at[0] and t-dt<at[0]:game.sound.cue(at[1])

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
        OPENS:
            unfold(dt)
            if t>=OPEN[1]:begin(READ)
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
    if step!=OPENS:player.eyes.fov=lerpf(wide,CLOSE,up)
    player.sight()
    place()
    fit()
    text.modulate.a=ink
    sign_.modulate.a=ink
    row.visible=step==ANSWER
    # The menu on Esc takes the mouse away again.
    if step==ANSWER and not get_tree().paused:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    mouse_filter=MOUSE_FILTER_STOP if step==ANSWER else MOUSE_FILTER_IGNORE
    hint="R   "+("Отложить письмо" if step==READ else "Отсоединить конверт" if post.clip else "Открыть конверт") if t>=LEAST and step in [CARD_,READ] else ""
