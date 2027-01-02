extends SceneTree

# The languages: every Russian text in the scripts has a translation into each of them with the same places for numbers and keys, the
# row of the settings changes all open texts at once, they fit their sheets, no letter is a square, the choice is kept and a spoiled
# file does no harm.
const Settings=preload("res://scripts/settings.gd")
const FILE="user://language_test.cfg"
var farm
var failures=[]
# Every Russian phrase, as the paper sheets of scripts/notes.gd cut it.
var phrases={}
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)
func found(pattern,text):
    return RegEx.create_from_string(pattern).search_all(text).map(func(m):return m.get_string())
func russian(text):
    return RegEx.create_from_string("[А-Яа-яЁё]").search(text)!=null

func collect():
    for file in DirAccess.get_files_at("res://scripts"):
        if not file.ends_with(".gd"):continue
        for line in FileAccess.get_file_as_string("res://scripts/"+file).split("\n"):
            if line.strip_edges().begins_with("#") or line.begins_with("const LANGUAGES"):continue
            for m in RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"").search_all(line):
                var text=m.get_string(1).c_unescape()
                if not russian(text):continue
                if "\n" in text and not "   " in text:
                    phrases[text]=file
                    continue
                for part in text.replace("     ","\n").split("\n",false):
                    var bits=part.strip_edges().split("   ",true,1)
                    phrases[bits[1] if bits[0] in farm.hints.Bindings.MARKS and bits.size()>1 else part.strip_edges()]=file

func tables():
    var first=["ru","uk","zh","ar","fr","be"].map(func(own):return Settings.spoken(own))
    check(first==["ru","uk","zh_CN","ar","en","en"],"The first start speaks as the system does, or English: %s"%[first])
    check(TranslationServer.get_locale()=="ru" and tr("Встать")=="Встать","A test speaks Russian")
    check(phrases.size()>200,"The texts are found: %d"%phrases.size())
    for code in Settings.LANGUAGES:
        if code=="ru":continue
        TranslationServer.set_locale(code)
        var table=load("res://language/%s.po"%code)
        check(table.locale==code,"The language of the file: %s"%code)
        for p in phrases:
            var t=tr(p)
            check(p in table.get_message_list(),"%s has no \"%s\" of %s"%[code,p,phrases[p]])
            # Numbers come in the order of the original.
            var slots="%\\w|\\{\\w+\\}|\n|   "
            check(t and found(slots,p)==found(slots,t),"%s: other places in \"%s\""%[code,t])
            check(not "     " in t and t.strip_edges()==t,"%s: a sheet would be cut at \"%s\""%[code,t])
            check(tr(t)==t,"%s: a text is translated twice: \"%s\""%[code,t])
            check(not found("[ыъэёЫЪЭЁ]" if code=="uk" else "[А-Яа-яЁё]",t),"%s: Russian letters in \"%s\""%[code,t])
        for p in table.get_message_list():check(p in phrases or p in ["decimal sign\u0004,","menu\u0004Назад"],"%s: nobody says \"%s\""%[code,p])
        check(tr("Назад","menu")!="" and (code=="uk" or not russian(tr("Назад","menu"))),"%s: the way back"%code)
        check(farm.tenth(4.5)==("4,5" if code in ["uk","es"] else "4.5"),"%s: the decimal sign, %s"%[code,farm.tenth(4.5)])

# Without a glyph in the font of the game, its fallbacks or the fonts of this system Godot draws a letter as a square.
func letters():
    var ts=TextServerManager.get_primary_interface()
    for code in Settings.LANGUAGES:
        Settings.put("language",code)
        var bare={}
        for p in phrases.keys()+[Settings.LANGUAGES[code]]:
            var t=tr(p)
            var line=TextLine.new()
            line.add_string(t,farm.hints.get_theme_default_font(),26,code)
            for g in ts.shaped_text_get_glyphs(line.get_rid()):
                if not g.font_rid.is_valid():bare[t[g.start]]=1
        check(bare.is_empty(),"%s: %d letters are drawn as squares: %s"%[code,bare.size(),"".join(bare.keys().slice(0,20))])

