extends Node3D
# The names of the cows, by number, and the slates under the plates of the stalls, which show who stands there now: a cow takes any free
# stall. Most names fit the coat, see PLAIN in scripts/herd.gd. Nobody may be called «Ромашка», see SCENARIO.md, letter 1.

const NAMES=["Рябина","Ночка","Корица","Ириска","Сорока","Вишня","Белка","Каштанка","Тучка","Берёзка",
    "Дымка","Клякса","Гречка","Зорька","Лисичка","Смородина","Пеструшка","Сметанка","Изюмка","Ласточка"]
# A slate with its frame, how high its middle hangs, how far the wall is from the aisle, and the post that one of them hangs on.
const SIZE=Vector2(.54,.20)
const HIGH=1.70
const WALL=3.135
const POST=2.945
# The width for the letters and their usual height, metres and pixels.
const ROOM=.45
const LETTER=.135
const TALL=96
const FONT=preload("res://fonts/MarckScript-Regular.ttf")

@onready var game=get_parent()
@onready var herd=game.get_node("Herd")
# The cow on each slate, -1 for none.
var shown=[]
var chalk=[]

func _ready():
    var wood=Color("9b6236")
    var parts=[[game.machines.block(SIZE.x,SIZE.y,.014),Vector3(0.,0.,.007),Color("34363f")]]
    for s in [-1.,1.]:
        parts.append([game.machines.block(SIZE.x+.03,.03,.024),Vector3(0.,s*SIZE.y*.5,.012),wood])
        parts.append([game.machines.block(.03,SIZE.y-.03,.024),Vector3(s*SIZE.x*.5,0.,.012),wood])
        # The cords go up to the plate.
        parts.append([game.machines.block(.006,.14,.006),Vector3(s*.115,SIZE.y*.5+.07,.006),Color("d8bb84"),Vector3(0.,0.,s*8.)])
    var board=game.machines.model(parts)
    for s in herd.STALLS:
        var out=-signf(herd.berth(0,s).z-herd.AISLE)
        var slate=MeshInstance3D.new()
        slate.mesh=board
        slate.material_override=game.machines.paint
        slate.position=Vector3(herd.berth(0,s).x,HIGH,herd.AISLE-out*(POST if s==4 else WALL))
        slate.rotation.y=0. if out>0. else PI
        slate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(slate)
        # A TextMesh would take the light of the farm, but it cannot fill letters whose outlines cross.
        var name_=Label3D.new()
        name_.font=FONT
        name_.font_size=TALL
        name_.outline_size=0
        name_.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
        name_.position.z=.0155
        slate.add_child(name_)
        chalk.append(name_)
        shown.append(-1)

# Who stands in each stall or is about to back into it.
func there():
    var now=range(herd.STALLS).map(func(_s):return -1)
    for j in herd.get_child_count():
        var s=j if herd.housed(j) else herd.stall[j] if herd.phase[j] in [herd.IN,herd.STALL] else -1
        if s>=0:now[s]=j
    return now

func _process(_dt):
    var now=there()
    # The letters are drawn without light: as bright as a wall of the barn, and in the evening the lamps are on them.
    var t=game.daylight_cycle.last
    var tone=(game.daylight_cycle.fill.sample(t)*.82).lerp(Color("f2cf9c"),.7*smoothstep(.83,.98,t))
    tone.a=1.
    for s in shown.size():
        chalk[s].modulate=tone
        if now[s]==shown[s]:continue
        shown[s]=now[s]
        chalk[s].text=NAMES[now[s]] if now[s]>=0 else ""
        # A long name gets smaller letters.
        chalk[s].pixel_size=minf(LETTER/TALL,ROOM/maxf(1.,FONT.get_string_size(tr(chalk[s].text),HORIZONTAL_ALIGNMENT_LEFT,-1,TALL).x))

# The labels translate their texts themselves, their size changes with that.
func _notification(what):
    if what==NOTIFICATION_TRANSLATION_CHANGED:shown.fill(-2)
