extends Control
# The upgrade screen: a climbing plant on a sheet of paper, a cell for every skill. The plant is painted in Source/upgrade_sheet,
# here are its texts, prices and the note about the chosen skill. All places are for a sheet of 1600 by 900.
const PAGE=Vector2(1600.,900.)
# The canvas of project.godot is 1440 by 810.
const K=.9
# Where the cells are and on which side the price is (d under, u over, l and r). The same places as in Source/upgrade_sheet/sheet.js.
const CELLS={hand=[545,605,"u"],pull=[440,650,"l"],quick1=[440,572,"u"],quick2=[345,556,"u"],both=[425,445,"u"],steady=[442,338,"u"],rhythm1=[514,394,"d"],rhythm2=[548,306,"u"],
    rig=[310,360,"u"],pump1=[225,408,"d"],pump2=[135,440,"d"],bay2=[190,300,"l"],bay3=[106,214,"d"],bay4=[268,190,"d"],
    cloth=[505,712,"u"],water4=[505,800,"d"],water6=[418,800,"d"],basin=[300,718,"u"],dip2=[330,800,"d"],dip1=[240,800,"d"],washer=[195,690,"d"],brush1=[110,738,"d"],brush2=[84,632,"r"],spring=[172,562,"r"],
    pail=[660,640,"r"],sprint=[592,525,"u"],pail16=[728,535,"d"],pail24=[725,435,"u"],pipes=[632,300,"r"],
    herd10=[775,770,"r"],step15=[880,745,"d"],step2=[1000,704,"r"],sensor=[1075,630,"u"],herd15=[965,785,"d"],herd20=[1130,765,"d"],
    milk5=[775,640,"r"],milk8=[830,530,"d"],milk12=[815,425,"u"],warm=[868,656,"r"],music=[960,500,"r"],filter=[1085,400,"r"],cool=[1150,298,"d"],label=[1060,245,"d"],feeder=[1160,505,"d"]}
# The text, its place, how wide it may be and the colour.
const TITLES=[["Дойка",400,222,145.,"bf3a50"],["Мытьё",76,852,120.,"2560a8"],["Сбор",690,240,260.,"b8740c"],["Молоко",880,330,170.,"5f42a8"],["Стадо",1112,690,116.,"b0351c"]]
const LEGEND=["куплено","можно купить","не хватает монет","ещё закрыто"]
enum {BOUGHT,OPEN,DEAR,CLOSED}
const INK=Color("452e24")
const RED=Color("a83323")
const PAPER=Color("faf5e9")
const GOLD=Color("f0a818")
# The note at the right.
const NOTE=Rect2(1288.,112.,268.,158.)
# Size of its text.
const TEXT=26.
# The height for it, and for what a skill waits for.
const LINES=92.
const WAIT=56.
# Seconds a bought skill takes to bloom.
const BLOOM=1.8
const BUTTON=Rect2(1290.,290.,258.,64.)
const SLIP=Rect2(1262.,700.,314.,130.)
const COIN=preload("res://art/SkillCoin.png")

var tree
var chosen=""
# The state of every cell now and before its last change, 0 is the root, and how far the change has come.
var states=PackedInt32Array()
var before=PackedInt32Array()
var bloom=PackedFloat32Array()
var money=-1
var paint=ShaderMaterial.new()
var sheet=ColorRect.new()
var button=preload("res://scripts/paper_button.gd").new()
# What the chosen skill made the painter remember when it was bought, see MEMORY in story.gd.
var memory=preload("res://scripts/paper_button.gd").new()
const Bindings=preload("res://scripts/bindings.gd")
var tab=preload("res://scripts/key.gd").new()
# Where the corner of the page is on the canvas.
var corner=Vector2.ZERO

func _ready():
    # The painted cells stay where they are in every language.
    layout_direction=LAYOUT_DIRECTION_LTR
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    var table=ColorRect.new()
    table.color=Color("3a2018")
    for n in [table,sheet]:
        n.show_behind_parent=true
        n.mouse_filter=MOUSE_FILTER_IGNORE
        add_child(n)
    table.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    paint.shader=preload("res://shaders/sheet.gdshader")
    var art=["bought","open","dear","closed"]
    for i in 4:paint.set_shader_parameter(art[i],load("res://art/SkillSheet%d.webp"%i))
    for map in ["cells","arrival"]:paint.set_shader_parameter(map,preload("res://art/SkillCells.png"))
    sheet.material=paint
    sheet.size=PAGE
    sheet.scale=Vector2.ONE*K
    button.focus_mode=FOCUS_NONE
    button.pressed.connect(func():tree.buy(chosen))
    button.add_theme_font_size_override("font_size",30)
    button.position=BUTTON.position
    button.size=BUTTON.size
    memory.focus_mode=FOCUS_NONE
    memory.mouse_filter=MOUSE_FILTER_IGNORE
    memory.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    memory.position=SLIP.position
    memory.custom_minimum_size.x=SLIP.size.x
    for n in [button,memory,tab]:sheet.add_child(n)
    for s in [resized,visibility_changed]:s.connect(place)
    place()

