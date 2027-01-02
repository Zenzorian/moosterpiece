extends "res://tests/painter.gd"
# The story without a window: which evening has a letter, what the answers bring, that nothing gets past a letter and leaving the game in
# the middle of one brings it back, the hidden number, the lines between the days and a file from before all this. How it looks is shown
# by tests/story_views.gd.
const Story=preload("res://scripts/story.gd")
const Settings=preload("res://scripts/settings.gd")
var story

func stage():
    super()
    story=farm.story
    # What the file has, or a new summer.
    story.letters=Saves.read().Story.letters if farm.saved else 0
    story.choices=Saves.read().Story.choices if farm.saved else {}

# On the days without a letter there is nothing on the desk but the one from the school.
func due():
    return story.due() and not story.school()

# Every way through the letters by the days alone.
func letters():
    for port in Story.PORTS:check(ResourceLoader.exists("res://art/Postcard%s.webp"%port),"The postcard of "+port)
    for ways in [["show","show","show","show"],["cows","cows","cows","cows"],["cows","show","cows","show"],["show","cows","cows","cows"]]:
        stage()
        var evenings=[]
        for d in range(1,16):
            farm.day=d
            check(due()==(d in Story.DAYS) and story.school()==(d==8),"Day %d of %s"%[d,ways])
            if story.school():
                var paper=story.post()
                check(not paper.clip and ResourceLoader.exists(paper.picture) and paper.sign_==Story.SIGNED and paper.replies==Story.LATER,"The letter from the school")
                story.read("self" if d%2 else "farm")
                check(story.choices=={"school":"farm"} and story.letters==4 and not story.due(),"It is a choice of its own: %s"%story.choices)
            if not story.due():continue
            evenings.append(d)
            var n=story.letters
            var post=story.post()
            var first=Story.FIRST if n==0 else Story.THEN[n-1]
            check(first in post.text and post.clip and post.sign_=="Папа","Letter %d ends with what everybody gets"%n)
            if n:
                var way=ways[n-1]
                var time=ways.slice(0,n).count(way)
                check(post.text.begins_with(Story.HANDS if way=="cows" and time==3 else Story.TOLD[way][time-1]),"Letter %d tells of the visit no. %d to %s: %s"%[n,time,way,post.text])
            check(post.replies.size()==(2 if n<4 else 0) and (post.say!="")==(n<2),"The answers of letter %d"%n)
            check(("Мама" in post.text or "маму" in post.text)==(n==4),"Only the last letter speaks of the mother: %s"%post.text)
            story.read(ways[n] if n<4 else "")
            check(not story.due(),"One letter an evening")
            check(farm.painter.paints==ways.slice(0,n).count("show") and story.opened==ways.slice(0,n).count("cows"),"What letter %d brings: %d paints, %d kinds of care"%[n,farm.painter.paints,story.opened])
        check(evenings==Story.DAYS and farm.painter.paints+story.opened==4,"Five letters: %s"%[evenings])
        # A skill waits for its letter, then for its money.
        for i in 4:check(farm.upgrades.waits(["music","filter","cool","label"][i])==(i>=story.opened),"What %s opens"%[ways])
        check(not farm.upgrades.waits("warm") and not farm.upgrades.waits("rig"),"Nothing else waits")
        drop()
    # The letter about cooling speaks of the machine only if there is one.
    stage()
    story.answers=["cows","cows","cows"]
    story.letters=3
    farm.day=7
    check(not "аппарат" in story.told(),"No machine, no word of it")
    farm.upgrades.level.rig=1
    check("аппарат" in story.told(),"The new machine")
    drop()

# Who sends him to an exhibition every time still gets every skill for money, but for the four kinds of care he never hears of.
func artist():
    stage()
    for n in 5:
        farm.day=Story.DAYS[n]
        story.read("show" if n<4 else "")
    check(story.answers==["show","show","show","show"] and story.opened==0,"Four exhibitions: %s"%[story.answers])
    var up=farm.upgrades
    farm.money=1000000
    for i in up.SKILLS.size():
        if not up.SKILLS.keys().any(up.buy):break
    var left=up.SKILLS.keys().filter(func(k):return not up.has(k)).map(func(k):return String(k))
    check(left==["music","filter","cool","label"],"What she cannot buy: %s"%[left])
    drop()

