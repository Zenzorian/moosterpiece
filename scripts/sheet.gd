extends Control
# The upgrade screen: a climbing plant on a sheet of paper, a cell for every skill. The plant is painted in Source/upgrade_sheet,
# here are its texts, prices and the note about the chosen skill. All places are for a sheet of 1600 by 900.
const PAGE=Vector2(1600.,900.)
# Where the cells are and on which side the price is (d under, u over, l and r). The same places as in Source/upgrade_sheet/sheet.js.
const CELLS={hand=[545,605,"u"],pull=[440,650,"l"],quick1=[440,572,"u"],quick2=[345,556,"u"],both=[425,445,"u"],steady=[442,338,"u"],rhythm1=[514,394,"d"],rhythm2=[548,306,"u"],
    rig=[310,360,"u"],pump1=[225,408,"d"],pump2=[135,440,"d"],bay2=[190,300,"l"],bay3=[106,214,"d"],bay4=[268,190,"d"],
    cloth=[505,712,"u"],water4=[505,800,"d"],water6=[418,800,"d"],basin=[300,718,"u"],dip2=[330,800,"d"],dip1=[240,800,"d"],washer=[195,690,"d"],brush1=[110,738,"d"],brush2=[84,632,"r"],spring=[172,562,"r"],
    pail=[660,640,"r"],sprint=[592,525,"u"],pail16=[728,535,"d"],pail24=[725,435,"u"],pipes=[632,300,"r"],
    herd10=[775,770,"r"],step15=[880,745,"d"],step2=[1000,704,"r"],sensor=[1075,630,"u"],herd15=[965,785,"d"],herd20=[1130,765,"d"],
    milk5=[775,640,"r"],milk8=[830,530,"d"],milk12=[815,425,"u"],warm=[868,656,"r"],music=[960,500,"r"],filter=[1085,400,"r"],cool=[1150,298,"d"],label=[1060,245,"d"]}
const TITLES=[["Дойка",400,222,"bf3a50"],["Мытьё",76,852,"2560a8"],["Сбор",690,240,"b8740c"],["Молоко",880,330,"5f42a8"],["Стадо",1112,690,"b0351c"]]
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
# Seconds a bought skill takes to bloom.
const BLOOM=1.8
const BUTTON=Rect2(1290.,290.,258.,64.)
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
const Bindings=preload("res://scripts/bindings.gd")
var tab=preload("res://scripts/key.gd").new()
# Pixels of the screen for one of the page, and where its corner is.
var k=1.
var corner=Vector2.ZERO

func _ready():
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
    button.focus_mode=FOCUS_NONE
    button.pressed.connect(func():tree.buy(chosen))
    for n in [button,tab]:add_child(n)
    for s in [resized,visibility_changed]:s.connect(place)
    place()

func place():
    k=minf(size.x/PAGE.x,size.y/PAGE.y)
    corner=(size-PAGE*k)*.5
    sheet.position=corner
    sheet.size=PAGE*k
    button.add_theme_font_size_override("font_size",roundi(30.*k))
    button.position=corner+BUTTON.position*k
    button.size=BUTTON.size*k
    # The left button is busy with the cells.
    var way=Bindings.key("skills")
    tab.draw_key("Esc" if way=="ЛКМ" else way,.84*k)
    tab.position=corner+Vector2(1196.-wide("Закрыть",24.),129.)*k-Vector2(tab.size.x,tab.size.y*.5)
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
    queue_redraw()

func choose(key):
    chosen=key
    refresh()

# The cell under a point of the screen, or "".
func under(at):
    var p=(at-corner)/k
    for key in CELLS:if cell(key).distance_to(p)<radius(key)+6.:return key
    return ""

func _gui_input(event):
    if event is InputEventMouseMotion:mouse_default_cursor_shape=CURSOR_POINTING_HAND if under(event.position) else CURSOR_ARROW
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and under(event.position):choose(under(event.position))

func number(n):
    var s=str(n)
    return s if n<10000 else s.left(-3)+" "+s.right(3)

