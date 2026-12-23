extends Node3D
# The player's hands. There are no arms: they float before the body, swing with the steps and fly to what has to be done.
# At the teats they wait beside the udder, reach in while the left button is held, close finger by finger from the
# index down, pull, open again and move over to the far pair.
# A dirty udder is washed by one hand with the cloth: it dips in the pail, lies on the skin and follows the mouse.

enum Job {FLOAT,CARRY,LIFT,WASH,MILK}
# Seconds a hand needs to fly to another job.
const REACH=.35
# Where the wrist of an idle right hand floats, seen from the middle between the shoulders, and how it is turned.
const REST=Vector3(.27,-.04,-.40)
const TURN=Vector3(.45,.2,-.40)
# The wooden grip of the pail in its own space, the rim of the stool as the player sees it.
const GRIP=Vector3(0.,.37,.19)
const RIM=Vector3(.235,.40,-.04)
# The middle of the fist in the model: the teat runs through it along X, the index finger is on top, the arm goes along +Z.
const FIST=Vector3(0.,-.030,-.072)
# Bends of the three joints of a finger in degrees, 0 is straight, then of the thumb: waiting at the teat, round a full teat
# or a handle 4.4 cm thick, round a squeezed teat of 2.4 cm, on a flat udder and on a round one.
const WIDE=[14.,34.,16.,22.,4.,4.]
const ROUND=[34.,88.,10.,42.,21.,-22.]
const TIGHT=[66.,75.,50.,28.,18.,8.]
const FLAT=[4.,6.,5.,6.,0.,0.]
const CURVED=[14.,20.,14.,14.,4.,2.]
# How much more a finger bends at the knuckle than the index: the longer it is, the more it has to.
const LONGER=[0.,11.,1.,-21.,0.]
# The cloth reads the shape of the udder at GRID x GRID points.
const GRID=9
const TILT=.6
const NAMES=["Index","Middle","Ring","Little","Thumb"]

@onready var milking=get_parent()
@onready var player=milking.game.player
var rigs=[]
# The job of each hand and how far it has come to it, 0..1. The pose and the finger joints of now and of the start of the flight.
var job=[Job.FLOAT,Job.FLOAT]
var reached=[1.,1.]
var seen=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var left=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var open=[[],[]]
var turned=[[],[]]
# The bends the model is made with, and the hinges.
var natural=[]
var hinge=[]
# The idle hands follow the look with a delay.
var gaze=Quaternion.IDENTITY
var time=0.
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
    # After the pail, the stool and the eyes have moved.
    process_priority=1
    for hand in 2:
        var model=preload("res://meshes/hand.glb").instantiate()
        add_child(model)
        rigs.append(model.find_children("*","Skeleton3D",true,false)[0])
        for m in model.find_children("*","MeshInstance3D",true,false):m.material_override=preload("res://shaders/hand.tres")
        for list in [open,turned]:
            list[hand].resize(15)
            list[hand].fill(0.)
    for i in 5:
        var before=Vector3.FORWARD
        for k in 3:
            var rest=rigs[0].get_bone_global_rest(rigs[0].find_bone(NAMES[i]+str(k+1))).basis
            if k==0:hinge.append(rest.y.cross(Vector3.UP).normalized())
            natural.append(rad_to_deg(rest.y.signed_angle_to(before-hinge[i]*before.dot(hinge[i]),hinge[i])))
            before=rest.y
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
    var game=milking.game
    var eyes=player.eyes.global_transform
    var j=milking.cow()
    var busy=player.seated and j>=0 and milking.slot()==0 and milking.dirt[j]==0. and milking.left(j)>.001 and milking.herd.walk[j]<=.001
    # The free hand washes when the other one holds the pail.
    var side=0 if game.carried else 1
    out=move_toward(out,1. if milking.rag and job[side]==Job.WASH and reached[side]==1. else 0.,dt/.3)
    cloth.visible=out>0.
    game.pail.mesh=game.bare if out>0. else game.draped
    time+=dt
    gaze=gaze.slerp(Quaternion.from_euler(Vector3(player.eyes.rotation.x*.6,player.rotation.y,0.)),1.-exp(-dt*16.))
    for hand in 2:
        var now=Job.FLOAT
        if game.scene:now=Job.LIFT if game.scene.held() else Job.FLOAT
        elif game.carried and hand==1:now=Job.CARRY
        elif hand==side and (milking.rag or out>0.):now=Job.WASH
        elif busy:now=Job.MILK
        if now!=job[hand]:
            job[hand]=now
            reached[hand]=0.
            left[hand]=seen[hand]
            open[hand]=turned[hand].duplicate()
        reached[hand]=move_toward(reached[hand],1.,dt/REACH)
        match now:
            Job.FLOAT:drift(hand)
            Job.CARRY:grab(hand,game.carried.global_transform.orthonormalized(),GRIP*game.carried.scale.x,Basis(Vector3.RIGHT,lerpf(-1.1,-.7,game.raised())))
            Job.LIFT:
                # On both sides of the round seat, the wrists point away from it.
                var aside=Vector3(1.,.35,0.).normalized()
                var stool=Transform3D(Basis(Vector3.UP,player.eyes.global_rotation.y),player.seat.global_position)
                grab(hand,stool,RIM,Basis(Vector3.BACK,aside.cross(Vector3.BACK),aside))
            Job.WASH:wash(hand,j,dt)
            Job.MILK:place(hand,j)
        if reached[hand]<1.:
            model(hand).global_transform=(eyes*left[hand]).interpolate_with(model(hand).global_transform,smoothstep(0.,1.,reached[hand]))
        seen[hand]=eyes.affine_inverse()*model(hand).global_transform

