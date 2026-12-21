extends Node
# Upgrade branches and the Tab menu. Each stage has three levels; buying the third opens the next stage.

# Price by stage and level. Level 1 of the hand stage is owned from the start.
const COST=[[0,40,90],[300,500,800],[1500,2500,4000]]
const BRANCHES=[
    {key="wash",name="Мытьё вымени",stages=["Руками","Автомойка, воду меняете сами","Автоматическое устройство"],hand=["Тряпка и ведро","Грязь сходит в 1,5 раза быстрее","Грязь сходит в 2 раза быстрее"]},
    {key="milk",name="Дойка",stages=["Руками","Аппарат, стаканы надеваете сами","Аппарат надевается сам"],hand=["По одному соску за движение","Движение доит оба соска пары","Удержание кнопки доит без движения"]},
    {key="collect",name="Сбор молока",stages=["Ведро в резервуар","Лоток автосбора","Аппарат сам доит и собирает"],hand=["Ведро на 12 л","Ведро на 16 л","Ведро на 24 л"]},
    {key="swap",name="Смена коровы",stages=["Кнопка","Датчик, корова меняется сама"],hand=["Корова идёт шагом","Коровы идут в 1,5 раза быстрее","Коровы идут в 2 раза быстрее"]},
]
const BONUSES=[
    {key="hands",name="Тёплые руки",cost=150,text="+10% к цене молока · корова не переминается"},
    {key="classic",name="Классика в коровнике",cost=200,text="+10% к цене молока · коровы качают головой"},
]
const BONUS=.1
# Hand stage effects for levels 1..3.
const RUB=[1.,1.5,2.]
const PAIL=[12.,16.,24.]
const PACE=[1.,1.5,2.]
# Machines (stages 2 and 3) are listed but closed until plan stage 4 gives them effects.
const OPEN=1

@onready var game=get_parent()
var level={}
var menu:CenterContainer
var title:Label
var rows:GridContainer

func _ready():
    for b in BRANCHES:level[b.key]=1
    for b in BONUSES:level[b.key]=0
    var ui=CanvasLayer.new()
    add_child(ui)
    menu=CenterContainer.new()
    ui.add_child(menu)
    menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu.theme=Theme.new()
    menu.theme.default_font_size=18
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
    title.add_theme_font_size_override("font_size",22)
    list.add_child(title)
    rows=GridContainer.new()
    rows.columns=4
    rows.add_theme_constant_override("h_separation",28)
    rows.add_theme_constant_override("v_separation",10)
    list.add_child(rows)
    menu.hide()
    apply()

# Index 0..2 of the hand stage level, which picks the effect.
func hand(key):
    return mini(level[key],3)-1

func price(key):
    var n=level[key]
    for b in BONUSES:if b.key==key:return b.cost if n==0 else -1
    for b in BRANCHES:if b.key==key and n<b.stages.size()*3:return COST[n/3][n%3]
    return -1

func can_buy(key):
    return price(key)>=0 and level[key]/3<OPEN and game.money>=price(key)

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
    game.milking.grip=hand("milk")
    game.milking.capacity=PAIL[hand("collect")]
    game.herd.pace=PACE[hand("swap")]
    game.herd.warm=level.hands>0
    game.herd.music=level.classic>0

func refresh():
    title.text="Прокачка        Деньги  %d        Tab  закрыть"%game.money
    for c in rows.get_children():
        rows.remove_child(c)
        c.queue_free()
    for b in BRANCHES:
        var n=level[b.key]
        var next="Всё куплено" if n>=b.stages.size()*3 else (b.hand[n] if n<3 else "Новый этап · "+b.stages[n/3] if n%3==0 else "%s · ур. %d"%[b.stages[n/3],n%3+1])
        row([b.name,"%s · ур. %d"%[b.stages[(n-1)/3],(n-1)%3+1],next],b.key)
    for b in BONUSES:row([b.name,"есть" if level[b.key] else "нет",b.text],b.key)

func row(texts,key):
    for t in texts:
        var label=Label.new()
        label.text=t
        rows.add_child(label)
    var button=Button.new()
    var cost=price(key)
    button.text="Куплено" if cost<0 else ("Скоро · %d" if level[key]/3>=OPEN else "Купить · %d")%cost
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
    if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_TAB or menu.visible and event.physical_keycode==KEY_ESCAPE):
        toggle()
        get_viewport().set_input_as_handled()
