extends Control
# The sheet of the settings, for the menu on Esc and for the opening menu. A row is a slider or a value between two arrows.
const Settings=preload("res://scripts/settings.gd")
const Paper=preload("res://scripts/paper_button.gd")
const Rule=preload("res://scripts/rule.gd")
const INK=Color("452e24")
const RED=Color("ae3924")
const CALM="Меньше разрешение и ниже качество — быстрее игра"
const TORN="Без вертикальной синхронизации картинка в движении рвётся"
var page=Paper.new()
var note=Label.new()
# By the name of a row: the text of the value, and the slider or the two arrows.
var texts={}
var sliders={}
var arrows={}

func _ready():
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    page.mouse_filter=MOUSE_FILTER_IGNORE
    page.focus_mode=FOCUS_NONE
    add_child(page)
    var box=VBoxContainer.new()
    box.add_theme_constant_override("separation",1)
    box.custom_minimum_size.x=860.
    add_child(box)
    box.set_anchors_and_offsets_preset(PRESET_CENTER)
    box.grow_horizontal=GROW_DIRECTION_BOTH
    box.grow_vertical=GROW_DIRECTION_BOTH
    box.item_rect_changed.connect(func():
        page.position=box.position-Vector2(56.,28.)
        page.size=box.size+Vector2(112.,56.))
    var head=line(box)
    head.custom_minimum_size.y=72.
    label(head,"Настройки",56).size_flags_horizontal=SIZE_EXPAND_FILL
    button(head,"Вернуть исходные",func():show_values(Settings.restore()))
    var close=button(head,"Закрыть",hide)
    close.key="Esc"
    for row in [["sound","Общая громкость"],["music","Музыка"],["mode","Режим экрана"],["size","Разрешение"],["scale","Процент рендера"],["adaptive","Адаптивный рендер"],["quality","Качество графики"],["sync","Вертикальная синхронизация"],["fps","Предел FPS"],["meter","Счётчик FPS"],["language","Язык"]]:
        if texts:box.add_child(Rule.new(texts.size()*31.))
        var place=line(box)
        label(place,row[1],30).size_flags_horizontal=SIZE_EXPAND_FILL
        if row[0] in ["sound","music"]:slider(place,row[0])
        else:arrow(place,row[0],-1)
        var text=label(place,"",30)
        text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        text.custom_minimum_size=Vector2(90. if row[0] in sliders else 250.,46.)
        text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        texts[row[0]]=text
        if row[0] in arrows:arrow(place,row[0],1)
    note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size",24)
    note.add_theme_color_override("font_color",INK)
    note.custom_minimum_size.y=40.
    note.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
    box.add_child(note)
    visibility_changed.connect(func():if visible:show_values())
    hide()

func line(box):
    var row=HBoxContainer.new()
    row.add_theme_constant_override("separation",18)
    box.add_child(row)
    return row

func label(parent,caption,font):
    var l=Label.new()
    l.text=caption
    l.add_theme_font_size_override("font_size",font)
    l.add_theme_color_override("font_color",INK)
    parent.add_child(l)
    return l

func button(parent,caption,action):
    var b=Paper.new()
    b.text=caption
    b.size_flags_vertical=SIZE_SHRINK_CENTER
    b.add_theme_color_override("font_focus_color",RED)
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func arrow(parent,row,way):
    var b=button(parent,"<" if way<0 else ">",step.bind(row,way))
    b.custom_minimum_size.x=64.
    # Eleven rows have to fit the screen.
    for k in ["normal","hover","pressed","hover_pressed","disabled"]:
        b.get_theme_stylebox(k).content_margin_top-=4.
        b.get_theme_stylebox(k).content_margin_bottom-=4.
    # From right to left the two change places and the sign turns round.
    b.text_direction=TEXT_DIRECTION_INHERITED
    if not row in arrows:arrows[row]=[]
    arrows[row].append(b)

func slider(parent,row):
    var s=preload("res://scripts/pencil_slider.gd").new()
    s.drawing.material.set_shader_parameter("seed",texts.size()*17.)
    s.value_changed.connect(func(v):show_values(Settings.put(row,v)))
    parent.add_child(s)
    sliders[row]=s

func key(row):
    return Settings.size_key() if row=="size" else row

# Where the value of a setting is in its list. A resolution chosen on a bigger monitor is not there: it shows as that of the screen,
# the last one.
func at(k,list):
    var i=list.find(Settings.language() if k=="language" else Settings.values[k])
    return i if i>=0 else list.size()-1

func step(row,way):
    var k=key(row)
    var list=Settings.choices(k)
    show_values(Settings.put(k,list[clampi(at(k,list)+way,0,list.size()-1)]))

func show_values(kept=true):
    for row in texts:
        var k=key(row)
        texts[row].text=Settings.says(k)
        if row in sliders:sliders[row].set_value_no_signal(Settings.values[k])
        else:
            var list=Settings.choices(k)
            arrows[row][0].disabled=at(k,list)<=0
            arrows[row][1].disabled=at(k,list)==list.size()-1
    # The game chooses it itself.
    if Settings.values.adaptive:for a in arrows.scale:a.disabled=true
    note.text=(CALM if Settings.values.sync else TORN) if kept else "Файл не записан, настройки действуют до конца игры"

func _process(_dt):
    if visible:texts.scale.text=Settings.says("scale")

func _input(event):
    if visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        hide()