func numbers():
    stage()
    var cases=[[["show","show","show","show"],{},0,-4],[["cows","cows","cows","cows"],{apron="farm",school="farm",stool="farm"},14,9],[["show","show","show","show"],{apron="self",school="self",stool="self"},-14,-9],
        [["cows","show"],{},-4,0],[["cows","show"],{stool="self"},3,-2],[[],{},-6,-1],[["cows"],{},-14,0],[["cows","cows","show","show"],{apron="farm",stool="self"},0,-1]]
    for c in cases:
        story.answers=c[0]
        story.choices=c[1]
        story.noons=c[2]
        check(story.lean()==c[3],"%s %s %d noons lean to %d, not %d"%[c[0],c[1],c[2],story.lean(),c[3]])
    story.noons=0
    for deed in ["feed","sketch","sketch",""]:story.tally(deed)
    check(story.noons==-1,"The noons are counted: %d"%story.noons)
    drop()

# What the cards say over a summer with all letters.
func lines():
    stage()
    var seen=[]
    for d in range(1,16):
        farm.day=d
        if story.due():story.read("self" if story.school() else "show" if story.letters<4 else "")
        farm.noon_deed="sketch" if d==6 else ""
        var line=story.line()
        if line:
            check(not line in seen and Story.VOICE.has(line),"Each line once: "+line)
            seen.append(line)
            story.said.append(line)
        if d==1:check(line=="morning","The first card: "+line)
        check((line=="roof")==(d==9),"The roof leaks when the rain comes: day %d, %s"%[d+1,line])
        if d==4:check("rowan" in seen,"Rowan is dead before he asks for her: %s"%[seen])
    print("Lines: ",seen)
    check(not "radio" in seen and not "ache" in seen,"No radio and no machine, no word of them")
    check("mug" in seen and "brief" in seen and "floor" in seen,"The lines after the letters")
    drop()

func evening_of(day):
    farm.day=day
    farm.story.wrote=0
    herd.day_over=true
    farm.night()
    return desk()

func desk():
    var scene=farm.get_child(-1)
    scene.set_process(false)
    while scene.step!=Evening.DESK:scene.advance(.05)
    return scene

# To a step of the letter, the hands in reach all the way.
func until(scene,step):
    for i in 2000:
        if scene.letter.step==step:return
        scene.advance(.05)
        if scene.letter.step!=scene.letter.LIES:check(far()<ARM+.12,"The hands reach the letter, step %d: %.2f m"%[scene.letter.step,far()])
    check(false,"Step %d comes"%step)

# The letter off its card and open.
func taken(scene):
    until(scene,scene.letter.CARD_)
    for i in 40:scene.advance(.05)
    scene.letter.next()
    until(scene,scene.letter.READ)

func key(code):
    for on in [true,false]:
        var event=InputEventKey.new()
        event.keycode=code
        event.physical_keycode=code
        event.pressed=on
        root.push_input(event,true)

# One that stays until it is read and answered, whatever is pressed.
func held():
    stage()
    var scene=evening_of(1)
    var letter=scene.letter
    until(scene,letter.CARD_)
    letter.next()
    check(letter.step==letter.CARD_ and scene.hint=="","Not taken off in the first moment")
    for i in 2000:scene.advance(.05)
    check(letter.step==letter.CARD_ and scene.hint=="E   Отсоединить конверт" and letter.envelope.global_position.distance_to(letter.card.global_position)<.02 and letter.halves[0].global_position.distance_to(letter.envelope.global_position)<.02,"The card waits as long as she looks")
    key(KEY_E)
    check(letter.step==letter.OPENS,"E takes the envelope off")
    until(scene,letter.READ)
    check(letter.open==1. and [letter.card,letter.envelope].all(func(n):return n.global_position.distance_to(Evening.SHEET)<.4) and letter.halves[1].global_position.distance_to(player.eyes.global_position)<.5,"The open sheet is before the eyes, the card and the envelope on the desk")
    check(letter.halves[0].global_basis.z.angle_to(letter.halves[1].global_basis.z)<.15,"Both halves face her")
    until(scene,letter.ANSWER)
    check(letter.row.visible and letter.row.get_child_count()==2 and scene.hint=="","Two answers")
    for i in 2000:scene.advance(.05)
    key(KEY_R)
    key(KEY_E)
    check(letter.step==letter.ANSWER and scene.step==Evening.DESK and story.letters==0,"Without an answer the evening does not end")
    key(KEY_ESCAPE)
    check(paused,"Esc opens the menu")
    key(KEY_ESCAPE)
    scene.advance(.05)
    check(not paused and scene.letter==letter and letter.step==letter.ANSWER and letter.row.visible,"And then it is the same letter")
    fits(letter)
    letter.row.get_child(1).pressed.emit()
    check(story.answers==["cows"] and story.letters==1 and not letter.row.visible,"The answer is given: %s"%[story.answers])
    letter.answer("show")
    check(story.answers.size()==1,"Only once")
    until(scene,letter.REST)
    while scene.step!=Evening.CARD:scene.advance(.05)
    scene.advance(1.5)
    check(scene.card.text=="День 2" and scene.said=="morning" and scene.words.text==Story.VOICE.morning and scene.words.modulate.a>0. and not is_instance_valid(letter) or letter.is_queued_for_deletion(),"The card and its line")
    while not scene.is_queued_for_deletion():scene.advance(.05)
    check(farm.day==2 and story.said==["morning"] and player.eyes.fov==painter.wide and farm.moves.grip==[null,null],"The next morning: day %d, %s"%[farm.day,story.said])
    drop()

