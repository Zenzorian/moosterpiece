extends Node3D
# The player's boots. There are no legs: a boot stands where it was put down and flies after the body when that has moved on.

# Half the gap between the boots, the turn of the toes, the height of a step.
const GAP=.105
const TOES=.12
const LIFT=.11
# A boot moves when it is this far from its place.
const SLACK=.07
# Beside the stool: the pails stand on both sides and the deck is in front.
const ASTRIDE=Vector3(.33,0.,-.06)

@onready var player=get_parent()
# Where each boot took off, and how far it has flown, 0..1.
var from=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var flown=[1.,1.]

func _ready():
    top_level=true
    for side in 2:
        var model=preload("res://meshes/boot.glb").instantiate()
        add_child(model)
        for m in model.find_children("*","MeshInstance3D",true,false):m.material_override=preload("res://shaders/boot.tres")

func _physics_process(dt):
    var speed=Vector3(player.velocity.x,0.,player.velocity.z)
    var span=lerpf(.32,.2,clampf(speed.length()/4.5,0.,1.))
    # A boot lands half a step ahead, so the body passes over it.
    var away=[0.,0.]
    for i in 2:
        var now=get_child(i).global_transform
        var place=ground(i,speed*span*.5)
        away[i]=now.origin.distance_to(place.origin)+.25*now.basis.z.angle_to(place.basis.z)
        # Carried off at once: the first frame, a fade, the edge of the world.
        if away[i]>2.:
            get_child(i).global_transform=place
            flown[i]=1.
            away[i]=0.
    var next=0 if away[0]>away[1] else 1
    if flown[0]==1. and flown[1]==1. and away[next]>SLACK:
        flown[next]=0.
        from[next]=get_child(next).global_transform
    for i in 2:
        if flown[i]==1.:continue
        flown[i]=minf(1.,flown[i]+dt/span)
        var t=flown[i]
        var goal=ground(i,speed*span*(1.5-t))
        var pose=from[i].interpolate_with(goal,smoothstep(0.,1.,t))
        # The heel leaves first, then the toes come up.
        pose.basis=pose.basis*Basis(Vector3.RIGHT,-.45*sin(TAU*t)*minf(1.,speed.length()))
        pose.origin.y+=LIFT*sin(PI*t)*clampf(from[i].origin.distance_to(goal.origin)*2.5,.25,1.)
        get_child(i).global_transform=pose

# The place of a boot under the body, ahead of it by lead, on whatever lies there.
func ground(i,lead):
    var side=i*2.-1.
    var spot=Vector3(side*GAP,0.,0.)
    if player.seated:spot=ASTRIDE*Vector3(side,1.,1.)
    elif player.resting:spot=Vector3(side*GAP*1.3,0.,-.42)
    var at=player.to_global(spot)+lead
    var ray=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at+Vector3.DOWN*.8,0xffffffff,[player.get_rid()])
    var hit=get_world_3d().direct_space_state.intersect_ray(ray)
    var up=hit.normal if hit and hit.normal.y>.6 else Vector3.UP
    if hit:at=hit.position
    var x=(-player.global_basis.z.rotated(Vector3.UP,-side*TOES)).cross(up).normalized()
    return Transform3D(Basis(x*side,up,x.cross(up)),at)
