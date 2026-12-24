extends Control

const PAPER=preload("res://scripts/paper_button.gd")
const PAGE=Vector2(1440,810)
const INSET=Vector2(40,28)
const ACTIONS=["Играть","Настройки","Управление","Выход"]
const HELP=[
    ["WASD или стрелки","Идти"],
    ["Мышь","Осмотреться"],
    ["E","Сесть или встать"],
    ["R","Взять ведро или смочить тряпку"],
    ["ЛКМ","Мыть или тянуть вниз для дойки"],
    ["F","Отпустить корову"],
    ["Tab","Открыть мастерство"],
    ["Esc","Освободить курсор"]
]

@onready var farm=$"../.."
var leaving=false
var drop=0.
var walk_fov=0.
var page=Control.new()
var title=TextureRect.new()
var buttons=[]
var dialog=Control.new()
var previous

func _ready():
    farm.ready.connect(begin)
    title.texture=preload("res://art/menu/Wide.png")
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
    fit()
    var widths=[275,230,230,165]
    var left=INSET.x
    for i in 4:
        place(buttons[i],left+widths[i]*.5,PAGE.y-INSET.y-title.size.y*.5,widths[i],80 if i==0 else 68,38 if i==0 else 31)
        left+=widths[i]+20

# This menu is a layer of the farm. The player, camera and herd stay alive after it leaves.
func begin():
    var player=farm.player
    player.set_process_input(false)
    farm.upgrades.set_process_input(false)
    farm.hints.get_parent().hide()
    farm.herd.grazing_only=true
    player.global_position=player.bench.to_global(Vector3(0.,.02,.9))
    player.toggle_seat()
    farm.moves.finish()
    # Look through the west gate from the seated eye position.
    player.rotation.y=player.bench.global_rotation.y+PI-.68
    player.eyes.rotation.x=deg_to_rad(2.)
    player.sight()
    walk_fov=player.eyes.fov
    player.eyes.fov=36.
    farm.milking.hands.gaze=player.global_basis.get_rotation_quaternion()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func fit():
    var k=minf(size.x/PAGE.x,size.y/PAGE.y)
    for panel in [page,dialog]:
        panel.scale=Vector2.ONE*k
        panel.position=((size-PAGE*k)*.5).round()
    # Keep the row and signature on the bottom edge, even on a tall screen.
    if k<=0.:return
    page.position.y=size.y-(PAGE.y-drop)*k
    title.position=Vector2((size.x-page.position.x)/k,PAGE.y)-title.size-INSET

func button(parent,caption,action):
    var b=PAPER.new()
    b.text=caption
    b.pressed.connect(action)
    b.add_theme_color_override("font_focus_color",Color("ae3924"))
    parent.add_child(b)
    return b

func place(b,x,y,w,h,font):
    b.add_theme_font_size_override("font_size",font)
    b.size=Vector2(w,h)
    b.position=(Vector2(x,y)-b.size*.5).round()

func play():
    if leaving:return
    leaving=true
    for b in buttons:
        b.mouse_filter=MOUSE_FILTER_IGNORE
        b.focus_mode=FOCUS_NONE
    var player=farm.player
    player.toggle_seat()
    # One short walk towards the milking deck, starting after the ordinary rise.
    var work=player.seat.global_position
    var step=(work-player.standing).slide(Vector3.UP).normalized()*1.4
    farm.moves.queue.append({time=.95,stand=player.standing+step,face=work+Vector3.UP*.8})
    var fade=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    fade.tween_method(depart,0.,1.,.72)
    fade.tween_property(player.eyes,"fov",walk_fov,1.35)

func depart(t):
    drop=150.*t
    page.modulate.a=1.-t
    fit()

func _process(_dt):
    if not leaving or farm.moves.busy():return
    farm.herd.grazing_only=false
    farm.player.set_process_input(true)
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
    var back=button(note,"Назад",close)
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
    line.position=Vector2(x,y)
    line.size.x=w

func close():
    dialog.hide()
    for child in dialog.get_children():child.queue_free()
    page.show()
    if previous:previous.grab_focus()

func controls():
    var note=open("Управление",630)
    for i in HELP.size():
        label(note,HELP[i][0],48,102+i*51,218,27)
        label(note,HELP[i][1],270,102+i*51,490,26)

func settings():
    var note=open("Настройки",420)
    var screen=button(note,"",toggle_screen)
    var sync=button(note,"",toggle_sync)
    screen.name="Screen"
    sync.name="Sync"
    show_modes(note)
    place(screen,400,145,500,68,30)
    place(sync,400,235,500,68,30)

func show_modes(note):
    var full=get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
    var sync=DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED
    note.get_node("Screen").text="Режим экрана  ·  "+("полный экран" if full else "в окне")
    note.get_node("Sync").text="Вертикальная синхронизация  ·  "+("вкл." if sync else "выкл.")

func toggle_screen():
    var window=get_window()
    window.mode=Window.MODE_WINDOWED if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
    show_modes(dialog.get_child(0))

func toggle_sync():
    var off=DisplayServer.window_get_vsync_mode()==DisplayServer.VSYNC_DISABLED
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if off else DisplayServer.VSYNC_DISABLED)
    show_modes(dialog.get_child(0))

func leave():
    get_tree().quit()

func _unhandled_key_input(event):
    if leaving or not event.pressed or event.echo:return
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
