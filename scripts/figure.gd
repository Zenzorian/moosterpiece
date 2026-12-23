extends Node3D
# A drafting mannequin of thin rods: the joints of a girl 1.65 m tall, to see where her wrists and ankles can be.
# The game never creates it, only the tests/figure*.gd do. It stands on its origin and looks along -Z. One unit is one metre.
# Its head is a camera between the eyes: it swings round the joint of the skull, as eyes do, and not round itself.
#
# Lengths are metres between the centres of the joints, barefoot. Surveys measure between points on the skin, so:
# [S] Snyder 1977, UM-HSRI-77-17, girls of 14.5-19 years, 162-163 cm: math.nist.gov/~SRessler/anthrokids
# [A] ANSUR II 2012, NATICK/TR-15/007, 1986 women, mean 162.85 cm: tools.openlab.psu.edu/publicData/ANSURII-TR15-007.pdf
# [L] de Leva 1996, J. Biomech. 29(9), 1223-1230, tables 2 and 4, women 173.5 cm: the way from the skin to the joint, and a check.
# Every number is scaled to 1.65 m by the stature of its own sample. A length is the middle of S and A, L is beside it.
const STATURE=1.65
# Sphyrion S .063, lateral malleolus A .064, the joint is .006-.012 lower (L).
const ANKLE=.055
# Tibiale S .426 A .444, the joint is .031 higher (L), less the ankle: S .406 A .416, L .417.
const SHANK=.41
# Trochanterion S .834 A .857, the joint is .003 higher (L), less the knee: S .380 A .385, L .350.
const THIGH=.38
# From the hips to the navel, A .993 above the ground: here the back bends.
const WAIST=.155
# From there to the seventh neck vertebra, A 1.414 above the ground, and to the joint of the skull just below the ear, A 1.522.
const CHEST=.415
const NECK=.095
const NAPE=ANKLE+SHANK+THIGH+WAIST+CHEST
# The eyes are S .115 A .110 below the crown. How far they are before the ear is an estimate from the head length, A .192.
const EYES=Vector3(0.,1.537,-.09)
# Biacromial breadth S .362 A .370. The joint lies .032 lower than the acromion, A 1.353 (L), and, an estimate, .008 nearer to
# the spine: the edge of the acromion is .028 from the socket in women, a little more than the radius of the head of the arm.
const SHOULDER=Vector3(.175,1.32,0.)
# The notch of the breastbone, S 1.333 A 1.347.
const COLLAR=Vector3(.02,1.335,0.)
# Acromion to radiale S .304 A .315, less .032 and .015 (L): S .258 A .269, L .262.
const UPPER=.265
# Radiale to stylion S .237 A .245, and .015 and .002 more (L): S .253 A .261, L .251. Elbow to finger tip asks for less: .245.
const FOREARM=.25
# Hand length S .175 A .184, L .162, and the share of the palm in it (L).
const PALM=.08
const HAND=.175
# Half the way between the hip joints: bispinous breadth S .239 by Harrington 2007, .33 x + .0073, and Bell 1990, .36 x.
const HIP=.086
# Foot length S .241 A .250, L .217. The heel behind the ankle is an estimate.
const FOOT=.245
const HEEL=.055
# The hip joints above a seat: sitting height S .869 A .868 less what is above the hips of a standing girl.
const SITTING=.065
# The sole of meshes/boot.glb under the foot.
const SOLE=.019
# How far an elbow and a knee fold, and how far a shoulder goes forward with the arm.
const FOLD=2.5
const SHRUG=.3
# The lines of the head are for the others to see, not for its own camera.
const HEAD=2

var hips
var waist
var neck
var head
var camera=Camera3D.new()
# How high the hips are over the ground, kept to steady them.
var height=ANKLE+SHANK+THIGH
# Joints of both sides, 0 is left as in hands.gd and boots.gd.
var collar=[]
var arm=[]
var forearm=[]
var hand=[]
var thigh=[]
var shin=[]
var foot=[]

