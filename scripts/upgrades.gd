extends Node
# The skill tree: what is bought, what it costs and what it changes. scripts/sheet.gd draws it. In the texts {run} is the key of that action.

# key: the name, the price, the skills that have to be bought first and what it gives. A skill without a price is there from the start,
# a stem of the plant begins with it. TRIM are the skills that only make another one better: they sit on side shoots of it, the stages
# of one improvement one behind the other. The order is the number of the cell in art/SkillCells.png, see Source/upgrade_sheet/sheet.js.
# Source/upgrade_sheet/pace.py has the same prices.
const SKILLS={
    hand={name="Одна рука",cost=0,need=[],text="Зажмите кнопку и тяните мышь вниз"},
    pull={name="Тянуть не нужно",cost=60,need=[],text="Нажмите и отпустите: рука сама идёт вниз"},
    quick1={name="Быстрая рука 1",cost=40,need=[],text="Рука движется быстрее"},
    quick2={name="Быстрая рука 2",cost=110,need=["quick1"],text="Рука движется ещё быстрее"},
    both={name="Две руки",cost=120,need=["pull"],text="Одно нажатие ведёт левую руку, потом правую"},
    steady={name="Достаточно держать",cost=150,need=["both"],text="Держите кнопку, руки доят по очереди сами"},
    rhythm1={name="Ритм 1",cost=150,need=["both"],text="Руки сменяют друг друга быстрее"},
    rhythm2={name="Ритм 2",cost=200,need=["rhythm1"],text="Руки сменяют друг друга ещё быстрее"},
    rig={name="Доильный аппарат",cost=260,need=["steady"],text="Наденьте стаканы и качайте: корова пуста за 6 с"},
    pump1={name="Быстрый насос 1",cost=450,need=["rig"],text="С аппаратом корова пуста за 4,5 с"},
    pump2={name="Быстрый насос 2",cost=600,need=["pump1"],text="С аппаратом корова пуста за 3 с"},
    bay2={name="Станок 2",cost=1200,need=["pump2","washer"],text="Моет и доит сам, забирает треть коров"},
    bay3={name="Станок 3",cost=2600,need=["bay2"],text="Забирает ещё треть коров"},
    bay4={name="Станок 4",cost=3600,need=["bay3"],text="Забирает ещё треть коров"},
    cloth={name="Тряпка и ведро",cost=0,need=[],text="3 смачивания на корову, воды хватает на 2 коровы"},
    water4={name="Вода на 4 коровы",cost=40,need=[],text="Ведра для воды хватает на 4 коровы вместо 2"},
    water6={name="Вода на 6 коров",cost=100,need=["water4"],text="Ведра для воды хватает на 6 коров"},
    basin={name="Тряпка моется сама",cost=60,need=[],text="Сухую тряпку рука полощет сама, R больше не нужна"},
    dip2={name="2 смачивания",cost=80,need=["basin"],text="Тряпку смачивают 2 раза на корову, трёт она быстрее"},
    dip1={name="1 смачивание",cost=130,need=["dip2"],text="Одно смачивание на корову, трёт она ещё быстрее"},
    washer={name="Автомойка",cost=200,need=["dip1"],text="Щётка моет вымя за 3 с, воду меняете вы"},
    brush1={name="Быстрая щётка 1",cost=400,need=["washer"],text="Автомойка моет за 2 с"},
    brush2={name="Быстрая щётка 2",cost=600,need=["brush1"],text="Автомойка моет за 1 с"},
    spring={name="Своя вода",cost=900,need=["brush2"],text="Автомойке больше не нужно ведро"},
    pail={name="Ведро 12 л",cost=0,need=[],text="Молоко носят ведром в резервуар"},
    sprint={name="Спринт",cost=40,need=[],text="Бежать, удерживая {run}"},
    pail16={name="Ведро 24 л",cost=110,need=[],text="Ведро для молока на 24 л вместо 12"},
    pail24={name="Ведро 48 л",cost=180,need=["pail16"],text="Ведро для молока на 48 л"},
    pipes={name="Трубы",cost=1200,need=["pail24"],text="Молоко само уходит в резервуар"},
    herd10={name="10 коров",cost=0,need=[],text="За дойку к табурету подходят 10 коров"},
    step15={name="Шаг коров ×1,5",cost=160,need=[],text="Коровы идут в полтора раза быстрее"},
    step2={name="Шаг коров ×2",cost=260,need=["step15"],text="Коровы идут вдвое быстрее, чем вначале"},
    sensor={name="Датчик",cost=450,need=["step2"],text="Подоенная корова уходит сама"},
    herd15={name="15 коров",cost=600,need=[],text="В стаде 15 коров вместо 10, идут они чаще"},
    herd20={name="20 коров",cost=2200,need=["herd15"],text="В стаде 20 коров, идут они ещё чаще"},
    milk5={name="Надой 4 л",cost=0,need=[],text="Корова даёт 4 л молока, а после корма в полдень 6 л"},
    milk8={name="Клевер",cost=240,need=[],text="Корова даёт 6 л вместо 4, а после корма в полдень 8 л"},
    milk12={name="Яблоки с отрубями",cost=850,need=["milk8"],text="Корова даёт 8 л, а после корма в полдень 12 л"},
    warm={name="Тёплые руки",cost=210,need=[],text="Молоко дороже на 10 %, корова не переминается"},
    music={name="Классика в коровнике",cost=320,need=["warm"],text="Молоко дороже на 10 %, коровы качают головой"},
    filter={name="Фильтр",cost=550,need=["music"],text="Молоко дороже на 10 %"},
    cool={name="Охлаждение",cost=1200,need=["filter"],text="Молоко дороже на 10 %"},
    label={name="Своя этикетка",cost=2200,need=["cool"],text="Молоко дороже на 10 %"},
    feeder={name="Кормораздатчик",cost=600,need=["milk12"],text="Каждый полдень сам наполняет кадки кормом"},
}
const TRIM=["pull","quick1","quick2","steady","rhythm1","rhythm2","pump1","pump2","water4","water6","dip2","dip1","brush1","brush2","spring","sprint","pail16","pail24","step15","step2","sensor","milk8","milk12","warm","cool","label"]
# Each of these makes the milk dearer by BONUS.
const CARE=["warm","music","filter","cool","label"]
const BONUS=.1
# How long a movement of a hand takes with a quick hand, the first one is slow on purpose, and the beat of two hands with a rhythm.
const QUICK=[1.5,1.,.67]
const BEAT=[1.,.85,.7]
# The strength of the cloth and the dips for a cow.
const RUB=[1.,1.5,2.]
const DIPS=[3,2,1]
# Cows per pail of water, washed by hand or by the autowasher.
const WATER=[2,4,6]
# Litres. With the yields of feeding.gd a pail holds whole cows, fed or not: only a fed cow of the clover does not fit the first one, nor
# one of the apples that is not fed. So change them together. The keys pail16 to milk12 have the numbers of older saves.
const PAIL=[12.,24.,48.]
const PACE=[1.,1.5,2.]
const HERD=[10,15,20]
# Seconds between two cows by their pace, and how much closer a bigger herd walks, so that its round takes little longer.
const FLOW=[28.,21.,17.5]
const CLOSER=[1.,.77,.56]
# Seconds the autowasher takes for an udder and the player for a cow with the milking machine.
const WASH=[3.,2.,1.]
const PUMP=[6.,4.5,3.]

