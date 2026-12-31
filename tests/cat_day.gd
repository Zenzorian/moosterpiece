extends SceneTree
# The day of the grey cat, see scripts/cat.gd: he comes from the third day on, his way is clear of the cows, the platform and the fence,
# his paws do not slide, the player on the stool sees him and can squirt milk to him, and in the evening he goes.
const DT=1./60.
var failures=0
var farm
var cat
# The worst slide of a standing paw, metres a second, and how far one went on the ground in a step.
var slide=0.
var worst=""
var last={}
# The nearest a cow comes, the nearest the platform, and the highest bone under the fence.
var cows=[]
var near=INF
var deck=INF
var top=0.
var posts=INF
func _initialize():
    run.call_deferred()
func check(ok,text):
    if not ok:failures+=1
    print("ok   " if ok else "FAIL ",text)

# One frame of the cat, with a look at his paws: the ball of a paw that is on the ground in two frames in a row must stay there.
func tick(dt=DT):
    var was=cat.global_transform
    cat.advance(dt)
    var turned=absf(was.basis.z.signed_angle_to(cat.global_basis.z,Vector3.UP))
    for k in ["FootL","FootR","HandL","HandR"]:
        var rest=cat.bones.get_bone_global_rest(cat.bones.find_bone(k))
        var ball=rest.affine_inverse()*Vector3(rest.origin.x,.013,rest.origin.z-(.019 if "Hand" in k else .024))
        var own=cat.bones.get_bone_global_pose(cat.bones.find_bone(k))*ball
        var p=cat.bones.global_transform*own
        var stood=last[k][1] if last.has(k) else 0
        # A paw lands within two or three frames of the clip.
        if own.y<.0155 and stood>3 and cat.gulp<0.:
            var v=Vector2(p.x-last[k][0].x,p.z-last[k][0].z).length()/dt
            # In a bend of a metre the paw turns with the body, a few millimetres a step.
            v*=.5 if turned>.0005 else 1.
            if v>slide and cat.clip in ["walk","stand","sit_down"]:
                slide=v
                worst="%s in %s, mix %.2f, %.2f of %.2f m"%[k,cat.clip,cat.mix,cat.gone,cat.end]
        if own.y<.0155:last[k]=[p,stood+1]
        else:last.erase(k)
    return was.origin.distance_to(cat.global_position)/dt

func measure():
    var p=cat.global_position
    for c in cows:near=minf(near,Vector2(c.x-p.x,c.z-p.z).length())
    deck=minf(deck,-6.62-p.z)
    for b in cat.bones.get_bone_count():
        var q=cat.bones.global_transform*cat.bones.get_bone_global_pose(b).origin
        if absf(q.z-cat.FENCE)<.09:
            top=maxf(top,q.y)
            for post in [-10.84,-8.61,-6.39,-4.17]:posts=minf(posts,absf(q.x-post))

