extends Node3D
# The player's hands at the teats. They wait beside the udder, reach in while a mouse button is held,
# close finger by finger from the index down, pull, open again and move over to the far pair.

# The middle of the fist in the model: the teat runs through it along X, the index finger is on top, the arm goes along +Z.
const FIST=Vector3(0.,-.025,-.071)
# Turn of the finger joints in degrees: waiting, round the teat, squeezed.
const WIDE=20.
const ROUND=-14.
const TIGHT=-31.
const NAMES=["Index","Middle","Ring","Little","Thumb"]

@onready var milking=get_parent()
@onready var player=milking.game.player
var rigs=[]
# How far each hand is in the picture, 0..1.
var here=0.

func _ready():
    for hand in 2:
        var model=preload("res://meshes/hand.glb").instantiate()
        add_child(model)
        rigs.append(model.find_children("*","Skeleton3D",true,false)[0])
        for m in model.find_children("*","MeshInstance3D",true,false):m.material_override=preload("res://shaders/brush.tres")
        model.hide()

func model(hand):
    return get_child(hand)

func _process(dt):
    var j=milking.cow()
    var busy=player.seated and j>=0 and milking.slot()==0 and milking.dirt[j]==0. and milking.left(j)>.001 and milking.herd.walk[j]<=.001
    here=move_toward(here,1. if busy else 0.,dt/.45)
    for hand in 2:
        model(hand).visible=here>0. and j>=0 and player.seated
        if model(hand).visible:place(hand,j)

func spot(j,q,hand):
    # The hand follows only a part of the stretch, so the end of the teat slides out below the little finger.
    return milking.tip(j,q)+Vector3(0.,.046+.022*milking.sway[q],0.)

func place(hand,j):
    var side=hand*2.-1.
    var q=milking.at[hand]
    var grasp=smoothstep(0.,1.,milking.grasp[hand])
    var way=milking.shift[hand]/milking.SHIFT
    var goal=spot(j,q,hand).lerp(spot(j,q^2,hand),smoothstep(0.,1.,way))
    # The elbows are below the eyes of the seated player, whichever way the head turns.
    var view=Basis.looking_at(player.UDDER-player.LEAN)
    var elbow=player.LEAN+view*Vector3(side*.27,-.54,-.22)
    var back=Vector3(elbow.x-goal.x,0.,elbow.z-goal.z).normalized()
    goal+=Vector3(0.,-.045,0.)*sin(PI*way)+(back*.10+Vector3(0.,-.045,0.)+view.x*side*.06)*(1.-grasp)
    goal+=(back*.35+Vector3(0.,-.40,0.))*(1.-smoothstep(0.,1.,here))
    var x=Vector3.DOWN
    var pose=Basis(x,side*back.cross(x),back)
    model(hand).transform=Transform3D(pose,goal-pose*FIST)
    var rig=rigs[hand]
    var arm=rig.find_bone("Arm")
    var toward=(model(hand).transform.affine_inverse()*elbow).normalized()
    rig.set_bone_global_pose(arm,Transform3D(Basis(Quaternion(Vector3.BACK,toward)),Vector3.ZERO)*rig.get_bone_global_rest(arm))
    var close=milking.pull[q]
    for i in 5:
        var shut=smoothstep(.13*(i%4),.13*(i%4)+.42,close)
        var turn=deg_to_rad(lerpf(WIDE,lerpf(ROUND,TIGHT,shut),grasp))*(-.8 if i==4 else 1.)
        for k in 3:
            var b=rig.find_bone(NAMES[i]+str(k+1))
            var axis=(rig.get_bone_global_rest(b).basis.inverse()*Vector3.RIGHT).normalized()
            rig.set_bone_pose_rotation(b,rig.get_bone_rest(b).basis.get_rotation_quaternion()*Quaternion(axis,turn))
