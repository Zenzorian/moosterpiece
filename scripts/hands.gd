extends Node3D
# The player's hands. There are no arms: they float before the body, swing with the steps and fly to what has to be done.
# At the teats they wait beside the udder, reach in while the left button is held, close finger by finger from the
# index down at the base of the teat, pull, open again, go back up to the base and at last move over to the far pair.
# A dirty udder is washed by one hand with the cloth: it dips in the pail, both hands wring it out, then it lies on the skin and
# follows the mouse. In the actions of moves.gd they do what the beat says.

enum Job {FLOAT,CARRY,LIFT,WASH,WRING,TRAY,MILK,PUMP,ACT}
# Seconds a hand needs to fly to another job.
const REACH=.35
# From the shoulder to the wrist, a little less than scripts/figure.gd has.
const ARM=.5
# Where the wrist of an idle right hand floats, seen from the middle between the shoulders, and how it is turned.
const REST=Vector3(.27,-.04,-.40)
const TURN=Vector3(.45,.2,-.40)
# The rim of the stool as the player sees it.
const RIM=Vector3(.235,.40,-.04)
# The middle of the fist in the model: the teat runs through it along X, the index finger is on top, the arm goes along +Z.
const FIST=Vector3(0.,-.030,-.072)
# Bends of the three joints of a finger in degrees, 0 is straight, then of the thumb: waiting at the teat, round a full teat
# or a handle 4.4 cm thick, round a squeezed teat of 2.4 cm, on a flat udder and on a round one.
const WIDE=[14.,34.,16.,-6.,4.,4.]
const ROUND=[34.,88.,10.,42.,21.,-22.]
const TIGHT=[66.,75.,50.,28.,18.,8.]
const FLAT=[4.,6.,5.,6.,0.,0.]
const CURVED=[14.,20.,14.,14.,4.,2.]
# A pencil between the thumb and the index finger, the others folded under it: by finger. In the right hand its tip is at LEAD, the rest
# of it goes along REED, over the root of the index finger.
const PINCH=[52.,60.,20.,60.,66.,24.,66.,74.,30.,70.,76.,30.,20.,20.,40.]
const LEAD=Vector3(-.026,-.094,-.091)
const REED=Vector3(-.09,.9,.42)
# A sheet between the thumb and the fingers, see hold(): the place of the thumb on it in the model, the outer joints of the fingers and of the
# thumb, the turn of the thumb about itself by joint, or it would touch the paper with its nail, and how far the hand draws back to let go.
const LEAF=Vector3(-.058,-.014,-.078)
const HOOKED=[32.,18.,37.,21.,40.,22.,42.,22.,-40.,48.]
const OPPOSE=[55.,42.,24.]
const DRAWN=.12
# The milking deck before the stool: its top, its edge, and over how many metres before that a hand already rises to get over it.
const DECK=[.575,-5.3,.1]
# The front of the back of the bench, in its frame: how far behind the middle it is at the height of the seat, and how much it leans with every metre.
const BACK=[-.09,-.18]
# The same between the tips of the thumb and the index finger, see nip(): their bends, the middle of the paper between them in the model, the way
# from it to the thumb and into the sheet.
const NIP=[57.8,53.6,23.5,30.6,12.7,19.5]
const BETWEEN=[Vector3(-.0283,-.0643,-.0756),Vector3(-.676,.443,.589),Vector3(-.661,-.718,-.218)]
# How thick a finger is, the radii at its second and third joint and in its tip, whose middle is so far beyond the third joint.
const THICK=[[.0072,.0064,.0056,.019],[.0072,.0064,.0057,.0202],[.0068,.0059,.0054,.0199],[.0057,.0051,.0048,.0173],[.0086,.0072,.0064,.0212]]
# How much more a finger bends at the knuckle than the index: the longer it is, the more it has to.
const LONGER=[0.,11.,1.,-21.,0.]
# The cloth reads the shape of the udder at GRID x GRID points.
const GRID=9
const TILT=.6
const NAMES=["Index","Middle","Ring","Little","Thumb"]