# What stands on the screen now, in the language of now.
func seen(code,place):
    for c in root.find_children("*","Control",true,false):
        if not c.is_visible_in_tree() or not (c is Button or c is Label):continue
        var text=c.atr(c.text)
        if text in Settings.LANGUAGES.values():continue
        check(not found("[ыъэёЫЪЭЁ]" if code=="uk" else "[А-Яа-яЁё]",text),"%s, %s: \"%s\""%[code,place,text])
        var r=c.get_global_rect()
        check(root.get_visible_rect().grow(1.).encloses(r),"%s, %s: \"%s\" leaves the screen, %s"%[code,place,text,r])

func sheets(menu):
    var o=farm.pause.options
    for i in Settings.LANGUAGES.size():
        var code=Settings.LANGUAGES.keys()[i]
        # The settings change the language under the opening menu.
        menu.settings()
        for turn in 9:o.step("language",-1)
        for turn in i:o.step("language",1)
        for wait in 3:await process_frame
        check(TranslationServer.get_locale()==code and o.texts.language.text==Settings.LANGUAGES[code] and o.arrows.language[0].disabled==(i==0) and o.arrows.language[1].disabled==(i==Settings.LANGUAGES.size()-1),"%s is chosen"%code)
        var rtl=code=="ar"
        check((o.arrows.fps[0].global_position.x>o.arrows.fps[1].global_position.x)==rtl,"%s: which way the arrows go"%code)
        check(o.page.get_global_rect().size.y<=root.get_visible_rect().size.y,"%s: the settings fit, %s"%[code,o.page.size])
        if code!="ru":seen(code,"settings")
        o.hide()
        await process_frame
        var row=menu.buttons+[menu.title]
        row.sort_custom(func(a,b):return a.global_position.x<b.global_position.x)
        for k in row.size()-1:check(row[k].get_global_rect().end.x<=row[k+1].global_position.x,"%s: the row of the menu, %s"%[code,row[k].get_global_rect()])
        check((row[0]==menu.title)==rtl and (row[-1]==menu.buttons[0])==rtl,"%s: where the row begins"%code)
        if code!="ru":seen(code,"menu")
        for sheet in [menu.controls,menu.renew]:
            sheet.call()
            await process_frame
            if code!="ru":seen(code,sheet.get_method())
            var paper=menu.dialog.get_child(0)
            var room=paper.get_global_rect()
            var texts=paper.get_children().filter(func(c):return c is Label or c is Button)
            for a in texts:
                check(room.encloses(a.get_global_rect()) and a.get_minimum_size().x<=room.size.x-48.,"%s: \"%s\" is wider than its place"%[code,a.text])
                for b in texts:check(a==b or not a.get_global_rect().grow(-6.).intersects(b.get_global_rect().grow(-6.)) or a.size.y>60. or b.size.y>60.,"%s: \"%s\" on \"%s\""%[code,a.text,b.text])
            menu.close()
            await process_frame
        farm.pause.toggle()
        for sheet in [farm.pause.row,farm.pause.controls]:
            if sheet!=farm.pause.row:sheet.show()
            for wait in 2:await process_frame
            if code!="ru":seen(code,"pause")
        farm.pause.controls.hide()
        farm.pause.toggle()
        # The note of the skills keeps its texts readable and off each other.
        var page=farm.upgrades.menu
        for key in farm.upgrades.SKILLS:
            check(page.small(page.says(key))>=18,"%s: the letters of \"%s\" are too small, %d"%[code,page.says(key),page.small(page.says(key))])
            var title=farm.upgrades.SKILLS[key].name
            check(page.fitted(title,42.,page.NOTE.size.x)>=21.,"%s: those of \"%s\" too"%[code,tr(title)])
        for t in page.TITLES:check(page.fitted(t[0],42.,t[3])>=26.,"%s: and of \"%s\""%[code,tr(t[0])])
        for t in page.LEGEND:check(page.fitted(t,27.,225.)>=19.,"%s: and of \"%s\""%[code,tr(t)])

# The hints follow the language although nothing else has changed.
func hints():
    Settings.put("language","en")
    farm.hints.text="ЛКМ   Доить     R   Полить цветы     "+tr("Осталось %s л")%farm.tenth(4.5)
    var said=func():return farm.hints.get_children().slice(0,3).map(func(b):return b.atr(b.text))
    check(said.call()==["Milk","Water the flowers","4.5\u00a0l left"] and farm.hints.get_child(0).key=="ЛКМ","English hints: %s"%[said.call()])
    var drawing=farm.hints.get_child(0).drawing
    check(drawing.material.get_shader_parameter("mouse")==1,"The mouse is drawn in every language")
    Settings.put("language","ar")
    farm.hints.text="ЛКМ   Доить"
    for wait in 2:await process_frame
    var b=farm.hints.get_child(0)
    check(not russian(said.call()[0]) and b.drawing.position.x>b.size.x*.5 and b.get_theme_stylebox("normal").content_margin_right>b.get_theme_stylebox("normal").content_margin_left,"The key stands before an Arabic hint, at the right: %s"%b.drawing.position)

