extends SceneTree
# Run with --headless --fixed-fps 60. The saved game: what is written comes back, the day goes on the same way, a damaged file does no
# harm, and the menus save, load and begin anew. The file of the player is not touched.
const Saves=preload("res://scripts/saves.gd")
const FILE="user://test_farm.save"
var fails=0

func _initialize():
    run.call_deferred()

func check(ok,message):
    if ok:return
    fails+=1
    push_error("FAIL: "+message)

func clean():
    for end in ["",".new",".broken"]:DirAccess.remove_absolute(FILE+end)

func stage():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for node in [farm,farm.herd,farm.milking,farm.machines,farm.moves,farm.player]:
        node.set_process(false)
        node.set_physics_process(false)
    return farm

func drop(farm):
    root.remove_child(farm)
    farm.free()

# Play without hands: every cow that waits is milked and let go.
func play(farm,seconds,dt=.1):
    for i in roundi(seconds/dt):
        farm.herd.advance(dt)
        for k in 4:
            var j=farm.herd.held[k]
            if farm.machines.standing(j) and farm.herd.tray in [0.,1.] and i%40==0:farm.herd.release(k)
    farm.herd.pose(farm.herd.clock)

func same(a,b,where):
    for k in a:
        if a[k] is Dictionary:same(a[k],b[k],k)
        else:check(a[k]==b[k],"%s/%s differs"%[where,k])

