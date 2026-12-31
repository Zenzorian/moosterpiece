extends Node
# The story over the farm: the letters of the father and her answers, the hidden number all her choices add up to, and what the old
# painter says between the days. SCENARIO.md has the texts, letter.gd and evening.gd show them.

# The evenings with a letter. A summer that began before there were letters gets one every evening until it has caught up.
const DAYS=[1,3,5,7,9]
const FIRST="Дочка, как договорились, пишу. Последний рейс, а волнуюсь, как в первый. В Роттердаме пускают на берег один раз, а там и выставка картин, и съезд по коровам. Скажи, куда сходить, расскажу всё как есть. Как ты там одна? Как Зорька?"
# What he tells of his first, second, third and fourth time at a place, whichever letters they fall into: each brings the next thing.
const TOLD={
    cows=["Сидел с фермерами. Один голландец клянётся, что коровы любят Гайдна и доятся лучше. Все смеялись, а он вынул тетрадку с цифрами. Поставь им радио, хуже не будет.",
        "Показывали молоко через марлю и через новый фильтр, рядом, в двух стаканах. Я на вид не отличил, а на вкус отличил. Чертёж на обороте, прости за пятно.",
        "Молоко, говорят, надо охлаждать сразу, тогда его берут и в городе. Ты писала про новый аппарат, так это как раз к нему. Половины я не понял, но всё записал.",
        "Хорошее молоко, оказывается, подписывают. Нарисуй на этикетке нашу яблоню, ты же умеешь. Мама гордилась бы тобой."],
    show=["Видел море во всю стену. Я на это море смотрю двадцать лет и такого цвета не замечал. Спросил у сторожа, что за краска. Записал тебе: кобальт. Нашёл тюбик, посылаю.",
        "Там был один подсолнух, старый, голову повесил. Народу перед ним стояло больше, чем перед королём. Вспомнил наши у забора. Жёлтую посылаю, две штуки, вторая помялась.",
        "Один художник всю жизнь писал свой сарай. Сарай как сарай, а я простоял час и опоздал на вахту. Посылаю красную. Наш ведь тоже был красный?",
        "Мне объяснили: чтобы написать человека, надо много белил. Напиши маму. У меня карточка размокла, а ты помнишь. Она гордилась бы тобой."]}
# The third time at the cows without a milking machine on the farm.
const HANDS="Молоко, говорят, надо охлаждать сразу, тогда его берут и в городе. Половины я не понял, но всё записал."
# The last letter speaks of the mother on every way.
const MOTHER="Мама гордилась бы тобой."
# Under that, on the same sheet.
const THEN=["Теперь стоим в Гданьске, чинят винт. Опять то же самое: картины и коровы, через улицу друг от друга. Выбирай. Крышу в коровнике починила?",
    "Дошли до Марселя, жара. Картины и коровы опять на одной улице, я уже и не удивляюсь. Куда идти? Как Рябина? Видишь, запомнил.",
    "Стоим в Лиссабоне, красим борт. Я весь в краске, прямо как ты. Спрашиваю в последний раз: на картины или к коровам?",
    "Всё, отплавал. Еду домой, теперь насовсем. Буду к концу лета. Калитку не перекрашивай, а то не узнаю."]
const REPLIES={show="Сходи на выставку",cows="Сходи на конференцию"}
# The card of each letter. The last one names no town: a lighthouse.
const PORTS=["Rotterdam","Gdansk","Marseille","Lisboa","Lighthouse"]
# What the old painter says after a letter, by its number: the second one sends the girl to the barn.
const AFTER={0:"Рябина. Он всегда путал.",1:"Мамин фартук так и висел в коровнике, на гвозде."}
# The letter from the art school comes on an evening of its own after the fourth letter, a sheet folded across in a plain envelope.
const SCHOOL="Здравствуйте. Мы посмотрели рисунки, которые вы прислали весной. Коровы у вас живые, а людей нет совсем. Этому мы научим.\nЗанятия начинаются в сентябре. Место держим за вами до конца лета. Напишите, приедете ли вы."
const SIGNED="Художественная школа"
const LATER={"farm":"Убрать в ящик","self":"Ответить"}
const EIGHTH=8
# One of these stands under "День N", each only once: the first whose time has come, see ripe().
const VOICE={
    rowan="Рябина умерла весной, отец только ушёл в рейс. Я ему не написала. А сюда вернула.",
    roof="Крыша протекла там же, где в прошлые дожди.",
    mug="Мамину кружку я оставила на скамье. Пусть стоит.",
    brief="Отец писал коротко. Я перечитывала долго.",
    floor="Он написал «еду». Я три раза вымыла пол.",
    ache="Раньше за день болели руки. Теперь болело что-то другое.",
    radio="Радио в коровнике у нас не было. Это у меня в мастерской играет.",
    morning="Начну с утра. Утро я помню лучше всего.",
    first="Раньше всех вставала мама. В то лето первой вставала я.",
    ten="Коров было десять. Может, девять. Пусть будет десять.",
    people="Людей я так и не научилась писать. Руки ещё выходят, а дальше бросаю.",
    gate="Мама не любила, когда хлопают калиткой. Я и теперь придерживаю.",
    sunflowers="Подсолнухи отцветали до дождей, яблоки поспевали после. Мне всё равно, пусть будут вместе.",
    road="За оградой была дорога. Весной по ней уехал отец. Что там дальше, я не помню.",
    silence="Тишина была не такая. Её я не умею.",
    tea="Сегодня писала до темноты и забыла про чай."}