func place():
    corner=(size-PAGE*K)*.5
    sheet.position=corner
    # The left button is busy with the cells.
    var way=Bindings.key("skills")
    tab.draw_key("Esc" if way=="ЛКМ" else way,.84)
    tab.position=Vector2(1196.-wide("Закрыть",24.)-tab.size.x,129.-tab.size.y*.5)
    queue_redraw()

func state(key):
    if tree.has(key):return BOUGHT
    if tree.can_buy(key):return OPEN
    return DEAR if tree.open(key) else CLOSED

func radius(key):
    return 28. if key in tree.TRIM else 36.

func cell(key):
    return Vector2(CELLS[key][0],CELLS[key][1])

# The machines go on earning while the sheet is open.
func _process(dt):
    if not visible:return
    if money!=tree.game.money:refresh()
    for i in bloom.size():bloom[i]=minf(bloom[i]+dt/BLOOM,1.)
    paint.set_shader_parameter("bloom",bloom)

func refresh():
    money=tree.game.money
    var now=PackedInt32Array([BOUGHT])
    for key in tree.SKILLS:now.append(state(key))
    # The first thing to look at is the cheapest one that can be bought.
    if not chosen:
        for key in tree.SKILLS:if tree.open(key) and tree.price(key)>=0 and (not chosen or tree.price(key)<tree.price(chosen)):chosen=key
        # Everything is bought, or waits for a letter.
        if not chosen:chosen=tree.SKILLS.keys()[0]
    if not states:
        before=now
        bloom.resize(now.size())
        bloom.fill(1.)
    for i in states.size():
        if now[i]!=states[i]:
            before[i]=states[i]
            bloom[i]=0.
    states=now
    paint.set_shader_parameter("before",before)
    paint.set_shader_parameter("state",states)
    paint.set_shader_parameter("bloom",bloom)
    button.text="Купить" if tree.price(chosen)>=0 else "Куплено" if tree.SKILLS[chosen].cost else "Уже есть"
    button.disabled=not tree.can_buy(chosen)
    var says_=tree.game.story.MEMORY.get(chosen,"") if tree.price(chosen)<0 else ""
    memory.visible=says_!=""
    memory.text=says_
    if says_:memory.add_theme_font_size_override("font_size",small(tr(says_),SLIP.size.y-20.,SLIP.size.x-52.,28))
    memory.size=SLIP.size
    queue_redraw()

func choose(key):
    chosen=key
    refresh()

# The cell under a point of the screen, or "".
func under(at):
    var p=(at-corner)/K
    for key in CELLS:if cell(key).distance_to(p)<radius(key)+6.:return key
    return ""

func _gui_input(event):
    if event is InputEventMouseMotion:mouse_default_cursor_shape=CURSOR_POINTING_HAND if under(event.position) else CURSOR_ARROW
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and under(event.position):
        choose(under(event.position))
        tree.game.sound.cue("Denied" if tree.price(chosen)>=0 and not tree.can_buy(chosen) else "Press")

func number(n):
    var s=str(n)
    # Arabic would change the places of two parts with a common space between them.
    return s if n<10000 else s.left(-3)+"\u00a0"+s.right(3)

# This and write() translate a whole phrase themselves, one with a number in it comes translated.
func wide(s,z):
    return get_theme_default_font().get_string_size(tr(s),HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(z)).x

# The size at which a text is no wider than its room, z at most.
func fitted(s,z,room):
    return minf(z,z*room/wide(s,z))

# halo keeps a line that runs behind the text off the letters.
func write(s,at,z,color=INK,halo=0.):
    s=tr(s)
    if halo:draw_string_outline(get_theme_default_font(),at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(z),roundi(halo),PAPER)
    draw_string(get_theme_default_font(),at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(z),color)

# A coin and a number, returns its width. side moves it left by a share of the width.
func price(n,at,z,side=0.,halo=0.):
    var d=z*.8
    var all=d+5.+wide(number(n),z)
    at.x-=all*side
    if halo:draw_circle(at+Vector2(d*.5,-z*.34),d*.42+halo*.5,PAPER,true,-1.,true)
    draw_texture_rect(COIN,Rect2(at+Vector2(0.,-z*.34-d*.5),Vector2(d,d)),false)
    write(number(n),at+Vector2(d+5.,0.),z,INK,halo)
    return all