func run():
    clean()
    var farm=stage()
    Saves.path=FILE
    check(Saves.read()==null and not farm.saved and Saves.broken=="","A first start has no file")
    farm.money=100000
    # As in a farm from before 31.12.2026: two hands and 15 cows without all the side shoots that they need now. They stay bought.
    for k in ["quick1","pull","both","pail16","step15","herd15","milk8","warm"]:farm.upgrades.level[k]=1
    farm.upgrades.apply()
    farm.money=1234
    farm.due=.4
    farm.day=3
    farm.set_level(farm.Fill.FRESH)
    farm.cloud(.5)
    play(farm,100.)
    # A moment with cows on every part of the way and one that waits.
    for i in 300:
        if [farm.herd.IN,farm.herd.STALL,farm.herd.OUT].all(func(p):return p in farm.herd.phase) and farm.herd.at_stool>=0:break
        play(farm,1.)
    # The player sits there and milks, the pail is under the cow.
    var milked=farm.herd.at_stool
    farm.player.seated=true
    farm.milking.dirt[milked]=0.
    for i in 100:if farm.herd.tray<1.:farm.herd.advance(.05)
    farm.herd.pose(farm.herd.clock)
    check(milked>=0 and farm.herd.at_stool==milked and farm.milk_pail.position.is_equal_approx(farm.UNDER),"Saved in the middle of the milking")
    var j=farm.herd.held.find_custom(func(c):return c>=0)
    farm.milking.pail=7.5
    farm.milking.milk[2]=[0.,.3,1.,1.5]
    farm.milking.dirt[4]=0.
    farm.milking.soil[4].fill(0.)
    check([farm.herd.IN,farm.herd.STALL,farm.herd.OUT].all(func(p):return p in farm.herd.phase),"Cows everywhere: %s"%[farm.herd.phase])
    var start=Time.get_ticks_usec()
    check(Saves.write(farm),"Written")
    print("writing %.1f ms, %d KB"%[(Time.get_ticks_usec()-start)/1000.,FileAccess.get_file_as_bytes(FILE).size()/1024])
    check(not FileAccess.file_exists(FILE+".new"),"The new file took the place of the old one")
    var before=Saves.collect(farm)
    # The next farm finds the file by itself.
    var next=stage()
    check(next.saved,"The file is read")
    same(before,Saves.collect(next),"load")
    check(next.herd.get_child_count()==15 and next.milking.capacity==24. and next.milking.both and next.herd.pace==1.5,"The skills work again")
    check(next.pail.get_node("Fresh water").visible and is_equal_approx(next.murk,.5),"The water in the pail")
    check(next.carried==null and not next.player.seated,"Empty hands")
    check(next.herd.at_stool==milked and next.milking.pail==7.5 and next.milk_pail.position.is_equal_approx(farm.PARKED),"The cow waits, the milk pail stands beside the stool")
    farm.player.seated=false
    farm.herd.tray=0.
    check(absf(next.daylight_cycle.phase-next.herd.progress())<.001,"The sun is in its place")
    for c in 15:
        check(next.herd.get_child(c).position.distance_to(farm.herd.get_child(c).position)<.05,"Cow %d stands elsewhere"%c)
        for k in 4:check(next.herd.hooves[c][k].at.distance_to(next.herd.get_child(c).position)<1.6,"A hoof of cow %d stayed behind"%c)
    for f in [farm,next]:play(f,300.)
    same(Saves.collect(farm).Herd,Saves.collect(next).Herd,"300 s later")
    # Saved between the last cow and the morning, on an evening without a letter.
    farm.story.letters=5
    farm.story.choices.school="farm"
    farm.herd.day_over=true
    Saves.write(farm)
    drop(next)
    next=stage()
    check(next.day==4 and not next.herd.day_over and next.herd.lap==0,"The next morning comes after a night that was cut short")
    drop(next)
    farm.herd.day_over=false
    # Leaving at noon comes back to noon, with the deed that was chosen.
    drop(farm)
    clean()
    farm=stage()
    farm.day=2
    for i in 200:if not farm.herd.noon:play(farm,10.)
    check(farm.herd.noon and farm.noon_free(),"Noon after the morning milking")
    farm.noon_deed="sketch"
    Saves.write(farm)
    var noon=Saves.collect(farm)
    next=stage()
    check(next.herd.noon and next.noon_deed=="sketch" and not next.noon_free(),"Noon goes on")
    play(next,300.)
    check(next.herd.noon and next.herd.lap==1 and is_equal_approx(next.herd.progress(),.5),"The herd waits for her deed")
    drop(next)
    # Files from the day of three rounds: every one of them comes to a noon or to an evening. lap: the rounds made, over: the rest
    # between two of them.
    next=stage()
    next.herd.day_ended.disconnect(next.night)
    for old in [[1,1,true],[2,1,true],[2,1,false],[2,2,false],[2,3,true]]:
        var d=noon.duplicate(true)
        d.Herd.erase("noon")
        d["."].erase("noon_deed")
        d["."].day=old[0]
        d.Herd.lap=old[1]
        d.Herd.rest=30. if old[2] else 0.
        d.Herd.trips.fill(float(old[1]))
        if not old[2]:
            d.Herd.went.fill(false)
            d.Herd.last=-1
        next.noon_deed=""
        Saves.fill(next,d)
        check(next.herd.noon==(old[1]==1 and old[2]) and next.noon_deed=="","An old file of day %d with %d rounds: noon %s"%[old[0],old[1],next.herd.noon])
        if next.herd.noon:next.herd.resume()
        for i in 100:if not next.herd.day_over:play(next,20.)
        check(next.herd.day_over,"The day of an old file ends: %s"%[old])
    drop(next)
    # The hand slot is closed.
    farm.money=1000000
    farm.story.opened=4
    var left=true
    while left:
        left=false
        for k in farm.upgrades.SKILLS:if farm.upgrades.buy(k):left=true
    farm.retired=true
    farm.herd.retire()
    Saves.write(farm)
    next=stage()
    check(next.upgrades.automatic() and next.retired and not next.herd.halt[0] and next.herd.halt[3] and next.herd.get_child_count()==20,"Everything is bought")
    check(next.player.seat.global_position.distance_to(Vector3(3.15,0.,-3.25))<.01 and not next.milk_pail.visible,"The stool stands in the corner")
    drop(next)
    # A crash while the file is renamed, a file cut short, a file of a later version.
    DirAccess.rename_absolute(FILE,FILE+".new")
    check(Saves.read()!=null and Saves.broken=="","The new file alone is enough")
    DirAccess.rename_absolute(FILE+".new",FILE)
    var bytes=FileAccess.get_file_as_bytes(FILE)
    for bad in [bytes.slice(0,bytes.size()/2),PackedByteArray(),var_to_bytes([99,"",0,PackedByteArray()])]:
        var file=FileAccess.open(FILE,FileAccess.WRITE)
        file.store_buffer(bad)
        file.close()
        Saves.broken=""
        check(Saves.read()==null and Saves.broken==FILE+".broken" and FileAccess.get_file_as_bytes(FILE+".broken")==bad,"A damaged file is put aside")
    Saves.broken=""
    # A folder that is not there.
    Saves.path="user://nowhere/farm.save"
    check(not Saves.write(farm),"A failure is reported")
    Saves.path=FILE
    drop(farm)
    clean()
    await menus()
    clean()
    Saves.path=""
    print("Save checks. Failures: ",fails)
    quit(1 if fails else 0)

