extends RefCounted
# Which keys the player's actions have, the file they are kept in and what they are called on the screen. scripts/controls.gd changes
# them, every other script asks InputMap for the action. A code is the physical place of a key, so the layout does not matter, or
# minus the number of a mouse button. Esc is not among them: it always opens and closes the sheets.
const ACTIONS={
    forward={name="Вперёд",keys=[KEY_W,KEY_UP]},
    left={name="Влево",keys=[KEY_A,KEY_LEFT]},
    back={name="Назад",keys=[KEY_S,KEY_DOWN]},
    right={name="Вправо",keys=[KEY_D,KEY_RIGHT]},
    run={name="Бежать",keys=[KEY_SHIFT]},
    seat={name="Сесть, погладить",keys=[KEY_E]},
    next={name="Следующая корова",keys=[KEY_F]},
    use={name="Действие",keys=[KEY_R]},
    milk={name="Доить и мыть",keys=[-MOUSE_BUTTON_LEFT]},
    skills={name="Прокачка",keys=[KEY_TAB]},
    hints={name="Подсказки",keys=[KEY_H]}}
# The hints in the code name an action by its first key, scripts/notes.gd shows the one it has now.
const MARKS={E="seat",F="next",R="use",Tab="skills","ЛКМ"="milk"}
const MICE={-MOUSE_BUTTON_LEFT:"ЛКМ",-MOUSE_BUTTON_RIGHT:"ПКМ",-MOUSE_BUTTON_MIDDLE:"СКМ",-MOUSE_BUTTON_XBUTTON1:"Мышь 4",-MOUSE_BUTTON_XBUTTON2:"Мышь 5"}
const SIGNS={KEY_UP:"↑",KEY_DOWN:"↓",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_SPACE:"Space"}
static var keys={}
# Grows with every change, so the hints know when to draw their keys anew.
static var stamp=0
# "" keeps nothing: the tests must not touch the keys of the player.
static var path=""

static func begin(file):
    path=file
    restore()
    var saved=ConfigFile.new()
    if not path or saved.load(path)!=OK:return
    # Every key goes through swap(), so even a spoiled file leaves each action with a key of its own.
    for a in ACTIONS:
        var codes=saved.get_value("keys",a,[])
        if codes is Array:for i in mini(codes.size(),keys[a].size()):if codes[i] is int and fits(codes[i]):swap(a,i,codes[i])
    apply()

static func restore():
    for a in ACTIONS:keys[a]=ACTIONS[a].keys.duplicate()
    apply()

static func fits(code):
    return code in MICE or code>0 and code<KEY_UNKNOWN and code!=KEY_ESCAPE

# The code of a pressed key or mouse button, 0 for anything else.
static func code_of(event):
    var code=0
    if event is InputEventKey and event.pressed and not event.echo:code=event.physical_keycode
    if event is InputEventMouseButton and event.pressed:code=-event.button_index
    return code if fits(code) else 0

# Gives a key to an action. The action that had it gets the old key instead: no key does two things, no action is left without one.
# Returns the action that had the key, or "".
static func swap(action,i,code):
    var had=""
    for a in keys:
        var at=keys[a].find(code)
        if at>=0:
            keys[a][at]=keys[action][i]
            had=a
    keys[action][i]=code
    return had

static func apply():
    stamp+=1
    for a in keys:
        if InputMap.has_action(a):
            # A key held during the change would stay pressed for good.
            Input.action_release(a)
            InputMap.erase_action(a)
        InputMap.add_action(a)
        for code in keys[a]:
            var e=InputEventMouseButton.new() if code<0 else InputEventKey.new()
            if code<0:e.button_index=-code
            else:e.physical_keycode=code
            InputMap.action_add_event(a,e)

static func save():
    if not path:return OK
    var file=ConfigFile.new()
    for a in keys:file.set_value("keys",a,keys[a])
    return file.save(path)

# The names of the buttons of a mouse are Russian, scripts/key.gd knows them by these. In a text they need tr().
static func label(code):
    if code in MICE:return MICE[code]
    if code in SIGNS:return SIGNS[code]
    if code&KEY_SPECIAL:return OS.get_keycode_string(code).replace("Kp ","Num ")
    # A Latin layout shows its own letters, any other, the Russian one too, those of the US keyboard.
    if DisplayServer.get_name()=="headless" or DisplayServer.keyboard_get_label_from_physical(KEY_Q)>127:return char(code)
    var own=DisplayServer.keyboard_get_label_from_physical(code)
    return char(own if own>32 else code)

# The key of an action now.
static func key(action):
    return label(keys[action][0])
