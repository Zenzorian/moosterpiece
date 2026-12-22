extends Node3D
# The player's hands at the teats. They wait beside the udder, reach in while a mouse button is held,
# close finger by finger from the index down, pull, open again and move over to the far pair.
# A dirty udder is washed by one hand with the cloth: it dips in the pail, lies on the skin and follows the mouse.

# The middle of the fist in the model: the teat runs through it along X, the index finger is on top, the arm goes along +Z.
const FIST=Vector3(0.,-.025,-.071)
# Turn of the finger joints in degrees: waiting, round the teat, squeezed.
const WIDE=20.
const ROUND=-14.
const TIGHT=-31.
# Opening of the three joints of a finger on a flat udder and on a round one.
const FLAT=[40.,46.,36.]
const CURVED=[26.,30.,20.]
# The cloth reads the shape of the udder at GRID x GRID points.
const GRID=9
const TILT=.6
const NAMES=["Index","Middle","Ring","Little","Thumb"]

@onready var milking=get_parent()
@onready var player=milking.game.player
var rigs=[]
# How far each hand is in the picture, 0..1.
var here=0.
# The washing hand: how far it is out of the pail, how hard it presses, the point on the udder and the way out of it.
var out=0.
var press=0.
var at=Vector3.ZERO
var up=Vector3.BACK
var trail=Vector2.ZERO
# How far the udder falls away under the finger tips, 0..1.
var bow=.5
var cloth=MeshInstance3D.new()
var form=ImageTexture.create_from_image(Image.create_empty(GRID,GRID,false,Image.FORMAT_RF))

func _ready():
    for hand in 2:
        var model=preload("res://meshes/hand.glb").instantiate()
        add_child(model)
        rigs.append(model.find_children("*","Skeleton3D",true,false)[0])
        for m in model.find_children("*","MeshInstance3D",true,false):m.material_override=preload("res://shaders/brush.tres")
        model.hide()
    cloth.mesh=PlaneMesh.new()
    cloth.mesh.size=Vector2(.2,.23)
    cloth.mesh.subdivide_width=36
    cloth.mesh.subdivide_depth=36
    cloth.material_override=ShaderMaterial.new()
    cloth.material_override.shader=preload("res://shaders/cloth.gdshader")
    cloth.material_override.set_shader_parameter("bristle",preload("res://art/Gouache.png"))
    cloth.material_override.set_shader_parameter("form",form)
    cloth.custom_aabb=AABB(Vector3(-.2,-.2,-.2),Vector3(.4,.4,.4))
    add_child(cloth)

func model(hand):
    return get_child(hand)

func _process(dt):
    var j=milking.cow()
    var busy=player.seated and j>=0 and milking.slot()==0 and milking.dirt[j]==0. and milking.left(j)>.001 and milking.herd.walk[j]<=.001
    out=move_toward(out,1. if milking.rag else 0.,dt/.4)
    here=move_toward(here,1. if busy and out==0. else 0.,dt/.45)
    # The free hand washes when the other one holds the pail.
    var side=0 if milking.game.carried else 1
    for hand in 2:
        model(hand).visible=here>0. and j>=0 and player.seated or out>0. and hand==side
        if out==0. and model(hand).visible:place(hand,j)
    cloth.visible=out>0.
    milking.game.pail.mesh=milking.game.bare if out>0. else milking.game.draped
    if out>0.:wash(side,j,dt)