# The way of the player: a first game, Esc, the opening menu, on with the game, a new one.
func menus():
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var farm=await arrive()
    var menu=farm.get_node("Opening/Menu")
    check(menu.buttons[0].text=="Играть" and menu.fresh==null,"A first start")
    farm.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    check(not FileAccess.file_exists(FILE),"The opening menu saves nothing")
    await begin(farm,menu)
    farm.money=777
    farm.pause.toggle()
    check(paused and FileAccess.file_exists(FILE) and farm.pause.kept and farm.pause.note.text=="Игра сохранена","Esc saves")
    var start=Time.get_ticks_msec()
    farm.pause.buttons[3].pressed.emit()
    farm=await arrive()
    print("back in the menu after %d ms"%(Time.get_ticks_msec()-start))
    menu=farm.get_node("Opening/Menu")
    check(not paused and farm.saved and farm.money==777 and menu.buttons[0].text=="Продолжить","The saved game waits under the menu")
    var right=0.
    for b in [menu.buttons[0],menu.fresh]+menu.buttons.slice(1)+[menu.title]:
        check(b.position.x>right,"The row of the menu overlaps at %s"%b.position)
        right=b.position.x+b.size.x
    await shot("SavesMenu")
    menu.fresh.pressed.emit()
    await process_frame
    check(menu.dialog.visible and farm.money==777,"A new game asks first")
    await shot("SavesAnew")
    menu.close()
    await process_frame
    await begin(farm,menu)
    check(farm.money==777 and farm.player.is_processing_unhandled_input(),"The game goes on")
    farm.money=888
    farm.unsaved=Saves.EVERY
    await process_frame
    await process_frame
    check(Saves.read()["."].money==888,"The game saves itself every minute")
    farm.money=999
    farm.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    check(Saves.read()["."].money==999,"Closing the window saves")
    # The disk is full: leaving asks a second time.
    Saves.path="user://nowhere/farm.save"
    var told=func():return tr(farm.pause.LOST) in farm.purse.text
    check(not told.call(),"No warning while the game is kept")
    farm.unsaved=Saves.EVERY
    await process_frame
    await process_frame
    check(told.call(),"The player hears that the game does not save itself: %s"%farm.purse.text)
    farm.pause.toggle()
    farm.pause.buttons[4].pressed.emit()
    check(not farm.pause.kept and farm.pause.buttons[4].text==farm.pause.SURE,"Leaving without a saved game asks")
    await shot("SavesFailed")
    farm.pause.toggle()
    Saves.path=FILE
    farm.pause.toggle()
    check(farm.pause.buttons[4].text!=farm.pause.SURE,"The question is forgotten")
    farm.pause.toggle()
    await process_frame
    await process_frame
    check(not told.call(),"The warning goes when the game is kept again")
    farm.pause.toggle()
    await shot("SavesPause")
    farm.pause.buttons[3].pressed.emit()
    farm=await arrive()
    menu=farm.get_node("Opening/Menu")
    menu.fresh.pressed.emit()
    menu.restart()
    farm=await arrive()
    menu=farm.get_node("Opening/Menu")
    check(farm.money==0 and not farm.saved and menu.leaving and not Saves.anew,"A new game begins by itself")
    check(Saves.read()["."].money==999,"The old file is there until the first writing")
    while is_instance_valid(menu):await process_frame
    farm.pause.toggle()
    check(Saves.read()["."].money==0,"The new game takes its place")
    farm.pause.toggle()
    # A broken file is told about.
    var file=FileAccess.open(FILE,FileAccess.WRITE)
    file.store_string("milk")
    file.close()
    reload_current_scene()
    farm=await arrive()
    menu=farm.get_node("Opening/Menu")
    check(menu.dialog.visible and menu.buttons[0].text=="Играть" and Saves.broken=="","The player hears of a damaged file")
    await shot("SavesBroken")

func arrive():
    await process_frame
    await process_frame
    while not current_scene or not current_scene.is_node_ready():await process_frame
    await process_frame
    return current_scene

func begin(farm,menu):
    menu.play()
    while is_instance_valid(menu):await process_frame
    check(not farm.herd.grazing_only,"The game has begun")

func shot(label):
    if DisplayServer.get_name()=="headless":return
    for i in 12:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://previews/%s.png"%label)
