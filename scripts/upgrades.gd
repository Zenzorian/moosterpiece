extends Node
# Upgrade branches and the Tab menu. Each stage has three levels; buying the third opens the next stage.

# Price by stage and level. Level 1 of the hand stage is owned from the start.
const COST=[[0,40,90],[300,500,800],[1500,2500,4000]]
const BRANCHES=[
    {key="wash",name="Мытьё вымени",stages=["Руками","Автомойка, воду меняете сами","Автоматическое устройство"],steps=[
        ["3 смачивания на корову, ведра хватает на 2 коровы","2 смачивания на корову, ведра хватает на 3 коровы","1 смачивание на корову, ведра хватает на 4 коровы"],
        ["Моет за 6 с, ведра хватает на 4 коровы","Моет за 4,5 с, ведра хватает на 6 коров","Моет за 3 с, ведра хватает на 8 коров"],
        ["Своя вода, моет за 2,5 с","Моет за 1,75 с","Моет за 1 с"]]},
    {key="milk",name="Дойка",stages=["Руками","Аппарат, стаканы надеваете сами","Аппарат надевается сам"],steps=[
        ["По одному соску, тянуть мышью вниз","Тянуть не нужно: нажатие доит оба соска пары","Удержание кнопки доит без остановки"],
        ["Доит корову за 16 с","Доит корову за 12 с","Доит корову за 8 с"],
        ["Доит корову за 7 с","Доит корову за 5,5 с","Доит корову за 4 с"]]},
    {key="collect",name="Сбор молока",stages=["Ведро в резервуар","Лоток автосбора","Аппарат сам доит и собирает"],steps=[
        ["Ведро на 10 л","Ведро на 16 л","Ведро на 24 л"],
        ["Лоток на 40 л","Лоток на 60 л","Лоток на 80 л"],
        ["Сам сливает 1 л в секунду","Сам сливает 2 л в секунду","Сам сливает 4 л в секунду"]]},
    {key="swap",name="Смена коровы",stages=["Кнопка","Датчик, корова меняется сама"],steps=[
        ["Корова идёт шагом","Коровы идут в 1,5 раза быстрее","Коровы идут в 2 раза быстрее"],
        ["Отпускает через 3 с","Отпускает через 1,5 с","Отпускает сразу"]]},
]
# Purchases outside the stages: a price for each level, the state at each level and what the next one gives.
const BONUSES=[
    {key="hands",name="Тёплые руки",cost=[150],now=["нет","есть"],text=["Молоко дороже на 10%, корова не переминается"]},
    {key="classic",name="Классика в коровнике",cost=[200],now=["нет","есть"],text=["Молоко дороже на 10%, коровы качают головой"]},
    {key="yields",name="Надой",cost=[150,400],now=["5 л с коровы","8 л с коровы","12 л с коровы"],text=["Корова даёт 8 л","Корова даёт 12 л"]},
]
const BONUS=.1
# Hand stage effects for levels 1..3.
const RUB=[1.,1.5,2.]
# Dips of the cloth per pail of water: two, three and four cows.
const DIPS=[6,6,4]
const PAIL=[10.,16.,24.]
const PACE=[1.,1.5,2.]
const YIELD=[5.,8.,12.]
# Machine effects for stages 2 and 3, levels 1..3: seconds per udder, cows per pail of water, seconds per cow,
# tray litres, litres per second into the tank, seconds before the sensor lets the cow go.
const WASH=[[6.,4.5,3.],[2.5,1.75,1.]]
const WATER=[4,6,8]
const SUCK=[[16.,12.,8.],[7.,5.5,4.]]
const TRAY=[40.,60.,80.]
const FLOW=[1.,2.,4.]
const SENSE=[3.,1.5,0.]

@onready var game=get_parent()
var level={}
var menu:CenterContainer
var title:Label
var rows:GridContainer
var slots:Label

func _ready():
    for b in BRANCHES:level[b.key]=1
    for b in BONUSES:level[b.key]=0
    var ui=CanvasLayer.new()
    add_child(ui)
    menu=CenterContainer.new()
    ui.add_child(menu)
    menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu.theme=Theme.new()
    menu.theme.default_font_size=22
    menu.theme.set_color("font_color","Label",Color("fff9dc"))
    var panel=PanelContainer.new()
    var box=StyleBoxFlat.new()
    box.bg_color=Color("452e24e8")
    box.set_corner_radius_all(10)
    box.set_content_margin_all(26)
    panel.add_theme_stylebox_override("panel",box)
    menu.add_child(panel)
    var list=VBoxContainer.new()
    list.add_theme_constant_override("separation",18)
    panel.add_child(list)
    title=Label.new()
    title.add_theme_font_size_override("font_size",34)
    list.add_child(title)
    slots=Label.new()
    list.add_child(slots)
    rows=GridContainer.new()
    rows.columns=4
    rows.add_theme_constant_override("h_separation",24)
    rows.add_theme_constant_override("v_separation",10)
    list.add_child(rows)
    menu.hide()
    apply()