# Every text has room on its sheet, in every language.
func fits(letter):
    var room=letter.room().size
    var least={}
    for code in Settings.LANGUAGES:
        Settings.put("language",code)
        var texts=[tr(Story.FIRST)]
        for n in 4:for way in ["show","cows"]:for time in n+1:
            var told=tr(Story.TOLD[way][time])
            if n==3 and time<3:told+=" "+tr(Story.MOTHER)
            texts.append(told+"\n"+tr(Story.THEN[n]))
        texts.append(tr(Story.SCHOOL))
        for t in texts:
            letter.text.text=t
            least[code]=mini(least.get(code,99),letter.letters(room))
        check(least[code]>=24,"%s: the letters of the father are too small, %d"%[code,least[code]])
        for b in letter.row.get_children():check(b.get_minimum_size().x<560.,"%s: \"%s\" is too wide"%[code,b.atr(b.text)])
        var font=letter.get_theme_default_font()
        check(Story.AFTER.values().all(func(s):return font.get_string_size(tr(s),0,-1,34).x<1300.),"%s: the remark is one line"%code)
        for k in Story.VOICE:check(font.get_multiline_string_size(tr(Story.VOICE[k]),0,1000.,34).y<34*3.6,"%s: \"%s\" has more than two lines"%[code,tr(Story.VOICE[k])])
        var sheet=farm.upgrades.menu
        for k in Story.MEMORY:check(sheet.small(tr(Story.MEMORY[k]),sheet.SLIP.size.y-20.,sheet.SLIP.size.x-52.,28)>=18,"%s: \"%s\" is too small"%[code,tr(Story.MEMORY[k])])
        for n in [0,5]:
            story.letters=n
            check(sheet.waiting("music")!="" and sheet.small(tr(sheet.waiting("music")),sheet.WAIT,sheet.NOTE.size.x,23)>=17,"%s: what the skill waits for is too small"%code)
        story.letters=0
        story.choices={}
    print("Smallest letters: ",least," on ",room)
    Settings.put("language","")

# Leaving the game with the letter in the hand, and after the answer.
func left():
    clean()
    Saves.path=FILE
    stage()
    farm.day=3
    story.answers=["cows"]
    story.letters=1
    story.wrote=1
    # A real day to its end.
    for i in 30000:
        herd.advance(.1)
        if herd.noon:herd.resume()
        for k in 4:if farm.machines.standing(herd.held[k]) and herd.tray in [0.,1.] and i%20==0:herd.release(k)
        if herd.day_over:break
    check(herd.day_over,"The day ends")
    var trips=herd.trips.duplicate()
    var scene=desk()
    taken(scene)
    again("With the letter in the hand")
    trips.fill(2.)
    check(farm.day==3 and story.letters==1 and story.answers==["cows"] and story.opened==0 and not herd.day_over and herd.trips==trips,"Still the same evening: day %d, %d letters"%[farm.day,story.letters])
    herd.advance(.05)
    check(herd.day_over and farm.get_child(-1).get_script()==Evening,"The evening begins anew")
    scene=desk()
    check(scene.letter!=null and scene.letter.post.text.begins_with(Story.TOLD.cows[0]),"With the same letter")
    taken(scene)
    until(scene,scene.letter.ANSWER)
    scene.letter.answer("show")
    scene.advance(.05)
    again("After the answer")
    check(farm.day==4 and story.letters==2 and story.answers==["cows","show"] and story.opened==1 and story.wrote==3 and not herd.day_over and farm.scene==null,"The morning after it: day %d"%farm.day)
    check(not farm.upgrades.waits("music") and farm.upgrades.waits("filter"),"What he told is kept")
    # The keys of a loaded file are the same as those in the code.
    story.said=["morning"]
    story.choices={stool="self"}
    again("The other fields")
    check(story.lean()==-2 and story.line()!="morning" and story.said==["morning"],"Choices and lines come back: %d, %s"%[story.lean(),story.line()])
    drop()
    clean()

