extends SceneTree
# The stick figure of scripts/figure.gd: its measures, its joints, and how far the floating hands and boots of the game are
# from what a girl of 1.65 m can do. The free hands and the pails must be within her reach, the rest is only printed.

const POSES=["Stand","Step","Milk","MilkNear","Bench","Carry"]
# How deep a milker bends without strain, and how much of the length of the arm the hands may take, so the elbows stay bent.
const BOW=.7
const EASE=.9
const Body=preload("res://scripts/figure.gd")
var farm
var player
var hands
var figure
var bow=0.
var slide=0.
var failures=[]

func _initialize():
    run.call_deferred()

func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)

func near(a,b,msg):
    check(absf(a-b)<.0005,"%s: %.4f, not %.4f"%[msg,a,b])

func load_farm():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.get_node("Player")
    hands=farm.milking.hands
    player.set_physics_process(false)
    # The test moves the body tick by tick, so the boots are not smoothed between the ticks either.
    player.boots.set_process(false)
    player.set_process_unhandled_input(false)
    farm.herd.set_process(false)
    for n in [farm.milking,hands,farm.machines]:n.set_process(false)
    farm.machines.show_state(0.)
    await physics_frame
    check(not farm.find_child("Figure",true,false),"The game has no figure")
    while farm.herd.at_stool<0:farm.herd.advance(.05,false)
    for i in 15:farm.herd.advance(.05,false)
    farm.herd.pose(0.)
    figure=Body.new()
    farm.add_child(figure)

func wait(frames,dir=Vector3.ZERO):
    for i in frames:
        if not (player.seated or player.resting):player.travel(dir,1./60.)
        await physics_frame
        hands._process(1./60.)

# Bring the player of the game into a pose and put the figure in their place. Returns the misses of both wrists and ankles.
func take(label):
    if player.seated or player.resting:player.toggle_seat()
    farm.moves.finish()
    if farm.carried:farm.carry(null)
    player.boots.set_physics_process(true)
    player.position=Vector3(-9.33,.03,-1.)
    player.rotation.y=0.
    bow=0.
    slide=0.
    match label:
        "Stand":await wait(90)
        "Step":
            # Walk on until the boots are widest apart.
            player.position.z=2.
            await wait(60,Vector3.FORWARD*2.65)
            var wide=0.
            for i in 60:
                await wait(1,Vector3.FORWARD*2.65)
                var gap=absf(player.boots.get_child(0).global_position.z-player.boots.get_child(1).global_position.z)
                if i<30:wide=maxf(wide,gap)
                elif gap>wide*.95:break
            check(wide>.4,"Boots step %.2f m"%wide)
        "Milk","MilkNear":
            player.position=Vector3(-8.7,.03,-4.)
            player.toggle_seat()
            farm.moves.finish()
            bow=player.bow if label=="Milk" else BOW
            farm.milking.dirt[0]=0.
            farm.milking.grasp=[1.,1.]
            await wait(90)
        "Bench":
            player.position=player.bench.to_global(Vector3(0.,.03,.94))
            await wait(5)
            player.toggle_seat()
            farm.moves.finish()
            check(player.resting,"On the bench")
            await wait(90)
        "Carry":
            farm.carry(farm.pail)
            await wait(90)
    player.boots.set_physics_process(false)
    # The hips where the boots let them be, without the delay of the walking player.
    if not (player.seated or player.resting):player.settle(INF)
    var miss=figure.pose(player,hands,bow)
    # The stool is too far: come so near that the elbows bend.
    while label=="MilkNear" and slide<1. and span()>(figure.UPPER+figure.FOREARM)*EASE:
        slide+=.005
        miss=figure.pose(player,hands,bow,slide)
    return miss

# From a shoulder to its wrist in the game, the longer of the two.
func span():
    return maxf(figure.arm[0].global_position.distance_to(hands.model(0).global_position),figure.arm[1].global_position.distance_to(hands.model(1).global_position))