# An idle hand: open, the palm turned in. It swings against the boot of its side. The look turns it round the shoulders, so it
# is always as far from them as an arm with a bent elbow reaches.
func drift(hand):
    var side=hand*2.-1.
    var swing=player.to_local(player.boots.get_child(1-hand).global_position).z if not (player.seated or player.resting) else 0.
    var at=REST+Vector3(0.,.008*sin(time*1.4+hand*2.)+.08*absf(swing),.15*swing)
    var pose=Transform3D(Basis.from_euler(TURN+Vector3(-.5*swing,0.,.04*sin(time*1.1+hand))),at)
    model(hand).global_transform=Transform3D(Basis(gaze),player.to_global(player.chest()))*mirrored(side,pose)
    # The fingers are never quite still.
    for i in 5:for k in 3:bend(hand,i,k,natural[i*3+k]+2.5*sin(time*.9+i*.7+hand*2.))

# Close the fist round a pole on a thing. at and pose are those of the right hand.
func grab(hand,thing,at,pose):
    model(hand).global_transform=thing*mirrored(hand*2.-1.,Transform3D(pose,at-pose*FIST))
    for i in 5:for k in 3:bend(hand,i,k,ROUND[k+(3 if i==4 else 0)]+(LONGER[i] if k==0 else 0.))

# The pose of the right hand for either of them: the left one is its mirror image.
func mirrored(side,pose):
    return Transform3D(Basis.from_scale(Vector3(side,1.,1.)))*pose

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
    press=move_toward(press,1. if milking.rag and milking.soak==0. and milking.down else 0.,dt/.12)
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
    for i in 5:for k in 3:
        var n=k+(3 if i==4 else 0)
        bend(hand,i,k,lerpf(FLAT[n],CURVED[n],bow))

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
    var x=Vector3.DOWN
    var pose=Basis(x,side*back.cross(x),back)
    model(hand).transform=Transform3D(pose,goal-pose*FIST)
    var close=milking.pull[q]
    for i in 5:
        var shut=smoothstep(.13*(i%4),.13*(i%4)+.42,close)
        for k in 3:
            var n=k+(3 if i==4 else 0)
            bend(hand,i,k,lerpf(WIDE[n],lerpf(ROUND[n],TIGHT[n],shut)+(LONGER[i] if k==0 else 0.),grasp))

# Bend joint k of finger i to an angle in degrees.
func bend(hand,i,k,angle):
    angle=lerpf(open[hand][i*3+k],angle,smoothstep(0.,1.,reached[hand]))
    turned[hand][i*3+k]=angle
    var rig=rigs[hand]
    var b=rig.find_bone(NAMES[i]+str(k+1))
    var axis=(rig.get_bone_global_rest(b).basis.inverse()*hinge[i]).normalized()
    rig.set_bone_pose_rotation(b,rig.get_bone_rest(b).basis.get_rotation_quaternion()*Quaternion(axis,deg_to_rad(natural[i*3+k]-angle)))
