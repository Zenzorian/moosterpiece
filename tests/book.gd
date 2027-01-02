extends "res://tests/moves.gd"
# The book and the mug of scripts/picnic.gd in the hands, sitting and standing, frame after frame: no skin goes into the pages, the cover, the bench or what stands on it deeper
# than it gives, and the thing in her hands goes through nothing either. -- report prints the worst of every tenth of a second.
const SOFT=.004
# The bench in its own frame: the boards of the seat, the arm beside the book and the post under it. tools/yard.gd has them.
const WOOD={seat=AABB(Vector3(-.81,.4055,-.198),Vector3(1.62,.045,.416)),arm=AABB(Vector3(.593,.5875,-.26),Vector3(.082,.059,.502)),post=AABB(Vector3(.599,0.,.13),Vector3(.07,.5875,.105))}
# The skin of a hand: points, and for each the bones and weights that carry it.
var skin=[]
# The thing she takes: the palm lies close on the mug, that is not measured.
var taken="book"

func run():
    await load_farm()
    figure.hide()
    points()
    for n in [farm.milking,hands]:n.set_process(true)
    for sits in [true,false] if not "standing" in OS.get_cmdline_user_args() else [false]:
        player.global_position=player.bench.to_global(Vector3(.25,0.,.6))
        player.global_position.y=.03
        if sits:
            player.toggle_seat()
            farm.moves.finish()
        for what in ["book","mug"]:
            taken=what
            await through(what+(", sitting" if sits else ", standing"))
        if sits:
            player.toggle_seat()
            farm.moves.finish()
    print("\nChecked the book. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)

func points():
    var rig=hands.rigs[0]
    var shape=hands.model(0).find_children("*","MeshInstance3D",true,false)[0]
    var a=shape.mesh.surface_get_arrays(0)
    for v in range(0,a[Mesh.ARRAY_VERTEX].size(),2):
        # Behind the wrist it melts away.
        if a[Mesh.ARRAY_VERTEX][v].z>.02:continue
        var pulls=[]
        for k in 4:
            var w=a[Mesh.ARRAY_WEIGHTS][v*4+k]
            if w==0.:continue
            var n=a[Mesh.ARRAY_BONES][v*4+k]
            var b=shape.skin.get_bind_bone(n)
            if b<0:b=rig.find_bone(shape.skin.get_bind_name(n))
            pulls.append([b,w,shape.skin.get_bind_pose(n)*a[Mesh.ARRAY_VERTEX][v]])
        skin.append(pulls)

# How deep a point is in a box, below 0 outside.
func within(box,p):
    var q=(p-box.get_center()).abs()-box.size*.5
    return -maxf(q.x,maxf(q.y,q.z))

# How deep a point in the frame of the bench is in something that stands there: [metres, what]. The mug is a cylinder as wide as its lip.
func solid(p):
    var q=p-player.bench.to_local(farm.picnic.mug.global_position)
    var worst=[minf(.0515-Vector2(q.x,q.z).length(),minf(q.y,.1155-q.y)) if taken!="mug" else -1.,"mug"]
    for k in WOOD:
        var d=within(WOOD[k],p)
        if d>worst[0]:worst=[d,k]
    return worst

# How deep the thing in her hands is in them. It lies on the seat.
func bumped():
    var worst=[0.,"",""]
    if taken=="mug":
        for i in 48:
            var d=solid(player.bench.to_local(farm.picnic.mug.to_global(Vector3(.0557*cos(TAU*i/16.),.0555*floorf(i/16.),.0557*sin(TAU*i/16.)))))
            if d[0]>worst[0] and d[1]!="seat":worst=[d[0],"mug",d[1]]
        return worst
    for n in [farm.picnic.book,farm.picnic.cover.get_child(0)]:
        var box=n.mesh.get_aabb()
        for i in 7:for j in 3:for l in 7:
            var p=player.bench.to_local(n.to_global(box.position+box.size*Vector3(i/6.,j/2.,l/6.)))
            var d=solid(p)
            if d[0]>worst[0] and d[1]!="seat":worst=[d[0],"book",d[1]]
    return worst

# How deep the skin of each hand is in the book and in its cover: [metres, bone].
func deepest(hand):
    var books=farm.picnic
    var worst=[0.,"",""]
    var rig=hands.rigs[hand]
    var poses=range(rig.get_bone_count()).map(func(b):return rig.global_transform*rig.get_bone_global_pose(b))
    for what in ["pages","cover"]:
        var n=books.book if what=="pages" else books.cover.get_child(0)
        var box=n.mesh.get_aabb()
        var into=n.global_transform.affine_inverse()
        for pulls in skin:
            var p=Vector3.ZERO
            for k in pulls:p+=poses[k[0]]*k[2]*k[1]
            var q=into*p-box.position
            var d=minf(minf(minf(q.x,box.size.x-q.x),minf(q.y,box.size.y-q.y)),minf(q.z,box.size.z-q.z))
            if d>worst[0]:worst=[d,rig.get_bone_name(pulls[0][0]),what]
    for pulls in skin:
        var p=Vector3.ZERO
        for k in pulls:p+=poses[k[0]]*k[2]*k[1]
        var d=solid(player.bench.to_local(p))
        if d[0]>worst[0]:worst=[d[0],rig.get_bone_name(pulls[0][0]),d[1]]
    return worst

func through(name_):
    # She looks at the thing first, and after it.
    var thing=farm.picnic.get(taken)
    for i in 4:
        var to=thing.global_position-player.eyes.global_position
        player.rotation.y=player.within(atan2(-to.x,-to.z))
        player.eyes.rotation.x=atan2(to.y,Vector2(to.x,to.z).length())
        player.sight()
    await wait(40)
    # A little aside it is still the same thing.
    for turn in [Vector2.ZERO,Vector2(.06,0.),Vector2(-.06,0.),Vector2(0.,.06),Vector2(0.,-.06)]:
        var eyes=player.eyes.transform
        player.eyes.basis=player.eyes.basis*Basis.from_euler(Vector3(turn.x,turn.y,0.))
        check(farm.picnic.offer(false)==farm.picnic.HINTS[taken],"%s: the hint is for what she looks at, %s aside: %s"%[name_,turn,farm.picnic.offer(false)])
        player.eyes.transform=eyes
    var clock=0.
    var left=40
    var least=[1.,1.]
    var worst=[0.]
    var tenth={}
    while left>0:
        if clock==0.:farm.picnic.call({book="read",mug="sip"}[taken])
        await wait(1)
        if not farm.moves.busy():left-=1
        clock+=1./60.
        for hand in 3:
            var d=deepest(hand) if hand<2 else bumped()
            var key="%.1f %s"%[clock,["left","right","no"][hand]]
            if d[0]>tenth.get(key,[.0015])[0]:tenth[key]=d
            if d[0]>worst[0]:worst=d+["%.2f s, the %s hand"%[clock,["left","right","no"][hand]]]
    if "report" in OS.get_cmdline_user_args():for k in tenth:print("  %s: %4.1f mm %s in the %s"%[k,tenth[k][0]*1000.,tenth[k][1],tenth[k][2]])
    print("%s: %.1f mm %s"%[name_,worst[0]*1000.,worst.slice(1)])
    check(worst[0]<=SOFT,"%s: no hand goes through the book or the bench: %.1f mm %s"%[name_,worst[0]*1000.,worst.slice(1)])