@onready var game=get_parent()
# 1 for a skill that is bought.
var level={}
# What has to be bought before each skill. One on a stem needs every side shoot of the skill before it, not only those in its need.
var needs={}
var menu:Control

func _ready():
    # The skill on a stem that each one belongs to: a side shoot to the one it grows from, the others to themselves.
    var stem={}
    var start=""
    for key in SKILLS:
        level[key]=0
        if SKILLS[key].cost==0:start=key
        needs[key]=SKILLS[key].need if SKILLS[key].need or key==start else [start]
        stem[key]=stem[needs[key][0]] if key in TRIM else key
    for key in SKILLS:
        if key in TRIM:continue
        var past=needs[key].map(func(k):return stem[k])
        needs[key]=needs[key]+TRIM.filter(func(k):return stem[k] in past and not k in needs[key])
    var ui=CanvasLayer.new()
    add_child(ui)
    menu=preload("res://scripts/sheet.gd").new()
    menu.tree=self
    ui.add_child(menu)
    menu.hide()
    apply()

func has(key):
    return level[key]>0 or SKILLS[key].cost==0

func price(key):
    return -1 if has(key) else SKILLS[key].cost

func open(key):
    return needs[key].all(has) and not waits(key)

# All kinds of care but the first wait until the father has told of them, see read() in story.gd. None of them is on the way to another skill.
func waits(key):
    return CARE.find(key)>game.story.opened