# Index 0..2 of the hand stage level, which picks the effect.
func hand(key):
    return mini(level[key],3)-1

func price(key):
    var n=level[key]
    for b in BONUSES:if b.key==key:return b.cost[n] if n<b.cost.size() else -1
    for b in BRANCHES:if b.key==key and n<b.stages.size()*3:return COST[n/3][n%3]
    return -1

# Stage 0..2 of a branch and the level 0..2 within it.
func stage(key):
    return (level[key]-1)/3

func step(key):
    return (level[key]-1)%3

# Slots 2..4 open once all hand labour is at level 3.
func slots_open():
    return BRANCHES.all(func(b):return level[b.key]>=3)

# Milking machines stand on slots 2..4, so they wait for the slots.
func locked(key):
    return key=="milk" and level[key]>=3 and not slots_open()

# Every branch has reached its last stage: no hand work is left.
func automatic():
    return BRANCHES.all(func(b):return level[b.key]>(b.stages.size()-1)*3)

func can_buy(key):
    return price(key)>=0 and not locked(key) and game.money>=price(key)

func buy(key):
    if not can_buy(key):return false
    game.money-=price(key)
    level[key]+=1
    apply()
    refresh()
    return true

func bonus():
    return BONUS*(level.hands+level.classic)

func apply():
    game.milking.rub=RUB[hand("wash")]
    game.milking.dips=DIPS[hand("wash")]
    game.milking.enrich(YIELD[level.yields])
    game.milking.grip=hand("milk")
    var m=game.machines
    m.wash=stage("wash")
    m.milk=stage("milk")
    m.collect=stage("collect")
    m.sensor=stage("swap")>0
    m.open=slots_open()
    if m.wash:m.wash_time=WASH[m.wash-1][step("wash")]
    m.water=WATER[step("wash")]
    if m.milk:m.milk_time=SUCK[m.milk-1][step("milk")]
    m.flow=FLOW[step("collect")]
    m.delay=SENSE[step("swap")]
    # The pail stays under the cow once there is a tray: the pipe drains it.
    if m.collect and game.carried==game.milk_pail:game.carry(null)
    game.milking.capacity=[PAIL[hand("collect")],TRAY[step("collect")],TRAY[2]][m.collect]
    for k in range(1,4):game.herd.halt[k]=m.milk>0
    m.build()
    game.herd.pace=PACE[hand("swap")]
    game.herd.warm=level.hands>0
    game.herd.music=level.classic>0

func refresh():
    title.text="Прокачка        Деньги  %d        Tab  закрыть"%game.money
    slots.text="Слоты 2–4 открыты" if slots_open() else "Слоты 2–4 откроются, когда весь ручной труд будет на уровне 3"
    for c in rows.get_children():
        rows.remove_child(c)
        c.queue_free()
    for b in BRANCHES:
        var n=level[b.key]
        var next="Всё куплено" if n>=b.stages.size()*3 else ("Новый этап · "+b.stages[n/3] if n%3==0 else b.steps[n/3][n%3])
        row([b.name,"%s · ур. %d"%[b.stages[(n-1)/3],(n-1)%3+1],next],b.key)
    for b in BONUSES:row([b.name,b.now[level[b.key]],b.text[mini(level[b.key],b.text.size()-1)]],b.key)

func row(texts,key):
    for i in 3:
        var label=Label.new()
        label.text=texts[i]
        if i:
            label.custom_minimum_size.x=[0,280,440][i]
            label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        rows.add_child(label)
    var button=preload("res://scripts/paper_button.gd").new()
    var cost=price(key)
    button.text="Куплено" if cost<0 else ("Нужны слоты 2–4 · %d" if locked(key) else "Купить · %d")%cost
    button.disabled=not can_buy(key)
    button.focus_mode=Control.FOCUS_NONE
    button.pressed.connect(buy.bind(key))
    rows.add_child(button)

func toggle():
    menu.visible=not menu.visible
    game.player.enabled=not menu.visible
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_CAPTURED
    if menu.visible:refresh()

func _input(event):
    if game.scene==null and event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_TAB or menu.visible and event.physical_keycode==KEY_ESCAPE):
        toggle()
        get_viewport().set_input_as_handled()
