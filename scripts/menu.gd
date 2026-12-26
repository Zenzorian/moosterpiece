extends Control

const PAPER=preload("res://scripts/paper_button.gd")
const Rule=preload("res://scripts/rule.gd")
# The size of the canvas in project.godot, the engine stretches it to the window.
const PAGE=Vector2(1440,810)
const INSET=Vector2(40,28)
const ACTIONS=["Играть","Настройки","Управление","Выход"]
const Bindings=preload("res://scripts/bindings.gd")
const Saves=preload("res://scripts/saves.gd")
# The names in braces are actions of scripts/bindings.gd, their keys stand there.
const HELP=[
    ["{forward} {left} {back} {right}","Идти"],
    ["Мышь","Осмотреться"],
    ["{seat}","Сесть, встать, погладить корову"],
    ["{use}","Взять ведро или смочить тряпку"],
    ["{milk}","Мыть или тянуть вниз для дойки"],
    ["{next}","Отпустить корову"],
    ["{skills}","Открыть мастерство"],
    ["Esc","Меню, настройки и клавиши"]
]

@onready var farm=$"../.."
var leaving=false
var drop=0.
var walk_fov=0.
var page=Control.new()
var title=TextureRect.new()
var buttons=[]
# "Новая игра", only beside a saved one.
var fresh
var dialog=Control.new()
var previous

func _ready():
    farm.ready.connect(begin)
    title.texture=preload("res://art/menu/Logo.png")
    add_child(page)
    page.size=PAGE
    page.add_child(title)
    title.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    title.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    title.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    title.mouse_filter=MOUSE_FILTER_IGNORE
    title.size=Vector2(300,100)
    var actions=[play,settings,controls,leave]
    for i in ACTIONS.size():
        buttons.append(button(page,ACTIONS[i],actions[i]))
    add_child(dialog)
    dialog.size=PAGE
    dialog.hide()
    resized.connect(fit)
    arrange()

func arrange():
    fit()
    if fresh:line_up([buttons[0],fresh]+buttons.slice(1),[235,215,205,215,130],12,[32,28])
    else:line_up(buttons,[275,230,230,165],20,[38,31])

# The buttons learn their new texts after this node does.
func _notification(what):
    if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():arrange.call_deferred()

# A longer word gets a wider sheet. When the row would reach the title, the others give up their margins, and then all get smaller letters.
func line_up(list,widths,gap,fonts):
    var room=PAGE.x-INSET.x*2.-title.size.x-gap*list.size()
    var sum=func(all):return all.reduce(func(s,w):return s+w)
    var least=[]
    var less=-1
    while not least or sum.call(least)>room:
        less+=1
        for i in list.size():list[i].add_theme_font_size_override("font_size",fonts[mini(i,1)]-less)
        least=list.map(func(b):return b.get_minimum_size().x)
    var wide=range(list.size()).map(func(i):return maxf(widths[i],least[i]))
    var share=minf(1.,(room-sum.call(least))/maxf(sum.call(wide)-sum.call(least),1.))
    var left=INSET.x
    for i in list.size():
        var w=lerpf(least[i],wide[i],share)
        place(list[i],left+w*.5,PAGE.y-INSET.y-title.size.y*.5,w,80 if i==0 else 68,fonts[mini(i,1)]-less)
        left+=w+gap

# This menu is a layer of the farm. The player, camera and herd stay alive after it leaves.
func begin():
    var player=farm.player
    player.set_process_unhandled_input(false)
    farm.upgrades.set_process_input(false)
    farm.hints.get_parent().hide()
    farm.herd.grazing_only=true
    player.global_position=player.bench.to_global(Vector3(0.,0.,.9))
    player.toggle_seat()
    farm.moves.finish()
    player.eyes.rotation.x=deg_to_rad(2.)
    player.sight()
    walk_fov=player.eyes.fov
    player.eyes.fov=36.
    farm.milking.hands.gaze=player.global_basis.get_rotation_quaternion()
    farm.pause.options.visibility_changed.connect(uncover)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if farm.saved:
        buttons[0].text="Продолжить"
        fresh=button(page,"Новая игра",renew)
        page.move_child(fresh,buttons[0].get_index()+1)
        arrange()
    if Saves.broken:
        label(open("Сохранение не открылось",320),tr("Начнётся новая игра.\nСтарый файл не стёрт: %s")%Saves.broken.get_file(),0,110,800,28)
        Saves.broken=""
    # After "Новая игра" the farm has loaded without the file.
    if Saves.anew:
        Saves.anew=false
        play.call_deferred()

