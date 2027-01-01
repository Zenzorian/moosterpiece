extends RefCounted
# The sound and the screen the player has chosen, the file they are kept in and what they change in the engine. scripts/options.gd
# shows them. The first values are those of project.godot.
# quality: 0 is low, 2 is medium, 1 is high as in the files from before the medium one, see quality() in scripts/daylight.gd. window: height of the window. full: height the farm is drawn at on the whole screen, 0 is that of the screen. scale: percent of that the farm is drawn at. adaptive: scripts/render_scale.gd chooses the percent. sync: a place in SYNCS. fps: 0 is no limit. meter: scripts/meter.gd shows the frames per second. language: a key of LANGUAGES, "" is that of the system.
const FIRST={sound=1.,music=1.,mode=2,window=720,full=0,scale=100,adaptive=true,quality=1,sync=2,fps=120,meter=false,language=""}
const MODES=[Window.MODE_WINDOWED,Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
# Without sync a moving picture tears. The fast one shows the last whole frame at every turn of the monitor and does not hold the game back.
const SYNCS=[DisplayServer.VSYNC_DISABLED,DisplayServer.VSYNC_MAILBOX,DisplayServer.VSYNC_ENABLED]
const HEIGHTS=[540,720,900,1080,1440,2160]
# Between 100 and 50 the steps of FSR.
const SCALES=[50,59,67,77,87,100]
# Every language is called what its speakers call it. The texts in the scripts are Russian, the others stand in language/*.po.
# Keys in quotes are a String, without them a StringName, which fits() would not take back from the file.
const LANGUAGES={"ru":"Русский","uk":"Українська","en":"English","es":"Español","zh_CN":"中文","hi":"हिन्दी","ar":"العربية"}
const RATES=[30,60,90,120,144,165,240,0]
static var values=FIRST.duplicate()
# "" keeps nothing and changes nothing by itself: the tests have a window of their own.
static var path=""
# The percent the game itself has chosen, while "adaptive" is on.
static var auto=100

static func begin(file):
    path=file
    values=FIRST.duplicate()
    if not path:return apply("language")
    var saved=ConfigFile.new()
    if saved.load(path)==OK:
        for k in FIRST:
            var v=saved.get_value("settings",k,FIRST[k])
            if fits(k,v):values[k]=v
    for k in ["language","sound","music","sync","fps","mode"]:apply(k)

static func fits(k,v):
    if typeof(v)!=typeof(FIRST[k]):return false
    match k:
        "sound","music":return v>=0. and v<=1.
        "mode":return v>=0 and v<MODES.size()
        "window":return v in HEIGHTS
        "full":return v==0 or v in HEIGHTS
        "fps":return v in RATES
        "quality":return v in choices(k)
        "scale":return v in SCALES
        "sync":return v>=0 and v<SYNCS.size()
        "language":return v=="" or v in LANGUAGES
    return true

# Changes one setting at once and keeps it. Returns whether the file is written.
static func put(k,v):
    values[k]=v
    apply(k)
    if not path:return true
    var file=ConfigFile.new()
    for n in values:file.set_value("settings",n,values[n])
    # An exported game reads this file before it opens its window, see project_settings_override in project.godot. The project itself,
    # and with it every test, always begins in a window.
    file.set_value("display","window/size/mode.template",MODES[values.mode])
    return file.save(path)==OK

static func restore():
    var kept=true
    for k in FIRST:if values[k]!=FIRST[k]:kept=put(k,FIRST[k])
    return kept

# The ear hears loudness in steps of a ratio, so half of the slider is a quarter of the amplitude.
static func loud(k):
    return values[k]*values[k]

static func apply(k):
    match k:
        "sound":AudioServer.set_bus_volume_linear(0,loud(k))
        "music":AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"),loud(k))
        "fps":Engine.max_fps=values.fps
        "quality":Engine.get_main_loop().call_group("farm","quality")
        # The counter looks at its value itself.
        "meter":pass
        "scale","adaptive":
            auto=100
            scale()
        "language":
            TranslationServer.set_locale(language())
            # The font of the game, theme/custom_font. Only for Chinese: this second file takes 20 MB of memory, and its taller
            # lines would move the texts of the other languages.
            ThemeDB.fallback_font.fallbacks=[han()] if language()=="zh_CN" else []
        "sync":DisplayServer.window_set_vsync_mode(SYNCS[values.sync])
        _:screen()

# The Chinese letters of macOS and of Windows. The font macOS itself offers for them, PingFangUI.ttc, keeps its outlines in a table
# only Apple reads, and Godot 4.8 draws squares. shortcut: remove this once Godot opens it, godotengine/godot#125835, meant for 4.9.
static func han():
    var f=SystemFont.new()
    f.font_names=PackedStringArray(["Hiragino Sans GB","Microsoft YaHei"])
    return f

# A test has a script in place of the tree and speaks Russian until it chooses a language itself.
static func language():
    return values.language if values.language else spoken("ru" if Engine.get_main_loop().get_script() else OS.get_locale_language())

# The language of the game for that of a system, English for one the game does not have.
static func spoken(own):
    for code in LANGUAGES:if code.get_slice("_",0)==own:return code
    return "en"

static func screen_size():
    return DisplayServer.screen_get_size(Engine.get_main_loop().root.current_screen)

# On the whole screen the engine keeps the resolution of the monitor, so a lower one means that the farm is drawn smaller and
# stretched. The texts stay sharp.
static func screen():
    if Engine.is_embedded_in_editor():return
    var window=Engine.get_main_loop().root
    if window.mode!=MODES[values.mode]:
        window.mode=MODES[values.mode]
        # macOS leaves the whole screen with an animation and forgets the size it gets meanwhile.
        if values.mode==0 and OS.get_name()=="macOS":Engine.get_main_loop().create_timer(1.).timeout.connect(screen)
    scale()
    if values.mode==0 and window.size!=wide(values.window):
        window.size=wide(values.window)
        window.move_to_center()

# The share of the chosen resolution in that of the window.
static func share():
    return minf(1.,float(values.full)/screen_size().y) if values.mode and values.full else 1.

# Lines of the farm at 100 percent.
static func lines():
    return Engine.get_main_loop().root.size.y*share()

static func scale():
    var window=Engine.get_main_loop().root
    var all=share()*(auto if values.adaptive else values.scale)/100.
    window.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if all<1. else Viewport.SCALING_3D_MODE_BILINEAR
    window.scaling_3d_scale=all

static func wide(height):
    return Vector2i(height*16/9,height)

# The resolution belongs to the way the game is shown: a window has its own.
static func size_key():
    return "full" if values.mode else "window"

static func choices(k):
    match k:
        "mode":return range(MODES.size())
        "meter","adaptive":return [false,true]
        "scale":return SCALES
        "sync":return range(SYNCS.size())
        "quality":return [0,2,1]
        "fps":return RATES
        "language":return LANGUAGES.keys()
    var room=screen_size()
    if k=="full":return HEIGHTS.filter(func(h):return h<room.y)+[0]
    # A window that is there already stays in the list even if the screen has become too small for it.
    return HEIGHTS.filter(func(h):return wide(h).x<=room.x and h<=room.y or h==values.window)

static func says(k):
    var v=values[k]
    match k:
        "sound","music":return "%d%%"%roundi(v*100.)
        "mode":return ["В окне","Окно без рамки","Полный экран"][v]
        "sync":return ["Выключена","Быстрая","Включена"][v]
        "scale":return "%d%%"%(auto if values.adaptive else v)
        "meter","adaptive":return "Включён" if v else "Выключен"
        "quality":return ["Низкое","Высокое","Среднее"][v]
        "fps":return str(v) if v else "Без предела"
        "language":return LANGUAGES[language()]
        "window":return "%d x %d"%[wide(v).x,v]
    var room=screen_size()
    return "%d x %d"%([roundi(float(room.x)*v/room.y),v] if v and v<room.y else [room.x,room.y])