func _init():
    name="Figure"
    var leg=ANKLE+SHANK+THIGH
    var body=Color("f7f1dc")
    hips=joint(self,"Hips",Vector3(0.,leg,0.))
    waist=joint(hips,"Waist",Vector3(0.,WAIST,0.))
    neck=joint(waist,"Neck",Vector3(0.,CHEST,0.))
    head=joint(neck,"Head",Vector3(0.,NECK,0.))
    var low=leg+WAIST
    camera.position=EYES-Vector3(0.,NAPE+NECK,0.)
    # The lens of Player/Eyes in farm.tscn.
    camera.fov=57.
    camera.near=.04
    camera.far=6500.
    camera.set_cull_mask_value(HEAD,false)
    head.add_child(camera)
    rod(hips,Vector3(-HIP,0.,0.),Vector3(HIP,0.,0.),body)
    rod(hips,Vector3.ZERO,waist.position,body)
    rod(waist,Vector3.ZERO,neck.position,body)
    rod(neck,Vector3.ZERO,head.position,body)
    # From outside: a line to the crown, a line to the eyes and a bar as wide as they are apart, A .062.
    var brow=Vector3(0.,camera.position.y,0.)
    rod(head,Vector3.ZERO,Vector3(0.,STATURE-NAPE-NECK,0.),body,HEAD)
    rod(head,brow,camera.position,body,HEAD)
    rod(head,camera.position-Vector3(.031,0.,0.),camera.position+Vector3(.031,0.,0.),Color("3f8f4f"),HEAD)
    for i in 2:
        var side=Vector3(i*2.-1.,1.,1.)
        var color=[Color("3d7fd6"),Color("e0662f")][i]
        collar.append(joint(waist,"Collar",COLLAR*side-Vector3(0.,low,0.),i))
        arm.append(joint(collar[i],"Arm",(SHOULDER-COLLAR)*side,i))
        forearm.append(joint(arm[i],"Forearm",Vector3(0.,-UPPER,0.),i))
        hand.append(joint(forearm[i],"Hand",Vector3(0.,-FOREARM,0.),i))
        thigh.append(joint(hips,"Thigh",Vector3(HIP,0.,0.)*side,i))
        shin.append(joint(thigh[i],"Shin",Vector3(0.,-THIGH,0.),i))
        foot.append(joint(shin[i],"Foot",Vector3(0.,-SHANK,0.),i))
        hand[i].rotation.x=-PI/2.
        rod(collar[i],Vector3.ZERO,arm[i].position,color)
        rod(arm[i],Vector3.ZERO,forearm[i].position,color)
        rod(forearm[i],Vector3.ZERO,hand[i].position,color)
        rod(hand[i],Vector3.ZERO,Vector3(0.,0.,-PALM),color.lightened(.45))
        rod(hand[i],Vector3(0.,0.,-PALM),Vector3(0.,0.,-HAND),color)
        rod(thigh[i],Vector3.ZERO,shin[i].position,color)
        rod(shin[i],Vector3.ZERO,foot[i].position,color)
        var heel=Vector3(0.,-ANKLE,HEEL)
        var toes=Vector3(0.,-ANKLE,HEEL-FOOT)
        rod(foot[i],Vector3.ZERO,heel,color)
        rod(foot[i],heel,toes,color)
        rod(foot[i],toes,Vector3.ZERO,color)

func joint(parent,label,at,side=-1):
    var node=Node3D.new()
    node.name=label+["L","R",""][side]
    node.position=at
    parent.add_child(node)
    return node

func rod(parent,from,to,color,layer=1):
    var m=MeshInstance3D.new()
    m.mesh=CylinderMesh.new()
    m.mesh.top_radius=.01
    m.mesh.bottom_radius=.01
    m.mesh.height=from.distance_to(to)
    m.mesh.radial_segments=10
    m.mesh.material=StandardMaterial3D.new()
    m.mesh.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.mesh.material.albedo_color=color
    m.layers=layer
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    m.position=(from+to)/2.
    m.quaternion=Quaternion(Vector3.UP,from.direction_to(to))
    parent.add_child(m)