# Between the two pails of scripts/gauge.gd every hint has room for itself.
func rows():
    var probe=preload("res://scripts/paper_button.gd").new()
    farm.hints.get_parent().add_child(probe)
    probe.key="ЛКМ"
    for code in Settings.LANGUAGES:
        Settings.put("language",code)
        for p in phrases:
            if not phrases[p] in ["game.gd","milking.gd","machines.gd","petting.gd","picnic.gd","painter.gd","sketch.gd","feeding.gd","letter.gd","guide.gd"]:continue
            probe.text=p
            check(probe.get_minimum_size().x<=farm.hints.size.x,"%s: \"%s\" is wider than the row of the hints: %d"%[code,probe.atr(p),probe.get_minimum_size().x])
    probe.free()

# What the noon asks: one line for each name and for what comes of it, see scripts/noon.gd.
func noon():
    var q=farm.midday
    for code in Settings.LANGUAGES:
        Settings.put("language",code)
        for deeds in [["feed","sketch"],["rest","sketch"]]:
            q.deeds=deeds
            q.words()
            for i in 2:
                var b=q.buttons[i]
                b.get_child(0).text=q.DEEDS[deeds[i]][0]
                for l in b.get_children():
                    l.size=Vector2.ZERO
                    if l is Label:check(l.get_minimum_size().x<=q.SHEET.x-28.,"%s: \"%s\" is wider than its sheet: %d"%[code,l.atr(l.text),l.get_minimum_size().x])
        for n in [q.question,q.call_]:check(n.get_minimum_size().x<1000.,"%s: the question and the call fit between the pails"%code)
    q.deeds=[]

# The counter of frames and the money keep to their own corners, whichever language the game began with.
func corners():
    Settings.values.meter=true
    # The longest texts there: the game could not be saved.
    farm.pause.kept=false
    for first in ["ru","ar"]:
        Settings.put("language",first)
        var meter=preload("res://scripts/meter.gd").new()
        farm.meter.get_parent().add_child(meter)
        for code in ["ar","en"]:
            Settings.put("language",code)
            farm.hints.get_parent().show()
            for wait in 3:await process_frame
            var money=farm.purse.get_children().map(func(c):return c.get_global_rect())
            check(root.get_visible_rect().encloses(meter.get_global_rect()) and not money.any(func(r):return r.intersects(meter.get_global_rect())),"Begun in %s, now %s: the counter %s, the money %s"%[first,code,meter.get_global_rect(),money])
        meter.queue_free()
    farm.pause.kept=true
    Settings.values.meter=false

func file():
    DirAccess.remove_absolute(FILE)
    Settings.path=FILE
    var o=farm.pause.options
    for turn in 9:o.step("language",-1)
    for turn in 3:o.step("language",1)
    var chosen=TranslationServer.get_locale()
    TranslationServer.set_locale("ru")
    Settings.begin(FILE)
    check(chosen!="ru" and Settings.values.language==chosen and TranslationServer.get_locale()==chosen,"The file brings the language back: %s, %s"%[chosen,Settings.values.language])
    for bad in ["xx","",7,["ar"]]:
        var saved=ConfigFile.new()
        saved.set_value("settings","language",bad)
        saved.save(FILE)
        Settings.begin(FILE)
        check(Settings.values.language=="" and TranslationServer.get_locale()=="ru","A spoiled file changes nothing: %s"%[bad])
    DirAccess.remove_absolute(FILE)
    Settings.begin("")

func run():
    root.size=Vector2i(1440,810)
    farm=load("res://menu.tscn").instantiate()
    root.add_child(farm)
    for i in 3:await process_frame
    collect()
    tables()
    letters()
    Settings.put("language","")
    await sheets(farm.get_node("Opening/Menu"))
    await hints()
    rows()
    noon()
    await corners()
    file()
    print("Language checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
