extends SceneTree

# The keys: a new one works, the old one does not, the hints follow, no key does two things, the choice is kept in a file of the test.
const Bindings=preload("res://scripts/bindings.gd")
const FILE="user://controls_test.cfg"
var farm
var player
var failures=[]
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)
func event(code,down=true):
    var e=InputEventMouseButton.new() if code<0 else InputEventKey.new()
    if code<0:e.button_index=-code
    else:e.physical_keycode=code
    e.pressed=down
    return e
func tap(code):
    for down in [true,false]:
        root.push_input(event(code,down))
        await process_frame
# Input knows only what comes this way.
func hold(code,down=true):
    Input.parse_input_event(event(code,down))
    Input.flush_buffered_events()
# Changes a key as the player does: a click on its button, then the new key.
func give(action,i,code):
    var c=farm.pause.controls
    c.rows.find_key([action,i]).pressed.emit()
    await tap(code)
# Each action has its keys and no key is there twice.
func whole():
    var all=[]
    for a in Bindings.ACTIONS:
        if Bindings.keys[a].size()!=Bindings.ACTIONS[a].keys.size():return false
        all.append_array(Bindings.keys[a])
    return all.all(func(c):return all.count(c)==1 and Bindings.fits(c))
func said(i=0):
    var sheet=farm.hints.get_child(i)
    return [sheet.key,sheet.text]

