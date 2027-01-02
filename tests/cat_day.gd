extends SceneTree
# The life of both cats, see scripts/cat.gd: they are on the farm from the first day, all their ways are clear, no paw slides, they keep away
# from the cows and from each other, come to the platform now and then and beg for milk, and in the evening they sleep in their beds.
# Godot --headless --fixed-fps 60 -s res://tests/cat_day.gd    everything, a minute and a half; -- ways, -- milk, or -- day 1 with another
# number for another day
const DT=1./60.
const Ways=preload("res://scripts/cat_ways.gd")
# What has no body to walk into: the flower beds and the roots of the apple tree at the bench.
const SOFT=[Rect2(1.9,5.3,10.4,1.5),Rect2(.7,7.5,1.1,1.1),Rect2(.7,10.6,1.1,1.7)]
var failures=0
var farm
var herd
var cats
# For each cat the worst slide of a standing paw, metres a second, where it was, and its paws: where each stood and for how many frames.
var slide=[0.,0.]
var worst=["",""]
var last=[{},{}]

func _initialize():
    run.call_deferred()

func check(ok,text):
    if not ok:failures+=1
    print("ok   " if ok else "FAIL ",text)

# One frame of a cat, with a look at its paws: the ball of a paw that is on the ground in frames in a row must stay there.
func tick(i,dt=DT):
    var cat=cats[i]
    var was=cat.global_transform
    cat.advance(dt)
    if not cat.clip in ["walk","stand"] or was.origin.distance_to(cat.global_position)>.1:
        last[i].clear()
        return
    var turned=absf(was.basis.z.signed_angle_to(cat.global_basis.z,Vector3.UP))
    for k in ["FootL","FootR","HandL","HandR"]:
        var bone=cat.bones.find_bone(k)
        var rest=cat.bones.get_bone_global_rest(bone)
        var ball=rest.affine_inverse()*Vector3(rest.origin.x,.013,rest.origin.z-(.019 if "Hand" in k else .024))
        var own=cat.bones.get_bone_global_pose(bone)*ball
        var p=cat.bones.global_transform*own
        var stood=last[i][k][1] if last[i].has(k) else 0
        # A paw lands within two or three frames of the clip.
        if own.y<.0155 and stood>3:
            # In a bend of a metre the paw turns with the body, a few millimetres a step.
            var v=Vector2(p.x-last[i][k][0].x,p.z-last[i][k][0].z).length()/dt*(.5 if turned>.0005 else 1.)
            if v>slide[i]:
                slide[i]=v
                worst[i]="%s in %s, mix %.2f, %.2f of %.2f m from %s to %s"%[k,cat.clip,cat.mix,cat.gone,cat.end,cat.here,cat.target]
        if own.y<.0155:last[i][k]=[p,stood+1]
        else:last[i].erase(k)

func apart():
    return (cats[0].global_position-cats[1].global_position).length()

# All ways, each place to each other one.
func ways():
    var box=PhysicsShapeQueryParameters3D.new()
    box.shape=CylinderShape3D.new()
    box.shape.radius=.2
    box.shape.height=.25
    # Under the rails of the fence they go between the posts.
    box.exclude=[farm.player.get_rid(),farm.get_node("Parcel/Paddock rails/Body").get_rid()]
    var space=farm.get_world_3d().direct_space_state
    var bad=[]
    var sharp=INF
    var far=0.
    var n=0
    for a in Ways.PLACES:for b in Ways.PLACES:
        if a==b:continue
        var all=Ways.legs(Ways.PLACES[a],a,b)
        for c in all:
            n+=1
            var length=c.get_baked_length()
            far=maxf(far,length)
            for i in int(length/.1):
                var p=c.sample_baked(i*.1)
                var dir=c.sample_baked(i*.1+.1)-p
                if i>0 and i*.1+.2<length:
                    var on=c.sample_baked(i*.1+.2)-c.sample_baked(i*.1+.1)
                    sharp=minf(sharp,.1/maxf(.0001,absf(Vector2(dir.x,dir.z).angle_to(Vector2(on.x,on.z)))))
                box.transform=Transform3D(Basis(),Vector3(p.x,herd.ground(p)+.24,p.z))
                var hit=space.intersect_shape(box,1)
                if absf(p.z-cats[0].FENCE)<.3 and absf(fposmod(p.x+4.17,2.22)-1.11)>.4:bad.append("%s>%s at the post %.1f"%[a,b,p.x])
                if absf(p.x)>17.2 or p.z>12.2:bad.append("%s>%s leaves the yard"%[a,b])
                if hit or SOFT.any(func(r):return r.has_point(Vector2(p.x,p.z))):
                    bad.append("%s>%s at %.1f, %.1f in %s"%[a,b,p.x,p.z,hit[0].collider.get_path().get_concatenated_names().right(40) if hit else "flowers"])
                    break
        var p=all[-1].get_point_position(all[-1].point_count-1)
        if Vector2(p.x,p.z).distance_to(Ways.spot(Ways.PLACES[b]))>.01:bad.append("%s>%s ends elsewhere"%[a,b])
    check(bad.is_empty(),"%d ways are clear, the longest %.1f m: %s"%[n,far,bad])
    check(sharp>.95,"No bend is closer than %.2f m"%sharp)