# A sketch and a letter on the same evening: first the letter, then the picture.
func both():
    stage()
    farm.day=3
    story.answers=["show"]
    story.letters=1
    herd.noon=true
    farm.noon_deed="sketch"
    await put(Vector3(-9.6,.03,3.6))
    var sketch=sit_down()
    await draw(sketch)
    await get_up(sketch)
    check(farm.noon_deed=="sketch" and painter.sketch,"A sketch at noon")
    var scene=evening_of(3)
    check(scene.letter and not painter.at_desk,"First the letter")
    taken(scene)
    until(scene,scene.letter.ANSWER)
    scene.letter.answer("cows")
    # Frames go by, as in the game: what the first sitting down freed is gone by the second.
    while scene.letter:
        scene.advance(.05)
        await process_frame
    check(scene.step==Evening.DESK and scene.t<.1 and painter.at_desk and painter.paints==1,"Then she paints, with the new blue")
    for i in 60:scene.advance(.05)
    check(scene.hint=="E   Дальше" and scene.shade.color.a==0.,"The painting may be cut short")
    while scene.step!=Evening.CARD:scene.advance(.05)
    check(painter.works.size()==1 and painter.works[0].paints==1,"The picture has the colour of this letter")
    while not scene.is_queued_for_deletion():scene.advance(.05)
    check(story.noons==-1 and farm.day==4,"The noon counts")
    drop()

# In real time tests/moves.gd takes it. The apron, once and only after the second letter, and only from inside the barn.
func apron():
    for way in ["farm","self"]:
        stage()
        var at=farm.apron.NAIL
        player.global_position=Vector3(3.6,.03,-3.8)
        story.letters=1
        check(not farm.apron.visible==story.choices.has("apron") and farm.interact(false)=="","Before the second letter it only hangs there")
        story.letters=2
        player.global_position=Vector3(1.5,.03,-3.7)
        check(not "фартук" in farm.interact(false),"Not through the wall")
        player.global_position=Vector3(3.6,.03,-3.8)
        check(farm.interact(false)=="E   Надеть мамин фартук     F   Забрать под кисти","The two ways: "+farm.interact(false))
        press(way,"seat")
        check(farm.moves.busy() and not story.choices.has("apron"),"She reaches for it")
        farm.moves.finish()
        farm.apron._process(0.)
        check(story.choices=={"apron":way} and story.lean()==(1 if way=="farm" else -1) and not farm.apron.visible,"It is hers: %s"%story.choices)
        check(farm.interact(false)=="" and at.distance_to(player.global_position)<3.,"Only once")
        drop()

# The key of a way, as the player presses it.
func press(way,first="use"):
    var event=InputEventAction.new()
    event.action=first if way=="farm" else "next"
    event.pressed=true
    player.press(event)

# The stool goes either way, for a farm of machines and at the end of the summer.
func stool():
    for way in ["farm","self"]:
        clean()
        Saves.path=FILE
        stage()
        player.global_position=player.seat.global_position+Vector3(0.,.03,1.)
        check(not "табурет" in farm.interact(false),"She still needs it")
        check(farm.upgrades.menu.waiting("music")!="","Before the first answer the sheet knows what a skill waits for")
        if way=="farm":for k in farm.upgrades.SKILLS:farm.upgrades.level[k]=1
        else:story.over=true
        farm.upgrades.apply()
        check(farm.interact(false)==("E" if way=="farm" else "R")+"   Убрать табурет в угол     F   Отнести к мольберту","The two ways of the stool: "+farm.interact(false))
        check(player.can_sit()==(way=="self"),"She may sit down where there are no machines")
        press(way,"seat")
        farm.upgrades.toggle()
        farm.moves.finish()
        check(not farm.upgrades.menu.visible,"The sheet does not cover the scene")
        var scene=farm.scene
        scene.set_process(false)
        while farm.scene:
            scene.advance(.05)
            check(player.eyes.global_position.y>.4 and absf(player.eyes.rotation.x)<1.5,"The look of the scene")
        var place=scene.PLACES[way][0]
        check(farm.retired and story.choices.stool==way and story.lean()==(2 if way=="farm" else -2) and player.seat.global_transform.is_equal_approx(place),"The stool is there: %s"%story.choices)
        # She can walk away from it.
        if way=="self":check(player.global_position.distance_to(place.origin)<1.2 and not player.test_move(player.global_transform,Vector3(-.3,0.,0.)),"Before the easel there is room for her")
        again("With the stool away")
        check(farm.retired and player.seat.global_transform.is_equal_approx(place) and story.over==(way=="self"),"It stays there")
        check(farm.milk_pail.visible!=farm.machines.pipes,"The pail for the milk stays as long as it is needed")
        # Whatever she buys now, no cow waits at the stool that is gone.
        farm.upgrades.apply()
        check(not herd.halt[0],"No cow stops where the stool was")
        # A day goes on to its end, with the machines or without.
        herd.day_over=false
        for i in 40000:
            herd.advance(.1)
            for k in 4:if farm.machines.standing(herd.held[k]) and i%40==0:herd.release(k)
            if herd.noon:herd.resume()
            if herd.day_over:break
        check(herd.day_over,"The herd still comes home: %.2f"%herd.progress())
        drop()
    clean()
    Saves.path=""