@onready var milking=get_parent()
@onready var game=milking.game
@onready var player=game.player
var rigs=[]
# The job of each hand and how far it has come to it, 0..1. The pose and the finger joints of now and of the start of the flight.
var job=[Job.FLOAT,Job.FLOAT]
var last=[Job.FLOAT,Job.FLOAT]
var reached=[1.,1.]
var pace=[REACH,REACH]
var seen=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var left=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var open=[[],[]]
var turned=[[],[]]
# The bends the model is made with, and the hinges.
var natural=[]
var hinge=[]
# The two hands use the same skeleton and bind pose.
var joints=PackedInt32Array()
var axes=PackedVector3Array()
var rest_turns:Array[Quaternion]=[]
# How far the thumb is turned against the fingers, 0..1: only for a sheet.
var opposed=[0.,0.]
# The idle hands follow the look with a delay.
var gaze=Quaternion.IDENTITY
var time=0.
# The washing hand: how far it is out of the pail, how hard it presses, the point on the udder and the way out of it.
var out=0.
var press=0.
var at=Vector3.ZERO
var up=Vector3.BACK
var trail=Vector2.ZERO
# How far in front of the point of touch the cloth lies to stay out of the leg.
var ahead=0.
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
        for m in model.find_children("*","MeshInstance3D",true,false):
            m.material_override=preload("res://shaders/hand.tres")
            # Hands without arms would throw a strange shadow.
            m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        for list in [open,turned]:
            list[hand].resize(15)
            list[hand].fill(0.)
    for i in 5:
        var before=Vector3.FORWARD
        for k in 3:
            var joint=rigs[0].find_bone(NAMES[i]+str(k+1))
            var rest=rigs[0].get_bone_global_rest(joint).basis
            if k==0:hinge.append(rest.y.cross(Vector3.UP).normalized())
            joints.append(joint)
            axes.append((rest.inverse()*hinge[i]).normalized())
            rest_turns.append(rigs[0].get_bone_rest(joint).basis.get_rotation_quaternion())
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
    var moves=game.moves
    var eyes=player.eyes.global_transform
    var to_eyes=eyes.affine_inverse()
    var j=milking.cow()
    var busy=player.seated and not game.machines.rig and j>=0 and milking.slot()==0 and milking.dirt[j]==0. and milking.left(j)>.001 and milking.herd.walk[j]<=.001
    # The free hand washes when the other one holds the pail.
    var side=0 if game.carried else 1
    out=move_toward(out,1. if milking.rag and job[side]==Job.WASH and reached[side]==1. else 0.,dt/.3)
    cloth.visible=out>0.
    game.pail.get_node("Cloth").visible=out==0.
    time+=dt
    gaze=gaze.slerp(Quaternion.from_euler(Vector3(player.eyes.rotation.x*.6,player.rotation.y,0.)),1.-exp(-dt*16.))
    for hand in 2:
        var now=Job.FLOAT
        if game.scene and game.scene.held():now=Job.LIFT
        elif moves.grip[hand]:now=Job.ACT+moves.turn[hand]
        elif hand==1 and (game.carried or moves.bucket):now=Job.CARRY
        elif hand!=side and joins():now=Job.WRING
        elif hand==side and (milking.rag or out>0.):now=Job.WASH
        elif tray():now=Job.TRAY
        elif busy:now=Job.MILK
        elif hand==1 and game.machines.pumping():now=Job.PUMP
        if now!=job[hand]:
            last[hand]=job[hand]
            job[hand]=now
            reached[hand]=0.
            pace[hand]=milking.herd.HUSH if now==Job.TRAY else (moves.pace if moves.beat and now!=Job.WRING else REACH)
            left[hand]=seen[hand]
            open[hand]=turned[hand].duplicate()
        reached[hand]=move_toward(reached[hand],1.,dt/pace[hand])
        match now:
            Job.FLOAT:drift(hand)
            Job.CARRY:
                var held=game.carried if game.carried else moves.bucket
                fist(hand,game.grip(held),held.global_basis.x.normalized())
            Job.LIFT:
                # On both sides of the round seat, the wrists point away from it.
                var aside=Vector3(1.,.35,0.).normalized()
                var stool=Transform3D(Basis(Vector3.UP,player.eyes.global_rotation.y),player.seat.global_position)
                grab(hand,stool,RIM,Basis(Vector3.BACK,aside.cross(Vector3.BACK),aside))
            Job.WASH:wash(hand,j,dt)
            Job.WRING:wring(hand,1.)
            Job.TRAY:
                # The arm comes from its own elbow, below and behind the shoulder.
                palm(hand,brim(hand),(player.global_basis.x*(hand*2.-1.)-Vector3.UP*.14).normalized(),brim(hand)-player.shoulder(hand)+Vector3.UP*.2)
            Job.MILK:place(hand,j)
            Job.PUMP:fist(hand,game.machines.hold(),Vector3.FORWARD)
            _:moves.grip[hand].call(hand)
        if reached[hand]<1.:
            model(hand).global_transform=(eyes*left[hand]).interpolate_with(model(hand).global_transform,smoothstep(0.,1.,reached[hand]))
            if now!=Job.MILK and last[hand]!=Job.MILK:tether(hand,1.-smoothstep(.8,1.,reached[hand]))
        if player.seated:
            var up_=above(hand)
            model(hand).global_position.y+=up_
            if now==Job.WASH:cloth.global_position.y+=up_
        # On the grass and at the desk she rests too, but not on the bench.
        if player.resting and game.scene in [null,game.midday]:model(hand).global_position+=player.bench.global_basis.z*behind(hand)
        seen[hand]=to_eyes*model(hand).global_transform