func fit():
    for panel in [page,dialog]:panel.position=((size-PAGE)*.5).round()
    # Keep the row and signature on the bottom edge, even on a tall screen.
    page.position.y=size.y-PAGE.y+drop
    title.position=Vector2(size.x-page.position.x,PAGE.y)-title.size-INSET
    if is_layout_rtl():title.position.x=INSET.x-page.position.x

func button(parent,caption,action):
    var b=PAPER.new()
    b.text=caption
    b.pressed.connect(action)
    b.add_theme_color_override("font_focus_color",Color("ae3924"))
    parent.add_child(b)
    return b

# The places in this file are for a language that is read from the left, for the others they are turned round.
func place(b,x,y,w,h,font):
    if is_layout_rtl():x=b.get_parent_control().size.x-x
    b.add_theme_font_size_override("font_size",font)
    b.size=Vector2(w,h)
    b.position=(Vector2(x,y)-b.size*.5).round()

func play():
    if leaving:return
    leaving=true
    farm.sound.cue("Away")
    for b in buttons:
        b.mouse_filter=MOUSE_FILTER_IGNORE
        b.focus_mode=FOCUS_NONE
    var player=farm.player
    player.toggle_seat()
    var fade=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    fade.tween_method(depart,0.,1.,.72)
    fade.tween_property(player.eyes,"fov",walk_fov,farm.moves.RISE)

func depart(t):
    drop=150.*t
    page.modulate.a=1.-t
    fit()

func _process(_dt):
    if not leaving or farm.moves.busy():return
    farm.herd.grazing_only=false
    farm.player.set_process_unhandled_input(true)
    farm.upgrades.set_process_input(true)
    farm.hints.get_parent().show()
    if DisplayServer.get_name()!="headless":Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    get_parent().queue_free()

# A larger sheet from the same paper stock as the buttons.
func open(caption,height):
    previous=get_viewport().gui_get_focus_owner()
    page.hide()
    dialog.show()
    var note=PAPER.new()
    note.focus_mode=FOCUS_NONE
    note.mouse_filter=MOUSE_FILTER_IGNORE
    dialog.add_child(note)
    note.size=Vector2(800,height)
    note.position=(PAGE-note.size)*.5
    label(note,caption,0,24,800,42)
    var back=button(note,tr("Назад","menu"),close)
    place(back,400,height-63,220,64,30)
    back.grab_focus()
    return note

func label(parent,caption,x,y,w,font):
    var line=Label.new()
    line.text=caption
    line.add_theme_font_size_override("font_size",font)
    line.add_theme_color_override("font_color",Color("452e24"))
    if x==0:line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    parent.add_child(line)
    line.size.x=w
    line.position=Vector2(parent.size.x-x-w if is_layout_rtl() else x,y)

func close():
    dialog.hide()
    for child in dialog.get_children():child.queue_free()
    page.show()
    if previous:previous.grab_focus()

func controls():
    var note=open("Управление",630)
    var keys={}
    for a in Bindings.keys:keys[a]=tr(Bindings.key(a))
    for i in HELP.size():
        label(note,HELP[i][0].format(keys),48,102+i*51,218,27)
        label(note,HELP[i][1],270,102+i*51,490,26)
        if i==0:continue
        var line=Rule.new(i*31.)
        note.add_child(line)
        line.size=Vector2(704,8)
        line.position=Vector2(48,90+i*51)

func renew():
    var note=open("Новая игра",330)
    label(note,"Ферма начнётся с первого дня.\nСохранённая игра будет стёрта.",0,104,800,28)
    for b in note.get_children():if b is Button:place(b,270,267,220,64,30)
    place(button(note,"Начать заново",restart),530,267,260,64,30)

func restart():
    Saves.anew=true
    get_tree().reload_current_scene()

# The sheet of the menu on Esc.
func settings():
    page.hide()
    farm.pause.options.show()

func uncover():
    if farm.pause.options.visible or leaving:return
    page.show()
    buttons[1].grab_focus()

func leave():
    get_tree().quit()

func _unhandled_key_input(event):
    if leaving or farm.pause.options.visible or not event.pressed or event.echo:return
    if dialog.visible:
        if event.is_action_pressed("ui_cancel"):close()
        else:return
    elif event.is_action_pressed("ui_accept"):
        get_viewport().set_input_as_handled()
        play()
        return
    elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
        buttons[0].grab_focus()
    else:return
    get_viewport().set_input_as_handled()
