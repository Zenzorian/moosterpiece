extends MeshInstance3D
# The bell beside the west ramp that calls the cows and begins the evening milking, see ring() in moves.gd and herd.gd. The hand
# swings the rope with the clapper, let go it swings out by itself. The models come from tools/bell.gd.

# Metres from the arm to the grip of the rope, how far it swings, how far until the clapper meets the shell, and how much of it the shell does.
const ROPE=.70
const SWING=.31
const KNOCK=.27
const SHELL=.15
# How fast the rope swings out, radians per second, and how soon it rests.
const BEAT=4.
const DAMP=1.6
@onready var game=get_node("../..")
var swing=0.
var speed=0.
var held=false

func grip():
    return $Rope.to_global(Vector3.DOWN*ROPE)

func turn(to):
    if absf(to)>=KNOCK and absf(swing)<KNOCK:game.sound.play("Call",$Shell.global_position)
    swing=to
    $Rope.rotation.x=to
    $Shell.rotation.x=to*SHELL

# In the hand: three strokes, the first one towards the player. At the end it goes on as it swings.
func pull(share):
    turn(-SWING*sin(share*TAU*1.5))
    held=share<1.
    speed=SWING*BEAT

func _process(dt):
    if held or swing==0. and speed==0.:return
    speed-=(swing*BEAT*BEAT+speed*DAMP)*dt
    turn(swing+speed*dt)
    if absf(swing)+absf(speed)<.002:
        speed=0.
        turn(0.)