# How much higher a hand has to be to stay out of the deck.
func above(hand):
    var least=0.
    if model(hand).global_position.y>DECK[0]+.25:return least
    var rig=rigs[hand]
    for b in rig.get_bone_count():
        var p=rig.global_transform*rig.get_bone_global_pose(b).origin
        least=maxf(least,(DECK[0]-p.y)*clampf((DECK[1]-p.z)/DECK[2]+1.,0.,1.))
    return least

# How much farther from the back of the bench a hand has to be when she turns to the things beside her.
func behind(hand):
    var least=0.
    var rig=rigs[hand]
    for b in rig.get_bone_count():
        var p=player.bench.to_local(rig.global_transform*rig.get_bone_global_pose(b).origin)
        least=maxf(least,BACK[0]+BACK[1]*(p.y-.45)+.02-p.z)
    return least

# An idle hand: open, the palm turned in. It swings against the boot of its side. The look turns it round the shoulders, so it
# is always as far from them as an arm with a bent elbow reaches.
func drift(hand):
    var side=hand*2.-1.
    var swing=player.to_local(player.boots.get_child(1-hand).global_position).z if not (player.seated or player.resting) else 0.
    var at=REST+Vector3(0.,.008*sin(time*1.4+hand*2.)+.08*absf(swing),.15*swing)
    var pose=Transform3D(Basis.from_euler(TURN+Vector3(-.5*swing,0.,.04*sin(time*1.1+hand))),at)
    model(hand).global_transform=Transform3D(Basis(gaze),player.to_global(player.chest()))*mirrored(side,pose)
    # The fingers are never quite still.
    for i in 5:
        var curl=2.5*sin(time*.9+i*.7+hand*2.)
        for k in 3:bend(hand,i,k,natural[i*3+k]+curl)

# Close the fist round a pole on a thing. at and pose are those of the right hand.
func grab(hand,thing,at,pose):
    model(hand).global_transform=thing*mirrored(hand*2.-1.,Transform3D(pose,at-pose*FIST))
    for i in 5:for k in 3:bend(hand,i,k,ROUND[k+(3 if i==4 else 0)]+(LONGER[i] if k==0 else 0.))

# Close the fist round a bar that runs from the index to the little finger. The arm comes from the shoulder; roll turns it round the bar.
# share is how far the hand gets there from where it is.
func fist(hand,point,axis,roll=0.,share=1.):
    var back=(player.shoulder(hand)-point).slide(axis).normalized().rotated(axis,roll)
    var pose=Basis(axis,(hand*2.-1.)*back.cross(axis),back)
    model(hand).global_transform=model(hand).global_transform.interpolate_with(Transform3D(pose,point-pose*FIST),share)
    for i in 5:for k in 3:
        var n=i*3+k
        bend(hand,i,k,lerpf(turned[hand][n],ROUND[k+(3 if i==4 else 0)]+(LONGER[i] if k==0 else 0.),share))

# Lay the open hand on a surface: out is the way out of it, the fingers point along, bent by some degrees more to scratch. from is how far
# before the wrist the point is: the middle of the palm, or more for the roots of the fingers.
func palm(hand,point,out,along,claw=0.,from=.062):
    var back=-along.slide(out).normalized()
    model(hand).global_transform=Transform3D(Basis(out.cross(back)*(hand*2.-1.),out,back),point+out*.024+back*from)
    for i in 5:for k in 3:
        var n=k+(3 if i==4 else 0)
        bend(hand,i,k,lerpf(FLAT[n],CURVED[n],.7)+(claw if i<4 else 0.))