func _draw():
    if not tree or states.is_empty():return
    draw_set_transform(corner,0.,Vector2.ONE*K)
    write("Мастерство",Vector2(84.,106.),fitted("Мастерство",64.,330.))
    price(money,Vector2(1204.,102.),46.,1.)
    write("Закрыть",Vector2(1204.-wide("Закрыть",24.),136.),24.,Color(INK,.7))
    for t in TITLES:write(t[0],Vector2(t[1],t[2]),fitted(t[0],42.,t[3]),Color(t[4]))
    for i in 4:write(LEGEND[i],Vector2(1336.,477.+i*50.),fitted(LEGEND[i],27.,225.))
    for key in CELLS:tag(key)
    note()

# The rays of a cell that can be bought, its price, and the red ring round the chosen one.
func tag(key):
    var c=cell(key)
    var r=radius(key)
    var st=state(key)
    if st==OPEN:
        for i in 9:
            var ray=Vector2.from_angle(-2.75+i*.29)
            var from=c+ray*(r+7.)
            var to=c+ray*(r+(13. if i%2 else 18.))
            var side=ray.orthogonal()*2.2
            draw_colored_polygon(PackedVector2Array([from,from.lerp(to,.35)+side,to,from.lerp(to,.35)-side]),GOLD)
    if key in ["herd15","herd20"]:write(key.right(2),c+Vector2(r+4.,r*.7+9.),25.,Color(INK,.5 if st==CLOSED else 1.))
    var way={d=Vector2.DOWN,u=Vector2.UP,l=Vector2.LEFT,r=Vector2.RIGHT}[CELLS[key][2]]
    if key==chosen:
        for ring in 2:
            var line=PackedVector2Array()
            for i in 42:
                var a=-1.9+ring*.7+i/41.*6.9
                line.append(c-way*6.+Vector2.from_angle(a)*(r+18.+ring*4.+i*.1+1.6*sin(a*2.+ring*2.)))
            draw_polyline(line,Color(RED,.8),2.6,true)
    if st in [BOUGHT,CLOSED]:return
    var n=tree.price(key)
    var all=27.*.8+5.+wide(number(n),27.)
    price(n,c+way*r+{d=Vector2(-all*.5,32.),u=Vector2(-all*.5,-20.),l=Vector2(-19.-all,9.),r=Vector2(19.,9.)}[CELLS[key][2]],27.,0.,8.)

func says(key):
    return tr(tree.SKILLS[key].text).format({run=tr(Bindings.key("run"))})

# The size at which the text of a skill ends above what has to be bought first, or another one fits its place.
func small(text,lines=LINES,room=NOTE.size.x,z=roundi(TEXT)):
    while get_theme_default_font().get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,room,z).y>lines:z-=1
    return z

# A skill that comes with a letter: what it waits for, or that it will not come any more.
func waiting(key):
    if tree.price(key)<0 or not tree.waits(key):return ""
    # What he has told, what he will tell of the last answer and the answers that are still to come.
    var story=tree.game.story
    var most=story.opened+int(story.answers.slice(-1)==["cows"])+4-story.answers.size()
    return "Расскажет отец, если сходит на конференцию" if story.letters<5 and tree.CARE.find(key)<=most else "На конференцию отец больше не попадёт"

# What the chosen skill gives, its price and what is left after it.
func note():
    var skill=tree.SKILLS[chosen]
    var n=tree.price(chosen)
    # Arabic begins at the right edge of the note.
    var right=TextServerManager.get_primary_interface().is_locale_right_to_left(TranslationServer.get_locale())
    var side=func(s,z):return Vector2(NOTE.size.x-wide(s,z) if right else 0.,0.)
    var name_size=fitted(skill.name,42.,NOTE.size.x)
    write(skill.name,NOTE.position+side.call(skill.name,name_size),name_size)
    var text=says(chosen)
    var side_=HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
    var wait=waiting(chosen)
    draw_multiline_string(get_theme_default_font(),NOTE.position+Vector2(0.,34.),text,side_,NOTE.size.x,small(text,LINES-(WAIT-20. if wait else 0.)),-1,INK)
    var low=NOTE.position+Vector2(0.,NOTE.size.y)
    var need=tree.missing(chosen)
    if wait:
        var z=small(tr(wait),WAIT,NOTE.size.x,23)
        draw_multiline_string(get_theme_default_font(),low+Vector2(0.,-70.),tr(wait),side_,NOTE.size.x,z,-1,RED)
    elif need:
        var s=tr("Сначала: %s")%tr(tree.SKILLS[need].name)
        var z=fitted(s,23.,NOTE.size.x)
        write(s,low+Vector2(0.,-35.)+side.call(s,z),z,RED)
    if n<0:return
    # Away from the red line above, the button leaves room for it.
    low.y+=5.
    var room=NOTE.size.x-price(n,low,40.)-14.
    if not need and not wait:
        var left=money-n
        var s=tr("останется %s")%number(left) if left>=0 else tr("не хватает %s")%number(-left)
        var z=fitted(s,23.,room)
        write(s,low+Vector2(NOTE.size.x-wide(s,z),-3.),z,INK if left>=0 else RED)
