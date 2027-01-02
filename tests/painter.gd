extends "res://tests/check.gd"
# The painter's day without a window: where and when she may sit down, a sketch that can end at any time, the evening at the desk, and
# above all the files of her pictures, whatever happens to the game in between. Without a window there are no strokes, dry() gets an
# empty painting here; how it looks is shown by tests/painter_views.gd.
const Evening=preload("res://scripts/evening.gd")
const Saves=preload("res://scripts/saves.gd")
# tests/story.gd has its own.
var FILE="user://test_painter.save"
# From the shoulder to the wrist, with the few centimetres that show nowhere, as in tests/moves.gd.
const ARM=preload("res://scripts/figure.gd").UPPER+preload("res://scripts/figure.gd").FOREARM+.07
var painter

func stage():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.player
    herd=farm.herd
    painter=farm.painter
    # The evenings have no letters here, tests/story.gd has them.
    farm.story.letters=5
    farm.story.choices.school="farm"
    for n in [farm,herd,farm.milking,farm.machines,farm.moves,player]:
        n.set_process(false)
        n.set_physics_process(false)

func drop():
    root.remove_child(farm)
    farm.free()

func files():
    return Array(DirAccess.get_files_at("user://")).filter(func(n):return n.begins_with(FILE.get_file().get_basename()))

func clean():
    Saves.path=""
    for n in files():DirAccess.remove_absolute("user://"+n)

func put(at):
    player.global_position=at
    await physics_frame

# How far the wrists are from the shoulders, the longer way.
func far():
    farm.milking.hands._process(1.)
    return maxf(farm.milking.hands.model(0).global_position.distance_to(player.shoulder(0)),farm.milking.hands.model(1).global_position.distance_to(player.shoulder(1)))

func sit_down():
    farm.interact(true)
    var scene=farm.scene
    scene.set_process(false)
    farm.moves.finish()
    scene.advance(.1,false)
    return scene

func draw(scene):
    scene.take()
    for i in 200:
        if scene.ready_to_draw():break
        scene.advance(.05,true)
        await process_frame
    check(scene.ready_to_draw(),"The view is on the sheet")
    for i in 40:
        scene.move(Vector2(200.*(1.-i%2*2.),12.),true)
        scene.advance(.02,true)

func get_up(scene):
    scene.leave()
    farm.moves.finish()
    await process_frame

func painting():
    return Image.create_empty(painter.Picture.PRINT.x,painter.Picture.PRINT.y,false,Image.FORMAT_RGB8)

func offers():
    var grass=Vector3(-9.6,.03,3.6)
    await put(grass)
    check(farm.interact(false)=="" and not farm.noon_free(),"No sketch while the cows are milked")
    farm.day=maxi(farm.day,2)
    herd.noon=true
    for deed in ["","feed"]:
        farm.noon_deed=deed
        check(farm.interact(false)=="","Not before she has chosen it: "+deed)
    farm.noon_deed="sketch"
    check(farm.interact(false)=="E   Сесть и рисовать","On the grass at noon")
    for at in [[Vector3(-6.,.6,-5.9),"the platform"],[Vector3(9.,.2,9.),"the house"],[Vector3(5.,.03,-5.75),"the way of the cows"],[Vector3(-25.,.03,4.),"the pasture"],[player.bench.to_global(Vector3(0.,.03,.9)),"the bench"]]:
        await put(at[0])
        check(not "рисовать" in farm.interact(false),"Not on "+at[1])
    await put(grass)
    farm.carry(farm.pail)
    check(not "рисовать" in farm.interact(false),"Not with a pail in the hand")
    farm.carry(null)