# A pose given whole: the place of the model and its bends by finger.
func put(hand,pose,bends):
    model(hand).global_transform=pose
    for n in 15:bend(hand,n/3,n%3,bends[n])

# Hold a pencil or a brush with its tip on a sheet, up is the way out of it. The arm comes from the elbow. Held so many metres from its tip,
# at .03 the fingertips are there.
func pen(hand,tip,up,held=0.):
    var side=hand*2.-1.
    var back=(player.shoulder(hand)+player.global_basis*Vector3(side*.22,-.28,.12)-tip).slide(up).normalized()
    var y=up.rotated(back,-side*.45)
    var pose=Basis(y.cross(back)*side,y,back)
    model(hand).global_transform=Transform3D(pose,tip-pose*(LEAD+REED.normalized()*held))
    for i in 5:for k in 3:bend(hand,i,k,PINCH[i*3+k])

# Where a thing with its tip at the origin and the rest along +Y sits in the model of the right hand.
func tool():
    var y=REED.normalized()
    var z=Vector3.RIGHT.cross(y).normalized()
    return Transform3D(Basis(y.cross(z),y,z),LEAD)

# Hold a sheet by its edge. at is the place under the thumb and +Z there the way to the thumb; the fingers point across the sheet, aim turns
# them up along it, and they come from behind it aslant. thick is what lies between them and the thumb: the more, the straighter they are.
# lifted is what the thumb keeps off. away 0..1 lets go: first the fingers open, then the hand draws back the way it came.
func hold(hand,at,aim,slant=.1,thick=0.,away=0.,lifted=0.):
    var out=at.basis.z.normalized()
    var along=at.basis.x.normalized()*(1.-hand*2.)*cos(aim)+at.basis.y.normalized()*sin(aim)
    var y=along*sin(slant)-out*cos(slant)
    var back=-along*cos(slant)-out*sin(slant)
    var pose=Basis(y.cross(back)*(hand*2.-1.),y,back)
    var up=-out*pose
    var wide=smoothstep(0.,.45,away)
    # Something thick lies deeper in the hand, or the root of the index finger would be in it.
    var leaf=LEAF-up*(minf(thick,.007)*.3+.011*wide)
    model(hand).global_transform=Transform3D(pose,at.origin-pose*leaf-along*DRAWN*smoothstep(0.,1.,away))
    opposed[hand]=1.
    for i in 5:
        for k in 2:bend(hand,i,k+1,HOOKED[i*2+k]*(1. if i==4 else lerpf(1.,.15,smoothstep(.008,.024,thick))))
        if i<4:meet(hand,i,Plane(up,up.dot(leaf)+thick+.001),.022*wide)
        else:meet(hand,i,Plane(-up,-up.dot(leaf)),.001+.024*wide+lifted)

# Take a sheet with the tips of two fingers, the hand stays beside it: at, aim and away as in hold(), thick is between the tips.
func nip(hand,at,aim,thick=0.,away=0.):
    var along=at.basis.x.normalized()*(1.-hand*2.)*cos(aim)+at.basis.y.normalized()*sin(aim)
    var out=at.basis.z.normalized()
    var into=BETWEEN[2].slide(BETWEEN[1]).normalized()
    var over=BETWEEN[1].normalized()
    var pose=Basis(along,out,along.cross(out)*(hand*2.-1.))*Basis(into,over,into.cross(over)).inverse()
    model(hand).global_transform=Transform3D(pose,at.origin-pose*BETWEEN[0]-along*DRAWN*smoothstep(.12,1.,away))
    # A degree at the knuckle is a millimetre at the tip.
    var wide=15.*smoothstep(0.,.45,away)+thick*500.
    opposed[hand]=.07
    for n in 15:bend(hand,n/3,n%3,PINCH[n] if n>2 and n<12 else NIP[n%9]-wide*float(n%3==0))