# What a bought skill makes her remember.
const MEMORY={
    warm="Мама грела ладони дыханием. Корова ждала.",
    both="Мама доила двумя. Я научилась к августу.",
    washer="По утрам вода была ледяная. Она мыла ею всех.",
    rig="Она видела такой на ярмарке. Постояла и пошла дальше.",
    pipes="Это ведро она носила двадцать лет.",
    sensor="Коровы уходят сами. Похлопать всё равно можно."}
# The weight of the other choices, a letter weighs 1. All noons together, sketches against tubs, weigh no more than one letter.
const WEIGHT={apron=1,school=1,stool=2}
const NOON=.1

@onready var game=get_parent()
# Her answers, "show" or "cows", how many letters she has read and the day of the last one.
var answers=[]
var letters=0
var wrote=0
# How many kinds of care he has told her about, see upgrades.waits().
var opened=0
# The other choices, each "farm" or "self", what is missing here was passed by.
var choices={}
# Noons with the tubs less noons with the pencil.
var noons=0
# The card "Лето кончилось" was shown: the picture waits for the name.
var over=false
# The keys of VOICE that were shown.
var said=[]

func school():
    return letters>=4 and game.day>=EIGHTH and wrote<game.day and not choices.has("school")

# The apron waits from the second letter on.
func apron():
    return letters>=2 and not choices.has("apron")

func due():
    return school() or letters<DAYS.size() and game.day>=DAYS[letters] and wrote<game.day

# What lies on the desk this evening, for letter.gd: the picture on the card, whether the letter is clipped to it or comes out of it as
# an envelope, the text, the name under it, the answers and what the old painter says afterwards. Nothing on most evenings.
func post():
    if not due():return {}
    if school():return {picture="res://art/PostcardEnvelope.webp",clip=false,text=tr(SCHOOL),sign_=SIGNED,replies=LATER,say=""}
    var picture="res://art/Postcard%s.webp"%PORTS[letters]
    return {picture=picture if ResourceLoader.exists(picture) else "",clip=true,text=told(),sign_="Папа",replies=REPLIES if letters<4 else {},say=AFTER.get(letters,"")}

func told():
    if letters==0:return tr(FIRST)
    var way=answers[-1]
    var time=answers.count(way)
    var s=tr(HANDS if way=="cows" and time==3 and not game.upgrades.has("rig") else TOLD[way][time-1])
    if letters==4 and time<4:s+=" "+tr(MOTHER)
    return s+"\n"+tr(THEN[letters-1])

# She has read it, and answered unless it was the last. What he has found comes with the letter that tells of it.
func read(way=""):
    if school():
        choices.school=String(way)
        wrote=game.day
        return
    if letters>0:
        if answers[-1]=="show":game.painter.paints=mini(4,game.painter.paints+1)
        else:opened=mini(4,opened+1)
    letters+=1
    wrote=game.day
    if way:answers.append(String(way))

func tally(deed):
    noons+={feed=1,sketch=-1}.get(deed,0)

# The hidden number: plus is the farm, minus is herself.
func lean():
    var n=answers.count("cows")-answers.count("show")
    for k in choices:n+=WEIGHT[k]*(1 if choices[k]=="farm" else -1)
    return roundi(n+clampf(noons*NOON,-1.,1.))

# In the evening, before the day changes.
func ripe(k):
    match k:
        # Before he asks for her in the third letter.
        "rowan":return letters>=2 and game.day+1>=DAYS[2]
        "mug":return letters>=2
        "brief":return letters>=4
        "floor":return letters>=5
        "ache":return game.upgrades.has("bay2")
        "radio":return game.upgrades.has("music")
        "ten":return game.herd.get_child_count()==10
        "roof":return game.day+1==game.rain.DAY
        "tea":return game.noon_deed=="sketch"
    return true

func line():
    # A string: the file knows no other names, and a list tells the two apart.
    for k in VOICE:if not String(k) in said and ripe(k):return String(k)
    return ""
