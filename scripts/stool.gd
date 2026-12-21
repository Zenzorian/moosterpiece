extends CanvasLayer
# The hand slot closes: the stool is lifted by the deck, carried through a fade and set down in the corner of the barn.

const CORNER=Transform3D(Basis(Vector3.UP,-2.665),Vector3(3.15,0.,-3.25))
const STAND=Vector3(4.55,.03,-4.45)
# The stool in the hands, in camera space.
const HOLD=Transform3D(Basis.IDENTITY,Vector3(0.,-.86,-.98))
const LIFT=2.4
const DARK=3.2
const DOWN=5.8
const END=9.2

@onready var game=get_parent()
@onready var player=game.player
@onready var eyes=player.eyes
@onready var seat=player.seat
var t=0.
var moved=false
var shade=ColorRect.new()
var held=MeshInstance3D.new()
var whole:Mesh
var from:Transform3D
var look:Quaternion

func _ready():
    shade.color=Color("1c120e00")
    shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    player.enabled=false
    player.velocity=Vector3.ZERO
    game.retired=true
    game.herd.retire()
    game.milk_pail.hide()
    game.machines.build()
    # The stool shares a mesh with a pail; only the stool goes up in the hands.
    whole=seat.mesh
    held.mesh=split(func(z):return z>=-.245)
    seat.mesh=split(func(z):return z<-.245)
    held.material_override=seat.material_override
    game.add_child(held)
    from=seat.global_transform
    look=eyes.global_basis.get_rotation_quaternion()
    advance(0.)

func split(keep):
    var a=whole.surface_get_arrays(0)
    var index=PackedInt32Array()
    var all=a[Mesh.ARRAY_INDEX]
    for i in range(0,all.size(),3):if keep.call(a[Mesh.ARRAY_VERTEX][all[i]].z):index.append_array([all[i],all[i+1],all[i+2]])
    a[Mesh.ARRAY_INDEX]=index
    var out=ArrayMesh.new()
    out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    return out

func toward(point):
    return Basis.looking_at(point-eyes.global_position).get_rotation_quaternion()

func advance(dt):
    t+=dt
    if t<DARK:
        var up=smoothstep(.9,LIFT,t)
        var q=look.slerp(toward(from.origin+Vector3.UP*.3),smoothstep(0.,.9,t))
        eyes.global_basis=Basis(q.slerp(toward(Vector3(2.5,1.1,-4.4)),smoothstep(1.3,DARK,t)))
        held.global_transform=from.interpolate_with(hands(),up)
    else:
        if not moved:
            moved=true
            player.global_position=STAND
            seat.global_transform=CORNER
        var down=smoothstep(DARK+.5,DOWN,t)
        # Set it down, stay with it a moment, then look out at the deck where the machines go on.
        var q=toward(Vector3(3.,1.,-3.1)).slerp(toward(CORNER.origin+Vector3.UP*.25),down)
        eyes.global_basis=Basis(q.slerp(toward(Vector3(-3.,.9,-5.6)),smoothstep(DOWN+1.3,END,t)))
        held.global_transform=hands().interpolate_with(CORNER,down)
    shade.color.a=smoothstep(LIFT,DARK-.1,t)*(1.-smoothstep(DARK+.1,DARK+.9,t))
    if t>=END:finish()

func hands():
    return Transform3D(Basis(Vector3.UP,eyes.global_rotation.y),eyes.global_transform*HOLD.origin)

func finish():
    seat.mesh=whole
    held.queue_free()
    var view=eyes.global_rotation
    player.rotation.y=view.y
    eyes.rotation=Vector3(view.x,0.,0.)
    player.enabled=true
    game.scene=null
    queue_free()

func _process(dt):
    advance(dt)