func measures():
    var f=figure
    var box=AABB(f.hips.global_position,Vector3.ZERO)
    for m in f.find_children("*","MeshInstance3D",true,false):
        for end in [-1.,1.]:box=box.expand(m.to_global(Vector3(0.,m.mesh.height*.5*end,0.)))
    near(box.size.y,1.65,"Stature")
    near(f.camera.global_position.y,1.537,"Eyes")
    for i in 2:
        near(f.arm[i].global_position.distance_to(f.forearm[i].global_position),f.UPPER,"Upper arm")
        near(f.forearm[i].global_position.distance_to(f.hand[i].global_position),f.FOREARM,"Forearm")
        near(f.thigh[i].global_position.distance_to(f.shin[i].global_position),f.THIGH,"Thigh")
        near(f.shin[i].global_position.distance_to(f.foot[i].global_position),f.SHANK,"Shank")
        near(f.foot[i].global_position.y,f.ANKLE,"Ankle")
    # A girl has narrower shoulders and a wider pelvis than the .259 and .191 of the stature in the tables for men.
    near(f.arm[0].global_position.distance_to(f.arm[1].global_position),.35,"Shoulders")
    near(f.thigh[0].global_position.distance_to(f.thigh[1].global_position),.172,"Hips")
    mirror("Rest")

func mirror(label):
    for pair in [figure.arm,figure.forearm,figure.hand,figure.thigh,figure.shin,figure.foot]:
        var l=figure.to_local(pair[0].global_position)
        var r=figure.to_local(pair[1].global_position)
        check((l*Vector3(-1.,1.,1.)).distance_to(r)<.0005,"%s: %s mirrors %s"%[label,pair[0].name,pair[1].name])

# The camera is the head: it looks where the player looks however the trunk is bent, and swings round the skull.
func sight():
    var f=figure
    for lens in ["fov","near","far"]:check(is_equal_approx(f.camera.get(lens),player.eyes.get(lens)),"The camera has the %s of the game"%lens)
    f.lean(0.)
    var level=f.camera.global_position
    for bow in [0.,BOW]:
        for look in [-1.2,-.5,0.,.6]:
            f.lean(bow,look)
            near(asin(-f.camera.global_basis.z.y),look,"Look at a bow of %.1f"%bow)
            near(f.camera.global_basis.x.y,0.,"The horizon stays level")
            near(f.eyes(look,bow).distance_to(f.to_local(f.camera.global_position)-f.hips.position),0.,"The game bends and nods like the figure")
            near(f.chest(bow).distance_to(f.to_local((f.arm[0].global_position+f.arm[1].global_position)/2.)-f.hips.position),0.,"The game has the shoulders of the figure")
            near(f.camera.global_position.distance_to(f.head.global_position),(f.EYES-Vector3(0.,f.NAPE+f.NECK,0.)).length(),"The eyes stay in the head")
    f.lean(0.,-.8)
    var down=f.camera.global_position-level
    check(down.y< -.05 and down.z< -.02,"The eyes go down and forward with the nod: %s"%down)
    f.lean(0.)

# The view of a walking player rises and falls with the steps, but gently and without a jerk, and comes to rest again.
func ride():
    player.position=Vector3(-9.33,.03,3.)
    for speed in [2.65,4.5]:
        player.position.z=8.
        var low=INF
        var high=-INF
        var jerk=0.
        var was=0.
        var steps=0
        var short=0.
        var air=[1.,1.]
        for i in 160:
            player.travel(Vector3.FORWARD*speed,1./60.)
            await physics_frame
            player.settle(1./60.)
            var y=player.eyes.position.y
            var miss=figure.pose(player,hands)
            for k in 2:
                if i>=40 and player.boots.flown[k]<air[k]:steps+=1
                air[k]=player.boots.flown[k]
            if i>=40:
                short=maxf(short,maxf(miss[2],miss[3]))
                low=minf(low,y)
                high=maxf(high,y)
                jerk=maxf(jerk,absf(y-was))
            was=y
        print("At %.2f m/s the eyes ride %.3f m, at most %.4f in a frame, %.3f below the standing player. About %d steps a minute, the legs are %.3f short"%[speed,high-low,jerk,Body.eyes(player.eyes.rotation.x).y+player.UPRIGHT-low,steps*30,short])
        # A girl jogs at 150-170 steps a minute and runs at 170-190; two seconds count them by thirties.
        check(steps>=5 and steps<=6,"She takes %d steps in two seconds at %.2f m/s"%[steps,speed])
        check(short<.05,"The legs reach the boots at %.2f m/s: %.3f"%[speed,short])
        check(high-low>.004 and high-low<.03 and jerk<.004,"The view rides at %.2f m/s"%speed)
    for i in 180:
        player.travel(Vector3.ZERO,1./60.)
        await physics_frame
        player.settle(1./60.)
    check(absf(player.hips.y-player.UPRIGHT)<.003,"The player stands upright again: %.3f"%player.hips.y)