func noon():
    # She looks round and changes her mind.
    var scene=sit_down()
    check(farm.scene==scene and player.resting and not player.enabled and painter.board.visible and "Встать" in scene.hint,"She sits with the sheet")
    var yaw=player.rotation.y
    scene.move(Vector2(100.,0.),false)
    check(player.rotation.y!=yaw,"The player looks for a view")
    await get_up(scene)
    check(farm.scene==null and player.enabled and not player.resting and farm.interact(false)=="E   Сесть и рисовать" and not painter.sketch and not painter.picture and not painter.board.visible,"Nothing is drawn, she can sit down again")
    # She takes a view but draws nothing.
    scene=sit_down()
    scene.take()
    await get_up(scene)
    check(not painter.sketch and not farm.midday.done(),"A view without a stroke is no sketch")
    scene=sit_down()
    yaw=player.rotation.y
    await draw(scene)
    check(player.rotation.y==yaw and farm.noon_deed=="sketch" and painter.sketch and painter.picture.open.count(0)<painter.picture.open.size(),"The pencil draws, the view stands still")
    check(scene.away and scene.hint=="","No sheets while the pencil moves")
    scene.advance(.1,false)
    check("Закончить набросок" in scene.hint,"The way out is told")
    for at in [Vector2.ZERO,Vector2(1.,0.),Vector2.ONE,Vector2(0.,1.)]:
        scene.move((at-scene.at)*scene.ACROSS*Vector2(1.,.667),false)
        scene.advance(.2,false)
        check(scene.at.distance_to(at)<.01 and far()<ARM,"Both hands at the corner %s: %.2f m"%[at,far()])
    # The window closes in the middle of it.
    Saves.path=FILE
    check(Saves.write(farm) and files().size()==2,"The sketch is kept while she draws: %s"%[files()])
    await get_up(scene)
    check(farm.interact(false)=="" and painter.picture and not herd.noon,"One sketch a noon, and the noon is over")

func again(message):
    check(Saves.write(farm),message+": written")
    drop()
    stage()
    check(farm.saved and Saves.broken=="",message+": loaded")

func evening():
    var name=painter.sketch.name
    var open=painter.sketch.open
    again("After the sketch")
    check(painter.sketch.name==name and painter.sketch.open==open and farm.noon_deed=="sketch" and not painter.works and not painter.picture,"The sketch waits for the evening")
    # The sheet that is warmed after a load is blank: it must not take the place of hers.
    painter.open_sheet()
    painter.settle()
    painter.close_sheet()
    check(painter.sketch.open==open,"The pencil lines outlive a load")
    herd.day_over=true
    farm.night()
    var scene=farm.get_child(-1)
    scene.set_process(false)
    var seconds=0.
    var worst=0.
    var last=0
    while scene.step!=Evening.CARD:
        scene.advance(.05)
        if scene.step!=Evening.DESK:continue
        seconds+=.05
        if painter.at_desk and scene.t>2.:
            worst=maxf(worst,far())
            check(painter.picture.wet[3000]>=last,"The colour only comes")
            last=painter.picture.wet[3000]
    check(absf(seconds-painter.EVENING)<.2 and last==255 and worst<ARM,"She paints it: %.1f s, map %d, wrists %.2f m"%[seconds,last,worst])
    check(painter.works.size()==1 and painter.works[0].name==name and painter.works[0].skill==0. and not painter.sketch and player.eyes.fov==painter.wide and not painter.board.visible,"It is a picture now")
    while is_instance_valid(scene) and not scene.is_queued_for_deletion():scene.advance(.05)
    check(farm.noon_deed=="" and FileAccess.file_exists(painter.file(painter.scribble(name))),"Without a video card the sketch waits on")
    again("Before it is painted")
    check(painter.works[0].has("open"),"It still has to be painted")
    painter.dry(0,painting())
    check(painter.gallery.hung.size()==1,"It hangs on the wall")
    again("After it is painted")
    check(painter.gallery.hung.size()==1 and not painter.works[0].has("open") and files().size()==2 and FileAccess.file_exists(painter.file(name+".webp")),"The picture is there, the file of the sketch is not: %s"%[files()])
    # R in the middle of the painting, and an evening without a sketch.
    herd.day_over=true
    farm.night()
    scene=farm.get_child(-1)
    scene.set_process(false)
    while scene.step!=Evening.DESK:scene.advance(.05)
    check(not painter.at_desk and scene.until==Evening.LASTS[Evening.DESK],"Without a sketch the evening is short")
    while not scene.is_queued_for_deletion():scene.advance(.05)
    await process_frame

