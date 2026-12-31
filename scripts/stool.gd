extends CanvasLayer
# The hand slot closes: the stool is lifted by the deck, carried through a fade and set down in the corner of the barn or before the
# easel in the house, the last choice of story.gd.

# For each way where the stool stands, where the player comes in, and what she looks at: leaving the deck, coming in and in the end.
const PLACES={
    "farm":[Transform3D(Basis(Vector3.UP,-2.665),Vector3(3.15,0.,-3.25)),Vector3(4.05,.03,-4.5),Vector3(2.5,1.1,-4.4),Vector3(3.,1.,-3.1),Vector3(-3.,.9,-5.6)],
    "self":[Transform3D(Basis(Vector3.UP,.6),Vector3(11.13,.1,8.8)),Vector3(10.1,.13,8.62),Vector3(4.,1.6,8.),Vector3(11.7,1.1,8.35),Vector3(11.7,1.15,8.35)]}
# The stool in the hands, seen from the middle between the shoulders, and how near to it the player stands to set it down.
const HOLD=Vector3(0.,-.72,-.37)
const NEAR=.55
const LIFT=2.4
const DARK=3.2
const DOWN=5.8
const END=9.2

@onready var game=get_parent()
@onready var player=game.player
@onready var eyes=player.eyes
@onready var seat=player.seat
var way="farm"
@onready var corner=PLACES[way][0]
@onready var door=PLACES[way][1]
var t=0.
var moved=false
# For game.gd, as in evening.gd.
var away=false
var hint=""
var shade=ColorRect.new()
var from:Transform3D
var look:Vector2
# How deep the player has to bend for it.
var low=Vector2.ZERO

func _ready():
    shade.color=Color("1c120e00")
    shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    player.enabled=false
    player.velocity=Vector3.ZERO
    game.retired=true
    game.story.choices.stool=way
    game.herd.retire()
    game.milk_pail.hide()
    game.milk_pail.get_node("Solid/Box").disabled=true
    game.machines.build()
    from=seat.global_transform
    look=Vector2(player.rotation.y,eyes.rotation.x)
    low=reach(from,player.global_position)
    advance(0.)

# The bend that brings both hands to the rim of the stool standing somewhere.
func reach(stool,place):
    var body=Transform3D(Basis.looking_at((stool.origin-place).slide(Vector3.UP)),place)
    return player.bend([0,1].map(func(i):return stool.origin+body.basis*(game.milking.hands.RIM*Vector3(i*2.-1.,1.,1.))),body)

# Turn to a look: the heading of the body and the nod.
func stand(view,share):
    player.rotation.y=view.x
    eyes.rotation=Vector3(view.y,0.,0.)
    player.stoop=low.x*share
    player.crouch=low.y*share
    player.sight()

# The body turns to a point from where it stands: over the stool the eyes have no heading to it.
func toward(point):
    var way=point-player.global_position
    var sight=point-eyes.global_position
    return Vector2(atan2(-way.x,-way.z),maxf(-1.35,atan2(sight.y,Vector2(sight.x,sight.z).length())))

func blend(a,b,share):
    return Vector2(lerp_angle(a.x,b.x,share),lerpf(a.y,b.y,share))

func advance(dt):
    t+=dt
    if t<DARK:
        var up=smoothstep(.9,LIFT,t)
        var view=blend(look,toward(from.origin+Vector3.UP*.3),smoothstep(0.,.9,t))
        stand(blend(view,toward(PLACES[way][2]),smoothstep(1.3,DARK,t)),smoothstep(0.,.8,t)*(1.-up))
        seat.global_transform=from.interpolate_with(hands(),up)
    else:
        var close=corner.origin+(door-corner.origin).slide(Vector3.UP).normalized()*NEAR
        close.y=door.y
        if not moved:
            moved=true
            low=reach(corner,close)
        # Up to the corner and back again.
        player.global_position=door.lerp(close,smoothstep(DARK,DOWN-.9,t)*(1.-smoothstep(DOWN+.4,END-.9,t)))
        var down=smoothstep(DOWN-1.4,DOWN,t)
        # Set it down, stay with it a moment, then look out at the deck where the machines go on, or up at the picture.
        var view=blend(toward(PLACES[way][3]),toward(corner.origin+Vector3.UP*.25),down)
        stand(blend(view,toward(PLACES[way][4]),smoothstep(DOWN+1.3,END,t)),down*(1.-smoothstep(DOWN,DOWN+.9,t)))
        seat.global_transform=hands().interpolate_with(corner,down)
    shade.color.a=smoothstep(LIFT,DARK-.1,t)*(1.-smoothstep(DARK+.1,DARK+.9,t))
    if t>=.9 and t-dt<.9:game.sound.play("StoolLift",from.origin+Vector3.UP*.3)
    if t>=DOWN and t-dt<DOWN:
        game.effects.burst("dust",corner.origin)
        game.sound.play("StoolPut",corner.origin)
    if t>=END:finish()

func hands():
    return Transform3D(Basis(Vector3.UP,player.global_rotation.y),player.to_global(player.chest()+HOLD))

# The hands are on the stool.
func held():
    return t>.55 and t<DOWN-.1

func finish():
    player.enabled=true
    game.scene=null
    queue_free()

func _process(dt):
    advance(dt)