# Free hands and the pail in the hand are where an arm can hold them, wherever the player looks, runs and pours.
func grasp():
    farm.set_process(false)
    await take("Stand")
    for look in [-1.45,-.7,.6,1.45]:
        player.eyes.rotation.x=look
        player.sight()
        await wait(40)
        held("Look %.2f"%look)
    player.eyes.rotation.x=0.
    player.sight()
    player.position.z=3.
    player.boots.set_physics_process(true)
    await wait(30)
    for i in 60:
        await wait(1,Vector3.FORWARD*4.5)
        held("Run")
    # The legs of the bail pass the rim outside, its grip lies on it.
    for pail in [farm.pail,farm.milk_pail]:
        var bail=pail.get_node("Bail")
        for lean in [farm.LIES,-.6,0.,.6,farm.STOPS]:
            farm.swing(pail,lean)
            var least=1.
            for p in bail.mesh.get_faces():
                p=bail.transform*p
                if p.y>.325 and p.y<.3485:least=minf(least,Vector2(p.x,p.z).length())
            check(least>.193,"%s: the bail at %.2f is clear of the rim: %.3f"%[pail.name,lean,least])
        farm.swing(pail,farm.LIES)
    for pail in [farm.pail,farm.milk_pail]:
        await take("Stand")
        farm.carry(pail)
        await wait(40)
        farm.aloft=farm.TIP if pail==farm.pail else farm.OVER
        for i in 9:
            farm.raise=minf(1.,i/4.)
            farm.tip=maxf(0.,i-4)*.47
            farm.hold()
            hands._process(0.)
            held("%s tipped %d"%[pail.name,i])
    # The other hand dips the cloth in the pail before the body.
    await take("Carry")
    farm.lift=1.
    farm.hold()
    await wait(40)
    held("Dip")
    var inside=farm.pail.global_transform*Vector3(0.,.24,0.)+Vector3(0.,.062,0.)
    check(figure.reach(0,Transform3D(player.global_basis,inside),player.global_basis*Vector3(-.35,-1.,.5))<.001,"The left hand comes into the pail")
    farm.lift=0.
    farm.carry(null)
    farm.set_process(true)

func held(label):
    var miss=figure.pose(player,hands)
    check(maxf(miss[0],miss[1])<.001,"%s: the hands are in reach: %.3f, %.3f"%[label,miss[0],miss[1]])