# The cheapest open skill on the way to this one, or "" when nothing is missing.
func missing(key):
    var best=""
    for k in needs[key]:
        if has(k):continue
        var next=k if open(k) else missing(k)
        if next and (not best or price(next)<price(best)):best=next
    return best

func can_buy(key):
    return price(key)>=0 and open(key) and game.money>=price(key)

func buy(key):
    if not can_buy(key):return false
    game.money-=price(key)
    level[key]=1
    var was=game.machines.built
    apply()
    menu.refresh()
    game.sound.cue("Buy")
    # The first two kinds of care are nothing to put up.
    if game.machines.built!=was and not key in CARE.slice(0,2):game.sound.play("Build",game.machines.HOPPER if key in CARE else game.herd.station)
    return true

# How many of these skills are bought: the stage of an improvement.
func count(keys):
    return keys.reduce(func(n,k):return n+level[k],0)

# Nothing is left to do by hand.
func automatic():
    return ["bay4","spring","pipes","sensor"].all(has)

func bonus():
    return BONUS*count(CARE)

func apply():
    var milking=game.milking
    var herd=game.herd
    var m=game.machines
    milking.pulled=not has("pull")
    milking.both=has("both")
    milking.steady=has("steady")
    var quick=count(["quick1","quick2"])
    milking.brisk=(1.-quick/7. if milking.both else QUICK[quick])*BEAT[count(["rhythm1","rhythm2"])]
    var dips=count(["dip2","dip1"])
    milking.rub=RUB[dips]
    m.water=WATER[count(["water4","water6"])]
    milking.dips=DIPS[dips]*m.water
    game.feeding.kind=count(game.feeding.SKILLS)
    game.feeding.feeder=has("feeder")
    milking.enrich(game.feeding.litres())
    milking.capacity=PAIL[count(["pail16","pail24"])]
    game.player.sprint=has("sprint")
    m.basin=has("basin")
    m.wash=has("washer")
    m.spring=has("spring")
    m.sensor=has("sensor")
    m.care=CARE.map(has)
    m.bays=count(["bay2","bay3","bay4"])
    m.wash_time=WASH[count(["brush1","brush2"])]
    m.rig=has("rig")
    m.rig_time=PUMP[count(["pump1","pump2"])]
    # The pipes take the milk pail away with what is in it, machines.gd pays for that. What the player does with it comes to its end first.
    if has("pipes") and not m.pipes:
        if game.milk_pail in [game.carried,game.moves.bucket]:game.moves.finish()
        if game.carried==game.milk_pail:game.carry(null)
        m.pipes=true
        herd.tray=0.
        herd.tray_moved.emit(0.)
        game.milk_pail.hide()
        game.milk_pail.get_node("Solid/Box").set_deferred("disabled",true)
    # Three machines take all cows, none stops at the stool any more, nor when it is put away.
    for k in 4:herd.halt[k]=k<=m.bays and (k or m.bays<3 and not game.retired)
    m.build()
    var step=count(["step15","step2"])
    herd.pace=PACE[step]
    var many=count(["herd15","herd20"])
    herd.gap=FLOW[step]*CLOSER[many]
    herd.warm=has("warm")
    herd.music=has("music")
    herd.grow(HERD[many])

# The first time there is money for something: the player has to learn where to spend it, see lesson.gd and the sheet beside the money.
func calls():
    return not game.learned.has("skills") and level.values().max()==0 and level.keys().any(can_buy)

func toggle():
    menu.visible=not menu.visible
    game.learned.skills=1.
    game.player.enabled=not menu.visible
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_CAPTURED
    if menu.visible:menu.refresh()
    game.sound.cue("SheetOpen" if menu.visible else "SheetClose")

func _input(event):
    if game.scene:return
    var away=event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE
    # On the open sheet the left button chooses the cells, whatever else it does.
    var click=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
    if menu.visible and away or event.is_action_pressed("skills") and not (menu.visible and click):
        toggle()
        get_viewport().set_input_as_handled()
