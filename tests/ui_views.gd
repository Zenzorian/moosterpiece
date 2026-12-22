extends "res://tests/views.gd"

# The font and the paper button: the Tab menu, a hint over the game, and the four states of the button.
func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var cam=farm.player.eyes
    farm.player.set_physics_process(false)
    farm.player.set_process_input(false)
    for n in [farm.herd,farm,farm.machines,farm.milking]:n.set_process(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.herd.pose(0.)
    farm.machines.show_state(0.)
    farm.milking._process(0.)
    farm.hints.text="E — сесть      R — намылить тряпку\nМоет за 4,5 с, ведра хватает на 6 коров"
    farm.purse.text="Деньги  1300\nTab   Прокачка"
    await view(cam,"UiHint",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    farm.hints.text=""
    farm.money=260
    farm.upgrades.level.milk=3
    farm.upgrades.level.hands=1
    farm.upgrades.menu.show()
    farm.upgrades.refresh()
    await view(cam,"UiMenu",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    # The longest names and descriptions: every branch at the end of its second stage.
    for b in farm.upgrades.BRANCHES:farm.upgrades.level[b.key]=4
    farm.upgrades.refresh()
    await view(cam,"UiMenuLong",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    farm.upgrades.menu.hide()
    var ui=CanvasLayer.new()
    root.add_child(ui)
    var back=ColorRect.new()
    back.color=Color("ead9b2")
    back.set_anchors_preset(Control.PRESET_FULL_RECT)
    ui.add_child(back)
    for i in 4:for j in 2:
        var b=preload("res://scripts/paper_button.gd").new()
        b.text=["Купить","Открыть слоты 2–4 · Buy"][j]
        b.position=Vector2(60+j*260,60+i*110)
        b.disabled=i==3
        back.add_child(b)
        await process_frame
        # The mouse is not driven here, so the state is set by hand.
        if i==1 or i==2:b.paper.material.set_shader_parameter("mode",[2,1][i-1])
    await view(cam,"UiButton",Vector3(-8.73,1.6,-2.),Vector3(-8.83,.9,-5.88),57)
    quit()