# Leaving in the night, a file that is gone, one that is broken, a full disk.
func trouble():
    farm.day=maxi(farm.day,2)
    herd.noon=true
    farm.noon_deed="sketch"
    await put(Vector3(-9.6,.03,3.6))
    var scene=sit_down()
    await draw(scene)
    await get_up(scene)
    painter.paints=2
    herd.day_over=true
    again("Left in the night")
    check(painter.works.size()==2 and painter.works[1].paints==2 and is_equal_approx(painter.works[1].skill,1./painter.GROWS) and not painter.sketch and not herd.day_over and farm.noon_deed=="","The next morning it is a picture")
    painter.dry(1,painting())
    Saves.write(farm)
    var kept=painter.works.duplicate(true)
    var one=painter.file(kept[0].name+".webp")
    var bytes=FileAccess.get_file_as_bytes(one)
    DirAccess.remove_absolute(painter.file(kept[1].name+".webp"))
    for bad in [bytes.slice(0,40),"milk".to_utf8_buffer(),PackedByteArray()]:
        var file=FileAccess.open(one,FileAccess.WRITE)
        file.store_buffer(bad)
        file.close()
        drop()
        stage()
        check(farm.saved and painter.works==kept and painter.gallery.hung.is_empty(),"A broken picture does not stop the game")
    painter.pending[kept[0].name+".webp"]=bytes
    Saves.path="user://nowhere/test_painter.save"
    check(not Saves.write(farm) and painter.pending.size()==1,"A full disk is told, the picture waits")
    Saves.path=FILE
    check(Saves.write(farm) and painter.pending.is_empty() and FileAccess.get_file_as_bytes(one)==bytes,"And is written later")
    # A sketch whose file is gone: the evening goes on without it.
    farm.day=maxi(farm.day,2)
    herd.noon=true
    farm.noon_deed="sketch"
    await put(Vector3(-9.6,.03,3.6))
    scene=sit_down()
    await draw(scene)
    await get_up(scene)
    Saves.write(farm)
    DirAccess.remove_absolute(painter.file(painter.scribble(painter.sketch.name)))
    drop()
    stage()
    check(not painter.sit(Evening.SHEET) and not painter.at_desk,"Without its file there is nothing to paint")

# The pictures of the old game stay until the new one is written, and those of a broken save stay for good.
func new_game():
    var before=files()
    check(before.size()>1,"There are pictures: %s"%[before])
    drop()
    DirAccess.copy_absolute(FILE,FILE+".good")
    var file=FileAccess.open(FILE,FileAccess.WRITE)
    file.store_string("milk")
    file.close()
    stage()
    check(not farm.saved and Saves.write(farm),"A broken save begins anew")
    check(before.all(func(n):return n in files()),"Its pictures are not touched: %s"%[files()])
    drop()
    DirAccess.rename_absolute(FILE+".good",FILE)
    Saves.broken=""
    Saves.anew=true
    stage()
    Saves.anew=false
    check(not farm.saved and before.all(func(n):return n in files()),"A new game has not taken them yet")
    Saves.write(farm)
    check(files().filter(func(n):return n.ends_with(".webp")).is_empty(),"With the new save they are gone: %s"%[files()])

# The places on the wall: off each other, the corners, the bed below, and the fifteenth picture takes the place of the first.
func wall():
    for i in 14:painter.gallery.show_work(i,painting())
    var g=painter.gallery
    var half=g.HALF+Vector2.ONE*g.WOOD.x
    for i in 14:
        var a=g.hung[i].global_position
        check(a.x-half.x>6.7 and a.x+half.x<12.3 and a.y-half.y>1.1 and a.y+half.y<2.2 and absf(a.z-10.04)<.001,"The place %d is on the wall: %s"%[i,a])
        for k in i:
            var d=(a-g.hung[k].global_position).abs()
            check(d.x>half.x*2. or d.y>half.y*2.,"The pictures %d and %d hang side by side"%[i,k])
    var first=g.hung[0]
    g.show_work(14,painting())
    check(g.hung.size()==14 and g.hung[0]!=first,"The newest are on the wall")

func check_all():
    clean()
    stage()
    await physics_frame
    await offers()
    await noon()
    await evening()
    await trouble()
    new_game()
    wall()
    drop()
    clean()
    print("Failures: ",failures.size())
    quit(mini(failures.size(),1))
