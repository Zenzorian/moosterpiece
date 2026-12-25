extends SceneTree
# Development only. Open with -s res://tests/daylight_lab.gd
const VIEWS=preload("res://tests/daylight_views.gd").SHOTS
var farm
var bar=HSlider.new()
var readout=Label.new()
var play=CheckButton.new()
var selected=OptionButton.new()

func _initialize():
    run.call_deferred()

func action(row,caption,callback):
    var button=CheckButton.new()
    button.text=caption
    button.toggled.connect(callback)
    row.add_child(button)
    return button

func run():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.set_process(false)
    farm.player.set_physics_process(false)
    farm.player.set_process_unhandled_input(false)
    farm.upgrades.set_process_input(false)
    farm.hints.get_parent().hide()
    farm.milking.hands.hide()
    farm.player.boots.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    var layer=CanvasLayer.new()
    root.add_child(layer)
    var panel=PanelContainer.new()
    layer.add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    panel.grow_vertical=Control.GROW_DIRECTION_BEGIN
    var box=VBoxContainer.new()
    panel.add_child(box)
    var row=HBoxContainer.new()
    box.add_child(row)
    for key in VIEWS:selected.add_item(key)
    selected.item_selected.connect(camera)
    row.add_child(selected)
    row.add_child(play)
    play.text="Пуск"
    bar.max_value=1000
    bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    row.add_child(bar)
    row.add_child(readout)
    readout.custom_minimum_size.x=80.
    bar.value_changed.connect(func(_v):refresh())
    var cycle=farm.daylight_cycle
    action(row,"Исходный свет",func(on):
        cycle.original=on
        refresh())
    var options=HFlowContainer.new()
    box.add_child(options)
    var names={light="Солнце",sky="Небо",air="Дымка",paper="Бумага и Glow",clouds="Тени облаков",lamps="Окна и лампы",details="Детали"}
    for key in names:
        var button=action(options,names[key],toggle.bind(key))
        button.set_pressed_no_signal(true)
    camera(1)
    selected.select(1)
    refresh()

func toggle(on,key):
    farm.daylight_cycle.enabled[key]=on
    refresh()

func camera(index):
    var v=VIEWS.values()[index]
    var cam=farm.player.eyes
    cam.global_position=v[0]
    cam.look_at(v[1])
    cam.fov=v[2]

func refresh():
    readout.text=" %.1f %%"%(bar.value*.1)
    farm.daylight(bar.value*.001)

var tick=0.
func _process(dt):
    if play.button_pressed:
        tick+=dt*35.
        if tick>=1.:
            bar.value=fmod(bar.value+floor(tick),1001.)
            tick=fmod(tick,1.)
    return false
