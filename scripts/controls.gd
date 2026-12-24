extends Control
# The sheet with the keys, Esc opens and closes it. Every key is a button in the look of the hints: a click on it, then the new key.
const Bindings=preload("res://scripts/bindings.gd")
const Paper=preload("res://scripts/paper_button.gd")
const CALM="Щёлкните по листку и нажмите новую клавишу"
var page=Paper.new()
var note=Label.new()
# The action and the number of its key by button, and the button that waits for a key.
var rows={}
var waiting

func _ready():
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    var shade=ColorRect.new()
    shade.color=Color("3a2018",.55)
    add_child(shade)
    shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    page.mouse_filter=MOUSE_FILTER_IGNORE
    add_child(page)
    var box=VBoxContainer.new()
    box.add_theme_constant_override("separation",26)
    box.custom_minimum_size.x=1080.
    add_child(box)
    box.set_anchors_and_offsets_preset(PRESET_CENTER)
    box.grow_horizontal=GROW_DIRECTION_BOTH
    box.grow_vertical=GROW_DIRECTION_BOTH
    box.resized.connect(func():
        page.position=box.position-Vector2(56.,36.)
        page.size=box.size+Vector2(112.,72.))
    var head=HBoxContainer.new()
    head.add_theme_constant_override("separation",18)
    box.add_child(head)
    var title=Label.new()
    title.text="Клавиши"
    title.size_flags_horizontal=SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size",56)
    head.add_child(title)
    button(head,restore).text="Вернуть исходные"
    var close=button(head,toggle)
    close.key="Esc"
    close.text="Закрыть"
    var grid=HBoxContainer.new()
    grid.add_theme_constant_override("separation",18)
    box.add_child(grid)
    var walk=["forward","left","back","right"]
    # Walking has two keys for every way, each set in a column of its own.
    for part in [[walk,0],[walk,1],[["run","seat","next","use"],0],[["milk","skills","hints"],0]]:
        var column=VBoxContainer.new()
        column.add_theme_constant_override("separation",16)
        column.size_flags_horizontal=SIZE_EXPAND_FILL
        grid.add_child(column)
        for a in part[0]:
            var b=button(column,ask)
            rows[b]=[a,part[1]]
    note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size",26)
    box.add_child(note)
    for l in [title,note]:l.add_theme_color_override("font_color",Color("452e24"))
    hide()

func button(parent,action):
    var b=Paper.new()
    b.size_flags_vertical=SIZE_SHRINK_CENTER
    b.focus_mode=FOCUS_NONE
    b.alignment=HORIZONTAL_ALIGNMENT_LEFT
    b.pressed.connect(action.bind(b) if action==ask else action)
    parent.add_child(b)
    return b

func toggle():
    visible=not visible
    var game=get_node("../..")
    game.player.enabled=not visible
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
    show_keys(CALM)

func show_keys(say):
    waiting=null
    note.text=say
    for b in rows:
        b.key=Bindings.label(Bindings.keys[rows[b][0]][rows[b][1]])
        b.text=Bindings.ACTIONS[rows[b][0]].name

func ask(b):
    show_keys("Нажмите клавишу или кнопку мыши, Esc — оставить как было")
    waiting=b
    b.key=""
    b.text="Какая клавиша?"

func restore():
    Bindings.restore()
    keep("Клавиши снова исходные")

# What a change did, and whether it will last.
func keep(say):
    show_keys(say if Bindings.save()==OK else say+". Файл не записан, до конца игры")

func _input(event):
    if not visible:return
    var code=Bindings.code_of(event)
    if event is InputEventKey:
        get_viewport().set_input_as_handled()
        if event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
            if waiting:show_keys(CALM)
            else:toggle()
            return
    if not waiting or not code:return
    # A click on another button is a change of mind, not a key.
    var under=get_viewport().gui_get_hovered_control()
    if code==-MOUSE_BUTTON_LEFT and under is Button and under!=waiting:return
    get_viewport().set_input_as_handled()
    var row=rows[waiting]
    var old=Bindings.keys[row[0]][row[1]]
    var had=Bindings.swap(row[0],row[1],code)
    Bindings.apply()
    var say="%s: теперь %s"%[Bindings.ACTIONS[row[0]].name,Bindings.label(code)]
    if had and had!=row[0]:say="Клавиши поменялись. "+say+", %s: %s"%[Bindings.ACTIONS[had].name,Bindings.label(old)]
    keep(say)