func run():
    root.size=Vector2i(1440,810)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.player
    var c=farm.pause.controls
    check(Bindings.path=="","A test does not read or write the keys of the player")
    DirAccess.remove_absolute(FILE)
    Bindings.begin(FILE)
    await process_frame
    farm.set_process(false)
    # Before any change.
    player.position=farm.rack+Vector3(.2,0.,1.)
    check(farm.interact(false)=="R   Взять ведро для воды","At the wash pail: "+farm.interact(false))
    farm.hints.text=farm.interact(false)
    check(said()==["R","Взять ведро для воды"],"The first key: %s"%[said()])
    await tap(KEY_ESCAPE)
    farm.pause.buttons[2].pressed.emit()
    check(c.visible and paused,"The menu on Esc opens the keys")
    check(c.rows.size()==15 and whole(),"Every key of every action is on the sheet")
    await tap(KEY_TAB)
    check(c.visible and not farm.upgrades.menu.visible,"The skills stay closed under the keys")
    # A free key.
    await give("use",0,KEY_G)
    check(Bindings.keys.use==[KEY_G] and not c.waiting and c.rows.find_key(["use",0]).key=="G","G for R")
    farm.hints.text=farm.interact(false)
    check(said()==["G","Взять ведро для воды"],"The same hint shows the new key: %s"%[said()])
    player.press(event(KEY_R))
    check(not farm.moves.beat,"The old key does nothing")
    var shifted=event(KEY_G)
    shifted.shift_pressed=true
    player.press(shifted)
    check(farm.moves.beat,"The new key works, with Shift held too")
    farm.moves.finish()
    check(farm.carried==farm.pail,"The pail is in the hand")
    farm.carry(null)
    # A key that is taken changes places with the old one.
    await give("seat",0,KEY_F)
    check(Bindings.keys.seat==[KEY_F] and Bindings.keys.next==[KEY_E] and whole(),"E and F change places")
    check("Следующая корова: E" in c.note.text and c.rows.find_key(["next",0]).key=="E","The sheet says so: "+c.note.text)
    farm.hints.text="E   Встать     F   Следующая корова     Вода чистая"
    check(said()==["F","Встать"] and said(1)==["E","Следующая корова"] and said(2)==["","Вода чистая"],"Both hints follow")
    await give("forward",0,KEY_UP)
    check(Bindings.keys.forward==[KEY_UP,KEY_W] and whole(),"The two keys of one way change places")
    # The mouse, a wheel is not a button to hold.
    c.rows.find_key(["milk",0]).pressed.emit()
    await tap(-MOUSE_BUTTON_WHEEL_UP)
    check(c.waiting,"The wheel is no key")
    await tap(-MOUSE_BUTTON_RIGHT)
    hold(-MOUSE_BUTTON_LEFT)
    check(not Input.is_action_pressed("milk"),"The left button does not milk")
    hold(-MOUSE_BUTTON_LEFT,false)
    hold(-MOUSE_BUTTON_RIGHT)
    check(Input.is_action_pressed("milk"),"The right one does")
    hold(-MOUSE_BUTTON_RIGHT,false)
    farm.hints.text="ЛКМ   Доить"
    check(said()==["ПКМ","Доить"],"The mouse in the hint")
    # Esc leaves the key as it was.
    c.rows.find_key(["run",0]).pressed.emit()
    await tap(KEY_ESCAPE)
    check(c.visible and not c.waiting and Bindings.keys.run==[KEY_SHIFT],"Esc is not a key to choose")
    # So is a click on another button.
    var other=c.rows.find_key(["next",0])
    c.rows.find_key(["run",0]).pressed.emit()
    var move=InputEventMouseMotion.new()
    move.position=other.get_global_rect().get_center()
    move.global_position=move.position
    root.push_input(move,true)
    for down in [true,false]:
        var e=event(-MOUSE_BUTTON_LEFT,down)
        e.position=move.position
        e.global_position=move.position
        root.push_input(e,true)
        await process_frame
    check(c.waiting==other and Bindings.keys.run==[KEY_SHIFT],"A click on another key asks for that one")
    move=move.duplicate()
    move.position=Vector2(4.,4.)
    move.global_position=move.position
    root.push_input(move,true)
    await tap(KEY_ESCAPE)
    # Walking and running, and a key that was held during the change.
    hold(KEY_D)
    check(player.way()==Vector3.RIGHT,"D goes right")
    await give("right",0,KEY_L)
    hold(KEY_D,false)
    check(player.way()==Vector3.ZERO,"The key held during the change does not stick")
    hold(KEY_L)
    hold(KEY_UP)
    check(player.way().is_equal_approx(Vector3(1.,0.,-1.).normalized()),"The new key and an arrow")
    for k in [KEY_L,KEY_UP]:hold(k,false)
    await give("run",0,KEY_CTRL)
    player.sprint=true
    hold(KEY_SHIFT)
    check(player.pace()==2.65,"Shift does not run")
    hold(KEY_CTRL)
    check(player.pace()==4.5,"Ctrl runs")
    for k in [KEY_SHIFT,KEY_CTRL]:hold(k,false)
    check(farm.upgrades.SKILLS.sprint.text.format({run=Bindings.key("run")})=="Бежать, удерживая Ctrl","The text of the sprint")
    await give("hints",0,KEY_SPACE)
    await give("skills",0,-MOUSE_BUTTON_LEFT)
    check(whole(),"Still a key for everything")
    await tap(KEY_ESCAPE)
    check(not c.visible and paused,"Esc closes the keys, the menu stays")
    await tap(KEY_ESCAPE)
    check(not farm.pause.shade.visible and not paused,"The next Esc goes back to the game")
    player.press(event(KEY_SPACE))
    check(not farm.show_hints,"Space hides the hints")
    # The skills on the left button: it opens the sheet, there it chooses the cells.
    var up=farm.upgrades
    await tap(-MOUSE_BUTTON_LEFT)
    check(up.menu.visible,"The left button opens the skills")
    check(up.menu.tab.letters.text=="Esc","The sheet offers Esc to close it")
    await tap(-MOUSE_BUTTON_LEFT)
    check(up.menu.visible,"A click does not close them")
    await tap(KEY_ESCAPE)
    check(not up.menu.visible and not farm.pause.shade.visible,"Esc closes them and the menu does not open")
    # The next start of the game.
    var kept=Bindings.keys.duplicate(true)
    Bindings.begin("")
    check(Bindings.keys.use==[KEY_R] and Bindings.keys!=kept,"The first keys")
    Bindings.begin(FILE)
    check(Bindings.keys==kept and InputMap.action_has_event("use",event(KEY_G)),"The file brings the choice back")
    # A spoiled file: a key twice, Esc, a word, a missing action.
    var bad=ConfigFile.new()
    for pair in [["use",[KEY_G]],["seat",[KEY_G]],["run",[KEY_ESCAPE]],["next",["F"]],["milk",7],["forward",[KEY_T]]]:bad.set_value("keys",pair[0],pair[1])
    bad.save(FILE)
    Bindings.begin(FILE)
    check(whole() and Bindings.keys.use==[KEY_G] and Bindings.keys.run==[KEY_SHIFT] and Bindings.keys.forward==[KEY_T,KEY_UP],"A spoiled file leaves a key for everything: %s"%Bindings.keys)
    # Back to the first keys, for good.
    c.restore()
    Bindings.begin(FILE)
    check(Bindings.ACTIONS.keys().all(func(a):return Bindings.keys[a]==Bindings.ACTIONS[a].keys),"The first keys are back and kept")
    # What is written on the keys.
    for pair in [[KEY_UP,"↑"],[KEY_SPACE,"Space"],[KEY_CTRL,"Ctrl"],[KEY_KP_5,"Num 5"],[KEY_SLASH,"/"],[-MOUSE_BUTTON_XBUTTON1,"Мышь 4"]]:check(Bindings.label(pair[0])==pair[1],"%s: %s"%[pair[1],Bindings.label(pair[0])])
    DirAccess.remove_absolute(FILE)
    print("Key checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