# Each cat goes to every place from a stand.
func walks():
    farm.day=1
    for g in 2:
        var c=cats[g]
        for i in 2:tick(i)
        cats[1-g].state=c.GO
        for a in Ways.PLACES:for b in Ways.PLACES:
            if a==b:continue
            c.settle(a,0)
            c.mood=0.
            c.nap=0.
            for k in 12:tick(g)
            var p=Ways.PLACES[a]
            c.plan=Ways.legs(p,a,b)
            c.target=b
            c.state=c.GO
            c.follow()
            var t=0.
            while c.state==c.GO and t<120.:
                tick(g)
                t+=DT
            while c.clip=="stand":tick(g)
            if c.global_position.distance_to(c.spot(b))>.05:check(false,"%s>%s ends %.2f m from there"%[a,b,c.global_position.distance_to(c.spot(b))])
        check(slide[g]<.12,"On no way a paw of the %s one slides: %.3f m/s, %s"%[c.kind,slide[g],worst[g]])
        for k in cats:k.day=-1

# A whole day at the pace of the herd.
func day(n):
    farm.day=n
    var cycle=farm.daylight_cycle
    var been=[{},{}]
    var did=[{},{}]
    var near=INF
    var cow=INF
    var who=""
    var visits=0
    var walked=0
    var both=0
    var at=["",""]
    var t=0.
    var frame=0
    for c in cats:c.day=-1
    cycle.phase=0.
    for i in 2:tick(i)
    check(range(2).all(func(i):return cats[i].visible and cats[i].clip=="sleep_curl" and cats[i].here==cats[i].own.bed),"Day %d: both are there and sleep in their beds"%n)
    while cycle.phase<cats[0].HOME and t<1500.:
        if frame%6==0:herd.advance(DT*6.,true)
        frame+=1
        if herd.noon and t>260.:herd.resume()
        cycle.phase=minf(cats[0].HOME,t/600.)
        t+=DT
        for i in 2:
            tick(i)
            var c=cats[i]
            did[i][c.clip]=true
            if c.state==c.STAY and c.here!=at[i]:
                at[i]=c.here
                been[i][c.here]=true
                if c.here=="milk":visits+=1
            if c.walking and int(t*60.)%6==0:
                for j in herd.get_child_count():
                    var q=herd.get_child(j).global_position-c.global_position
                    var far=Vector2(q.x,q.z).length()
                    if far<cow:
                        cow=far
                        who="cow %d at %s, %s>%s at %s"%[j,herd.get_child(j).global_position,c.here,c.target,c.global_position]
        near=minf(near,apart())
        walked+=int(cats[0].state==cats[0].GO or cats[1].state==cats[1].GO)
        both+=int(cats[0].walking and cats[1].walking)
    print("     %.0f s, one is on its way %.0f%% of them, visits at the platform %d"%[t,walked*DT/t*100.,visits])
    for i in 2:
        print("     ",cats[i].kind," was at ",been[i].keys()," did ",did[i].keys())
        check(been[i].size()>1,"It has been at %d places"%been[i].size())
    check(near>2.5,"They come no nearer to each other than %.1f m"%near)
    check(both==0,"Only one of them walks at a time")
    check(cow>1.1,"No cow is nearer than %.2f m: %s"%[cow,who])
    # The evening.
    cycle.phase=.9
    farm.player.global_position=Vector3(0.,0.,30.)
    farm.player.rotation.y=PI
    var left=0.
    while left<300. and not range(2).all(func(i):return cats[i].here==cats[i].own.bed and cats[i].clip=="sleep_curl"):
        for i in 2:tick(i)
        left+=DT
    check(left<300.,"In the evening both lie in their beds after %.0f s"%left)
    for i in 2:check(slide[i]<.12,"No paw of the %s one slides: %.3f m/s, %s"%[cats[i].kind,slide[i],worst[i]])
    return visits