func joints():
    var f=figure
    for i in 2:
        var side=i*2.-1.
        for p in [Vector3(.2,1.1,-.35),Vector3(.3,1.5,-.2),Vector3(.15,.85,.1),Vector3(.05,1.2,-.3)]:
            var at=Transform3D(Basis.IDENTITY,p*Vector3(side,1.,1.))
            var hint=Vector3(side*.35,-1.,.5)
            check(absf(f.reach(i,at,hint))<.0001 and f.hand[i].global_position.distance_to(at.origin)<.0005,"Wrist comes to %s"%at.origin)
            bends(f.arm[i],f.forearm[i],f.hand[i],hint,1.)
        for p in [Vector3(.09,0.,-.12),Vector3(.09,.15,.2),Vector3(.25,.3,-.25)]:
            var at=Transform3D(Basis.IDENTITY,p*Vector3(side,1.,1.))
            check(absf(f.tread(i,at,Vector3.FORWARD))<.0001,"Ankle comes to %s"%at.origin)
            check(f.foot[i].global_position.distance_to(at.origin+Vector3.UP*(f.ANKLE+f.SOLE))<.0005,"Ankle stands over %s"%at.origin)
            bends(f.thigh[i],f.shin[i],f.foot[i],Vector3.FORWARD,-1.)
    mirror("Reach")
    # Too far: the arm is straight, points there and says how much is missing.
    var far=f.arm[1].global_position+Vector3.FORWARD*.8
    near(f.reach(1,Transform3D(Basis.IDENTITY,far),Vector3.DOWN),.8-f.UPPER-f.FOREARM,"Out of reach")
    check(f.hand[1].global_position.distance_to(far)<.286,"A straight arm points at what it cannot reach")

# The middle joint is a hinge: it only folds one way, and it stands out to the side of the hint.
func bends(a,b,c,hint,turn):
    check(b.rotation.x*turn>0. and absf(b.rotation.y)+absf(b.rotation.z)<.0001,"%s folds forward only: %s"%[b.name,b.rotation])
    var axis=(c.global_position-a.global_position).normalized()
    var out=b.global_position-a.global_position
    check((out-axis*out.dot(axis)).dot(hint)>0.,"%s looks along its hint"%b.name)

func angle(a,b):
    return rad_to_deg(a.angle_to(b))

func report(label,miss):
    var f=figure
    var eye=player.eyes.global_position
    print("\n",label,": eyes of the game ",player.to_local(eye).snappedf(.001)," of the figure ",player.to_local(f.camera.global_position).snappedf(.001)," bow ",roundi(rad_to_deg(bow))," slide %.2f"%slide," eyes in the world ",f.camera.global_position.snappedf(.01))
    for i in 2:
        var s="LR"[i]
        var wrist=hands.model(i).global_position
        print("  hand %s from the shoulder %.3f, misses %.3f, elbow %d, wrist %d degrees, from the eyes %s"%[s,wrist.distance_to(f.arm[i].global_position),miss[i],
            roundi(rad_to_deg(f.forearm[i].rotation.x)),roundi(angle(-f.forearm[i].global_basis.y,-f.hand[i].global_basis.z)),(player.eyes.global_transform.affine_inverse()*wrist).snappedf(.001)])
        print("  foot %s from the hip %.3f, misses %.3f, knee %d degrees, boot at %s"%[s,f.foot[i].global_position.distance_to(f.thigh[i].global_position),miss[i+2],
            roundi(rad_to_deg(-f.shin[i].rotation.x)),player.to_local(player.boots.get_child(i).global_position).snappedf(.001)])
    print("  hips %.3f above the boots"%(f.hips.global_position.y-minf(player.boots.get_child(0).global_position.y,player.boots.get_child(1).global_position.y)))

func run():
    await load_farm()
    measures()
    sight()
    joints()
    await ride()
    await grasp()
    for label in POSES:
        var miss=await take(label)
        report(label,miss)
        if bow==player.bow:near(player.eyes.global_position.distance_to(figure.camera.global_position),0.,label+": the game looks from the head of the figure")
        if label=="Milk":check(player.eyes.global_position.distance_to(player.LEAN)<.003,"LEAN is where the eyes are on the stool: %s"%player.eyes.global_position)
        for i in 2:
            bends(figure.arm[i],figure.forearm[i],figure.hand[i],figure.global_basis*Vector3(i*.7-.35,-1.,.5),1.)
            bends(figure.thigh[i],figure.shin[i],figure.foot[i],-figure.global_basis.z,-1.)
        # From the stool the teats are too far for her, the view of the udder is kept instead.
        check(label=="Milk" or maxf(miss[0],miss[1])<.001,"%s: both wrists are in reach: %.3f, %.3f"%[label,miss[0],miss[1]])
    print("\nChecked the figure. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