# Turn a finger at its knuckle until it touches a plane in the model, short of it by gap; the finger is on the upper side. The outer joints are
# bent before. The thumb comes from the other side of the sheet, so it stretches to touch it.
func meet(hand,i,plane,gap=0.):
    var rig=rigs[hand]
    var b=rig.find_bone(NAMES[i]+"1")
    var knuckle=rig.get_bone_global_rest(b).origin
    var way=1. if i<4 else -1.
    var turn_=INF
    # The joints of the thumb are beyond the edge.
    for k in range(2 if i==4 else 0,3):
        var c=(rig.get_bone_global_pose(b+2)*Vector3(0.,THICK[i][3],0.) if k==2 else rig.get_bone_global_pose(b+k+1).origin)-knuckle
        # Its height over the plane is a cosine of the turn.
        var along=plane.normal.dot(hinge[i])*hinge[i].dot(c)
        var swing=Vector2(plane.normal.dot(c)-along,-plane.normal.dot(hinge[i].cross(c)))
        var low=clampf((THICK[i][k]+gap-plane.distance_to(knuckle)-along)/swing.length(),-1.,1.)
        turn_=minf(turn_,wrapf(way*swing.angle()+acos(low),-PI,PI))
    bend(hand,i,0,clampf(turned[hand][i*3]+way*rad_to_deg(turn_),-35.,85.))

# Put the tip of a finger to a point: toward is where the fingers point, out where the back of the hand looks, bends those of pen().
func touch(hand,i,point,toward,out,bends):
    var back=-toward.normalized()
    var y=out.slide(back).normalized()
    var pose=Basis(y.cross(back)*(hand*2.-1.),y,back)
    for n in 15:bend(hand,n/3,n%3,bends[n])
    model(hand).global_transform=Transform3D(pose,point-pose*(rigs[hand].get_bone_global_pose(rigs[hand].find_bone(NAMES[i]+"3"))*Vector3(0.,THICK[i][3],0.)))

# On the stool the milk pail is moved by both hands.
func tray():
    var herd=milking.herd
    return player.seated and not game.scene and not game.machines.pipes and (herd.hush>0. or herd.tray>0. and herd.tray<1.)

# Where a hand holds the milk pail, below its ears: each on its own side, or the elbows would cross before the body.
func brim(hand):
    var pail=game.milk_pail
    return pail.global_position+(player.global_basis.x*(hand*2.-1.)*.172+player.global_basis.z*.035)*pail.scale.x+Vector3.UP*.16*pail.scale.y

# What the hands of a sitting player reach for by themselves, null for nothing: the milk pail, the wash pail to put the cloth back, and
# the pump.
func wanted():
    var list=[brim(0),brim(1)] if tray() else [null,null]
    if player.seated and out>0. and not milking.rag:list[1]=game.pail.global_position+Vector3.UP*.3
    elif game.machines.pumping():list[1]=game.machines.hold()
    return list

# The share of the dip on the stool, or 0.
func dipped():
    return 1.-milking.soak/milking.SOAK if player.seated and milking.rag else 0.

# The other hand takes the cloth just as it comes out of the water.
func joins():
    return dipped()>.4 and dipped()<.78

# How far the cloth is wrung now, 0..1: after it has come out of the water.
func wringing():
    var u=dipped()
    return smoothstep(.53,.62,u)*(1.-smoothstep(.75,.83,u))

# The hands turn against each other on the rolled up cloth, over the pail.
func wring(hand,share):
    var side=hand*2.-1.
    var along=player.global_basis.x
    var u=1.-milking.soak/milking.SOAK
    fist(hand,over()+along*side*.065,along*side,-.9*smoothstep(.6,.76,u)*side,share)

func over():
    return game.pail.global_position+Vector3(0.,.44,0.)-player.global_basis.z*.03

# On its way a hand stays as near to the shoulder as an arm is long, the body bends after it.
func tether(hand,share):
    var from=player.shoulder(hand)
    var way=model(hand).global_position-from
    model(hand).global_position=from+way.lerp(way.limit_length(ARM),share)

# The pose of the right hand for either of them: the left one is its mirror image.
func mirrored(side,pose):
    return Transform3D(Basis.from_scale(Vector3(side,1.,1.)))*pose

