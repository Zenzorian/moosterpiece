extends SceneTree

# The menu on Esc and the settings: the game stands still under the menu, every row changes the engine at once, the choice is kept in a
# file of the test and a spoiled one does no harm. With a window it also tries the sizes and the ways to show the game.
const Settings=preload("res://scripts/settings.gd")
const FILE="user://settings_test.cfg"
var farm
var failures=[]
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)
func tap(code):
    for down in [true,false]:
        var e=InputEventKey.new()
        e.physical_keycode=code
        e.keycode=code
        e.pressed=down
        root.push_input(e)
        await process_frame
func loudness(bus):
    return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))

func run():
    root.size=Vector2i(1440,810)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var menu=farm.pause
    var o=menu.options
    check(Settings.path=="" and Settings.values==Settings.FIRST,"A test does not read the settings of the player")
    check(ProjectSettings.get_setting("application/run/max_fps")==Settings.FIRST.fps,"The first limit is that of the project")
    check(Vector2i(ProjectSettings.get_setting("display/window/size/window_width_override"),ProjectSettings.get_setting("display/window/size/window_height_override"))==Settings.wide(Settings.FIRST.window),"So is the first window")
    check(ProjectSettings.get_setting("display/window/size/mode.template")==Settings.MODES[Settings.FIRST.mode] and Settings.MODES[Settings.FIRST.mode]==Window.MODE_EXCLUSIVE_FULLSCREEN,"A build opens on the whole screen")
    check(Settings.FIRST.full==0 and Settings.says("full")=="%d x %d"%[Settings.screen_size().x,Settings.screen_size().y],"In the resolution of the monitor: %s"%Settings.says("full"))
    DirAccess.remove_absolute(FILE)
    for i in 5:await process_frame
    # The menu.
    await tap(KEY_ESCAPE)
    check(menu.row.visible and paused and not farm.hints.get_parent().visible,"Esc opens the menu and stops the game")
    var clock=farm.herd.clock
    var sun=farm.sound.clock
    for i in 10:await process_frame
    check(farm.herd.clock==clock and farm.sound.clock==sun,"Nothing goes on under the menu")
    check(farm.sound.music.can_process() and not farm.sound.can_process(),"Only the music does")
    await tap(KEY_TAB)
    await tap(KEY_E)
    check(not farm.upgrades.menu.visible and not farm.player.seated,"The keys of the game are asleep")
    await tap(KEY_ESCAPE)
    check(not menu.shade.visible and not paused and farm.hints.get_parent().visible,"Esc goes back to the game")
    await process_frame
    check(farm.herd.clock>clock,"The game goes on")
    await tap(KEY_ESCAPE)
    menu.buttons[1].grab_focus()
    menu.buttons[1].pressed.emit()
    check(o.visible and not menu.row.visible,"The settings cover the menu")
    # A window of another shape: the paper stays under the rows, also of the sheet that is closed.
    for shape in [Vector2i(1280,960),Vector2i(2560,1080),Vector2i(900,1200),Vector2i(1440,810)]:
        root.size=shape
        for i in 2:await process_frame
        for sheet in [o,menu.controls]:check(sheet.page.get_global_rect().get_center().distance_to(root.get_visible_rect().get_center())<1.5,"The paper is in the middle at %s: %s"%[shape,sheet.page.get_global_rect()])
    # The mouse takes the drawn head of a slider and pulls it.
    await process_frame
    var bar=o.sliders.music
    var at=func(share):return bar.get_global_rect().position+Vector2(bar.WIDE*.5+share*(bar.size.x-bar.WIDE),bar.size.y*.5)
    for e in [InputEventMouseButton.new(),InputEventMouseMotion.new(),InputEventMouseButton.new()]:
        e.position=at.call(1. if e is InputEventMouseButton and bar.value==1. else .6)
        if e is InputEventMouseButton:
            e.button_index=MOUSE_BUTTON_LEFT
            e.pressed=bar.value==1.
        else:e.button_mask=MOUSE_BUTTON_MASK_LEFT
        root.push_input(e,true)
    check(is_equal_approx(bar.value,.6) and is_equal_approx(Settings.values.music,.6) and o.texts.music.text=="60%","The slider follows the mouse: %s"%bar.value)
    bar.value=1.
    # The rows.
    Settings.path=FILE
    o.sliders.sound.value=.5
    check(is_equal_approx(loudness("Master"),.25) and is_equal_approx(loudness("Music"),1.) and o.texts.sound.text=="50%","Everything is quieter")
    o.sliders.music.value=0.
    check(loudness("Music")==0. and is_equal_approx(loudness("Farm"),1.),"The music is silent, the farm is not")
    check(o.texts.fps.text=="120","The first limit is on the sheet")
    o.arrows.fps[1].pressed.emit()
    check(Engine.max_fps==144 and o.texts.fps.text=="144","A higher limit")
    for i in 9:o.step("fps",1)
    check(Engine.max_fps==0 and o.arrows.fps[1].disabled and o.texts.fps.text=="Без предела","No limit is the last one")
    for i in 9:o.step("fps",-1)
    check(Engine.max_fps==30 and o.arrows.fps[0].disabled and not o.arrows.fps[1].disabled,"30 is the first one")
    o.step("sync",-1)
    check(Settings.values.sync==1 and o.texts.sync.text=="Быстрая" and o.note.text==o.CALM,"Fast vertical sync")
    o.step("sync",-1)
    check(Settings.values.sync==0 and o.texts.sync.text=="Выключена" and o.note.text==o.TORN,"No vertical sync, and the sheet says what that does")
    # The counter of frames: hidden at first, seen under the menu too.
    check(not farm.meter.is_visible_in_tree() and o.texts.meter.text=="Выключен","No counter at first")
    o.step("meter",1)
    for i in 3:await process_frame
    check(farm.meter.is_visible_in_tree() and farm.meter.text=="FPS  %d"%Engine.get_frames_per_second() and o.texts.meter.text=="Включён","The counter works while the game stands: %s"%farm.meter.text)
    check(o.page.get_global_rect().size.y<=root.get_visible_rect().size.y,"The sheet fits the screen: %s"%o.page.get_global_rect())
    # The percent the farm is drawn at: the game chooses it until the player does.
    check(o.texts.adaptive.text=="Включён" and o.texts.scale.text=="100%" and o.arrows.scale.all(func(b):return b.disabled),"The game chooses the percent: %s"%o.texts.scale.text)
    Settings.auto=77
    for i in 2:await process_frame
    check(o.texts.scale.text=="77%","And the sheet follows it: %s"%o.texts.scale.text)
    o.step("adaptive",-1)
    check(o.texts.adaptive.text=="Выключен" and o.texts.scale.text=="100%" and not o.arrows.scale[0].disabled and o.arrows.scale[1].disabled,"Now the player does")
    o.step("scale",-1)
    check(is_equal_approx(root.scaling_3d_scale,.87) and o.texts.scale.text=="87%","One step down: %s"%o.texts.scale.text)
    o.step("scale",1)
    # The low quality takes the pass of the air and the far land away and gives them back.
    var air=farm.player.eyes.get_node("Valley air")
    var far=farm.get_node("Alpine meadow").get_children().filter(func(n):return n.name.begins_with("Far "))
    var spare=farm.get_node("Valley/Wind in the grass").get_children().filter(func(n):return n.name.begins_with("Spare "))
    var sky=farm.daylight_cycle.sky
    var sky_glows=func():return farm.get_node("Summer").environment.glow_enabled
    var same=func(on):return air.visible==on and far.all(func(n):return n.visible==on) and spare.all(func(n):return n.visible==on) and (sky.get_shader_parameter("far_on")==true)!=on and sky_glows.call()==on and root.screen_space_aa==(Viewport.SCREEN_SPACE_AA_SMAA if on else Viewport.SCREEN_SPACE_AA_FXAA) and (farm.sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)==on
    var grain=farm.get_node("Canvas/Paper grain")
    var fibre=farm.grade.get_shader_parameter("paper")
    var view_lod=root.mesh_lod_threshold
    var distance=farm.sun.directional_shadow_max_distance
    check(far.size()==25 and spare.size()==28 and same.call(true) and o.texts.quality.text=="Высокое","The high quality is the first: %d"%far.size())
    # The medium one keeps the paper, glow and atmospheric perspective.
    o.step("quality",-1)
    check(Settings.values.quality==2 and o.texts.quality.text=="Среднее" and not o.arrows.quality[0].disabled and not o.arrows.quality[1].disabled,"The medium quality is between the two")
    check(not air.visible and far.all(func(n):return n.visible) and not sky.get_shader_parameter("far_on") and sky_glows.call() and spare.all(func(n):return not n.visible),"It keeps the far land and glow with a thin lawn and material fog")
    check(farm.sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and farm.sun.light_angular_distance==0. and root.screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED,"Its shadows are simple, and there is no SMAA")
    check(farm.sun.shadow_enabled and farm.sun.directional_shadow_max_distance<distance and root.mesh_lod_threshold>view_lod,"Medium simplifies distant meshes and keeps nearby shadows")
    check(grain.visible and root.use_taa and farm.grade.shader==preload("res://shaders/canvas_medium.gdshader") and fibre!=null and farm.grade.get_shader_parameter("paper")==fibre,"Medium keeps temporal smoothing and uses lighter paper")
    Settings.path=FILE
    Settings.begin(FILE)
    check(Settings.values.quality==2,"The file keeps it")
    o.step("quality",-1)
    check(o.arrows.quality[0].disabled and same.call(false) and sky.get_shader_parameter("far_view")!=null and o.texts.quality.text=="Низкое","The low one has a picture of the far land")
    check(not farm.sun.shadow_enabled and not grain.visible and not root.use_taa,"Low skips sun shadows, paper and TAA")
    for pair in [[0.,0.],[.06,.5],[.5,3.],[1.,6.]]:
        farm.daylight(pair[0])
        check(is_equal_approx(sky.get_shader_parameter("far_hour"),pair[1]),"Its state of the day at %.2f: %s"%[pair[0],sky.get_shader_parameter("far_hour")])
    # A resolution of a bigger monitor counts as that of this one.
    Settings.values.full=4320
    o.show_values()
    check(o.arrows.size[1].disabled and o.arrows.size[0].disabled==(Settings.choices("full").size()==1),"No step up from the resolution of the screen")
    o.step("size",1)
    check(Settings.values.full==0,"And none down to the lowest: %d"%Settings.values.full)
    if DisplayServer.get_name()!="headless":await screens(o)
    # The next start.
    var kept=Settings.values.duplicate()
    Settings.begin(FILE)
    check(Settings.values==kept and Engine.max_fps==30,"The file brings the choice back: %s"%Settings.values)
    # What a build reads of it before the window opens.
    for i in Settings.MODES.size():
        Settings.put("mode",i)
        var early=ConfigFile.new()
        early.load(FILE)
        check(early.get_value("display","window/size/mode.template")==Settings.MODES[i],"The next start of a build opens in mode %d at once"%i)
    var bad=ConfigFile.new()
    for pair in [["sound",7.],["music","loud"],["mode",9],["window",-3],["full",1],["quality",3],["scale",70],["adaptive",1],["sync",true],["fps",-60],["meter",1]]:bad.set_value("settings",pair[0],pair[1])
    bad.save(FILE)
    Settings.begin(FILE)
    check(Settings.values==Settings.FIRST,"A spoiled file changes nothing: %s"%Settings.values)
    o.step("fps",1)
    Settings.restore()
    o.show_values()
    Settings.begin(FILE)
    check(Settings.values==Settings.FIRST and Engine.max_fps==120 and loudness("Master")==1.,"The first settings are back and kept")
    farm.quality()
    check(same.call(true),"And the high quality with them")
    check(farm.sun.shadow_enabled and farm.sun.directional_shadow_max_distance==distance and root.mesh_lod_threshold==view_lod,"The full range of shadows and original detail return")
    check(root.use_taa and grain.visible and farm.grade.shader==preload("res://shaders/canvas.gdshader") and farm.grade.get_shader_parameter("paper")==fibre,"Full air, paper and TAA return")
    Settings.path="user://no such folder/settings.cfg"
    o.step("fps",1)
    check("не записан" in o.note.text and Engine.max_fps==144,"The sheet says when the file is not written")
    Settings.path=""
    Settings.restore()
    await tap(KEY_ESCAPE)
    check(not o.visible and menu.row.visible and paused and root.gui_get_focus_owner()==menu.buttons[1],"Esc goes back to the menu")
    menu.buttons[0].pressed.emit()
    check(not paused and not menu.shade.visible,"And the first button to the game")
    DirAccess.remove_absolute(FILE)
    print("Settings checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)

# The system needs a moment to change the window.
func screens(o):
    var room=Settings.screen_size()
    print("Screen ",room,", windows ",Settings.choices("window"),", whole screen ",Settings.choices("full"))
    Settings.put("mode",0)
    await create_timer(1.).timeout
    for h in Settings.choices("window"):
        Settings.put("window",h)
        await create_timer(.5).timeout
        check(root.size==Settings.wide(h) and root.scaling_3d_scale==1.,"A window of %d: %s"%[h,root.size])
    for i in [1,2]:
        Settings.put("mode",i)
        await create_timer(2.).timeout
        o.show_values()
        check(root.mode==Settings.MODES[i] and root.scaling_3d_scale==1. and o.texts.size.text=="%d x %d"%[room.x,room.y],"%s: mode %d, %s, %s"%[Settings.says("mode"),root.mode,root.size,o.texts.size.text])
        o.step("size",-3)
        check(root.scaling_3d_scale<1.,"The farm is drawn smaller: %.2f, %s"%[root.scaling_3d_scale,o.texts.size.text])
        await create_timer(.3).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://previews/Settings%d.png"%i)
        Settings.put("full",0)
    Settings.put("window",720)
    Settings.put("mode",0)
    await create_timer(2.).timeout
    check(root.mode==Window.MODE_WINDOWED and root.size==Settings.wide(720) and root.scaling_3d_scale==1.,"Back in the window: %s"%root.size)
