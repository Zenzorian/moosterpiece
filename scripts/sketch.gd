extends Node
# Noon: the girl sits down where she stands, a board with a sheet on her knees. The player looks round for a view, the first press of the
# button takes it. Then the pencil follows the mouse, and under it appears what she saw. E gets up, whenever the player likes.

# How far she bends over the board, and the look at it.
const BOW=.14
const LOOK=-.47
# The middle of the board seen from her feet and how steep it stands: in her lap while she looks round, and raised to draw.
const LAP=[Vector3(0.,.29,-.41),.35]
const RAISED=[Vector3(0.,.515,-.495),.98]
# Seconds to sit down, and from the view to the sheet.
const DOWN=1.5
const TURN=.9
# Pixels of the mouse across the sheet, about as many as it takes on the screen.
const ACROSS=700.
# Where the left thumb lies on the board.
const HELD=Vector3(-.212,-.05,0.)
# Metres the pencil is off the paper while the button is up.
const LIFT=.016
# So much of the width of the sheet under the pencil, and the player knows how to draw.
const ENOUGH=1.5

@onready var game=get_parent()
@onready var player=game.player
@onready var painter=game.painter
@onready var hands=game.milking.hands
# For game.gd, as in evening.gd.
var away=false
var hint=""
# The view is taken and the pencil follows the mouse. How far the board is raised, 0..1, and the look before that.
var drawing=false
var raised=0.
var look=0.
var leaving=false
# The pencil on the sheet, 0..1, and how far it is lifted.
var at=Vector2(.5,.45)
var lift=1.
var grip=[hold,draw_with]

func _ready():
    player.enabled=false
    player.velocity=Vector3.ZERO
    painter.open_sheet()
    painter.hold("pencil")
    painter.board.show()
    var was=game.moves.pose()
    seat(true)
    game.moves.play([{time=DOWN,sit=[was,game.moves.pose()],grip=grip}])
    game.sound.play("Cloth",player.to_global(player.chest()))
    place()

func seat(on):
    # The body of a player on the bench: no steps, the boots before it.
    player.resting=on
    player.facing=player.rotation.y
    player.get_node("Capsule").set_deferred("disabled",on)
    player.base=Vector3(0.,player.Body.SITTING if on else player.UPRIGHT,0.)
    player.lean=BOW if on else 0.
    player.eyes.rotation.x=-.05
    player.sight()

# The board goes with the body, also on the way down.
func place():
    var k=smoothstep(0.,1.,raised)
    var steep=lerpf(LAP[1],RAISED[1],k)
    var middle=LAP[0].lerp(RAISED[0],k)+Vector3.UP*(player.base.y-player.Body.SITTING)
    painter.board.global_transform=player.global_transform*Transform3D(Basis(Vector3.RIGHT,steep-PI*.5),middle)

# The left hand holds the board by its edge, the thumb in front and the fingers behind it. The arm comes from below.
func hold(hand):
    hands.hold(hand,painter.board.global_transform*Transform3D(Basis.IDENTITY,HELD),.45,.1,.0085)

func draw_with(hand):
    hands.pen(hand,painter.spot(at,LIFT*lift),painter.board.global_basis.z)

# Take the view of now and look down to the sheet.
func take():
    if drawing or leaving or game.moves.busy():return
    drawing=true
    away=true
    game.learned.view=1.
    look=player.eyes.rotation.x
    painter.picture.capture(player.eyes,painter.OWN)

# What the drawn mouse of lesson.gd shows now, and the key with the red ring, see guide.gd.
func lesson():
    return "" if leaving or game.moves.busy() else "view" if not drawing else "draw" if ready_to_draw() else ""

func wants():
    if lesson() and game.learned.get(lesson(),0.)<1.:return "ЛКМ   "
    return "E   Закончить набросок" if drawing and game.learned.get("sketch",0.)<1. and painter.sketch else ""

func ready_to_draw():
    return drawing and raised==1. and painter.picture.here

# The mouse goes by so many pixels.
func move(way,down):
    if leaving or game.moves.busy():return
    if not drawing:
        player.rotation.y=player.within(player.rotation.y-way.x*.0023)
        player.eyes.rotation.x=clampf(player.eyes.rotation.x-way.y*.0023,-.6,.7)
        player.sight()
        return
    if not ready_to_draw():return
    var to=(at+way/ACROSS*Vector2(1.,painter.SPAN.x/painter.SPAN.y)).clamp(Vector2.ZERO,Vector2.ONE)
    if down and to!=at:
        painter.start()
        painter.picture.rub(at,to)
        game.learned.draw=minf(1.,game.learned.get("draw",0.)+at.distance_to(to)/ENOUGH)
        game.sound.play("Draw",painter.spot(to))
    at=to

func leave():
    if leaving or game.moves.busy():return
    leaving=true
    away=false
    var was=game.moves.pose()
    seat(false)
    game.moves.play([{time=game.moves.RISE,sit=[was,game.moves.pose()],gentle=true,grip=grip,end=done}])

func done():
    painter.board.hide()
    painter.hold("")
    # The sketch stays for the evening.
    painter.settle()
    if not painter.sketch:painter.close_sheet()
    player.enabled=true
    game.scene=null
    queue_free()

func advance(dt,down):
    place()
    lift=move_toward(lift,0. if down and ready_to_draw() else 1.,dt/.12)
    var free=not leaving and not game.moves.busy()
    if free:
        game.moves.grip=grip
        if drawing and raised<1.:
            raised=minf(1.,raised+dt/TURN)
            player.eyes.rotation.x=lerpf(look,LOOK,smoothstep(0.,1.,raised))
            player.sight()
    hint="" if not free or drawing and (raised<1. or down) else "ЛКМ   Вести карандаш     E   Закончить набросок" if drawing else "ЛКМ   Рисовать то, что вижу     E   Встать"

# For hands.gd: only stool.gd puts them on the stool.
func held():
    return false

func _process(dt):
    advance(dt,Input.is_action_pressed("milk") and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event):
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return
    if event is InputEventMouseMotion:move(event.screen_relative,Input.is_action_pressed("milk"))
    elif event.is_action_pressed("milk"):take()
    elif event.is_action_pressed("seat"):leave()