func wash(hand,j,dt):
    var side=hand*2.-1.
    var pail=game.pail.global_transform
    var eye=player.eyes.global_position
    if milking.rag:
        var cow=milking.herd.get_child(j)
        if not milking.swab:milking.aim(cow.to_local(eye))
        var was=at
        # Between the teats and past an edge the point of touch jumps, the hand does not.
        ahead=lerpf(ahead,milking.clear(cow.global_basis.orthonormalized().inverse()*cloth.global_basis),1.-exp(-dt*14.))
        var skin=cow.to_global(milking.beside(cow.to_local(eye),ahead))
        at=skin if out<.1 else at.lerp(skin,1.-exp(-dt*28.))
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
    var u=1.-milking.soak/milking.SOAK
    var dive=maxf(1.-smoothstep(0.,1.,out),smoothstep(.06,.26,u)*(1.-smoothstep(.43,.56,u)))
    var away=Vector3(eye.x-pail.origin.x,0.,eye.z-pail.origin.z).normalized()
    var pose=Basis(lie.get_rotation_quaternion().slerp(Basis(away.cross(Vector3.UP),away,Vector3.UP).get_rotation_quaternion(),smoothstep(0.,.8,dive)))
    var lift=.075*(1.-press)
    # Rinsed to and fro in the water, then wrung over the pail.
    var swish=player.global_basis.x*.035*sin(TAU*u*6.)*dive
    var squeeze=wringing()
    var above=smoothstep(.06,.2,u)*(1.-smoothstep(.84,1.,u)) if player.seated else 0.
    var palm=(at+up*lift).lerp(over(),above).lerp(pail*Vector3(0.,.24,0.)+swish,dive)+Vector3(0.,.22*sin(PI*dive),0.)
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
    # Over the pail; the udder is farther than the arms, see DECISIONS.md.
    var loose=model(hand).global_position
    tether(hand,maxf(above,dive))
    cloth.global_position+=model(hand).global_position-loose
    mat.set_shader_parameter("twist",squeeze)
    if squeeze>0.:
        var right=player.global_basis.x
        cloth.global_transform=cloth.global_transform.interpolate_with(Transform3D(Basis(Vector3.UP.cross(right),Vector3.UP,right),over()),squeeze)
        wring(hand,squeeze)
        game.pour(squeeze>.7,over(),pail*Vector3(0.,.25,0.),Color("a9c4c4",.45),.035,["plop"])
    # The water stirs round the cloth, from the udder it runs down.
    if dive>.9 and milking.rag:game.effects.keep(dt*3.5,["plop","ring"],pail*Vector3(0.,.26,0.))
    elif press==1. and milking.cloth>0. and trail.length()>.006:game.effects.keep(dt*7.,["trickle"],at+up*.02+Vector3.DOWN*.05,Vector3.DOWN)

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

# A hand on its way to the teats cannot pull yet.
func coming(hand):
    return job[hand]==Job.MILK and reached[hand]<1.

func spot(j,q,hand):
    return milking.herd.get_child(j).to_global(milking.fist(j,q,hand))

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
    var clasp=milking.closed(hand)
    # Open fingers do not rub on the teat on the way back up.
    goal+=back*.012*(1.-clasp)+Vector3(0.,-.045,0.)*sin(PI*way)+(back*.10+Vector3(0.,-.045,0.)+view.x*side*.06)*(1.-grasp)
    var x=Vector3.DOWN
    var pose=Basis(x,side*back.cross(x),back)
    model(hand).transform=Transform3D(pose,goal-pose*FIST)
    for i in 5:
        # The index finger and the thumb shut the teat off, the others press the milk down.
        var shut=smoothstep(.13*(i%4),.13*(i%4)+.6,clasp)
        for k in 3:
            var n=k+(3 if i==4 else 0)
            bend(hand,i,k,lerpf(lerpf(WIDE[n],ROUND[n],.35*grasp) if i<4 else WIDE[n],TIGHT[n]+(LONGER[i] if k==0 else 0.),shut))

# Bend joint k of finger i to an angle in degrees.
func bend(hand,i,k,angle):
    var index=i*3+k
    angle=lerpf(open[hand][index],angle,smoothstep(0.,1.,reached[hand]))
    turned[hand][index]=angle
    var turn=Quaternion(axes[index],deg_to_rad(natural[index]-angle))
    if i==4 and opposed[hand]>0.:turn*=Quaternion(Vector3.UP,-deg_to_rad(OPPOSE[k])*opposed[hand])
    rigs[hand].set_bone_pose_rotation(joints[index],rest_turns[index]*turn)