func rain():
    stage()
    farm.day=9
    farm.daylight_cycle.update(0.)
    farm.rain.advance(.1)
    check(farm.rain.now==0. and farm.daylight_cycle.wet==0.,"Dry before")
    var bright=farm.sun.light_energy
    farm.day=10
    farm.daylight_cycle.update(0.)
    farm.rain.advance(.1)
    check(farm.rain.now==1. and farm.sun.light_energy<bright*.4,"It rains, the light is soft: %.2f"%farm.sun.light_energy)
    # The empty pail fills by itself, not in the hand.
    farm.set_level(farm.Fill.EMPTY)
    farm.carry(farm.pail)
    for i in 400:farm.rain.advance(.1)
    check(farm.contents==farm.Fill.EMPTY,"Not in the hand")
    farm.carry(null)
    player.global_position=farm.rack+Vector3(.6,.03,.8)
    farm.rain.advance(.1)
    check(farm.interact(false)=="Дождь наполнит ведро сам","The hint: "+farm.interact(false))
    var t=0.
    while farm.contents==farm.Fill.EMPTY and t<60.:
        farm.rain.advance(.1)
        t+=.1
    check(farm.contents==farm.Fill.FRESH and absf(t-farm.rain.FILL)<1.,"Full in %.1f s"%t)
    farm.set_level(farm.Fill.MUDDY)
    for i in 400:farm.rain.advance(.1)
    check(farm.contents==farm.Fill.MUDDY,"Muddy water goes to the flowers")
    # Half full when the shower ends: the pail is worth taking again.
    farm.set_level(farm.Fill.EMPTY)
    for i in 100:farm.rain.advance(.1)
    farm.daylight_cycle.phase=.5
    farm.rain.advance(.1)
    check(farm.rain.now==0. and farm.interact(false)=="R   Взять ведро для воды","At noon it is dry: "+farm.interact(false))
    var share=farm.rain.share
    check(range(0,101).all(func(i):return share.call(9,i*.01)==0.) and share.call(10,.7)==1. and share.call(10,1.)==0. and share.call(10,.92)==0.,"The hours of the rain")
    check(not farm.cats.any(func(c):return c.wanted()),"The cats stay at home")
    drop()

# A summer that began before there were letters: day 9, music and a filter bought.
func old():
    stage()
    farm.day=9
    for k in ["milk8","milk12","warm","music","filter"]:farm.upgrades.level[k]=1
    var d=Saves.collect(farm)
    d.erase("Story")
    drop()
    stage()
    Saves.fill(farm,d)
    check(farm.day==9 and story.letters==0 and story.opened==2 and farm.upgrades.has("filter") and farm.upgrades.waits("cool"),"An old file opens, what is bought stays")
    var evenings=[]
    for day in range(9,16):
        farm.day=day
        if story.due():
            evenings.append(day)
            story.read("farm" if story.school() else "cows" if story.letters<4 else "")
    check(evenings==[9,10,11,12,13,14] and story.opened==4,"The letters catch up, one an evening: %s, %d"%[evenings,story.opened])
    d["."].day=9
    d.Herd.day_over=true
    drop()
    stage()
    Saves.fill(farm,d)
    check(not herd.day_over and farm.day==9,"An old file saved at night has a letter first")
    drop()

func check_all():
    FILE="user://test_story.save"
    root.size=Vector2i(1440,810)
    letters()
    artist()
    numbers()
    lines()
    held()
    left()
    await both()
    apron()
    stool()
    rain()
    old()
    clean()
    print("Story checks. Failures: ",failures.size())
    quit(mini(failures.size(),1))
