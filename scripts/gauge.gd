extends "res://scripts/paper_button.gd"
# A pail cut in half on the paper of the buttons, in a lower corner of the screen: the milk at the left, the wash water or the feed
# at the right, where only one of them is at a time.
# The empty pail is painted in Source/upgrade_sheet/pails.js, shaders/pail.gdshader fills it. In the world washing does not empty the
# pail, so the water keeps its level and changes its colour; the number tells how often it can still be used. The feed has the tubs it is
# still enough for.
const SIZE=Vector2(138.,172.)
# From the edges of the screen, the same as the hints.
const EDGE=28
# The picture on the sheet, the middle of the number and the room for it between the walls.
const PLACE=Rect2(5.,6.,128.,160.)
const MIDDLE=112.
const WIDE=70.
const LETTERS=28
# Seconds to fill the whole pail, to turn clean water into mud, and to come or go.
const FILL=.9
const TURN=.6
const FADE=.25
var game
# "milk", "water" or "feed".
var kind
var level=0.
var dirt=0.
var picture=TextureRect.new()
var number=Label.new()

func _init(farm,what):
    super()
    game=farm
    kind=what
    focus_mode=FOCUS_NONE
    mouse_filter=MOUSE_FILTER_IGNORE
    # Each pail keeps its side in every language.
    layout_direction=LAYOUT_DIRECTION_LTR
    custom_minimum_size=SIZE
    modulate.a=0.
    picture.texture={milk=preload("res://art/PailMilk.png"),water=preload("res://art/PailWater.png"),feed=preload("res://art/PailFeed.png")}[kind]
    picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    picture.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    picture.position=PLACE.position
    picture.size=PLACE.size
    picture.material=ShaderMaterial.new()
    picture.material.shader=preload("res://shaders/pail.gdshader")
    picture.material.set_shader_parameter("kind",["water","milk","feed"].find(kind))
    picture.material.set_shader_parameter("bristle",preload("res://art/Gouache.png"))
    number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    number.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    number.auto_translate_mode=AUTO_TRANSLATE_MODE_DISABLED
    number.add_theme_color_override("font_color",Color("452e24"))
    # Its light edge keeps it readable on milk, steel and mud.
    number.add_theme_color_override("font_outline_color",Color("faf5e9"))
    number.add_theme_constant_override("outline_size",7)
    for n in [picture,number]:
        n.mouse_filter=MOUSE_FILTER_IGNORE
        add_child(n)

func _ready():
    set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT if kind=="milk" else PRESET_BOTTOM_RIGHT,PRESET_MODE_MINSIZE,EDGE)

# At the stool both pails, in the hand the one that is carried. Where machines use a pail without the player, also when it has to be
# emptied, unless the feed is in its corner. The pipes take the milk pail away, with water of their own the washers need no pail.
func wanted():
    var m=game.machines
    var feed=game.carried==game.feeding.pail
    if kind=="feed":return feed
    if kind=="milk":return not m.pipes and (game.player.seated or game.carried==game.milk_pail or m.bays>0 and game.milking.pail>=game.milking.capacity-.001)
    return not feed and not m.spring and (game.player.seated or game.carried==game.pail or m.wash and game.contents!=game.Fill.FRESH)

func says():
    if kind=="feed":return "%d/%d"%[game.feeding.scoops,game.feeding.HEAPS]
    if kind=="milk":
        var much=game.milking.pail
        var room=game.milking.capacity
        return "%s/%d"%["0" if much<.05 else str(int(room)) if much>=room-.001 else game.tenth(much),room]
    if game.contents==game.Fill.EMPTY:return ""
    # What the water is still good for: the cloth clouds it a dip at a time, the autowasher a cow at a time.
    var times=game.machines.water if game.machines.wash else game.milking.dips
    return "%d/%d"%[0 if game.contents==game.Fill.MUDDY else times-int(game.murk*times+.001),times]

func follow(dt):
    var goal=game.milking.pail/game.milking.capacity if kind=="milk" else float(game.feeding.scoops)/game.feeding.HEAPS if kind=="feed" else 0. if game.contents==game.Fill.EMPTY else 1.
    var mud=1. if game.contents==game.Fill.MUDDY else game.murk
    var unseen=modulate.a==0.
    # New water is clean at once, and what runs out keeps its colour.
    if unseen or level==0.:dirt=mud
    elif goal>0.:dirt=move_toward(dirt,mud,dt/TURN)
    level=goal if unseen else move_toward(level,goal,dt/FILL)
    modulate.a=move_toward(modulate.a,1. if wanted() else 0.,dt/FADE)
    visible=modulate.a>0. and game.purse.visible
    if not visible:return
    picture.material.set_shader_parameter("level",level)
    picture.material.set_shader_parameter("dirt",dirt)
    if kind=="feed":
        picture.material.set_shader_parameter("crop",game.feeding.FEEDS[game.feeding.kind].dust)
        picture.material.set_shader_parameter("apples",game.feeding.kind==2)
    var now=says()
    if now==number.text:return
    number.text=now
    # A long one gets smaller until it fits between the walls.
    var font=number.get_theme_font("font")
    var z=LETTERS
    while font.get_string_size(now,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x>WIDE:z-=1
    number.add_theme_font_size_override("font_size",z)
    number.size=Vector2(SIZE.x,font.get_height(z))
    number.position=Vector2(0.,MIDDLE-number.size.y*.5)
