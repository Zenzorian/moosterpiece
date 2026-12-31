extends "res://tests/views.gd"

# The font and the paper button: the Tab menu, a hint over the game, the menu on Esc with its sheets, and the four states of the button.
func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var cam=farm.player.eyes
    farm.player.set_physics_process(false)
    farm.player.set_process_unhandled_input(false)
    for n in [farm.herd,farm,farm.machines,farm.milking]:n.set_process(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.herd.pose(0.)
    farm.machines.show_state(0.)
    farm.milking._process(0.)
    farm.hints.text="ЛКМ   Доить: зажать и тянуть мышь вниз, потом отпустить     Ведро 4.5 / 10 л\nE   Встать     F   Следующая корова     R   Смочить тряпку"
    farm.purse.text="Деньги  1300\nTab   Прокачка"
    await view(cam,"UiHint",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    farm.hints.text=""
    farm.purse.text=""
    # The upgrade sheet: the first day, the middle of the game, almost everything bought.
    var up=farm.upgrades
    farm.money=70
    up.menu.show()
    up.menu.refresh()
    await view(cam,"UiMenu",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    for key in ["pull","both","basin","dip2","sprint","pail16","step15","quick1","quick2","water4","water6"]:up.level[key]=1
    farm.money=1240
    up.menu.choose("rhythm1")
    await create_timer(1.).timeout
    await view(cam,"UiMenuMiddle",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    for key in up.SKILLS:up.level[key]=1
    for key in ["label","bay2","bay3","bay4"]:up.level[key]=0
    up.level.pump2=0
    farm.money=120
    up.menu.choose("bay2")
    await create_timer(1.).timeout
    await view(cam,"UiMenuLate",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    up.menu.hide()
    # The keys: the first ones, one of them asked for, then long names and every button of the mouse, there and in the hints.
    var c=farm.pause.controls
    farm.pause.toggle()
    await view(cam,"UiPause",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    farm.pause.options.show()
    farm.pause.options.step("meter",1)
    await view(cam,"UiSettings",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    farm.pause.options.hide()
    c.show()
    await view(cam,"UiKeys",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    c.ask(c.rows.find_key(["next",0]))
    await view(cam,"UiKeysAsk",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    for way in [["use",KEY_SPACE],["next",KEY_BACKSPACE],["milk",-MOUSE_BUTTON_RIGHT],["skills",-MOUSE_BUTTON_MIDDLE],["seat",-MOUSE_BUTTON_XBUTTON1],["hints",KEY_KP_ENTER],["run",KEY_CTRL]]:
        c.ask(c.rows.find_key([way[0],0]))
        var e=InputEventMouseButton.new() if way[1]<0 else InputEventKey.new()
        if way[1]<0:e.button_index=-way[1]
        else:e.physical_keycode=way[1]
        e.pressed=true
        c._input(e)
    c.ask(c.rows.find_key(["forward",0]))
    var taken=InputEventKey.new()
    taken.physical_keycode=KEY_S
    taken.pressed=true
    c._input(taken)
    await view(cam,"UiKeysChanged",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    c.hide()
    farm.pause.toggle()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    farm.hints.text="ЛКМ   Доить: зажать и тянуть мышь вниз, потом отпустить     Ведро 4.5 / 10 л\nE   Встать     F   Следующая корова     R   Смочить тряпку"
    farm.purse.text="Деньги  1300\nTab   Прокачка"
    farm.purse.show()
    await view(cam,"UiHintChanged",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    farm.hints.text=""
    farm.purse.text=""
    up.menu.show()
    up.menu.choose("sprint")
    await view(cam,"UiMenuKeys",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    up.menu.hide()
    print("Keys of this layout: ",[KEY_Q,KEY_E,KEY_SEMICOLON,KEY_SLASH,KEY_1].map(c.Bindings.label))
    var ui=CanvasLayer.new()
    root.add_child(ui)
    var back=ColorRect.new()
    back.color=Color("ead9b2")
    back.set_anchors_preset(Control.PRESET_FULL_RECT)
    ui.add_child(back)
    for i in 4:for j in 2:
        var b=preload("res://scripts/paper_button.gd").new()
        b.text=["Купить","Длинная надпись · Buy"][j]
        b.position=Vector2(60+j*260,60+i*110)
        b.disabled=i==3
        back.add_child(b)
        await process_frame
        # The mouse is not driven here, so the state is set by hand.
        if i==1 or i==2:b.paper.material.set_shader_parameter("mode",[2,1][i-1])
    await view(cam,"UiButton",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    quit()
