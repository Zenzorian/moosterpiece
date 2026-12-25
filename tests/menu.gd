extends SceneTree
# Run with --fixed-fps 60. A graphical run also captures the transition.
var failed=false

func _initialize():
    check.call_deferred()

func expect(ok,message):
    if not ok:
        push_error(message)
        failed=true

func key(code):
    var event=InputEventKey.new()
    event.keycode=code
    event.physical_keycode=code
    event.pressed=true
    root.push_input(event,true)
    event.pressed=false
    root.push_input(event,true)

func click(button):
    var event=InputEventMouseButton.new()
    event.button_index=MOUSE_BUTTON_LEFT
    event.position=button.get_global_rect().get_center()
    event.pressed=true
    root.push_input(event,true)
    event.pressed=false
    root.push_input(event,true)

func shot(label):
    if DisplayServer.get_name()=="headless":return
    await RenderingServer.frame_post_draw
    var file="res://previews/Opening%s.png"%label
    expect(root.get_texture().get_image().save_png(file)==OK,file)

func check_row(menu):
    var first=root.size
    for window in [Vector2i(1280,720),Vector2i(1024,768),Vector2i(2560,1080),Vector2i(900,1200)]:
        root.size=window
        await process_frame
        var signature=menu.title.get_global_rect()
        expect(is_equal_approx(minf(menu.size.x/1440.,menu.size.y/810.),1.),"The canvas is stretched at %s: %s"%[window,menu.size])
        expect((menu.size-signature.end-menu.INSET).length()<1.5,"Signature inset at %s"%window)
        var right=0.
        for b in menu.buttons:
            var area=b.get_global_rect()
            expect(area.position.x>right and area.end.x<signature.position.x,"Overlap at %s"%window)
            expect(absf(area.get_center().y-signature.get_center().y)<1.,"Button row at %s"%window)
            right=area.end.x
    root.size=first
    await process_frame

func check():
    var farm=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
    root.add_child(farm)
    current_scene=farm
    var menu=farm.get_node("Opening/Menu")
    var p=farm.player
    var eyes=p.eyes
    var herd=farm.herd
    var ui=farm.hints.get_parent()
    expect(p.resting and not farm.moves.busy(),"Already sitting")
    expect(p.bench.global_basis.z.is_equal_approx(Vector3.LEFT),"West-facing seat")
    expect(p.bench.global_transform.is_equal_approx(farm.get_node("Courtyard/Windfalls").global_transform),"Basket on the bench")
    expect(absf(eyes.global_position.y-1.2)<.025 and eyes.current,"First-person seated view")
    var ahead=p.bench.global_basis.z
    expect((-p.global_basis.z).dot(ahead)>.9999,"Looking square to the bench")
    await process_frame
    await check_row(menu)
    for i in 20:await process_frame
    expect(not ui.visible and not p.is_processing_unhandled_input() and not farm.upgrades.is_processing_input(),"No game input or HUD")
    expect(herd.grazing_only and herd.clock>0. and not herd.went.has(true) and herd.progress()==0.,"Grazing before work")
    await shot("1Menu")
    for i in [1,2]:
        click(menu.buttons[i])
        await process_frame
        var sheet=farm.pause.options if i==1 else menu.dialog
        expect(sheet.visible and not menu.page.visible,"Open panel")
        key(KEY_ENTER)
        key(KEY_RIGHT)
        expect(not menu.leaving,"The menu under the panel is asleep")
        if not sheet.visible:click(menu.buttons[i])
        await shot("Panel%d"%i)
        key(KEY_ESCAPE)
        await process_frame
        expect(not sheet.visible and menu.page.visible and not paused,"Close panel")
    key(KEY_TAB)
    key(KEY_E)
    expect(p.resting and not farm.upgrades.menu.visible,"Gameplay keys blocked")
    var top=menu.title.get_global_rect().position.y
    if "--keyboard" in OS.get_cmdline_user_args():
        menu.buttons[0].grab_focus()
        key(KEY_ENTER)
    else:click(menu.buttons[0])
    expect(menu.leaving and not p.resting and farm.moves.busy(),"Rise on Play")
    var start=p.standing
    var menu_fov=menu.walk_fov
    var previous=eyes.global_position
    var fading=false
    var speed=Vector3.ZERO
    var jolt=0.
    for i in 300:
        await process_frame
        if not is_instance_valid(menu):break
        expect(previous.distance_to(eyes.global_position)<.12,"Camera jumped")
        expect((-p.global_basis.z).dot(ahead)>.9999,"Getting up square to the bench")
        jolt=maxf(jolt,((eyes.global_position-previous)*60.-speed).length()*60.)
        speed=(eyes.global_position-previous)*60.
        previous=eyes.global_position
        if not fading and menu.page.modulate.a<.75:
            expect(menu.page.modulate.a>0. and menu.title.get_global_rect().position.y>top,"Slide and fade")
            fading=true
            await shot("2Fade")
    expect(jolt<8.,"The camera jolts: %.1f m/s2"%jolt)
    expect(fading and not is_instance_valid(menu),"Opening completed")
    for i in 8:await process_frame
    expect(current_scene==farm and root.get_camera_3d()==eyes,"Same farm and camera")
    expect(not farm.moves.busy() and p.is_processing_unhandled_input() and farm.upgrades.is_processing_input() and ui.visible,"Controls restored")
    expect(not p.get_node("Capsule").disabled and eyes.global_position.y>1.45,"Standing with collision")
    expect(p.global_position.distance_to(start)<.05 and (-p.global_basis.z).dot(ahead)>.9999,"Stays before the bench, looking ahead")
    expect(is_equal_approx(eyes.fov,menu_fov),"Field of view of the game")
    expect(not herd.grazing_only and herd.went.has(true),"First round started")
    await shot("3Stand")
    print("Menu checks: ","FAILED" if failed else "OK")
    quit(1 if failed else 0)
