extends "res://scripts/key.gd"
# An arrow cut out of paper over the thing the next step needs: the pails, the trough, the stool, the tank, a flower bed. It leads the
# player through the first ROUNDS of fetching water and pouring out the milk, see rounds in game.gd, and the key of each step gets a red
# ring. It is that of scripts/lesson.gd and keeps its size on the screen, a little smaller far away, so it can be seen across the whole yard.
const ROUNDS=3
# Where the grass of the yard is free for her to sit and draw.
const LAWN=Vector3(2.,1.3,2.)
const SHAPE=Vector2(15.,23.)
const ZOOM=4.5
const RIM=1.4
# Seconds to come or go and to go up and down once, and how far that is.
const FADE=.25
const BEAT=1.3
const BOB=12.
# Metres: up to the first it has its full size, from the second on SMALL of it.
const FAR=[3.,18.]
const SMALL=.62
var game
var place=null
var time=0.

func _init(farm):
    super()
    game=farm
    draw_shape(-1,SHAPE,ZOOM)
    press=1.
    material.set_shader_parameter("rim",RIM)
    pivot_offset=Vector2(size.x*.5,size.y)
    modulate.a=0.

# The next step: what the arrow points at, how the sheet of the key that does it begins, and what she has to go there for with empty
# hands. Null and "" stand for nothing. The arrow points at a place of the yard, or for a player on the stool, who sees only the udder,
# at the pail drawn in the corner.
func step():
    var herd=game.herd
    var milking=game.milking
    var m=game.machines
    var seated=game.player.seated
    if herd.noon:return noon()
    if game.rounds.min()>=ROUNDS or m.pipes or m.spring or game.retired or herd.day_over:return [null,"",""]
    if game.carried:
        # The price at its end is not a part of the phrase.
        if game.carried==game.milk_pail and milking.pail>0.:return [m.HOPPER+Vector3.UP*.15,"R   "+tr("Вылить молоко в резервуар   +%d").get_slice("%",0),""]
        if game.carried==game.pail and game.contents==game.Fill.EMPTY:return [game.trough.global_position+Vector3.UP*.75,"R   Зачерпнуть воду",""]
        if game.carried==game.pail and game.contents==game.Fill.MUDDY:
            var ways=game.beds.map(func(b):return b.global_position.distance_to(game.player.global_position))
            return [game.beds[ways.find(ways.min())].global_position+Vector3.UP*.7,"R   Полить цветы",""]
        return [game.rest(game.carried)+Vector3.UP*.5,"R   Поставить ведро",""]
    if herd.served():return [null,"",""]
    if not milking.ready_pail():return [game.gauges[0],"E   Встать",""] if seated else [game.spot+Vector3.UP*.5,"R   Взять ведро для молока",milking.full()]
    # A clean cow is milked first, for that the water does not matter.
    var j=herd.at_stool
    var dirty=j<0 or milking.dirt[j]>0.
    var dry=j>=0 and milking.cloth<=0. and milking.soak==0. and not m.wash and not m.basin
    var fresh=game.contents==game.Fill.FRESH
    if dirty and seated and (dry or not fresh):return [game.gauges[1],"R   Смочить тряпку" if fresh else "E   Встать",""]
    if dirty and not fresh:return [game.rack+Vector3.UP*.5,"R   Взять ведро с грязной водой" if game.contents==game.Fill.MUDDY else "R   Взять ведро для воды",milking.WATER[game.contents]]
    if seated:return [null,"F   Следующая корова" if game.player.parting() else "ЛКМ   ",""]
    return [game.player.seat.global_position+Vector3.UP*.65,"E   Сесть","Всё готово · к табурету"]

# The same for the deed she has chosen for this noon, until she has done it a few times, see noon.gd.
func noon():
    var feeding=game.feeding
    var deed=game.noon_deed
    if not deed in ["feed","sketch"] or game.learned.get(deed,0.)>=1. or deed=="feed" and feeding.feeder:return [null,"",""]
    if game.carried and game.carried!=feeding.pail:return [game.rest(game.carried)+Vector3.UP*.5,"R   Поставить ведро",""]
    if deed=="sketch":return [null,"E   Сесть и рисовать",""] if game.painter.offer(false) else [LAWN,"",""]
    if feeding.full():return [feeding.PLACE+Vector3.UP*.6,"R   Поставить ведро",""]
    if not game.carried:return [feeding.PLACE+Vector3.UP*.6,"R   Взять ведро для корма",""]
    if feeding.scoops==0:return [feeding.STORE+Vector3.UP*.5,"R   Набрать корм",""]
    # The nearest tub that is not full, and where no cow stands rather than where one does.
    var best=-1
    var least=INF
    for s in 9:
        if feeding.tubs[s]==1.:continue
        var far=feeding.tub(s).distance_to(game.player.global_position)+(20. if feeding.busy(s) else 0.)
        if far<least:
            least=far
            best=s
    return [feeding.tub(best)+Vector3.UP*.75,"R   Насыпать корм в кадку",""]

func goal():
    return step()[0]

# The beginning of the sheet whose key is ringed in red, see scripts/notes.gd.
func wants():
    if game.scene:return game.scene.wants() if game.scene.has_method("wants") else ""
    var key="" if game.moves.busy() else step()[1]
    return "E   Встать" if key and game.player.resting else key

# The hints of a standing player with what she has to do before them, as long as the thing for it is out of reach.
func says(text):
    var s=step()
    return s[2]+"\n"+text if s[2] and not game.moves.busy() and not s[1] in text else text

func follow(dt):
    var now=goal() if game.show_hints and not game.scene and not game.moves.busy() else null
    if modulate.a==0.:
        place=now
        time=0.
    modulate.a=move_toward(modulate.a,1. if now!=null and is_same(now,place) else 0.,dt/FADE)
    var eyes=game.player.eyes
    visible=modulate.a>0. and game.purse.visible and (place is Control or not eyes.is_position_behind(place))
    if not visible:return
    time=fmod(time+dt,BEAT)
    var far=0. if place is Control else eyes.global_position.distance_to(place)
    scale=Vector2.ONE*remap(clampf(far,FAR[0],FAR[1]),FAR[0],FAR[1],1.,SMALL)
    var at=place.position+Vector2(place.size.x*.5,-8.) if place is Control else eyes.unproject_position(place)
    position=at-pivot_offset+Vector2.UP*BOB*(.5-.5*cos(TAU*time/BEAT))*scale