func run():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for n in [farm,farm.herd,farm.milking,farm.machines,farm.names,farm.cat]:n.set_process(false)
    farm.player.set_physics_process(false)
    cat=farm.cat
    var herd=farm.herd
    var player=farm.player
    var cycle=farm.daylight_cycle
    var hours=cat.HOURS
    # Where the cows go: up to the stalls, and home to every place on the meadow.
    herd.grow(20)
    for i in 90:cows.append(Vector3(herd.ENTRY.x+i*.5,0.,herd.LANE))
    for k in herd.SPOTS.size():
        herd.given=k-1
        herd.spot.fill(-1)
        herd.stall[0]=-1
        herd.leave(0)
        var way=herd.route[0]
        for i in int(way.get_baked_length()/.25):cows.append(way.sample_baked(i*.25))
    herd.spot=range(20)
    herd.phase[0]=herd.MEADOW
    cycle.phase=.5
    for d in [1,2]:
        farm.day=d
        for i in 20:tick()
        check(cat.state==cat.AWAY and not cat.visible,"On day %d there is no cat"%d)
    cycle.phase=0.
    farm.day=3
    tick()
    check(cat.state==cat.AWAY,"In the morning he is not there yet")
    cycle.phase=hours[0]+.01
    # The player looks at the trunk from close by: he waits.
    player.global_position=Vector3(-10.7,.03,-9.6)
    player.rotation.y=0.
    player.eyes.rotation.x=0.
    tick()
    check(cat.state==cat.AWAY,"Nobody sees him come out of nothing")
    player.rotation.y=PI
    var fast=0.
    var i=0
    while i<3000 and not (cat.state==cat.STAY and cat.clip=="sit"):
        var v=tick()
        if cat.visible and i%6==0:measure()
        if i<2:
            slide=0.
            last.clear()
        else:fast=maxf(fast,v)
        i+=1
    check(cat.state==cat.STAY and cat.global_position.distance_to(cat.HOME)<.1,"He comes and sits down after %.1f s, %.2f m from his place"%[i*DT,cat.global_position.distance_to(cat.HOME)])
    check(slide<.1,"Coming and sitting down no paw slides: %.3f m/s, %s"%[slide,worst])
    check(fast<cat.SPEED*1.01,"He never jumps ahead: %.2f m/s"%fast)
    # The player on the stool sees all of him, past the deck and the rails.
    player.global_position=player.seat.global_position
    player.toggle_seat()
    farm.moves.finish()
    await physics_frame
    check(player.seated and herd.at_stool<0 or player.eyes.global_position.distance_to(player.LEAN)<.05,"The player sits: %s"%player.eyes.global_position)
    var look=player.udder()
    player.rotation.y=look.x
    player.eyes.rotation.x=look.y
    player.sight()
    player.eyes.force_update_transform()
    for k in ["Head","Hips","FootL","HandR"]:
        var q=cat.bones.global_transform*cat.bones.get_bone_global_pose(cat.bones.find_bone(k)).origin
        farm.sight.global_position=player.eyes.global_position
        farm.sight.target_position=farm.sight.to_local(q)
        farm.sight.force_raycast_update()
        check(player.eyes.is_position_in_frustum(q) and not farm.sight.is_colliding(),"From the stool his %s is in sight"%k)
    # He washes, yawns, naps and wakes up.
    var did={}
    for n in 60*420:
        tick()
        did[cat.clip]=true
    check(["sit","wash","yawn","lie_down","curl_up","sleep_curl"].all(func(c):return did.has(c)),"In seven minutes: %s"%[did.keys()])
    while cat.level!=1 or cat.clip!="sit":tick()
    # A squirt for him, while the button of the milking is held or not.
    var m=farm.milking
    while herd.at_stool<0:herd.advance(.05)
    var j=herd.at_stool
    m.dirt[j]=0.
    herd.pose(herd.clock)
    check(not cat.thirsty() and farm.interact(false)=="","No squirt before the pail is there")
    while herd.tray<1.:herd.advance(.05)
    herd.pose(herd.clock)
    for held in [false,true]:
        while not cat.thirsty():tick()
        var had=m.left(j)
        var pail=m.pail
        check(farm.interact(false)=="R   Брызнуть коту","The key is offered")
        if held:
            # The hand is down after a whole pull of the mouse, and the button still pressed.
            m.down=true
            m.work(Vector2(0.,400.))
            for n in 60:m.work_on(DT)
            check(m.drag[m.active]==1. and absf(m.pail-pail-m.SQUIRT)<.001,"A pull of the mouse: %.3f l"%(m.pail-pail))
            had=m.left(j)
            pail=m.pail
        farm.interact(true)
        var n=0
        while cat.gulp<0. and n<120:
            m.down=held or m.treat
            m.work_on(DT)
            tick()
            n+=1
        check(cat.gulp>=0. and n*DT<.6,"The milk flies after %.2f s"%(n*DT))
        for e in 40:
            m.down=held or m.treat
            m.work_on(DT)
            tick()
        check(not m.treat and m.pail==pail and had-m.left(j)>0. and had-m.left(j)<.011,"It costs %.4f l, nothing comes into the pail"%(had-m.left(j)))
        check(cat.wet,"He has caught it")
        for e in 30:tick()
        check(cat.clip=="wash","He licks himself: %s"%cat.clip)
        m.down=false
        for e in 60:m.work_on(DT)
        # The milking goes on as before.
        m.down=true
        m.work(Vector2(0.,400.))
        for e in 60:m.work_on(DT)
        check(absf(m.pail-pail-m.SQUIRT)<.001,"The next stroke is for the pail again: %.3f l"%(m.pail-pail))
        m.down=false
        for e in 60:m.work_on(DT)
    farm.machines.rig=true
    check(not cat.thirsty(),"With the milking machine he keeps company")
    farm.machines.rig=false
    # The evening: he gets up, walks off and is gone.
    slide=0.
    last.clear()
    cycle.phase=hours[1]+.01
    i=0
    while cat.state!=cat.AWAY and i<6000:
        tick()
        if i%6==0:measure()
        i+=1
    check(cat.state==cat.AWAY and not cat.visible,"In the evening he goes, in %.1f s"%(i*DT))
    check(slide<.1,"Getting up and going no paw slides: %.3f m/s, %s"%[slide,worst])
    check(near>1.1,"The cows pass %.2f m from him at least"%near)
    check(deck>.6,"The platform is %.2f m from him"%deck)
    check(top<.39,"Under the fence his bones are %.2f m high at most, the rail is at .41"%top)
    check(posts>.2,"He goes %.2f m past a post"%posts)
    check(cat.find_children("*","CollisionObject3D",true,false).is_empty(),"He is in nobody's way")
    # The next day again, and a game loaded at noon has him at his place.
    farm.day=4
    cycle.phase=0.
    tick()
    cycle.phase=.1
    tick()
    check(cat.state==cat.COME,"The next day he comes again")
    cat.day=-1
    cycle.phase=.5
    tick()
    check(cat.state==cat.STAY and cat.visible and cat.global_position.distance_to(cat.HOME)<.1,"In a game loaded at noon he sits there already")
    print("Checked the cat. Failures: ",failures)
    quit(0 if failures==0 else 1)