# Bring the end of two bones to a point in the world; hint is the way the elbow or the knee looks. The lower bone only ever
# folds away from the hint: turn is 1 for an elbow and -1 for a knee. Returns by how much the point is too far, below 0 too near.
func fold(upper,lower,a,b,end,hint,turn):
    var way=end-upper.global_position
    var d=clampf(way.length(),sqrt(a*a+b*b+2.*a*b*cos(FOLD)),(a+b)*.99999)
    var axis=way.normalized()
    var out=(hint-axis*hint.dot(axis)).normalized()
    var open=acos((a*a+d*d-b*b)/(2.*a*d))
    var bone=axis*cos(open)+out*sin(open)
    var z=turn*(out*cos(open)-axis*sin(open))
    upper.global_basis=Basis(-bone.cross(z),-bone,z)
    lower.rotation=Vector3(turn*(PI-acos((a*a+b*b-d*d)/(2.*a*b))),0.,0.)
    return way.length()-d

# The left hand and boot of the game are mirror images, a joint is not.
func square(b):
    return Basis(b.y.cross(b.z),b.y,b.z).orthonormalized()

# Put a wrist where a hand of the game has it: fingers along -Z, the palm below.
func reach(i,wrist,elbow):
    var miss=fold(arm[i],forearm[i],UPPER,FOREARM,wrist.origin,elbow,1.)
    hand[i].global_basis=square(wrist.basis)
    return miss

# Put a foot in a boot of the game, whose origin is on the ground under the ankle.
func tread(i,sole,knee):
    var flat=square(sole.basis)
    var miss=fold(thigh[i],shin[i],THIGH,SHANK,sole.origin+flat.y*(ANKLE+SOLE),knee,-1.)
    foot[i].global_basis=flat
    return miss

# Bend the trunk forward, two thirds in the hips and one in the back. The neck and the head share the rest of the way to where
# the eyes look, up or down from the horizon.
func lean(angle,look=0.):
    hips.rotation.x=-angle*.67
    waist.rotation.x=-angle*.33
    neck.rotation.x=(look+angle)/2.
    head.rotation.x=neck.rotation.x

# Take the place of the player: the eyes over the camera or the hips on the seat, wrists in the hands, ankles in the boots.
# Returns by how much the wrists and the ankles miss, left and right. slide moves the hips forward from where the game has them,
# calm below 1 keeps them from bobbing with every step when the figure moves.
func pose(player,hands,bow=0.,slide=0.,calm=1.):
    var seat=-1.
    if player.seated:seat=.428
    elif player.resting:seat=.45
    global_transform=Transform3D(Basis(Vector3.UP,player.global_rotation.y),player.global_position)
    lean(bow,player.eyes.rotation.x)
    var soles=[player.boots.get_child(0).global_transform,player.boots.get_child(1).global_transform]
    var back=global_basis.z
    var at=player.eyes.global_position-back*EYES.z
    if player.seated:at=player.seat.global_position
    at.y=seat+SITTING
    if seat<0.:
        # The hips go down until both feet reach their boots.
        at.y=INF
        for i in 2:
            var ankle=soles[i].origin+square(soles[i].basis).y*(ANKLE+SOLE)-global_basis.x*(i*2.-1.)*HIP
            var flat=Vector2(ankle.x-at.x,ankle.z-at.z).length()
            at.y=minf(at.y,ankle.y+sqrt(maxf(0.,(THIGH+SHANK)*(THIGH+SHANK)-flat*flat)))
    height=lerpf(height,at.y-player.global_position.y,calm)
    at.y=player.global_position.y+height
    hips.global_position=at-back*slide
    var miss=[]
    for i in 2:
        var side=i*2.-1.
        var elbow=global_basis*Vector3(side*.35,-1.,.5)
        var wrist=hands.model(i).global_transform
        collar[i].rotation.y=0.
        if reach(i,wrist,elbow)>0.:collar[i].rotation.y=side*SHRUG
        miss.append(reach(i,wrist,elbow))
    for i in 2:
        var side=i*2.-1.
        miss.append(tread(i,soles[i],global_basis*Vector3(side*(.7 if player.seated else .12),.2,-1.)))
    return miss