func squirt(i):
    var cat=cats[i]
    var m=farm.milking
    for k in 2:tick(k)
    cats[1-i].settle(cats[1-i].own.bed,3)
    cat.settle("milk",1)
    cat.mood=500.
    cat.beg=4.
    for k in 60:tick(i)
    await physics_frame
    for k in ["Head","Hips","FootL","HandR"]:
        var q=cat.bones.global_transform*cat.bones.get_bone_global_pose(cat.bones.find_bone(k)).origin
        farm.sight.global_position=farm.player.eyes.global_position
        farm.sight.target_position=farm.sight.to_local(q)
        farm.sight.force_raycast_update()
        check(farm.player.eyes.is_position_in_frustum(q) and not farm.sight.is_colliding(),"From the stool the %s of the %s one is in sight"%[k,cat.kind])
    var j=herd.at_stool
    check(farm.interact(false)=="","It does not beg at once")
    var hint="R   Брызнуть коту" if i==0 else "R   Брызнуть кошке"
    var n=0
    while not cat.thirsty() and n<1200:
        tick(i)
        n+=1
    check(farm.interact(false)==hint,"It begs after %.1f s: %s"%[n*DT,farm.interact(false)])
    n=0
    while cat.thirsty() and n<1200:
        tick(i)
        n+=1
    check(absf(n*DT-cat.BEGS)<.1 and farm.interact(false)=="","and stops after %.1f s"%(n*DT))
    for held in [false,true]:
        cat.mood=500.
        n=0
        while not cat.thirsty() and n<3000:
            tick(i)
            n+=1
        var pail=m.pail
        if held:
            # The hand is down after a whole pull of the mouse, and the button still pressed.
            m.down=true
            m.work(Vector2(0.,400.))
            for e in 60:m.work_on(DT)
            check(m.drag[m.active]==1. and absf(m.pail-pail-m.SQUIRT)<.001,"A pull of the mouse: %.3f l"%(m.pail-pail))
            pail=m.pail
        var had=m.left(j)
        farm.interact(true)
        n=0
        while cat.gulp<0. and n<120:
            m.down=held or m.treat
            m.work_on(DT)
            tick(i)
            n+=1
        check(cat.gulp>=0. and cats[1-i].gulp<0. and n*DT<.6,"The milk flies after %.2f s"%(n*DT))
        for e in 40:
            m.down=held or m.treat
            m.work_on(DT)
            tick(i)
        check(not m.treat and m.pail==pail and had-m.left(j)>0. and had-m.left(j)<.011,"It costs %.4f l, nothing comes into the pail"%(had-m.left(j)))
        check(cat.wet,"It has caught it")
        for e in 30:tick(i)
        check(cat.clip=="wash" and not cat.thirsty(),"It licks itself: %s"%cat.clip)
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
    check(not cat.thirsty(),"With the milking machine it only keeps company")
    farm.machines.rig=false

func run():
    var args=OS.get_cmdline_user_args()
    var part=args[0] if args else ""
    seed(7)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    herd=farm.herd
    cats=farm.cats
    var player=farm.player
    for n in [farm,herd,farm.milking,farm.machines,cats[0],cats[1]]:n.set_process(false)
    player.set_physics_process(false)
    player.global_position=Vector3(0.,0.,30.)
    await physics_frame
    await physics_frame
    if part in ["","ways"]:
        ways()
        walks()
    if part in ["","day"]:
        var n=int(args[1]) if args.size()>1 else 1
        seed(n)
        if n>1:herd.grow(20)
        day(n)
        herd.dawn()
        herd.day_over=false
    if part in ["","milk"]:
        # It rains.
        farm.day=farm.rain.DAY
        for i in 2:tick(i)
        check(not cats[0].visible and not cats[1].visible,"On the wet day nobody is out")
        # A game loaded at noon.
        for k in 30:
            farm.day=3
            farm.daylight_cycle.phase=.5
            for c in cats:c.day=-1
            for i in 2:tick(i)
            if apart()<4. or not cats[0].visible or not cats[1].visible or cats[0].here==cats[0].own.bed:
                check(false,"Loaded at noon: %s and %s"%[cats[0].here,cats[1].here])
        check(true,"A game loaded at noon finds them about the yard")
        # Who stands in the way is waited for, and not walked through.
        var c=cats[0]
        cats[1].settle("porch",3)
        c.settle("barn",1)
        while c.state!=c.GO or not c.walking or c.mix<1.:
            c.mood=0.
            c.nap=0.
            tick(0)
        for k in 30:tick(0)
        player.global_position=c.along(c.gone+2.)
        var least=INF
        for k in 900:
            tick(0)
            least=minf(least,(c.global_position-player.global_position).length())
        check(least>.4 and not c.walking and c.state==c.GO,"It stops %.2f m before the player"%least)
        player.global_position=Vector3(0.,0.,30.)
        for k in 120:tick(0)
        check(c.walking,"and goes on when he has gone")
        # A clean cow at the stool, the pail under her, the player sits.
        farm.day=4
        farm.daylight_cycle.phase=.1
        herd.dawn()
        player.global_position=player.seat.global_position
        player.toggle_seat()
        farm.moves.finish()
        while herd.at_stool<0:herd.advance(.05)
        farm.milking.dirt[herd.at_stool]=0.
        while herd.tray<1.:herd.advance(.05)
        herd.pose(herd.clock)
        var look=player.udder()
        player.rotation.y=look.x
        player.eyes.rotation.x=look.y
        player.sight()
        player.eyes.force_update_transform()
        # Her hands come to the teats.
        for i in 90:await process_frame
        for i in 2:
            farm.milking.milk[herd.at_stool]=[1.,1.,1.,1.]
            await squirt(i)
    print("Checked the cats. Failures: ",failures)
    quit(0 if failures==0 else 1)