func wide(s,z):
    return get_theme_default_font().get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(z*k)).x/k

# halo keeps a line that runs behind the text off the letters.
func write(s,at,z,color=INK,halo=0.):
    if halo:draw_string_outline(get_theme_default_font(),corner+at*k,s,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(z*k),roundi(halo*k),PAPER)
    draw_string(get_theme_default_font(),corner+at*k,s,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(z*k),color)

# A coin and a number, returns its width. side moves it left by a share of the width.
func price(n,at,z,side=0.,halo=0.):
    var d=z*.8
    var all=d+5.+wide(number(n),z)
    at.x-=all*side
    if halo:draw_circle(corner+(at+Vector2(d*.5,-z*.34))*k,(d*.42+halo*.5)*k,PAPER,true,-1.,true)
    draw_texture_rect(COIN,Rect2(corner+(at+Vector2(0.,-z*.34-d*.5))*k,Vector2(d,d)*k),false)
    write(number(n),at+Vector2(d+5.,0.),z,INK,halo)
    return all

func _draw():
    if not tree or states.is_empty():return
    write("Мастерство",Vector2(84.,106.),64.)
    price(money,Vector2(1204.,102.),46.,1.)
    write("Закрыть",Vector2(1204.-wide("Закрыть",24.),136.),24.,Color(INK,.7))
    for t in TITLES:write(t[0],Vector2(t[1],t[2]),42.,Color(t[3]))
    for i in 4:write(LEGEND[i],Vector2(1336.,477.+i*50.),27.)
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
            draw_colored_polygon(PackedVector2Array([from,from.lerp(to,.35)+side,to,from.lerp(to,.35)-side].map(func(p):return corner+p*k)),GOLD)
    if key in ["herd15","herd20"]:write(key.right(2),c+Vector2(r+4.,r*.7+9.),25.,Color(INK,.5 if st==CLOSED else 1.))
    var way={d=Vector2.DOWN,u=Vector2.UP,l=Vector2.LEFT,r=Vector2.RIGHT}[CELLS[key][2]]
    if key==chosen:
        for ring in 2:
            var line=PackedVector2Array()
            for i in 42:
                var a=-1.9+ring*.7+i/41.*6.9
                line.append(corner+(c-way*6.+Vector2.from_angle(a)*(r+18.+ring*4.+i*.1+1.6*sin(a*2.+ring*2.)))*k)
            draw_polyline(line,Color(RED,.8),2.6*k,true)
    if st in [BOUGHT,CLOSED]:return
    var n=tree.price(key)
    var all=27.*.8+5.+wide(number(n),27.)
    price(n,c+way*r+{d=Vector2(-all*.5,32.),u=Vector2(-all*.5,-20.),l=Vector2(-19.-all,9.),r=Vector2(19.,9.)}[CELLS[key][2]],27.,0.,8.)

# What the chosen skill gives, its price and what is left after it.
func note():
    var skill=tree.SKILLS[chosen]
    var n=tree.price(chosen)
    write(skill.name,NOTE.position,minf(42.,42.*NOTE.size.x/wide(skill.name,42.)))
    draw_multiline_string(get_theme_default_font(),corner+(NOTE.position+Vector2(0.,34.))*k,skill.text.format({run=Bindings.key("run")}),HORIZONTAL_ALIGNMENT_LEFT,NOTE.size.x*k,roundi(TEXT*k),-1,INK)
    var low=NOTE.position+Vector2(0.,NOTE.size.y)
    var need=tree.missing(chosen)
    if need:
        var s="Сначала: "+tree.SKILLS[need].name
        write(s,low+Vector2(0.,-35.),minf(23.,23.*NOTE.size.x/wide(s,23.)),RED)
    if n<0:return
    price(n,low,40.)
    if not need:
        var left=money-n
        var s="останется "+number(left) if left>=0 else "не хватает "+number(-left)
        write(s,low+Vector2(NOTE.size.x-wide(s,23.),-3.),23.,INK if left>=0 else RED)