func wash(hand,j,dt):
    var side=hand*2.-1.
    var pail=milking.game.pail.global_transform
    var eye=player.eyes.global_position
    if milking.rag:
        var cow=milking.herd.get_child(j)
        if not milking.swab:milking.aim(cow.to_local(eye))
        var was=at
        # Between the teats and past an edge the point of touch jumps, the hand does not.
        at=cow.to_global(milking.swab) if out<.1 else at.lerp(cow.to_global(milking.swab),1.-exp(-dt*28.))
        # The wrist turns no further than TILT away from the player.
        var toward=(eye-at).normalized()
        var normal=(cow.global_basis*milking.face).normalized()
        up=up.slerp(toward.slerp(normal,minf(1.,TILT/maxf(toward.angle_to(normal),.01))),1.-exp(-dt*12.)).normalized()
        var drift=cloth.global_basis.inverse()*(at-was)/dt
        trail=trail.lerp(Vector2(drift.x,drift.z).limit_length(.6)*.035,1.-exp(-dt*14.))
    press=move_toward(press,1. if milking.rag and milking.soak==0. and (milking.down[0] or milking.down[1]) else 0.,dt/.12)
    var view=Basis.looking_at(Vector3(at.x-eye.x,0.,at.z-eye.z))
    var elbow=eye+view*Vector3(side*.26,-.62,-.16)
    var along=elbow-at
    along=(along-up*along.dot(up)).normalized()
    var lie=Basis(up.cross(along),up,along)
    # On the way to the pail the fingers point down into the water.
    var dive=maxf(1.-smoothstep(0.,1.,out),smoothstep(0.,.35,milking.soak/milking.SOAK)*smoothstep(0.,.25,1.-milking.soak/milking.SOAK))
    var away=Vector3(eye.x-pail.origin.x,0.,eye.z-pail.origin.z).normalized()
    var pose=Basis(lie.get_rotation_quaternion().slerp(Basis(away.cross(Vector3.UP),away,Vector3.UP).get_rotation_quaternion(),smoothstep(0.,.8,dive)))
    var lift=.075*(1.-press)
    var palm=(at+up*lift).lerp(pail*Vector3(0.,.24,0.),dive)+Vector3(0.,.22*sin(PI*dive),0.)
    var hug=press*(1.-dive)
    if hug>0. and milking.rag:feel(j,lie)
    cloth.global_transform=Transform3D(pose,palm)
    var mat=cloth.material_override
    mat.set_shader_parameter("hug",hug)
    mat.set_shader_parameter("trail",trail)
    mat.set_shader_parameter("wet",milking.cloth)
    mat.set_shader_parameter("stain",1.-milking.cloth)
    model(hand).global_transform=Transform3D(Basis(pose.x*side,pose.y,pose.z),palm+pose.y*.024+pose.z*.062)
    # The arm that dips hangs from the shoulder beside the player, out of sight.
    reach(hand,elbow.lerp(palm+pose.z*.4,.45).lerp(eye+view*Vector3(side*.24,-.22,.2),smoothstep(0.,.6,dive)))
    for i in 5:for k in 3:bend(hand,i,k,lerpf(FLAT[k],CURVED[k],bow)*(.35 if i==4 else 1.))

# Heights of the cow under the cloth, along the way out of the skin.
func feel(j,lie):
    var cow=milking.herd.get_child(j)
    var into=cow.global_transform.affine_inverse()
    var high=PackedFloat32Array()
    for i in GRID*GRID:
        var p=Vector2((i%GRID)/(GRID-1.)-.5,(i/GRID)/(GRID-1.)-.5)*Vector2(.2,.23)
        var from=at+lie*Vector3(p.x,.09,p.y)
        var hit=milking.body.intersect_ray(into*from,(into.basis*-up).normalized())
        # Over an edge the cloth hangs on instead of following a sheer drop.
        var least=-.55*p.length()-.004
        high.append(clampf(.09-from.distance_to(cow.to_global(hit.position)),least,.04) if hit else least)
    form.update(Image.create_from_data(GRID,GRID,false,Image.FORMAT_RF,high.to_byte_array()))
    bow=smoothstep(.012,.055,-high[GRID/2])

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
    reach(hand,elbow)
    var close=milking.pull[q]
    for i in 5:
        var shut=smoothstep(.13*(i%4),.13*(i%4)+.42,close)
        var turn=lerpf(WIDE,lerpf(ROUND,TIGHT,shut),grasp)*(-.8 if i==4 else 1.)
        for k in 3:bend(hand,i,k,turn)

# Point the forearm to the elbow.
func reach(hand,elbow):
    var rig=rigs[hand]
    var arm=rig.find_bone("Arm")
    var toward=(model(hand).transform.affine_inverse()*elbow).normalized()
    rig.set_bone_global_pose(arm,Transform3D(Basis(Quaternion(Vector3.BACK,toward)),Vector3.ZERO)*rig.get_bone_global_rest(arm))

# Turn joint k of finger i from its rest, in degrees: positive opens it.
func bend(hand,i,k,angle):
    var rig=rigs[hand]
    var b=rig.find_bone(NAMES[i]+str(k+1))
    var axis=(rig.get_bone_global_rest(b).basis.inverse()*Vector3.RIGHT).normalized()
    rig.set_bone_pose_rotation(b,rig.get_bone_rest(b).basis.get_rotation_quaternion()*Quaternion(axis,deg_to_rad(angle)))
